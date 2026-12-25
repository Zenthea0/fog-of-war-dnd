-- =====================================================================
-- 3. RETOUR EN ARRIÈRE : rétablit l'état d'avant 2_fermeture.sql.
-- À lancer seulement en cas de problème, en remettant aussi l'ancienne
-- version de l'app en ligne. Les données saisies depuis sont conservées.
-- ATTENTION : la base redevient ouverte à tous.
-- =====================================================================
BEGIN;

DO $$
BEGIN
  IF to_regclass('prive.anciennes_regles') IS NULL OR to_regclass('prive.anciens_mdp') IS NULL THEN
    RAISE EXCEPTION 'Rien à annuler : la fermeture n''a pas été faite, ou 4_nettoyage.sql a déjà été lancé.';
  END IF;
END $$;

DROP TRIGGER IF EXISTS fow_proteger_note ON public.notes;
DROP TRIGGER IF EXISTS fow_suivre_titre ON public.notes;
DROP TRIGGER IF EXISTS fow_retirer_marqueurs ON public.images;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN SELECT schemaname, tablename, policyname FROM pg_policies
           WHERE policyname LIKE 'fow\_%' AND schemaname IN ('public', 'storage') LOOP
    EXECUTE format('DROP POLICY %I ON %I.%I', r.policyname, r.schemaname, r.tablename);
  END LOOP;
  FOR r IN SELECT * FROM prive.anciennes_regles LOOP
    EXECUTE format('CREATE POLICY %I ON %I.%I AS %s FOR %s TO %s %s %s',
      r.policyname, r.schemaname, r.tablename, r.permissive, r.cmd,
      (SELECT string_agg(CASE WHEN x = 'public' THEN 'PUBLIC' ELSE quote_ident(x) END, ', ') FROM unnest(r.roles) x),
      CASE WHEN r.qual IS NOT NULL THEN 'USING (' || r.qual || ')' ELSE '' END,
      CASE WHEN r.with_check IS NOT NULL THEN 'WITH CHECK (' || r.with_check || ')' ELSE '' END);
  END LOOP;
  FOR r IN SELECT * FROM prive.tables_app LOOP
    EXECUTE format('GRANT ALL ON public.%I TO anon, authenticated', r.nom);
    IF NOT r.protection_active THEN
      EXECUTE format('ALTER TABLE public.%I DISABLE ROW LEVEL SECURITY', r.nom);
    END IF;
  END LOOP;
END $$;

-- Anciens mots de passe. Un compte créé depuis en reçoit un provisoire.
ALTER TABLE public.users ADD COLUMN password_hash TEXT;
UPDATE public.users u SET password_hash = COALESCE((SELECT mdp FROM prive.anciens_mdp a WHERE a.user_id = u.id), prive.mdp_provisoire());
ALTER TABLE public.users ALTER COLUMN password_hash SET NOT NULL;

DROP TABLE prive.anciennes_regles;
DROP TABLE prive.anciens_mdp;
DROP TABLE prive.tables_app;

COMMIT;

NOTIFY pgrst, 'reload schema';

SELECT tablename AS "table", policyname AS regle_retablie FROM pg_policies WHERE schemaname = 'public' ORDER BY 1, 2;
