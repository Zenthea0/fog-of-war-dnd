-- Ajouter la colonne link_type à la table note_links
-- Valeurs possibles : 'normal' (défaut), 'teleport'

ALTER TABLE note_links
ADD COLUMN IF NOT EXISTS link_type TEXT DEFAULT 'normal';

-- Vérification
SELECT id, source_note_id, target_note_id, link_type
FROM note_links
LIMIT 5;
