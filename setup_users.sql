-- Script de création des utilisateurs pour Fog of War D&D
-- À exécuter dans la console SQL de Supabase

-- 1. Vérifier la structure de la table users (si elle n'existe pas, la créer)
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  username TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  display_name TEXT,
  role TEXT NOT NULL DEFAULT 'joueur' CHECK (role IN ('admin', 'joueur', 'mj')),
  character_name TEXT,
  last_login TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Ajouter la colonne character_name si elle n'existe pas
ALTER TABLE users ADD COLUMN IF NOT EXISTS character_name TEXT;

-- 3. Vérifier que la colonne created_by existe dans notes
ALTER TABLE notes ADD COLUMN IF NOT EXISTS created_by UUID REFERENCES users(id);

-- 4. Créer les comptes utilisateurs
-- Note: Les mots de passe initiaux sont temporaires et devront être changés

-- Compte Admin (simon) - vérifier s'il existe déjà
INSERT INTO users (username, password_hash, display_name, role)
VALUES ('simon', 'ChangeMe123!', 'Simon (Admin)', 'admin')
ON CONFLICT (username) DO UPDATE SET role = 'admin';

-- Compte Joueur Aranis (le compte de Simon joueur)
INSERT INTO users (username, password_hash, display_name, role, character_name)
VALUES ('aranis', 'ChangeMe123!', 'Aranis', 'joueur', 'Aranis')
ON CONFLICT (username) DO UPDATE SET role = 'joueur', character_name = 'Aranis';

-- Compte MJ (Romain)
INSERT INTO users (username, password_hash, display_name, role)
VALUES ('romain', 'ChangeMe123!', 'Romain', 'mj')
ON CONFLICT (username) DO UPDATE SET role = 'mj';

-- Comptes Joueurs
INSERT INTO users (username, password_hash, display_name, role, character_name)
VALUES ('astucio', 'ChangeMe123!', 'Astucio', 'joueur', 'Astucio')
ON CONFLICT (username) DO UPDATE SET role = 'joueur', character_name = 'Astucio';

INSERT INTO users (username, password_hash, display_name, role, character_name)
VALUES ('garath', 'ChangeMe123!', 'Garath', 'joueur', 'Garath')
ON CONFLICT (username) DO UPDATE SET role = 'joueur', character_name = 'Garath';

INSERT INTO users (username, password_hash, display_name, role, character_name)
VALUES ('straken', 'ChangeMe123!', 'Straken', 'joueur', 'Straken')
ON CONFLICT (username) DO UPDATE SET role = 'joueur', character_name = 'Straken';

INSERT INTO users (username, password_hash, display_name, role, character_name)
VALUES ('morgrom', 'ChangeMe123!', 'Morgrom', 'joueur', 'Morgrom')
ON CONFLICT (username) DO UPDATE SET role = 'joueur', character_name = 'Morgrom';

-- 5. Mettre à jour les notes existantes pour les attribuer à Aranis
-- D'abord récupérer l'ID d'Aranis
UPDATE notes
SET created_by = (SELECT id FROM users WHERE username = 'aranis')
WHERE created_by IS NULL;

-- 6. Créer la table characters pour les personnages (pour la page 1.5)
CREATE TABLE IF NOT EXISTS characters (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  class TEXT,
  level INTEGER DEFAULT 1,
  race TEXT,
  background TEXT,
  stats JSONB DEFAULT '{}',
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. Créer les personnages pour chaque joueur
INSERT INTO characters (user_id, name)
SELECT id, character_name FROM users WHERE role = 'joueur' AND character_name IS NOT NULL
ON CONFLICT DO NOTHING;

-- 8. Afficher les utilisateurs créés
SELECT username, display_name, role, character_name FROM users ORDER BY role, username;
