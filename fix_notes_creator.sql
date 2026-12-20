-- Script pour corriger le créateur de toutes les notes
-- Toutes les notes seront attribuées à Aranis

-- Mettre à jour toutes les notes pour les attribuer à Aranis
UPDATE notes
SET created_by = (SELECT id FROM users WHERE username = 'aranis')
WHERE created_by IS NOT NULL
   OR created_by IS NULL;

-- Vérification : afficher le résultat
SELECT
  n.title,
  u.display_name as creator
FROM notes n
LEFT JOIN users u ON n.created_by = u.id
ORDER BY n.updated_at DESC
LIMIT 20;
