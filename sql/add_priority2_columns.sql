-- Ajout des colonnes pour la priorité 2
-- À exécuter dans Supabase SQL Editor

-- Colonne pour les armes (JSONB array)
ALTER TABLE characters ADD COLUMN IF NOT EXISTS weapons JSONB DEFAULT '[]'::jsonb;

-- Colonne pour le sort en concentration
ALTER TABLE characters ADD COLUMN IF NOT EXISTS concentration_spell TEXT DEFAULT NULL;

-- Colonne pour la taille du personnage (TP, P, M, G, TG, Gig)
ALTER TABLE characters ADD COLUMN IF NOT EXISTS size VARCHAR(3) DEFAULT 'M';

-- Mettre à jour Aranis avec une arme de base (bâton)
UPDATE characters
SET weapons = '[
  {
    "name": "Bâton",
    "type": "melee",
    "damage": "1d6",
    "damage_type": "contondant",
    "ability": "strength",
    "properties": "Polyvalent (1d8)",
    "proficient": true,
    "magic": false,
    "magic_bonus": 0
  }
]'::jsonb,
size = 'M'
WHERE name = 'Aranis';

-- Vérification
SELECT name, class_name, size, weapons, concentration_spell
FROM characters
WHERE name = 'Aranis';
