-- ==============================================
-- Création de la table connection_logs
-- Journal de connexion des utilisateurs
-- ==============================================

CREATE TABLE public.connection_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
  username TEXT NOT NULL,
  display_name TEXT,
  connected_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index pour accélérer les requêtes par date
CREATE INDEX idx_connection_logs_date ON public.connection_logs(connected_at DESC);

-- Activer RLS
ALTER TABLE public.connection_logs ENABLE ROW LEVEL SECURITY;

-- Policy : accès complet (comme les autres tables)
CREATE POLICY "Allow all access to connection_logs" ON public.connection_logs
  FOR ALL USING (true) WITH CHECK (true);

-- ==============================================
-- Pour nettoyer les entrées de plus d'un mois :
-- DELETE FROM connection_logs WHERE connected_at < NOW() - INTERVAL '1 month';
-- ==============================================
