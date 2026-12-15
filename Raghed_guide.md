# Raghed • Après les cours

Une aventure originale sur le campus reconstitué de Zarzouna, avec une mission de diagnostic et une course chronométrée. Les personnages, leurs conversations, les scènes de vie et les incidents sont fictifs. Les salles et les circulations sont des propositions établies à partir d’indices publics. Ne pas utiliser comme plan de chantier ou d’évacuation.

## Jouer sous Windows x64

Ouvrir Raghed.exe ou installer Raghed.msi pour obtenir un raccourci dans le menu Démarrer. L’exécutable contient le moteur Godot 4.8 Forward+, les modèles, les textures, la musique, les voix et les données de simulation. Le jeu tourne hors connexion. Un pilote compatible Vulkan est nécessaire. Les deux fichiers sont non signés. Les réglages, les relevés, les photos et la progression restent dans %APPDATA%\FSB Signal. Pour modifier le projet, importer project.godot dans Godot 4.8 puis lancer la scène principale. La maquette se construit au lancement.

## La première mission

Le prologue montre Raghed puis ramène la caméra derrière son épaule. Espace permet de le passer. U rouvre le portrait à tout moment pendant la balade.

Dès l’arrivée de Raghed dans la cour, appuyer sur T pour parler à Inès. Le dialogue lance une enquête sur la connexion en E012. Laisser les personnages finir leurs phrases, ou utiliser T pour avancer. Échap interrompt l’échange. Y propose quatre sujets au choix, indépendants de la mission. Les dialogues sont en français avec des sous-titres.

1. Se diriger vers le repère doré proche de la borne AP06. Appuyer sur X à moins de 6,2 m au sol pour le premier relevé. La touche 1 permet de rejoindre le parvis du bâtiment 15.
2. Appuyer sur E au bâtiment 15. Chercher E012 au rez-de-chaussée avec la minicarte. P ouvre les portes du niveau. Pour y aller directement, passer à la coupe avec G, chercher E012 puis appuyer sur G.
3. Faire le second relevé avec X dans la salle. Appuyer sur T et choisir le diagnostic avec 1 ou 2. Les mesures dépendent de la position et de la charge. Le jeu retient le facteur qui limite réellement le débit estimé dans le scénario.
4. Revenir à la cour avec E. F5 lance le défi « Le tour de la cour ». Passer par les six points et revenir au départ. Une seconde pression annule. Le record, la mission et la tenue persistent entre les sessions.

La mission initialise un test de partage entre 420 utilisateurs sur l’hypothèse Ooredoo fixe. Si vous modifiez la ligne ou le nombre d’utilisateurs, B et N permettent de reprendre ce scénario. Le rapport peut changer selon le signal et le débit mesurés dans la maquette. O masque les objectifs et permet une promenade libre. F1 puis Suppr remet la mission à zéro.

## Commandes

• Cliquer dans la vue pour orienter la caméra. Échap libère la souris à l’extérieur. Les flèches permettent aussi de regarder. ZQSD ou WASD pour marcher, Maj pour courir, Espace pour sauter, molette pour la distance de la caméra. La touche Verr. Maj change le côté de l’épaule.

• U ouvre le portrait de Raghed. Y change la tenue et C change le coloris. Il y a trois silhouettes et six couleurs. Glisser à la souris ou utiliser les flèches pour tourner, la molette pour zoomer. H masque le menu. Espace enregistre un PNG sans interface. U ou Échap ferme la vue.

• L alterne quatre éclairages extérieurs, fin d’après-midi, heure bleue, nuit et matin. Les horaires sont des choix artistiques. F1 affiche les commandes, F2 active ou coupe l’ambiance et les voix, F3 change la qualité du rendu et F4 la musique. F11 bascule en plein écran.

• 1 à 6 desservent le bâtiment 15, la bibliothèque, la physique, la cour, le parvis et les amphis. E entre dans le bâtiment le plus proche ou en ressort. À l’intérieur, P agit sur les portes et Page haut ou Page bas change de niveau. Les passages vers les bâtiments et les étages sont des transitions de scène. G permet de retrouver la carte ou la coupe.

• Les voix sont synthétiques et spatialisées pour les passants. Les gestes et la bouche suivent la prise de parole. Il n’y a pas de synchronisation phonème par phonème. La population visible est une représentation animée. Les 420 ou 2 768 clients de test restent une charge réseau virtuelle.

## Création et licences

Les dix modèles adultes de Casual People par vinish.dev sont adaptés pour Godot sous CC BY 4.0. Les corps, les animations, les mains et les vêtements sont adaptés pour le jeu. Les têtes sont reconstruites séparément à partir de la géométrie HM08 de MakeHuman Community sous CC0. Raghed dispose d’une texture individuelle en haute définition. Deux atlas fournissent les visages des neuf autres personnages. Ces images originales ont été générées par IA. Les repères extraits avec MediaPipe servent à ajuster le placage de texture sur le maillage. Les yeux, les paupières et la mâchoire sont animés. Les neuf coiffures sont procédurales. Les personnages sont fictifs. Les détails d’attribution, y compris les modifications, figurent dans assets/people/SOURCES.md.
https://vinish.dev/free-3d-models/casual-people/
https://creativecommons.org/licenses/by/4.0/

Les dialogues originaux sont lus par trois voix françaises synthétisées avec Piper. Le fichier assets/audio/CREDITS.md contient les attributions et les licences des pistes SIWIS et UPMC. « Sillage » est une composition originale en deux pistes synchronisées. La percussion accompagne la course. Tous les crédits intégrés sont accessibles dans la carte extérieure avec G puis Méthode.

## Sonde de terrain

• M passe de la vue derrière l’avatar à la sonde en main. K active les clics dont la cadence suit la puissance reçue. H masque la sonde.
• R maintient la cible ou rétablit le choix automatique. F change de bande. Suivre la flèche et faire diminuer la distance pour trouver la borne.
• V alterne la source principale, le réseau proche avec les liaisons des passants, la longueur d’onde du canal et la vue sans ondes. Les lignes pointillées indiquent une association simulée. Les repères traversent les murs pour faciliter la localisation.
• B change d’accès Internet. N alterne passants, 420 utilisateurs, 2 768 utilisateurs et la joueuse seule en ligne. J indique le canal, le VLAN étudiant, le port, le câble, le débit et la cause de limitation.
• X consigne le relevé simulé dans un CSV par session sous %APPDATA%\FSB Signal. Les coordonnées se lisent en mètres. La hauteur est locale à l’étage. Les valeurs en Mbit/s concernent un seul terminal.
• Essai rapide dans la cour. En début de partie, avant de parler à Inès, appuyer sur M, puis deux fois sur B pour choisir Ooredoo fixe. Ouvrir J puis appuyer sur N pour passer de quelques passants à 420 utilisateurs. Comparer le signal et le débit sans bouger. Appuyer sur 1 puis E pour entrer dans le bloc 15.

### Visite à pied

Au départ, la souris est libre. Cliquer pour prendre la souris ou utiliser les flèches pour regarder. Marcher avec ZQSD ou WASD, courir avec Maj. Les touches 1 à 6 font visiter les façades du 15, de la bibliothèque, de physique, la cour, le parvis et les amphis. L alterne quatre lumières. F change la bande de la sonde locale. Les repères sont indicatifs.

• E ouvre la visite du RDC du bâtiment dont l’entrée est la plus proche. I ouvre sa coupe. La transition change de scène. Les escaliers sont illustratifs. Dans la visite intérieure, P agit sur l’ensemble des portes, Page haut ou bas change le niveau, Tab libère la souris, G ou Échap revient à la coupe et I revient au campus. Les limites extérieures du niveau restent fermées.
• Depuis l’extérieur, Échap libère la souris puis revient à la carte. G alterne la carte et la promenade. Dans une coupe, rechercher une salle puis appuyer sur G pour la visiter.
• C ouvre le câblage de B en plan. Survoler un tracé pour lire son repère, ses ports et sa longueur avec réserve. Les segments enfouis sont projetés à travers le sol. Les lignes proches peuvent se superposer. Le détail complet se trouve dans Campus.html. Les tracés ne suivent pas automatiquement les essais de déplacement des AP ni la variante A.
• La façade, le mobilier, la végétation, les éclairages et la position des ouvertures sont illustratifs. La collision de marche simplifie les objets et les différences de hauteur. Le rendu inclut des matériaux avec relief, ombres directionnelles, réflexion du ciel, éclairage d’ambiance et feuillages animés. Le ciel utilise la partie supérieure du panorama CC0 [Sundowner Overlook](https://polyhaven.com/a/sundowner_overlook) de Dario Barresi, Poly Haven. Il ne représente pas le paysage de Zarzouna.

### Carte et coupes

• Déplacer la vue avec le bouton gauche ou les flèches. Pivoter avec le bouton droit. Zoomer à la molette. F11 change le mode d’affichage.
• R recadre, T passe en plan, H masque ou montre le signal et B affiche les identifiants. Sur le campus, O lance un survol, F change la bande, V change les pertes végétales, Tab compare A et B. Cliquer sur un AP pour le désactiver ou le réactiver. Les touches 1 à 6 cadrent les sites de mesure. R revient au survol libre.
• Double-cliquer sur l’emprise au sol d’un bâtiment ou choisir « Explorer les intérieurs » (I). Essayer E012, PH08, Géo 101, A ou B16 dans le champ de recherche. Choisir RDC, étage 1 ou étage 2 selon le bloc. Les touches Page haut et Page bas changent de niveau. Échap revient au campus.
• À l’intérieur, P ouvre ou ferme les portes. Le bouton « Simuler le signal » lance un essai indépendant sur ce niveau. Alterner 1 et 3 AP, cliquer pour repositionner le plus proche, Maj + clic pour en ajouter jusqu’à 5, Retour arrière pour retirer le dernier. En mode radio, déplacer la carte avec le bouton central. Changer de niveau réinitialise le placement. Les essais restent en mémoire pendant la vue en cours.

## Ce qui est documenté

Les 21 emprises et les axes routiers viennent d’OpenStreetMap. La limite du campus correspond à https://www.openstreetmap.org/way/256592032. Les hauteurs indicatives proviennent des médianes Google Open Buildings 2.5D, millésime 2023. Les 39 plans proposent 21 rez-de-chaussée, 14 premiers et 4 deuxièmes étages. La hauteur et le nombre de niveaux de chaque bâtiment restent à vérifier.

Le registre établi sur 168 emplois du temps contient 127 libellés, dont une mention TEMP écartée. Chaque autre code est représenté une fois pour faciliter la recherche. Sa présence dans un emploi du temps atteste un libellé. La pièce, sa géométrie, son étage et sa capacité restent hypothétiques. Les références des fiches figurent dans data/codes_salles.csv et dans l’index fourni avec les plans.

Le bloc 15 accueille les groupes E0xx au RDC et E1xx au premier pour tester l’hypothèse de numérotation. Les séries 1xx, 2xx, 3xx non préfixées au 03 et celles de géologie au 08 suivent une hypothèse commençant par 1 au RDC. Des salles de biologie sont simulées au 12, physique au 13, chimie au 14, informatique au 16. Les amphis A à C sont placés au 16, D et E au 18. Les pièces génériques complètent la maquette.

La vue « Étude de la salle PHY 08 » est indépendante de PH08 dans l’emploi du temps. L’étude thermique de 2021–2022 donne 44,56 m², cinq fenêtres sud-est de 1,31 × 0,89 m et une porte en bois bleu. Le modèle conserve la surface sur un rectangle supposé de 7 × 6,366 m. Les proportions, l’allège, l’ouverture secondaire, le couloir, la porte et les meubles sont illustratifs. La correspondance des deux noms est inconnue.
https://fr.scribd.com/document/679160357/BOUCHRIF

Les placettes, sols, arbres, bancs, lampadaires, façades, marches et équipements illustrent une possibilité. Les 120 arbres se répartissent selon l’indice de végétation NDVI médian de trois scènes Sentinel-2 de 2026 (22 août, 23 octobre, 15 novembre). Ni les espèces ni chaque tronc ne sont relevés. Les deux terrains à l’est nécessitent une visite.

## Réseau de la promenade

Les 47 profils de data/profiles.json reprennent les positions et les liaisons du pilote B, avec 39 bornes intérieures et 8 extérieures. Les coupes permettent de tester d’autres positions. Les bornes virtuelles supplémentaires ne reçoivent aucun port. Le cas PHY 08 est autonome. La carte et la coupe sont des comparateurs isolés. La promenade utilise le réseau combiné. La géométrie locale et les niveaux UniFi partagent le repère horizontal. UniFi utilise des hauteurs communes de 3,8 m, 3,6 m et 3,6 m. Godot suit les hauteurs estimées par bâtiment.

Les liaisons extérieures entre mâts et piétons utilisent la grille végétale. Les autres trajets utilisent les intersections 3D avec les cloisons, les portes, les vitrages et les façades. Une traversée de dalle coûte 20 dB. Sur le niveau visité, P change l’état des portes. Ailleurs elles sont supposées fermées. La PIRE par défaut est estimée à 20 dBm à 5 GHz et 13 dBm à 2,4 GHz pour représenter les deux réglages de puissance. Le retour du terminal utilise 15 et 12 dBm. La sonde est à 1,45 m, avec une distance de calcul minimale de 1 m.

Le changement d’AP demande 4 dB de mieux lorsque l’ancienne liaison reste utilisable. Une bascule interrompt le trafic pendant 190 ms. Seuils de travail de −88 dBm en réception et −91 dBm au retour. La valeur −67 dBm sert de cible de qualité. Les fronts de repérage espacés de 5 m avancent à 2,5 m/s. En mode λ, les espacements sont égaux à 299,792458 divisé par la fréquence centrale en MHz, en mètres dans l’air. Le temps est ralenti. Les couleurs et particules sont illustratives. Le calcul ne résout ni les réflexions ni la phase.

Les passants sélectionnent le meilleur signal parmi les cinq émetteurs proches étudiés dans un rayon de 70 m. La charge supplémentaire est distribuée entre les AP. La simulation de saturation suppose des transferts concurrents et continus. Le débit estimé retient la plus faible des parts radio et Internet. Le modèle radio suppose un terminal 2×2, un canal de 20 MHz, un bruit de −94 dBm, un rendement de 56 % et une pénalité pour les voisins chargés sur le même canal. Les débits montant et descendant sont estimés séparément. Le délai ajoute à la base opérateur une pénalité indicative de signal et de file d’attente. Les débits ne prédisent pas un test de vitesse réel.

Le fichier data/providers.json contient dix hypothèses pour le lien WAN. Un port à 1 Gb/s limite le débit utile à 940 Mbit/s dans le modèle. Les profils 4G représentent une arrivée Internet de secours. La carte représente uniquement le Wi-Fi. La ligne, l’opérateur, la couverture mobile et le débit du site restent à mesurer. Les profils FSB et RNU sont des scénarios. Les références nationales proviennent des baromètres nPerf Tunisie 2025.
https://media.nperf.com/files/publications/TN/TN-Barometer-fixe-connections-nPerf-2025_7865.pdf#page=4
https://media.nperf.com/files/publications/TN/TN-Barometer-mobile-connections-nPerf-2025_7894.pdf#page=5
https://www.ooredoo.tn/Personal/fr/content/404-fixe-jdid-pro
https://cck.rnu.tn/observatoire/

## Comparer les variantes extérieures

Les 8 emplacements de la proposition A apparaissent dans un projet UniFi avec des U6 Mesh. B conserve AP01, AP04 et AP08 et déplace les cinq autres. La recherche a évalué des positions proches des voies, parvis ou façades, puis affiné la sélection localement en maintenant une marge sur les six points. Ces points participent à la sélection et ne valident donc pas le modèle de manière indépendante.

Avec végétation, à 20 dBm et au seuil de −67 dBm, le modèle Godot local donne, sur 45 904 m² de sol extérieur, 45,67 % (A) et 68,59 % (B) à 5 GHz. À 2,4 GHz il donne 64,96 % et 82,07 %. Pour le 5 GHz, B améliore 12 914 m² et dégrade 2 395 m² par franchissement du seuil, soit 10 519 m² nets. Environ 14 420 m² restent en dessous du seuil. La végétation désactivée sert de test de sensibilité. Les surfaces comptent aussi les zones peu fréquentées.

Priorité terrain • Relever les six points et les extrémités des couloirs en période chargée. Ajouter des points indépendants aux abords sud et ouest et dans les zones vertes. Vérifier surtout P1, la cour centrale, et P2, où le signal estimé baisse dans B. Contrôler câblage, supports, autorisations et besoins en capacité avant toute commande.

## Propagation des cartes isolées et limites

Le simulateur estime le meilleur signal descendant reçu sur la maille. En dBm, il calcule PIRE − 32,45 − 20 log10(f en GHz) − 22 log10(distance en m) − pertes. La constante est celle de l’espace libre. L’exposant de distance de 2,2 et les pertes sont des hypothèses du projet. Les fréquences représentatives sont 5,2 et 2,4 GHz. En extérieur, l’écart entre les bandes est arrondi à 7 dB. Émetteur à 3 m et récepteur à 1,5 m. Calcul de référence pour l’espace libre https://www.itu.int/rec/R-REC-P.525/fr

• Extérieur sur grille de 1 m, hors bâtiments. 15 dB par façade traversée. Grille NDVI à 10 m avec 0, 0,07 ou 0,22 dB par mètre horizontal selon la classe, limités à 18 dB par trajet. L’indice végétal ne mesure aucune perte radio. Les pourcentages dépendent des hypothèses et des arrondis.
• Intérieur indépendant, avec une PIRE de 20 dBm par AP. Calcul sur le niveau visible, façade 15 dB, cloison 5 dB, fenêtre 3 dB, porte fermée 5 dB et ouverte 0 dB. Des rayons directs traversent les segments. Les résultats excluent les autres niveaux et les AP extérieurs.
• Les plans UniFi ont leur propre calculateur et utilisent les modèles du catalogue. Les positions dessinées à l’écran sont approximatives. Les cartes 3D locales sont indépendantes et ne se synchronisent pas avec UniFi. Leurs valeurs peuvent diverger. Débit, capacité, voie montante, effet des personnes, bruit, interférences, diffraction, réflexions et traversée des dalles demandent une étude complémentaire.

## Source et réutilisation

Origine locale UTM 32N (EPSG 32632) • Est 578 100 m, Nord 4 124 870 m. L’axe x va vers l’est, z vers le sud et y vers le haut. L’unité vaut 1 m. Le fichier data/campus.json décrit le campus, data/floors.json les niveaux et data/phy.json le cas d’étude. Utiliser Python 3.12 avec NumPy et Shapely 2 pour régénérer les fichiers. Le script tools/floors.py reconstruit les plans proposés. Sauvegarder les relevés manuels séparément avant de le relancer. Le script tools/precompute.py recalcule les grilles à partir des coordonnées et de data/ndvi.json. Ajouter --alt pour recalculer B.

© OpenStreetMap contributors • base dérivée distribuée sous ODbL 1.0 • https://www.openstreetmap.org/copyright
Google Research • Open Buildings 2.5D Temporal v1 • https://sites.research.google/gr/open-buildings/temporal/
Contient des données Copernicus Sentinel modifiées (2026). Les identifiants des scènes figurent dans data/campus.json.
Les ressources CC0 sont attribuées dans les fichiers SOURCES.md des dossiers assets/materials, assets/architecture, assets/people et assets/enhanced. Le plan de câblage de travail est inclus dans data/Cables.json.
Godot Engine 4.8 • https://godotengine.org/license/ • Le fichier LICENCES_GODOT.txt regroupe les mentions du moteur et des bibliothèques tierces.
