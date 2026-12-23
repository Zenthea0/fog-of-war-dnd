-- Priorité 3 : capacités, équipement, repos court, montée de niveau
-- À exécuter dans Supabase SQL Editor. Peut être relancé sans risque.
-- Inclut les colonnes de la priorité 2, au cas où elles manqueraient.

BEGIN;

ALTER TABLE characters
  ADD COLUMN IF NOT EXISTS prepared_spells JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS weapons JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS concentration_spell TEXT,
  ADD COLUMN IF NOT EXISTS size VARCHAR(3) DEFAULT 'M',
  ADD COLUMN IF NOT EXISTS height TEXT,
  ADD COLUMN IF NOT EXISTS features JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS feature_uses JSONB DEFAULT '{}'::jsonb,
  ADD COLUMN IF NOT EXISTS inventory JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS hit_dice_used INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS last_level_up JSONB;

-- Réparer les listes que l'app avait enregistrées sous forme de texte
UPDATE characters SET prepared_spells = (prepared_spells #>> '{}')::jsonb WHERE jsonb_typeof(prepared_spells) = 'string';
UPDATE characters SET spell_slots_used = (spell_slots_used #>> '{}')::jsonb WHERE jsonb_typeof(spell_slots_used) = 'string';
UPDATE characters SET spells = (spells #>> '{}')::jsonb WHERE jsonb_typeof(spells) = 'string';
UPDATE characters SET weapons = (weapons #>> '{}')::jsonb WHERE jsonb_typeof(weapons) = 'string';
UPDATE characters SET skill_proficiencies = (skill_proficiencies #>> '{}')::jsonb WHERE jsonb_typeof(skill_proficiencies) = 'string';
UPDATE characters SET skill_expertises = (skill_expertises #>> '{}')::jsonb WHERE jsonb_typeof(skill_expertises) = 'string';
UPDATE characters SET features = (features #>> '{}')::jsonb WHERE jsonb_typeof(features) = 'string';
UPDATE characters SET feature_uses = (feature_uses #>> '{}')::jsonb WHERE jsonb_typeof(feature_uses) = 'string';
UPDATE characters SET inventory = (inventory #>> '{}')::jsonb WHERE jsonb_typeof(inventory) = 'string';

-- Taille d'Aranis (Excel : 1,78 m)
UPDATE characters SET height = '1,78 m' WHERE name = 'Aranis' AND height IS NULL;

-- Arme d'Aranis : l'Excel indique une épée courte, pas un bâton.
-- Ne remplace que le bâton inséré par le script précédent, ou une liste vide.
UPDATE characters
SET weapons = '[{"name": "Épée courte", "type": "melee", "damage": "1d6", "damage_type": "perforant", "ability": "finesse", "properties": "Finesse, légère", "proficient": true, "magic": false, "magic_bonus": 0}]'::jsonb
WHERE name = 'Aranis'
  AND (COALESCE(weapons, '[]'::jsonb) = '[]'::jsonb
       OR (jsonb_typeof(weapons) = 'array' AND jsonb_array_length(weapons) = 1 AND weapons->0->>'name' = 'Bâton'));

-- Sorts préparés d'Aranis : les 10 cochés dans l'Excel.
-- Ne remplace que la liste de 5 insérée par le script précédent, ou une liste vide.
UPDATE characters
SET prepared_spells = '["Bouclier", "Graisse", "Mains brûlantes", "Nappe de brouillard", "Projectile magique", "Vague tonnante", "Déblocage", "Foulée brumeuse", "Prière de guérison", "Toile d''araignée"]'::jsonb
WHERE name = 'Aranis'
  AND (COALESCE(prepared_spells, '[]'::jsonb) = '[]'::jsonb
       OR prepared_spells = '["Bouclier", "Projectile magique", "Mains brûlantes", "Foulée brumeuse", "Toile d''araignée"]'::jsonb);

-- Inventaire d'Aranis (Excel), seulement s'il est vide
UPDATE characters
SET inventory = '[
  {"name": "Potion de sommeil", "qty": 1, "description": ""},
  {"name": "Plume de phénix", "qty": 1, "description": ""},
  {"name": "Livre école de magie", "qty": 1, "description": ""},
  {"name": "Livre de sort", "qty": 2, "description": "Permettent chacun d''apprendre un sort de mon choix"},
  {"name": "Épée courte", "qty": 1, "description": ""},
  {"name": "Sacoche à composants", "qty": 1, "description": ""},
  {"name": "Grimoire", "qty": 1, "description": ""},
  {"name": "Sac à dos", "qty": 1, "description": ""},
  {"name": "Ouvrage savant", "qty": 1, "description": ""},
  {"name": "Bouteille d''encre", "qty": 2, "description": ""},
  {"name": "Porte-plume", "qty": 1, "description": ""},
  {"name": "Feuilles de parchemin", "qty": 9, "description": ""},
  {"name": "Petit sac de sable", "qty": 1, "description": ""},
  {"name": "Eau bénite", "qty": 1, "description": ""},
  {"name": "Petit couteau", "qty": 1, "description": ""},
  {"name": "Lettre d''un collègue défunt", "qty": 1, "description": ""},
  {"name": "Vêtements ordinaires", "qty": 1, "description": ""},
  {"name": "Sacoche", "qty": 1, "description": ""},
  {"name": "Baguette des secrets", "qty": 1, "description": "Peut être utilisée 3 fois par jour. Révèle la direction du piège ou du passage secret le plus proche."},
  {"name": "Cape à la mode", "qty": 1, "description": "+1 de charisme"},
  {"name": "Rations", "qty": 21, "description": "Permet de faire un repas"},
  {"name": "Un peu de toile d''araignée", "qty": 1, "description": "Sert pour le sort Toile d''araignée"},
  {"name": "Un peu de couenne de porc", "qty": 1, "description": "Sert pour le sort Graisse"},
  {"name": "Une pincée de sable fin", "qty": 1, "description": "Sert pour le sort Sommeil"}
]'::jsonb
WHERE name = 'Aranis' AND COALESCE(inventory, '[]'::jsonb) = '[]'::jsonb;

COMMIT;

-- Recharger le schéma côté API Supabase
NOTIFY pgrst, 'reload schema';

-- Vérification : 10 sorts préparés, 1 arme, 24 objets attendus
SELECT name, level, height,
       jsonb_array_length(prepared_spells) AS nb_prepares,
       jsonb_array_length(weapons) AS nb_armes,
       jsonb_array_length(inventory) AS nb_objets
FROM characters WHERE name = 'Aranis';
