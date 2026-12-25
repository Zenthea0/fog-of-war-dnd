-- =====================================================================
-- 2. FERMETURE DES ACCÈS : à lancer juste avant de mettre la nouvelle
-- version de l'app en ligne. L'ancienne version cesse de fonctionner.
-- Tout ou rien : en cas d'erreur, rien n'est modifié.
-- Annulation possible avec 3_retour_arriere.sql.
-- =====================================================================
BEGIN;

-- ---------- Vérifications ----------
DO $$
DECLARE pb TEXT;
BEGIN
  IF to_regclass('prive.comptes') IS NULL THEN
    RAISE EXCEPTION 'Lance d''abord 1_preparation.sql. Rien n''a été modifié.';
  END IF;
  SELECT string_agg(username, ', ') INTO pb FROM public.users u
  WHERE NOT EXISTS (SELECT 1 FROM auth.users a WHERE a.id = u.id);
  IF pb IS NOT NULL THEN
    RAISE EXCEPTION 'Comptes sans nouvelle connexion : %. Relance 1_preparation.sql. Rien n''a été modifié.', pb;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.users u JOIN prive.comptes c ON c.user_id = u.id
                 WHERE u.role = 'admin' AND NOT c.doit_changer_mdp) THEN
    RAISE EXCEPTION 'Aucun administrateur n''a encore testé la nouvelle connexion et choisi son mot de passe. Fais-le d''abord. Rien n''a été modifié.';
  END IF;
END $$;

-- ---------- De quoi revenir en arrière ----------
CREATE TABLE IF NOT EXISTS prive.tables_app (nom TEXT PRIMARY KEY, protection_active BOOLEAN);
INSERT INTO prive.tables_app
SELECT c.relname, c.relrowsecurity FROM pg_class c
WHERE c.relnamespace = 'public'::regnamespace AND c.relname IN ('users','characters','notes','note_categories','note_links',
  'journal_entries','images','folders','markers','svg_maps','connection_logs','settings')
ON CONFLICT DO NOTHING;

CREATE TABLE IF NOT EXISTS prive.anciennes_regles AS
SELECT schemaname::text, tablename::text, policyname::text, permissive, roles::text[] AS roles, cmd, qual, with_check
FROM pg_policies
WHERE policyname NOT LIKE 'fow\_%'
  AND ((schemaname = 'public' AND tablename IN (SELECT nom FROM prive.tables_app))
       OR (schemaname = 'storage' AND tablename = 'objects'));

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns
             WHERE table_schema = 'public' AND table_name = 'users' AND column_name = 'password_hash') THEN
    CREATE TABLE IF NOT EXISTS prive.anciens_mdp (user_id UUID PRIMARY KEY, mdp TEXT);
    INSERT INTO prive.anciens_mdp SELECT id, password_hash FROM public.users
    ON CONFLICT (user_id) DO UPDATE SET mdp = EXCLUDED.mdp;
    ALTER TABLE public.users DROP COLUMN password_hash;
  END IF;
END $$;
REVOKE ALL ON ALL TABLES IN SCHEMA prive FROM PUBLIC, anon, authenticated;

-- ---------- Retrait des anciennes règles ----------
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT schemaname, tablename, policyname FROM pg_policies
           WHERE (schemaname = 'public' AND tablename IN (SELECT nom FROM prive.tables_app))
              OR (schemaname = 'storage' AND tablename = 'objects') LOOP
    EXECUTE format('DROP POLICY %I ON %I.%I', r.policyname, r.schemaname, r.tablename);
  END LOOP;
  FOR r IN SELECT nom FROM prive.tables_app LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', r.nom);
    EXECUTE format('REVOKE ALL ON public.%I FROM anon', r.nom);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON public.%I TO authenticated', r.nom);
    -- L'administrateur a tous les droits partout
    EXECUTE format('CREATE POLICY fow_admin ON public.%I FOR ALL TO authenticated
      USING ((SELECT prive.mon_role()) = ''admin'') WITH CHECK ((SELECT prive.mon_role()) = ''admin'')', r.nom);
  END LOOP;
END $$;

-- ---------- Lecture pour tous les comptes ----------
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY['users','characters','notes','note_categories','note_links','markers','svg_maps'] LOOP
    EXECUTE format('CREATE POLICY fow_lecture ON public.%I FOR SELECT TO authenticated
      USING ((SELECT prive.mon_role()) IS NOT NULL)', t);
  END LOOP;
END $$;

-- ---------- Personnages : chaque joueur modifie le sien ----------
CREATE POLICY fow_joueur_modifie ON public.characters FOR UPDATE TO authenticated
  USING (user_id = (SELECT auth.uid()) AND (SELECT prive.mon_role()) = 'joueur')
  WITH CHECK (user_id = (SELECT auth.uid()));

-- ---------- Notes : chaque joueur gère les siennes ----------
CREATE POLICY fow_joueur_cree ON public.notes FOR INSERT TO authenticated
  WITH CHECK (created_by = (SELECT auth.uid()) AND (SELECT prive.mon_role()) = 'joueur');
CREATE POLICY fow_joueur_modifie ON public.notes FOR UPDATE TO authenticated
  USING (created_by = (SELECT auth.uid()) AND (SELECT prive.mon_role()) = 'joueur')
  WITH CHECK (created_by = (SELECT auth.uid()));
CREATE POLICY fow_joueur_supprime ON public.notes FOR DELETE TO authenticated
  USING (created_by = (SELECT auth.uid()) AND (SELECT prive.mon_role()) = 'joueur');

-- Statut des quêtes et marqueurs : administrateur seulement
CREATE OR REPLACE FUNCTION prive.proteger_note() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  IF prive.est_admin() THEN RETURN NEW; END IF;
  IF TG_OP = 'INSERT' THEN
    NEW.is_completed := false;
    NEW.marker_id := NULL;
  ELSIF NEW.is_completed IS DISTINCT FROM OLD.is_completed OR NEW.marker_id IS DISTINCT FROM OLD.marker_id THEN
    RAISE EXCEPTION 'Seul l''administrateur peut gérer les quêtes et les marqueurs' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
DROP TRIGGER IF EXISTS fow_proteger_note ON public.notes;
CREATE TRIGGER fow_proteger_note BEFORE INSERT OR UPDATE ON public.notes
  FOR EACH ROW EXECUTE FUNCTION prive.proteger_note();

-- Une note renommée met à jour ses mentions partout, y compris dans les notes des autres
CREATE OR REPLACE FUNCTION prive.suivre_titre() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  UPDATE public.notes
  SET content = replace(content, '@[' || OLD.title || ']', '@[' || NEW.title || ']'), updated_at = now()
  WHERE position('@[' || OLD.title || ']' IN content) > 0;
  RETURN NULL;
END $$;
DROP TRIGGER IF EXISTS fow_suivre_titre ON public.notes;
CREATE TRIGGER fow_suivre_titre AFTER UPDATE OF title ON public.notes
  FOR EACH ROW WHEN (OLD.title IS DISTINCT FROM NEW.title) EXECUTE FUNCTION prive.suivre_titre();

-- ---------- Journal : le sien pour le joueur, tout en lecture pour le MJ ----------
CREATE POLICY fow_joueur ON public.journal_entries FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()) AND (SELECT prive.mon_role()) = 'joueur')
  WITH CHECK (user_id = (SELECT auth.uid()) AND (SELECT prive.mon_role()) = 'joueur');
CREATE POLICY fow_mj_lit ON public.journal_entries FOR SELECT TO authenticated
  USING ((SELECT prive.mon_role()) = 'mj');

-- ---------- Cartes et dossiers ----------
CREATE POLICY fow_mj ON public.images FOR ALL TO authenticated
  USING ((SELECT prive.mon_role()) = 'mj') WITH CHECK ((SELECT prive.mon_role()) = 'mj');
CREATE POLICY fow_joueur_lit ON public.images FOR SELECT TO authenticated
  USING (is_published AND (SELECT prive.mon_role()) = 'joueur');
CREATE POLICY fow_mj ON public.folders FOR ALL TO authenticated
  USING ((SELECT prive.mon_role()) = 'mj') WITH CHECK ((SELECT prive.mon_role()) = 'mj');

-- Le MJ ne gère pas les marqueurs, mais supprimer une carte doit retirer les siens
CREATE OR REPLACE FUNCTION prive.retirer_marqueurs() RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
BEGIN
  DELETE FROM public.markers WHERE image_id = OLD.id;
  RETURN OLD;
END $$;
DROP TRIGGER IF EXISTS fow_retirer_marqueurs ON public.images;
CREATE TRIGGER fow_retirer_marqueurs BEFORE DELETE ON public.images
  FOR EACH ROW EXECUTE FUNCTION prive.retirer_marqueurs();

REVOKE ALL ON FUNCTION prive.proteger_note(), prive.suivre_titre(), prive.retirer_marqueurs() FROM PUBLIC, anon, authenticated;

-- ---------- Fichiers des cartes ----------
CREATE POLICY fow_lecture ON storage.objects FOR SELECT TO authenticated
  USING (bucket_id = 'maps' AND (SELECT prive.mon_role()) IS NOT NULL);
CREATE POLICY fow_ajout ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'maps' AND ((SELECT prive.mon_role()) = 'admin'
    OR ((SELECT prive.mon_role()) = 'mj' AND name <> 'world-map.svg')));
CREATE POLICY fow_modification ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'maps' AND ((SELECT prive.mon_role()) = 'admin'
    OR ((SELECT prive.mon_role()) = 'mj' AND name <> 'world-map.svg')))
  WITH CHECK (bucket_id = 'maps' AND ((SELECT prive.mon_role()) = 'admin'
    OR ((SELECT prive.mon_role()) = 'mj' AND name <> 'world-map.svg')));
CREATE POLICY fow_suppression ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'maps' AND ((SELECT prive.mon_role()) = 'admin'
    OR ((SELECT prive.mon_role()) = 'mj' AND name <> 'world-map.svg')));

COMMIT;

NOTIFY pgrst, 'reload schema';

-- Vérification : chaque ligne doit afficher « fermée »
SELECT c.relname AS "table",
       CASE WHEN c.relrowsecurity AND NOT has_table_privilege('anon', c.oid, 'SELECT') THEN 'fermée'
            ELSE 'ENCORE OUVERTE : préviens-moi' END AS etat,
       (SELECT count(*) FROM pg_policies p WHERE p.schemaname = 'public' AND p.tablename = c.relname) AS nb_regles
FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('r','p','v','m')
ORDER BY 2, 1;
