-- ============================================================
-- SCRIPT 1/2 : Création des nouvelles tables
-- Application Fog of War D&D - Évolution décembre 2026
-- ============================================================
-- Ce script AJOUTE des tables, il ne modifie pas les tables existantes.
-- Tes données (images, folders, markers, settings) restent intactes.
-- ============================================================

-- ============================================================
-- TABLE 1 : users (comptes utilisateurs)
-- ============================================================
CREATE TABLE IF NOT EXISTS users (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  display_name VARCHAR(100),
  role VARCHAR(20) NOT NULL DEFAULT 'joueur' CHECK (role IN ('mj', 'joueur', 'admin')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  last_login TIMESTAMP WITH TIME ZONE
);

-- Index pour la recherche par username (login)
CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);

-- ============================================================
-- TABLE 2 : note_categories (catégories de notes)
-- ============================================================
CREATE TABLE IF NOT EXISTS note_categories (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name VARCHAR(50) NOT NULL UNIQUE,
  icon VARCHAR(10),
  color VARCHAR(20),
  sort_order INTEGER DEFAULT 0
);

-- Insertion des catégories par défaut
INSERT INTO note_categories (name, icon, color, sort_order) VALUES
  ('PNJ', '👤', 'purple', 1),
  ('Lieu', '🏰', 'blue', 2),
  ('Quête', '⚔️', 'gold', 3),
  ('Objet', '🔮', 'green', 4),
  ('Énigme', '❓', 'red', 5)
ON CONFLICT (name) DO NOTHING;

-- ============================================================
-- TABLE 3 : notes (notes des joueurs)
-- ============================================================
CREATE TABLE IF NOT EXISTS notes (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title VARCHAR(200) NOT NULL,
  content TEXT,
  category_id UUID REFERENCES note_categories(id) ON DELETE SET NULL,
  marker_id UUID REFERENCES markers(id) ON DELETE SET NULL,  -- Lien vers un marqueur existant
  created_by UUID REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index pour la recherche
CREATE INDEX IF NOT EXISTS idx_notes_title ON notes(title);
CREATE INDEX IF NOT EXISTS idx_notes_category ON notes(category_id);
CREATE INDEX IF NOT EXISTS idx_notes_created_by ON notes(created_by);

-- ============================================================
-- TABLE 4 : note_links (liens bidirectionnels entre notes)
-- ============================================================
CREATE TABLE IF NOT EXISTS note_links (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  source_note_id UUID NOT NULL REFERENCES notes(id) ON DELETE CASCADE,
  target_note_id UUID NOT NULL REFERENCES notes(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  -- Empêche les doublons et les liens vers soi-même
  CONSTRAINT no_self_link CHECK (source_note_id != target_note_id),
  CONSTRAINT unique_link UNIQUE (source_note_id, target_note_id)
);

-- Index pour la recherche des liens
CREATE INDEX IF NOT EXISTS idx_note_links_source ON note_links(source_note_id);
CREATE INDEX IF NOT EXISTS idx_note_links_target ON note_links(target_note_id);

-- ============================================================
-- TABLE 5 : svg_maps (cartes SVG composites)
-- ============================================================
CREATE TABLE IF NOT EXISTS svg_maps (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name VARCHAR(200) NOT NULL,
  svg_path TEXT NOT NULL,  -- URL du fichier SVG dans le storage
  is_active BOOLEAN DEFAULT false,  -- Une seule carte active à la fois
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ============================================================
-- FIN DU SCRIPT 1/2
-- ============================================================
