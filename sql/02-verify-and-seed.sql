-- ============================================================
-- SCRIPT 2/2 : Vérification + Données initiales
-- Application Fog of War D&D - Évolution décembre 2026
-- ============================================================
-- Exécute ce script APRÈS le script 01-create-tables.sql
-- ============================================================

-- ============================================================
-- PARTIE A : Création du compte administrateur (Simon)
-- ============================================================
-- Mot de passe temporaire : "admin123" (à changer après connexion)
INSERT INTO users (username, password_hash, display_name, role)
VALUES ('simon', 'admin123', 'Simon', 'admin')
ON CONFLICT (username) DO NOTHING;

-- ============================================================
-- PARTIE B : VÉRIFICATIONS
-- Exécute ces requêtes une par une pour vérifier
-- ============================================================

-- VÉRIFICATION 1 : Liste des tables créées
-- Résultat attendu : 5 lignes (users, note_categories, notes, note_links, svg_maps)
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('users', 'note_categories', 'notes', 'note_links', 'svg_maps')
ORDER BY table_name;

-- ============================================================
-- VÉRIFICATION 2 : Catégories de notes
-- Résultat attendu : 5 lignes (PNJ, Lieu, Quête, Objet, Énigme)
SELECT name, icon, color FROM note_categories ORDER BY sort_order;

-- ============================================================
-- VÉRIFICATION 3 : Compte admin créé
-- Résultat attendu : 1 ligne avec username='simon', role='admin'
SELECT username, display_name, role, created_at FROM users;

-- ============================================================
-- VÉRIFICATION 4 : Tables existantes toujours présentes
-- Résultat attendu : images, folders, markers, settings doivent apparaître
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN ('images', 'folders', 'markers', 'settings')
ORDER BY table_name;

-- ============================================================
-- VÉRIFICATION 5 : Comptage des données existantes
-- Copie-moi le résultat de cette requête pour confirmer
SELECT
  (SELECT COUNT(*) FROM images) as nb_images,
  (SELECT COUNT(*) FROM folders) as nb_folders,
  (SELECT COUNT(*) FROM markers) as nb_markers;

-- ============================================================
-- RÉSUMÉ À ME COMMUNIQUER :
-- ============================================================
-- 1. Vérif 1 : Combien de tables listées ? (attendu: 5)
-- 2. Vérif 2 : Combien de catégories ? (attendu: 5)
-- 3. Vérif 3 : Le compte simon existe ? (attendu: oui, role=admin)
-- 4. Vérif 4 : Tables existantes présentes ? (attendu: 4 tables)
-- 5. Vérif 5 : nb_images=? nb_folders=? nb_markers=?
-- ============================================================
