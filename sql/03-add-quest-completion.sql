-- ============================================================
-- SCRIPT : Ajout du statut de complétion des quêtes
-- Application Fog of War D&D - Décembre 2026
-- ============================================================

-- Ajouter la colonne is_completed à la table notes
ALTER TABLE notes ADD COLUMN IF NOT EXISTS is_completed BOOLEAN DEFAULT false;

-- Index pour filtrer rapidement les quêtes terminées/non terminées
CREATE INDEX IF NOT EXISTS idx_notes_is_completed ON notes(is_completed);

-- ============================================================
-- FIN DU SCRIPT
-- ============================================================
