-- =====================================================================
-- 4. NETTOYAGE : à lancer quand tout fonctionne depuis quelques jours.
-- Efface définitivement les anciens mots de passe en clair.
-- Après ce script, 3_retour_arriere.sql n'est plus possible.
-- =====================================================================
DROP TABLE IF EXISTS prive.anciens_mdp;
DROP TABLE IF EXISTS prive.anciennes_regles;

SELECT CASE WHEN to_regclass('prive.anciens_mdp') IS NULL
            THEN 'Anciens mots de passe effacés' ELSE 'À vérifier' END AS resultat;
