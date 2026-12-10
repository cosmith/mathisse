<p align="center">
  <img src="native/assets/icons/icon_192.png" width="96" alt="Icône de Mathisse">
</p>

<h1 align="center">Mathisse</h1>

<p align="center">
  <b>Les tables d'addition et de multiplication, en jouant.</b><br>
  Un petit jeu Android en 3D pour les enfants (et les parents qui veulent réviser).
</p>

<p align="center">
  <a href="https://github.com/cosmith/mathisse/releases/latest/download/mathisse.apk"><b>📲 Télécharger l'APK</b></a>
</p>

<p align="center">
  <img src="docs/screenshots/banniere.png" alt="Aperçu de Mathisse : une partie dans le volcan, l'accueil, les îles à construire, la boutique et une partie dans l'espace">
</p>

## Le principe

Des bulles flottent à l'écran, chacune avec un calcul. L'enfant tape la réponse sur le
pavé numérique et la bulle éclate. Une partie dure **1 min 30**, et l'enfant joue
**2 parties par jour** : assez pour progresser, pas assez pour se lasser.

Derrière le jeu, Mathisse choisit les calculs avec une **répétition espacée** (algorithme
FSRS). Un calcul raté revient vite, un calcul su revient de moins en moins souvent. Les
tables se débloquent dans l'ordre le plus facile d'abord (1, 2, 10, 5, 3, 4, 9, 6, 7, 8).

## Jouer

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/accueil.png" width="220"><br><sub>L'accueil et les calculs à revoir</sub></td>
    <td align="center"><img src="docs/screenshots/choix-du-monde.png" width="220"><br><sub>Choisir son monde et ses calculs</sub></td>
    <td align="center"><img src="docs/screenshots/partie-mer.png" width="220"><br><sub>Une partie sous la mer</sub></td>
  </tr>
</table>

- **Trois opérations** : addition, multiplication et division, ou tout mélangé.
- **Cinq mondes** : la mer, l'espace, le ciel, le volcan et la banquise, chacun avec ses
  bulles (bulle de savon, astéroïde, ballon, boule de feu, cristal de glace).
- **Des combos** : 3 bonnes réponses d'affilée donnent +2 pièces, 5 d'affilée +5, puis
  +5 toutes les 3. Une erreur remet le compteur à zéro.
- **Une partie quittée en cours** reprend là où elle s'était arrêtée.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/partie-volcan.png" width="220"><br><sub>Le volcan au crépuscule</sub></td>
    <td align="center"><img src="docs/screenshots/partie-espace.png" width="220"><br><sub>L'espace et sa planète à anneaux</sub></td>
    <td align="center"><img src="docs/screenshots/fin-de-partie.png" width="220"><br><sub>Le bilan : pièces, briques, calculs maîtrisés</sub></td>
  </tr>
</table>

## Gagner des récompenses

Chaque partie rapporte des **pièces** et des **briques**.

- Les **pièces** servent à habiller son personnage dans la boutique : chapeaux, lunettes,
  objets, sacs à dos, couleurs, et des petits animaux qui le suivent partout.
- Les **briques** servent à construire **quatre îles** pièce par pièce : la maison, la
  ferme, le château et la base de l'espace. Une brique toutes les 5 bonnes réponses, et
  3 briques par calcul maîtrisé.
- **Le chemin** montre la progression de chaque table, étape par étape.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/boutique.png" width="220"><br><sub>La boutique</sub></td>
    <td align="center"><img src="docs/screenshots/boutique-animaux.png" width="220"><br><sub>Les animaux compagnons</sub></td>
    <td align="center"><img src="docs/screenshots/iles.png" width="220"><br><sub>Les îles à construire</sub></td>
  </tr>
</table>

## Pour les parents

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/chemin.png" width="220"><br><sub>Le chemin de progression</sub></td>
    <td align="center"><img src="docs/screenshots/espace-parents.png" width="220"><br><sub>L'espace parents</sub></td>
  </tr>
</table>

- **Plusieurs joueurs** sur le même téléphone, chacun avec son personnage et sa progression.
- **Espace parents** : temps de jeu du jour pour chaque enfant, bouton « +1 partie » pour
  offrir une partie de plus, export de la progression détaillée.
- **Mode adulte** : pas de limite de parties, et plus de nouveaux calculs à chaque fois.
- **Changer d'appareil** : un code court à copier sur l'ancien téléphone et à coller sur
  le nouveau pour tout récupérer (joueurs, pièces, maison).

## Sous le capot

| | |
|---|---|
| **Appli Android** (`native/`) | Godot 4.7, rendu Vulkan mobile. Tout est construit en code : modèles 3D, shaders, interface, sons et musiques générés par script. Détails dans [native/README.md](native/README.md). |
| **Version web** (racine) | React, Three.js et Vite. Même format de sauvegarde que l'appli, déployée sur GitHub Pages. |
| **Build** | Chaque push sur `main` construit l'APK signé (workflow `Android APK`) et le publie dans les [Releases](https://github.com/cosmith/mathisse/releases/latest), et redéploie la version web. |

### Lancer en local

```sh
# Appli native (Godot 4.7.2)
godot --path native

# Version web
npm install
npm run dev
```

Pour faire des captures sans téléphone, l'appli accepte un mode « visite » qui remplit
des données d'exemple et photographie chaque écran :

```sh
godot --path native --resolution 720x1600 -- --seed=kid \
  --tour='home@3;shop@4;house@4;path@4;parents@3' --shotdir=/tmp/captures
```
