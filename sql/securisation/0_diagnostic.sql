-- =====================================================================
-- 0. DIAGNOSTIC : lecture seule, ne modifie rien.
-- Le résultat tient dans UNE seule cellule : copie-la et colle-la-moi.
-- Aucun mot de passe n'est affiché.
-- =====================================================================
SELECT string_agg(rubrique || ' | ' || detail, E'\n' ORDER BY n, detail) AS diagnostic FROM (
  SELECT 1 AS n, 'colonne' AS rubrique,
         table_name || '.' || column_name || ' : ' || data_type AS detail
  FROM information_schema.columns WHERE table_schema = 'public'
  UNION ALL
  SELECT 2, 'lien', conrelid::regclass || ' : ' || pg_get_constraintdef(oid)
  FROM pg_constraint WHERE contype = 'f' AND connamespace = 'public'::regnamespace
  UNION ALL
  SELECT 3, 'protection', relname || ' : ' || CASE WHEN relrowsecurity THEN 'active' ELSE 'INACTIVE' END
  FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relkind IN ('r','p')
  UNION ALL
  SELECT 4, 'règle', schemaname || '.' || tablename || ' : ' || policyname || ' [' || cmd || ' ' || array_to_string(roles, ',') || ']'
         || ' lecture=' || COALESCE(qual, '-') || ' écriture=' || COALESCE(with_check, '-')
  FROM pg_policies WHERE schemaname IN ('public', 'storage')
  UNION ALL
  SELECT 5, 'stockage', name || ' : ' || CASE WHEN public THEN 'public' ELSE 'privé' END FROM storage.buckets
  UNION ALL
  SELECT 6, 'extension', extname || ' dans ' || extnamespace::regnamespace FROM pg_extension WHERE extname = 'pgcrypto'
  UNION ALL
  SELECT 7, 'comptes', 'rôle ' || role || ' : ' || count(*) FROM public.users GROUP BY role
  UNION ALL
  SELECT 8, 'comptes', 'identifiants en double sans tenir compte des majuscules : ' || count(*)
  FROM (SELECT 1 FROM public.users GROUP BY lower(trim(username)) HAVING count(*) > 1) d
  UNION ALL
  SELECT 9, 'connexion Supabase', 'comptes déjà présents : ' || count(*) FROM auth.users
  UNION ALL
  SELECT 10, 'déclencheur', tgrelid::regclass || ' : ' || tgname FROM pg_trigger t
  JOIN pg_class c ON c.oid = t.tgrelid WHERE NOT tgisinternal AND c.relnamespace = 'public'::regnamespace
  UNION ALL
  SELECT 11, 'temps réel', tablename FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND schemaname = 'public'
) x;
