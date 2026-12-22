-- ==============================================
-- Script RLS pour les tables manquantes
-- ==============================================

-- ACTIVER RLS
ALTER TABLE public.characters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;

-- CRÉER LES POLICIES
CREATE POLICY "Allow all access to characters" ON public.characters
  FOR ALL USING (true) WITH CHECK (true);

CREATE POLICY "Allow all access to settings" ON public.settings
  FOR ALL USING (true) WITH CHECK (true);
