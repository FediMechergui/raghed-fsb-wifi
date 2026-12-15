# FSB • UniFi Design Center et Godot
15 décembre 2026  |  Campus de Zarzouna  |  Étude de faisabilité

## 1. Ouvrir les projets

Les liens s’ouvrent dans le compte UniFi utilisé pour l’étude. Les projets sont des essais de conception sans commande ni déploiement.

| Projet ou vue | Périmètre | Essai |
|---|---|---|
| [Extérieurs A](https://design.ui.com/projects/3e7ef2a0-fdd9-4b64-a242-9c2d242d73f1/plans/57eded0b-33f3-49c8-b1de-9ae8e0d7bc06) | Campus entier | 8 U6 Mesh, implantation initiale |
| [Extérieurs B](https://design.ui.com/projects/0c4af936-090c-4022-aa76-4ca19d3f7d40/plans/0d22011c-2560-4084-aab7-1eed57ce4680) | Campus entier | 8 U6 Mesh, cinq déplacements |
| [Murs RDC](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/55821dcd-689e-49e6-9672-7e9072b462d6) | 21 bâtiments | 21 U6 Pro |
| [Murs étage 1](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/ed70d3ee-2012-47ef-8c13-ad8da79da3d8) | 14 bâtiments | 14 U6 Pro |
| [Murs étage 2](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/6dd81528-7cca-4b1a-a843-99f01df8ae5c) | 4 bâtiments | 4 U6 Pro |
| [Bâtiment 15, RDC](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/f5e9959d-ab34-4eab-af3b-6d577f7af34f) | E001 à E015 et escalier | 1 U6 Pro central |
| [Bâtiment 15, étage 1](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/e9f51c94-63cd-444a-9618-10c0fdc27809) | E107 à E115 et salles génériques | 3 U6 Pro répartis |
| [Référence RDC](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/6370b3f4-d24d-41bc-ad72-f0db36a73513) | Dessin détaillé du site | Classes, portes et légende |
| [Référence étage 1](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/8b321a37-689c-4414-a6f0-15deb7d2b226) | Dessin détaillé du site | Classes, portes et légende |
| [Référence étage 2](https://design.ui.com/projects/39f978d8-41b3-43b2-836b-6040b43287b7/plans/79a5e520-3248-48fe-914f-27cdb0580a84) | Dessin détaillé du site | Classes, portes et légende |

Les trois vues « Murs » partagent une superposition de niveaux dans UniFi. Activer WiFi, puis 3D et Multi-floor view. Utiliser les flèches pour passer d’un niveau à l’autre. Les trois fonds annotés et les deux études B15 restent séparés de cet empilement. Les 4 radios des extraits B15 servent à comparer les configurations. Les additionner aux 39 de la maquette ferait double emploi. Les deux variantes extérieures sont également des alternatives.

## 2. Lire les résultats

La maquette de base comporte un AP par niveau et par bâtiment. Elle fait apparaître les ailes à examiner, notamment les extrémités des longs couloirs. Elle n’est dimensionnée ni pour le nombre d’étudiants ni pour le débit pendant les cours. Les U6 Pro utilisent le réglage de hauteur par défaut de la maquette UniFi (2 m). Les U6 Mesh extérieurs sont réglés à 3 m. Les positions sont des propositions. Le placement manuel dans Design Center et son aimantation peuvent décaler un point de quelques mètres. Les étiquettes automatiques de zone sont indicatives. Avec le plan dense, les noms ont été masqués pour laisser visibles les pièces.

| Niveau | Segments de murs UniFi | Objets porte UniFi | Ouvertures de porte prévues dans le dessin |
|---|---:|---:|---:|
| RDC | 849 | 133 | 214 |
| Premier | 669 | 79 | 126 |
| Deuxième | 164 | 13 | 31 |
| Total | 1 682 | 225 | 371 |

Ces chiffres comparent les décomptes, sans garantir une correspondance exacte. Certaines ouvertures sont absorbées par les murs et certaines lignes manquent. Le modèle UniFi des intérieurs utilise les préréglages Brick et Door (Wood) de 5 dB. Sur le site extérieur, les contours automatiques sont approximatifs et certaines arêtes courtes manquent. Les façades servent d’obstacles de type Concrete, 15 dB par traversée. Les fenêtres des dessins simplifiés sont intégrées au trait continu. Les 20 portes du RDC et 16 portes de l’étage du 15 sont reconnues sur les deux plans agrandis.

Godot et l’atlas détaillent les 39 plateaux, les 306 portes intérieures, 65 entrées et 1 204 baies simulées. Les attributions, niveaux, murs et meubles forment une reconstruction de travail. Les horaires publiés n’attestent pas ces positions. Les cartes locales et les couleurs UniFi suivent des modèles différents. Les pourcentages des fichiers CSV proviennent du modèle local. Pour une comparaison contrôlée, utiliser le même étage dans Godot, choisir Étage 1 ou RDC puis basculer de 1 à 3 AP sans modifier les portes ni la fréquence.

## 3. Retrouver un lieu et préparer les relevés

• Dans Godot, appuyer sur I et saisir un code dans la recherche. Pour le bloc 15, saisir B15. Dans l’atlas, passer par l’index ou rechercher E012. Chaque code publié pointe vers un emploi du temps. Le cas d’étude PHY 08 reste distinct du code PH08.
• Index_salles.csv associe les 126 codes à une page d’atlas, un emplacement proposé et un exemple de fiche source.
• Implantations.csv et Essai_interieur.csv donnent les positions cibles en mètres UTM 32N. Le premier permet aussi de lire les étiquettes A/B.
• Synthese.csv et Releves.csv comparent A et B à 20 dBm avec et sans pertes végétales. Les champs « mesuré » sont vierges.
• Les fichiers FSB_Niveau correspondent aux fonds de référence et FSB_Reconnaissance aux dessins contrastés. Les feuilles mesurent 400 × 340 m. La barre de 100 m occupe le quart de la largeur.
• Import_39_niveaux.zip contient les dessins individuels adaptés à la détection de murs. Seuls les deux extraits du bloc 15 ont été testés individuellement dans UniFi. Vérifier l’échelle, les portes et les cloisons après chaque import.

Avant tout achat, obtenir les plans cotés ou relever sur site les circulations et matériaux. Relever la hauteur de pose, la capacité prévue par salle, l’alimentation et les arrivées réseau. Mesurer le signal en heure de pointe aux extrémités des ailes et dans les espaces extérieurs. Ajouter des points de contrôle indépendants des six repères utilisés pour le choix de la variante B.
