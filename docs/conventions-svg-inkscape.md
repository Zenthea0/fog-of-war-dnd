# Conventions SVG pour Inkscape
## Carte composite Fog of War D&D

Ce document liste les conventions à respecter lors de la création et modification de la carte SVG dans Inkscape.

---

## 1. Structure des calques

### Hiérarchie obligatoire

```
📁 carte_principale
   📁 fond
      ├─ terrain_base
      └─ textures
   📁 regions
      ├─ region_foret_niveau1
      ├─ region_montagnes_niveau1
      └─ region_marais_niveau1
   📁 routes
      ├─ routes_principales_niveau1
      └─ chemins_secondaires_niveau2
   📁 lieux
      ├─ villes_niveau1
      ├─ villages_niveau1
      └─ points_interet_niveau2
   📁 marqueurs
      ├─ marqueurs_niveau1
      └─ marqueurs_niveau2
   📁 labels
      ├─ labels_regions_niveau1
      ├─ labels_villes_niveau1
      └─ labels_details_niveau2
```

### Convention de nommage des calques

- **Suffixe `_niveau1`** : Éléments visibles en vue globale (zoom faible)
- **Suffixe `_niveau2`** : Éléments visibles en vue détaillée (zoom élevé)
- Pas de suffixe : Éléments toujours visibles (fond, terrain de base)

### Comportement dans l'application

| Niveau | Toggle "Vue" | Toggle "Détail" |
|--------|-------------|-----------------|
| `_niveau1` | ✅ Visible | ✅ Visible |
| `_niveau2` | ❌ Masqué | ✅ Visible |
| Sans suffixe | ✅ Visible | ✅ Visible |

---

## 2. Marqueurs cliquables

### Format de l'ID obligatoire

```
marqueur_XX
```

Où `XX` est un **nombre entier unique** (1 à 999).

### Exemples valides

- `marqueur_1` ✅
- `marqueur_12` ✅
- `marqueur_157` ✅

### Exemples invalides

- `marker_1` ❌ (anglais)
- `marqueur_tour` ❌ (texte au lieu de nombre)
- `marqueur_01` ❌ (zéro en tête)
- `Marqueur_1` ❌ (majuscule)

### Création d'un marqueur dans Inkscape

1. Créer un cercle (taille recommandée : 20-30px de diamètre)
2. Couleur de remplissage : `#c9a227` (or) pour niveau1, `#3a5a8b` (bleu) pour niveau2
3. Contour : `#0a0a0c`, 2px
4. **Clic droit → Propriétés de l'objet**
5. Dans le champ **ID** : entrer `marqueur_XX`
6. Optionnel : ajouter le numéro en texte centré sur le cercle

### Association marqueur ↔ note

L'association se fait dans l'application via l'interface de notes :
1. Ouvrir la note concernée
2. Dans la section "Position sur la carte"
3. Sélectionner le numéro du marqueur dans la liste déroulante

---

## 3. Bonnes pratiques

### Dimensions recommandées

- **Viewbox SVG** : Définir un viewBox cohérent (ex: `0 0 4000 3000`)
- **Taille marqueurs niveau1** : 24-30px
- **Taille marqueurs niveau2** : 16-20px
- **Police labels niveau1** : 14-18px
- **Police labels niveau2** : 10-12px

### Organisation du fichier

```
carte_valdris.svg          ← Fichier principal
├─ assets/
│   ├─ textures/           ← Textures de terrain (optionnel)
│   └─ icones/             ← Icônes personnalisées (optionnel)
└─ exports/
    └─ carte_valdris_web.svg  ← Version optimisée pour le web
```

### Optimisation avant import

Avant d'importer le SVG dans l'application :

1. **Fichier → Nettoyer le document** (supprime les définitions inutilisées)
2. **Fichier → Enregistrer sous → SVG optimisé**
   - Cocher "Supprimer les métadonnées"
   - Cocher "Supprimer les commentaires"
   - Laisser les ID des marqueurs !

### Couleurs recommandées (palette D&D)

| Élément | Couleur | Code hex |
|---------|---------|----------|
| Marqueur principal | Or | `#c9a227` |
| Marqueur secondaire | Bleu | `#3a5a8b` |
| Forêt | Vert sombre | `#1a3a1a` |
| Montagnes | Gris brun | `#4a4a3a` |
| Eau | Bleu profond | `#1a2a4a` |
| Routes | Brun | `#8b7019` |
| Marais | Vert olive | `#3a4a2a` |
| Contour marqueur | Noir | `#0a0a0c` |

---

## 4. Checklist avant import

- [ ] Tous les calques respectent la convention `_niveau1` / `_niveau2`
- [ ] Tous les marqueurs ont un ID au format `marqueur_XX`
- [ ] Pas de doublons dans les numéros de marqueurs
- [ ] Le viewBox est défini correctement
- [ ] Le fichier a été nettoyé et optimisé
- [ ] Taille du fichier < 5 Mo (recommandé < 2 Mo)

---

## 5. Dépannage

### Le marqueur n'est pas cliquable

- Vérifier que l'ID commence bien par `marqueur_` (tout en minuscules)
- Vérifier que le numéro est un entier sans zéro en tête
- S'assurer que l'élément n'est pas dans un groupe masqué

### Les éléments niveau2 ne s'affichent pas

- Vérifier que le calque a bien le suffixe `_niveau2`
- Vérifier que le calque n'est pas verrouillé dans Inkscape
- Activer le toggle "Détail" dans l'application

### Le SVG est trop lourd

- Simplifier les chemins (Chemin → Simplifier)
- Réduire le nombre de nœuds sur les formes complexes
- Utiliser des formes de base plutôt que des chemins quand c'est possible
- Rasteriser les textures très détaillées

---

## 6. Exemple de structure minimale

```xml
<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" 
     viewBox="0 0 2000 1500">
  
  <!-- Calque fond (toujours visible) -->
  <g id="fond">
    <rect fill="#1a2a1a" width="2000" height="1500"/>
  </g>
  
  <!-- Calque marqueurs niveau 1 -->
  <g id="marqueurs_niveau1">
    <circle id="marqueur_1" cx="500" cy="400" r="14" 
            fill="#c9a227" stroke="#0a0a0c" stroke-width="2"/>
    <circle id="marqueur_2" cx="1200" cy="600" r="14" 
            fill="#c9a227" stroke="#0a0a0c" stroke-width="2"/>
  </g>
  
  <!-- Calque marqueurs niveau 2 (détail) -->
  <g id="marqueurs_niveau2">
    <circle id="marqueur_3" cx="520" cy="420" r="10" 
            fill="#3a5a8b" stroke="#0a0a0c" stroke-width="2"/>
  </g>
  
</svg>
```

---

*Document créé le 16/12/2026 pour le projet Fog of War D&D*
