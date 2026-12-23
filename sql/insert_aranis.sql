-- Insertion du personnage Aranis (Mage Évocation niveau 8)
-- Données extraites du fichier Excel

-- D'abord, récupérer l'ID de l'utilisateur Aranis
-- (remplace 'Aranis' par le display_name exact si différent)

INSERT INTO characters (
  user_id,
  name,
  class_name,
  subclass,
  level,
  strength,
  dexterity,
  constitution,
  intelligence,
  wisdom,
  charisma,
  hp_max,
  hp_current,
  armor_class,
  speed,
  skill_proficiencies,
  skill_expertises,
  spells,
  spell_slots_used
)
SELECT
  id,  -- user_id depuis la sous-requête
  'Aranis',
  'Mage',
  'Évocation',
  8,
  10,  -- Force
  15,  -- Dextérité
  14,  -- Constitution
  20,  -- Intelligence
  12,  -- Sagesse
  8,   -- Charisme
  54,  -- PV max
  54,  -- PV actuels
  12,  -- CA
  9,   -- Vitesse (mètres)
  '["Arcanes", "Histoire", "Investigation", "Perception", "Intuition"]'::jsonb,
  '[]'::jsonb,  -- Pas d'expertise pour un mage
  '[
    {"name": "Main du mage", "level": 0, "action": "Action", "category": "utility"},
    {"name": "Poigne électrique", "level": 0, "action": "Action", "category": "attack"},
    {"name": "Prestidigitation", "level": 0, "action": "Action", "category": "utility"},
    {"name": "Rayon de givre", "level": 0, "action": "Action", "category": "attack"},
    {"name": "Bouclier", "level": 1, "action": "Réaction", "category": "defense"},
    {"name": "Graisse", "level": 1, "action": "Action", "category": "utility"},
    {"name": "Image silencieuse", "level": 1, "action": "Action", "category": "utility"},
    {"name": "Mains brûlantes", "level": 1, "action": "Action", "category": "attack"},
    {"name": "Nappe de brouillard", "level": 1, "action": "Action", "category": "utility"},
    {"name": "Projectile magique", "level": 1, "action": "Action", "category": "attack"},
    {"name": "Sommeil", "level": 1, "action": "Action", "category": "utility"},
    {"name": "Vague tonnante", "level": 1, "action": "Action", "category": "attack"},
    {"name": "Déblocage", "level": 2, "action": "Action", "category": "utility"},
    {"name": "Foulée brumeuse", "level": 2, "action": "Action bonus", "category": "utility"},
    {"name": "Prière de guérison", "level": 2, "action": "10 minutes", "category": "heal"},
    {"name": "Toile d''araignée", "level": 2, "action": "Action", "category": "utility", "concentration": true}
  ]'::jsonb,
  '{}'::jsonb  -- Emplacements non utilisés au départ
FROM users
WHERE display_name = 'Aranis'
LIMIT 1;

-- Vérification
SELECT id, name, class_name, level, hp_current, hp_max
FROM characters
WHERE name = 'Aranis';
