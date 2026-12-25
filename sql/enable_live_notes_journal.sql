-- Mise à jour en direct des notes, de leurs liens, des catégories et du journal.
-- À exécuter dans Supabase SQL Editor. Peut être relancé sans risque.
-- Les droits restent appliqués : un joueur ne reçoit jamais le contenu du journal d'un autre.
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY['notes', 'note_links', 'note_categories', 'journal_entries'] LOOP
    IF NOT EXISTS (SELECT 1 FROM pg_publication_tables
                   WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = t) THEN
      EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', t);
    END IF;
  END LOOP;
END $$;

-- Vérification : 7 tables attendues
SELECT count(*) AS nb_tables, string_agg(tablename, ', ' ORDER BY tablename) AS tables_en_direct
FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND schemaname = 'public';
