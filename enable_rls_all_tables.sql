-- ==============================================
-- Script RLS pour Fog of War D&D
-- Active la sécurité Row Level Security sur toutes les tables
-- ==============================================

-- 1. ACTIVER RLS SUR TOUTES LES TABLES
-- --------------------------------------------

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.note_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.note_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.journal_entries ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.folders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.markers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.images ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.svg_maps ENABLE ROW LEVEL SECURITY;


-- 2. CRÉER DES POLICIES PERMISSIVES
-- --------------------------------------------

-- Users
CREATE POLICY "Allow all access to users" ON public.users
  FOR ALL USING (true) WITH CHECK (true);

-- Notes
CREATE POLICY "Allow all access to notes" ON public.notes
  FOR ALL USING (true) WITH CHECK (true);

-- Note Categories
CREATE POLICY "Allow all access to note_categories" ON public.note_categories
  FOR ALL USING (true) WITH CHECK (true);

-- Note Links
CREATE POLICY "Allow all access to note_links" ON public.note_links
  FOR ALL USING (true) WITH CHECK (true);

-- Journal Entries
CREATE POLICY "Allow all access to journal_entries" ON public.journal_entries
  FOR ALL USING (true) WITH CHECK (true);

-- Folders
CREATE POLICY "Allow all access to folders" ON public.folders
  FOR ALL USING (true) WITH CHECK (true);

-- Markers
CREATE POLICY "Allow all access to markers" ON public.markers
  FOR ALL USING (true) WITH CHECK (true);

-- Images
CREATE POLICY "Allow all access to images" ON public.images
  FOR ALL USING (true) WITH CHECK (true);

-- SVG Maps
CREATE POLICY "Allow all access to svg_maps" ON public.svg_maps
  FOR ALL USING (true) WITH CHECK (true);
