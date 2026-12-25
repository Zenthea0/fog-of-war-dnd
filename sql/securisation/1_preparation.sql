-- =====================================================================
-- 1. PRÉPARATION : ajoute la nouvelle connexion SANS toucher à l'actuelle.
-- L'app en ligne continue de fonctionner comme avant.
-- Peut être relancé : les mots de passe déjà créés ne changent pas.
-- Le résultat affiche les mots de passe provisoires : COPIE-LES, ils ne
-- seront plus jamais affichés.
-- =====================================================================
BEGIN;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

-- Espace interne, invisible depuis l'app
CREATE SCHEMA IF NOT EXISTS prive;
REVOKE ALL ON SCHEMA prive FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA prive TO authenticated;

CREATE TABLE IF NOT EXISTS prive.comptes (
  user_id UUID PRIMARY KEY REFERENCES public.users(id) ON DELETE CASCADE,
  doit_changer_mdp BOOLEAN NOT NULL DEFAULT true
);
REVOKE ALL ON prive.comptes FROM PUBLIC, anon, authenticated;

-- ---------- Fonctions internes ----------

-- Rôle de la personne connectée (NULL si aucun compte dans l'app)
CREATE OR REPLACE FUNCTION prive.mon_role() RETURNS TEXT
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT role::text FROM public.users WHERE id = auth.uid()
$$;

-- Vrai pour l'administrateur, et pour l'éditeur SQL de Supabase
CREATE OR REPLACE FUNCTION prive.est_admin() RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT CASE WHEN NULLIF(current_setting('request.jwt.claims', true), '') IS NULL
              THEN session_user NOT IN ('authenticator', 'anon', 'authenticated')
              ELSE COALESCE(prive.mon_role() = 'admin', false) END
$$;

-- Adresse fictive exigée par Supabase. ".invalid" ne peut appartenir à personne.
CREATE OR REPLACE FUNCTION prive.email_technique(identifiant TEXT) RETURNS TEXT
LANGUAGE sql IMMUTABLE SET search_path = '' AS $$
  SELECT CASE WHEN lower(trim(identifiant)) ~ '^[a-z0-9_-]+(\.[a-z0-9_-]+)*$'
              THEN lower(trim(identifiant))
              ELSE 'x.' || encode(convert_to(lower(trim(identifiant)), 'UTF8'), 'hex') END
         || '@fog.invalid'
$$;

CREATE OR REPLACE FUNCTION prive.verifier_mdp(mdp TEXT) RETURNS VOID
LANGUAGE plpgsql IMMUTABLE SET search_path = '' AS $$
BEGIN
  IF mdp IS NULL OR length(mdp) < 8 THEN
    RAISE EXCEPTION 'Le mot de passe doit contenir au moins 8 caractères';
  END IF;
  IF octet_length(mdp) > 72 THEN
    RAISE EXCEPTION 'Le mot de passe est trop long (72 caractères au plus)';
  END IF;
END $$;

-- Mot de passe provisoire lisible, sans caractères ambigus : xxxx-xxxx-xxxx
CREATE OR REPLACE FUNCTION prive.mdp_provisoire() RETURNS TEXT
LANGUAGE sql VOLATILE SET search_path = '' AS $$
  SELECT string_agg(substr('abcdefghjkmnpqrstuvwxyz23456789-', CASE WHEN i IN (5, 10) THEN 32
           ELSE 1 + get_byte(o, i - 1) % 31 END, 1), '' ORDER BY i)
  FROM (SELECT extensions.gen_random_bytes(14) AS o) b, generate_series(1, 14) i
$$;

-- Crée ou remplace la connexion d'un compte de l'app
CREATE OR REPLACE FUNCTION prive.creer_connexion(p_id UUID, p_username TEXT, p_mdp TEXT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_email TEXT := prive.email_technique(p_username);
BEGIN
  IF length(split_part(v_email, '@', 1)) > 64 THEN
    RAISE EXCEPTION 'Identifiant trop long : %', p_username;
  END IF;
  -- Les champs texte doivent être vides et non NULL, sinon la connexion échoue
  INSERT INTO auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
    confirmation_token, recovery_token, email_change, email_change_token_new)
  VALUES ('00000000-0000-0000-0000-000000000000', p_id, 'authenticated', 'authenticated', v_email,
    extensions.crypt(p_mdp, extensions.gen_salt('bf', 10)), now(),
    '{"provider":"email","providers":["email"]}', '{}', now(), now(), '', '', '', '');
  INSERT INTO auth.identities (id, user_id, provider_id, provider, identity_data, last_sign_in_at, created_at, updated_at)
  VALUES (gen_random_uuid(), p_id, p_id::text, 'email',
    jsonb_build_object('sub', p_id::text, 'email', v_email, 'email_verified', true), now(), now(), now());
END $$;

-- Remplace un mot de passe et ferme les sessions ouvertes (sauf une éventuelle session à garder)
CREATE OR REPLACE FUNCTION prive.fixer_mdp(p_id UUID, p_mdp TEXT, p_provisoire BOOLEAN, p_session UUID) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  PERFORM prive.verifier_mdp(p_mdp);
  UPDATE auth.users SET encrypted_password = extensions.crypt(p_mdp, extensions.gen_salt('bf', 10)), updated_at = now()
  WHERE id = p_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Compte introuvable'; END IF;
  INSERT INTO prive.comptes (user_id, doit_changer_mdp) VALUES (p_id, p_provisoire)
  ON CONFLICT (user_id) DO UPDATE SET doit_changer_mdp = EXCLUDED.doit_changer_mdp;
  DELETE FROM auth.sessions WHERE user_id = p_id AND id IS DISTINCT FROM p_session;
END $$;

-- ---------- Fonctions appelées par l'app ----------

CREATE OR REPLACE FUNCTION public.mon_profil()
RETURNS TABLE (id UUID, username TEXT, display_name TEXT, role TEXT, character_name TEXT, doit_changer_mdp BOOLEAN)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = '' AS $$
  SELECT u.id, u.username::text, u.display_name::text, u.role::text, u.character_name::text,
         COALESCE(c.doit_changer_mdp, false)
  FROM public.users u LEFT JOIN prive.comptes c ON c.user_id = u.id
  WHERE u.id = auth.uid()
$$;

CREATE OR REPLACE FUNCTION public.enregistrer_connexion() RETURNS VOID
LANGUAGE sql SECURITY DEFINER SET search_path = '' AS $$
  UPDATE public.users SET last_login = now() WHERE id = auth.uid();
  INSERT INTO public.connection_logs (user_id, username, display_name)
  SELECT id, username, display_name FROM public.users WHERE id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION public.changer_mon_mot_de_passe(ancien TEXT, nouveau TEXT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_hash TEXT;
BEGIN
  SELECT encrypted_password INTO v_hash FROM auth.users WHERE id = auth.uid();
  IF v_hash IS NULL THEN RAISE EXCEPTION 'Vous devez être connecté'; END IF;
  IF extensions.crypt(COALESCE(ancien, ''), v_hash) <> v_hash THEN
    RAISE EXCEPTION 'Le mot de passe actuel est incorrect';
  END IF;
  IF ancien = nouveau THEN RAISE EXCEPTION 'Le nouveau mot de passe doit être différent'; END IF;
  PERFORM prive.fixer_mdp(auth.uid(), nouveau, false, NULLIF(auth.jwt() ->> 'session_id', '')::uuid);
END $$;

CREATE OR REPLACE FUNCTION public.admin_creer_compte(
  p_username TEXT, p_mdp TEXT, p_display_name TEXT DEFAULT NULL,
  p_role TEXT DEFAULT 'joueur', p_character_name TEXT DEFAULT NULL) RETURNS UUID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_id UUID := gen_random_uuid(); v_nom TEXT := trim(p_username);
BEGIN
  IF NOT prive.est_admin() THEN RAISE EXCEPTION 'Réservé à l''administrateur' USING ERRCODE = '42501'; END IF;
  IF COALESCE(v_nom, '') = '' THEN RAISE EXCEPTION 'L''identifiant est obligatoire'; END IF;
  IF EXISTS (SELECT 1 FROM public.users WHERE lower(trim(username)) = lower(v_nom)) THEN
    RAISE EXCEPTION 'Cet identifiant existe déjà';
  END IF;
  PERFORM prive.verifier_mdp(p_mdp);
  IF EXISTS (SELECT 1 FROM information_schema.columns
             WHERE table_schema = 'public' AND table_name = 'users' AND column_name = 'password_hash') THEN
    -- Tant que l'ancienne connexion existe, sa colonne est obligatoire
    INSERT INTO public.users (id, username, password_hash, display_name, role, character_name)
    VALUES (v_id, v_nom, prive.mdp_provisoire(), COALESCE(NULLIF(trim(p_display_name), ''), v_nom), p_role, NULLIF(trim(p_character_name), ''));
  ELSE
    INSERT INTO public.users (id, username, display_name, role, character_name)
    VALUES (v_id, v_nom, COALESCE(NULLIF(trim(p_display_name), ''), v_nom), p_role, NULLIF(trim(p_character_name), ''));
  END IF;
  PERFORM prive.creer_connexion(v_id, v_nom, p_mdp);
  INSERT INTO prive.comptes (user_id, doit_changer_mdp) VALUES (v_id, true);
  RETURN v_id;
END $$;

CREATE OR REPLACE FUNCTION public.admin_changer_mot_de_passe(p_user_id UUID, p_mdp TEXT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF NOT prive.est_admin() THEN RAISE EXCEPTION 'Réservé à l''administrateur' USING ERRCODE = '42501'; END IF;
  PERFORM prive.fixer_mdp(p_user_id, p_mdp, true, NULL);
END $$;

-- ---------- Déclencheurs sur les comptes ----------

CREATE OR REPLACE FUNCTION prive.garder_un_admin() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF OLD.role = 'admin' AND (TG_OP = 'DELETE' OR NEW.role <> 'admin')
     AND NOT EXISTS (SELECT 1 FROM public.users WHERE role = 'admin' AND id <> OLD.id) THEN
    RAISE EXCEPTION 'Impossible : c''est le dernier administrateur';
  END IF;
  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;
DROP TRIGGER IF EXISTS fow_garder_un_admin ON public.users;
CREATE TRIGGER fow_garder_un_admin BEFORE UPDATE OF role OR DELETE ON public.users
  FOR EACH ROW EXECUTE FUNCTION prive.garder_un_admin();

-- Garde la connexion en accord avec le compte (identifiant modifié, compte supprimé)
CREATE OR REPLACE FUNCTION prive.suivre_compte() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE v_email TEXT;
BEGIN
  IF TG_OP = 'DELETE' THEN
    DELETE FROM auth.users WHERE id = OLD.id;
  ELSE
    v_email := prive.email_technique(NEW.username);
    UPDATE auth.users SET email = v_email, updated_at = now() WHERE id = NEW.id;
    UPDATE auth.identities SET identity_data = identity_data || jsonb_build_object('email', v_email), updated_at = now()
    WHERE user_id = NEW.id AND provider = 'email';
  END IF;
  RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS fow_compte_supprime ON public.users;
CREATE TRIGGER fow_compte_supprime AFTER DELETE ON public.users
  FOR EACH ROW EXECUTE FUNCTION prive.suivre_compte();
DROP TRIGGER IF EXISTS fow_identifiant_modifie ON public.users;
CREATE TRIGGER fow_identifiant_modifie AFTER UPDATE OF username ON public.users
  FOR EACH ROW WHEN (OLD.username IS DISTINCT FROM NEW.username) EXECUTE FUNCTION prive.suivre_compte();

-- ---------- Qui peut appeler quoi ----------
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA prive FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION prive.mon_role(), prive.est_admin() TO authenticated;
REVOKE ALL ON FUNCTION public.mon_profil(), public.enregistrer_connexion(),
  public.changer_mon_mot_de_passe(TEXT, TEXT), public.admin_creer_compte(TEXT, TEXT, TEXT, TEXT, TEXT),
  public.admin_changer_mot_de_passe(UUID, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.mon_profil(), public.enregistrer_connexion(),
  public.changer_mon_mot_de_passe(TEXT, TEXT), public.admin_creer_compte(TEXT, TEXT, TEXT, TEXT, TEXT),
  public.admin_changer_mot_de_passe(UUID, TEXT) TO authenticated;

-- ---------- Création des connexions manquantes ----------
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.users GROUP BY lower(trim(username)) HAVING count(*) > 1) THEN
    RAISE EXCEPTION 'Deux identifiants ne diffèrent que par les majuscules : renomme l''un des deux. Rien n''a été modifié.';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.users WHERE role = 'admin') THEN
    RAISE EXCEPTION 'Aucun administrateur dans la table users. Rien n''a été modifié.';
  END IF;
END $$;

DROP TABLE IF EXISTS pg_temp.mdp_provisoires;
CREATE TEMP TABLE mdp_provisoires AS
SELECT u.id, prive.mdp_provisoire() AS mdp
FROM public.users u WHERE NOT EXISTS (SELECT 1 FROM auth.users a WHERE a.id = u.id);

SELECT prive.creer_connexion(u.id, u.username, m.mdp) FROM pg_temp.mdp_provisoires m JOIN public.users u ON u.id = m.id;
INSERT INTO prive.comptes (user_id) SELECT id FROM pg_temp.mdp_provisoires ON CONFLICT (user_id) DO UPDATE SET doit_changer_mdp = true;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- Une seule cellule à copier
SELECT string_agg(u.username || ' (' || u.role || ') : ' || COALESCE(m.mdp, 'déjà créé, inchangé'), E'\n'
                  ORDER BY u.role, u.username) AS mots_de_passe_provisoires
FROM public.users u LEFT JOIN pg_temp.mdp_provisoires m ON m.id = u.id;
