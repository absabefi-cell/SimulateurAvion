# Casablanca Pilote

Jeu d'avion fait avec Godot 4.4.

## Nouveau dans la version 0.3

* Le pilote a sa vraie photo comme visage, avec manteau jaune fluo et chandail rouge
* Après l'atterrissage, quand l'avion est arrêté, un personnage (vraie photo aussi) arrive avec un bouquet de fleurs jusqu'au cockpit
* Les photos sont dans `personnages/` (visage_pilote.png et visage_accueil.png)

## Ce qu'il y a dans la version 0.1

* Un bimoteur style King Air avec un modèle de vol arcade
* Le mannequin pilote dans le siège de gauche : il tient le manche, tourne la tête dans les virages, sourit après un bel atterrissage et stresse dans la turbulence
* Une piste de 3000 m, une aérogare et une tour
* Dix orages avec éclairs, pluie et turbulence
* Un radar météo dans le cockpit (vert, jaune, rouge, magenta), portée 10, 20 ou 40 NM (toucher le radar pour changer)
* Trois caméras : poursuite, cockpit, pilote
* Note d'atterrissage en ft/min, et crash au delà de 1200 ft/min

## Commandes

Sur téléphone :

* Manche (en bas à gauche) : tirer vers le bas pour cabrer, gauche et droite pour incliner
* Gaz (en bas à droite) : glisser vers le haut
* Gyro : incliner le téléphone (expérimental)

Au clavier :

* S / flèche bas : cabrer, W / flèche haut : piquer
* A et D : incliner, Q et E : palonnier
* Shift ou + : plus de gaz, Ctrl ou - : moins de gaz
* C : caméra, R : recommencer

Pour décoller : plein gaz, puis tirer doucement le manche vers 70 kt.

## Construction automatique

À chaque modification poussée sur la branche `main`, GitHub Actions :

1. exporte la version web et la publie sur GitHub Pages (jouable par lien);
2. compile l'APK Android et le met dans Releases.

Réglage à faire une seule fois : Settings, Pages, Source : **GitHub Actions**.

## Remplacer le mannequin par le personnage de Casablanca

1. Exporter le personnage de Blender en `.glb` (avec l'armature).
2. Le mettre dans le dossier `personnages/`.
3. Dans `scripts/plane.gd`, remplacer le mannequin par le personnage, en gardant les fonctions `set_controls()` et `react()`.

## Structure

* `scripts/main.gd` : le monde, les caméras, l'interface
* `scripts/plane.gd` : l'avion et le vol
* `scripts/pilot.gd` : le mannequin pilote
* `scripts/storm.gd` : les orages
* `scripts/radar.gd` : l'écran radar
* `scripts/touch_control.gd` : le manche et la manette des gaz tactiles
