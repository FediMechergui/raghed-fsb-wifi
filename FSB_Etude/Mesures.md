# Mesures du campus et vérification du projet UniFi

Faculté des sciences de Bizerte · Zarzouna · 15 décembre 2026

**Échelle retenue** — Une unité dans Godot représente un mètre. Le contrôle sur quatre silhouettes du campus justifie de conserver cette échelle pour étudier l’implantation des points d’accès. La précision est de l’ordre du mètre sur les contours les plus lisibles. Les pièces, les baies et les fourreaux demandent un relevé.

## Contrôle sur Google Maps

[Vue satellite à Zarzouna](https://www.google.com/maps/@37.2669982,9.8806849,171m/data=!3m1!1e3) · [Points de lecture et calcul](Controles_echelle.csv) · [21 fiches de dimensions](Batiments.csv)

La vue consultée au nord en haut indiquait une barre de 20 m sur environ 84 pixels dans une fenêtre de 1 280 × 720. On multiplie la distance entre deux coins à l’écran par 20 / 84. Le tableau donne la longueur puis la largeur. Les décimales facilitent la comparaison. Ce sont des lectures visuelles de toiture sur l’imagerie créditée à Airbus et Maxar Technologies dans Google Maps. Aucune tuile cartographique n’est incorporée à la maquette.

| Bâtiment | Côtés lus en pixels | Estimation Google Maps (m) | Modèle cartographique (m) | Écarts absolus (m) |
|---|---:|---:|---:|---:|
| 15 | 447,7 × 69,1 | 106,6 × 16,4 | 105,0 × 17,1 | 1,6 × 0,6 |
| 09 | 160,0 × 113,2 | 38,1 × 26,9 | 37,2 × 27,0 | 0,9 × 0,0 |
| 10 | 85,7 × 82,9 | 20,4 × 19,7 | 20,8 × 20,4 | 0,4 × 0,6 |
| 13 | 198,3 × 64,4 | 47,2 × 15,3 | 46,4 × 16,4 | 0,8 × 1,1 |

Pour le 15, les trois coins relevés dans Google Maps sont (37,266783° N, 9,879789° E), (37,267327° N, 9,880776° E) et (37,267205° N, 9,880881° E). Les distances horizontales entre ces points sont d’environ 106,3 et 16,4 m. Ce deuxième calcul exploite la même image. Il vérifie la conversion sans constituer un levé indépendant.

En comptant environ trois pixels d’incertitude par extrémité et un pixel sur la barre, un écart de 1 à 3 m est plausible sur ces exemples. La projection d’une toiture, les débords, l’ombre, le décalage de l’image et la géométrie du relevé OSM contribuent aux écarts. La date affichée de copyright ne donne pas la date de prise de vue. Ces différences ne suggèrent pas un coefficient unique à appliquer à tout le site.

## Surface et niveaux

La [limite du campus](https://www.openstreetmap.org/way/256592032) couvre environ 64 376 m², avec un périmètre de 1 013 m. Son rectangle orienté mesure environ 305 × 253 m. Le site a une forme irrégulière. Les polygones des 21 bâtiments occupent environ 18 459 m² au sol. Les 21 RDC, 14 premiers et 4 deuxièmes niveaux donnent environ 34 689 m² de planchers bruts si l’on reconduit les contours aux étages.

[Surfaces du site](Surfaces.csv) · [345 espaces et leurs sources](Espaces.csv) · [Carte et coupes interactives](Campus.html)

Les 17 autres empreintes proviennent du tracé OpenStreetMap projeté en UTM 32N. La hauteur s’appuie sur [Google Open Buildings 2.5D](https://sites.research.google/gr/open-buildings/temporal/). Les positions de portes, mobiliers et arbres sont illustratives. Les données de végétation sont des estimations à partir de Sentinel-2. Les cours, chemins et plantations modélisés peuvent se superposer.

À titre d'exemple, E012 apparaît dans un emploi du temps. Son placement dans le bâtiment 15 au RDC résulte d’une hypothèse. La pièce dessinée mesure environ 13,0 × 7,0 m, pour 91,6 m². Le contour d’un toit ne permet pas de confirmer ces dimensions. Les aires des espaces suivent le polygone de la pièce, sans déduction des parois. Une enveloppe rectangulaire peut excéder l’aire réelle d’un espace irrégulier.

## Résultat du simulateur

| Implantation extérieure | 5 GHz | 2,4 GHz |
|---|---:|---:|
| A · initiale | 45,67 % | 64,96 % |
| B · retenue pour le pilote | 68,59 % | 82,07 % |

Part des cellules extérieures atteignant −67 dBm, à 20 dBm de PIRE avec pertes de végétation. Sur 45 904 m² échantillonnés par maille de 1 m, B couvre 31 484 m² à 5 GHz et laisse 14 420 m² sous le seuil. La différence de 12 m² avec la surface non bâtie polygonale provient de la grille. Les AP placés à l’intérieur ne contribuent pas à ce calcul. Les pourcentages sont calculés localement dans Godot. La simulation d’UniFi utilise ses propres modèles.

Sur la coupe RDC du 15, à 5 GHz avec les portes fermées, l’essai central donne environ 58 % et l’essai à trois AP atteint 100 % du niveau modélisé. Les deux AP supplémentaires servent à la comparaison. La configuration à 47 AP conserve un seul AP sur ce niveau. Un résultat de couverture ne garantit ni débit, ni capacité, ni itinérance. Une campagne de mesure doit précéder le dimensionnement final.

## Correspondance avec UniFi Design Center

[Topologie du pilote](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/topology) · [Vue Ports](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/ports) · [RDC](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/36dcf5b4-3b1a-431b-8fde-53dc11b79a24) · [Étage 1](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/1a6175c0-ae5d-4e44-803d-a227b2b8985d) · [Étage 2](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/3116e443-0113-4bf7-b8f0-6bcbc0e2a4ce)

Le projet **FSB - Campus 47 AP - Etude** est une copie distincte. Les deux plans agrandis du 15 ne portent plus de radios dans cette copie. Les études d’origine ont été conservées. Les noms automatiques initiaux ont été remplacés par les identifiants du bordereau. La table [Repères UniFi](Reperes_UniFi.csv) reprend le nom affiché, le repère du plan et le port de raccordement retenu. Le premier point du RDC portait notamment le préfixe « Outd » dans le dessin initial malgré son modèle U6 Pro.

Après réouverture, la topologie affichait 70 appareils dont une passerelle, 22 commutateurs et 47 AP raccordés. Les ports des 21 commutateurs d’accès représentent au total 611 W de consommation théorique des AP. Le cœur B est relié à la passerelle A par B1 vers A11. B2 à B22 desservent C à W sur leur port 9. Les ports 1 à 3 alimentent les radios de chaque niveau existant. Le port 4 est réservé aux radios extérieures. Les représentations de baies et les cheminements spatiaux de la carte locale sont des propositions.

L’onglet Ports conserve les interconnexions logiques. Le [dossier de configuration](Configuration.md) documente les paramètres prévus pour le pilote. Aucun provisionnement sur un contrôleur, changement de pare-feu, activation radio ou achat de matériel n’a été effectué. Les quantités et tracés servent à préparer les visites techniques.
