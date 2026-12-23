-- Table des personnages joueurs
-- À exécuter dans Supabase SQL Editor

-- Créer la table characters si elle n'existe pas
CREATE TABLE IF NOT EXISTS characters (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  name TEXT NOT NULL,
  class_name TEXT NOT NULL,
  subclass TEXT,
  level INTEGER DEFAULT 1 CHECK (level >= 1 AND level <= 20),

  -- Caractéristiques
  strength INTEGER DEFAULT 10 CHECK (strength >= 1 AND strength <= 30),
  dexterity INTEGER DEFAULT 10 CHECK (dexterity >= 1 AND dexterity <= 30),
  constitution INTEGER DEFAULT 10 CHECK (constitution >= 1 AND constitution <= 30),
  intelligence INTEGER DEFAULT 10 CHECK (intelligence >= 1 AND intelligence <= 30),
  wisdom INTEGER DEFAULT 10 CHECK (wisdom >= 1 AND wisdom <= 30),
  charisma INTEGER DEFAULT 10 CHECK (charisma >= 1 AND charisma <= 30),

  -- Combat
  hp_max INTEGER DEFAULT 10,
  hp_current INTEGER DEFAULT 10,
  armor_class INTEGER DEFAULT 10,
  speed INTEGER DEFAULT 9, -- en mètres

  -- Compétences (JSON arrays)
  skill_proficiencies JSONB DEFAULT '[]'::jsonb,
  skill_expertises JSONB DEFAULT '[]'::jsonb,

  -- Sorts (JSON array avec structure {name, level, action, category, concentration})
  spells JSONB DEFAULT '[]'::jsonb,
  spell_slots_used JSONB DEFAULT '{}'::jsonb,

  -- Timestamps
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Index pour les recherches
CREATE INDEX IF NOT EXISTS idx_characters_user_id ON characters(user_id);

-- Trigger pour updated_at
CREATE OR REPLACE FUNCTION update_characters_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_characters_updated_at ON characters;
CREATE TRIGGER trigger_characters_updated_at
  BEFORE UPDATE ON characters
  FOR EACH ROW
  EXECUTE FUNCTION update_characters_updated_at();

-- Politiques RLS
ALTER TABLE characters ENABLE ROW LEVEL SECURITY;

-- Tout le monde peut lire les personnages (pour la vue globale)
DROP POLICY IF EXISTS "Characters are viewable by all authenticated users" ON characters;
CREATE POLICY "Characters are viewable by all authenticated users"
  ON characters FOR SELECT
  USING (true);

-- Le propriétaire peut modifier son personnage
DROP POLICY IF EXISTS "Users can update their own character" ON characters;
CREATE POLICY "Users can update their own character"
  ON characters FOR UPDATE
  USING (true); -- Permissif pour le moment

-- Insertion par admin uniquement (via l'interface d'admin)
DROP POLICY IF EXISTS "Anyone can insert characters" ON characters;
CREATE POLICY "Anyone can insert characters"
  ON characters FOR INSERT
  WITH CHECK (true);

-- Exemple d'insertion d'un personnage (Aranis - Mage niveau 8)
-- INSERT INTO characters (user_id, name, class_name, subclass, level, strength, dexterity, constitution, intelligence, wisdom, charisma, hp_max, hp_current, armor_class, speed, skill_proficiencies, spells)
-- VALUES (
--   (SELECT id FROM users WHERE display_name = 'Aranis'),
--   'Aranis',
--   'Mage',
--   'Évocation',
--   8,
--   10, 15, 14, 20, 12, 8,
--   54, 54,
--   13, 9,
--   '["Arcanes", "Histoire", "Investigation", "Religion"]',
--   '[{"name": "Main du mage", "level": 0, "action": "Action", "category": "utility"},
--     {"name": "Poigne électrique", "level": 0, "action": "Action", "category": "attack"},
--     {"name": "Bouclier", "level": 1, "action": "Réaction", "category": "defense"},
--     {"name": "Projectile magique", "level": 1, "action": "Action", "category": "attack"},
--     {"name": "Boule de feu", "level": 3, "action": "Action", "category": "attack", "concentration": false}]'
-- );
