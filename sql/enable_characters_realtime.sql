-- Priorité 4 : mise à jour en direct de la vue globale des personnages
-- À exécuter dans Supabase SQL Editor. Peut être relancé sans risque.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'characters'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.characters;
  END IF;
END $$;

-- Vérification : une ligne attendue
SELECT schemaname, tablename FROM pg_publication_tables
WHERE pubname = 'supabase_realtime' AND tablename = 'characters';
