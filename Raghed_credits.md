# Géométrie du visage

Les visages utilisent la géométrie HM08 de [MakeHuman Community](https://static.makehumancommunity.org/about/license.html), publiée sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Les en-têtes du maillage, des cibles adultes et des deux fichiers des yeux indiquent explicitement cette licence. [Notice du dépôt](https://github.com/makehumancommunity/makehuman/blob/master/LICENSE.md).

Les modèles ont été obtenus par application des cibles adultes aux sommets du maillage HM08, isolement de la tête, adaptation des yeux et conversion en mètres. Ils ne représentent aucune personne identifiée. La géométrie source n’inclut ni texture photographique ni cheveux.

- [Base HM08](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/3dobjs/base.obj)
- [Forme féminine adulte](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/targets/macrodetails/caucasian-female-young.target)
- [Forme masculine adulte](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/targets/macrodetails/caucasian-male-young.target)
- [Géométrie des yeux](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/eyes/high-poly/high-poly.obj)
- [Ajustement des yeux](https://github.com/makehumancommunity/makehuman/blob/a8bc2d54ff0ac92e78ff71431b1023eda42bf482/makehuman/data/eyes/high-poly/high-poly.mhclo)


La texture individuelle raghed.png et les atlas portrait.png et campus.png ont été créés avec le générateur d’images OpenAI pour des personnages fictifs adultes. Les tables face0.bin à face9.bin contiennent les sommets, les normales, les coordonnées de texture interpolées, les masques des paupières et les triangles des deux surfaces de chaque tête. Les dix maillages utilisent des proportions ajustées. Les modèles de repérage et le moteur de synthèse vocale ne sont pas nécessaires pour jouer.

# Personnages du campus

## Distribution principale

« Casual People » par [vinish.dev](https://vinish.dev/free-3d-models/casual-people/), sous licence [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). Voir les [crédits de chaque modèle](FSB_Godot/assets/people/campus/CREDITS.txt), la [notice du créateur](FSB_Godot/assets/people/campus/LICENSE.txt), les [conditions complètes](https://creativecommons.org/licenses/by/4.0/legalcode) et le [lot GLB original](https://vinish-models.pages.dev/casual-people/casual-people.zip).

Les dix modèles retenus sont Woman in Denim Jacket, Woman in Tracksuit, Woman in Dungarees, Woman in Oversized Sweater, Woman in Puffer Jacket, Man in Hoodie, Man in Polo Shirt, Man with Backpack, Man in Flannel Shirt et Man in Shorts and Cap. Les modèles source possèdent les animations Idle, Walk et Run. Seul le choix de la scène par défaut a été explicité dans les fichiers GLB pour l’import dans Godot.

Le projet modifie à l’exécution les proportions, les couleurs et les matériaux. Le code ajoute une animation de visage, des gestes, des poses de saut et de réception et des accessoires pour les personnages. Raghed et les autres étudiants sont fictifs. Leurs noms, leurs apparences et leurs déplacements n’indiquent ni la présence ni la localisation de personnes réelles. Les auteurs des modèles ne cautionnent pas cette étude.

## Ressources du prototype

Les anciens fichiers woman.glb et man.glb proviennent de [Woman Casual](https://poly.pizza/m/jpKRgGDxhk) et [Man](https://poly.pizza/m/HMnuH5geEG) de Quaternius sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). La liste des animations a été réduite à la marche, à la course et au repos. Le [texte CC0](FSB_Godot/assets/people/CC0-1.0.txt) est inclus. Ces fichiers de référence ne sont plus utilisés par la scène principale.


# FSB Signal · Crédits audio

Le récit et les dialogues de Raghed sont originaux. Les personnages sont fictifs. Les voix françaises ont été synthétisées hors ligne avec Piper TTS 1.9.1 et les modèles publiés par [rhasspy / piper-voices](https://huggingface.co/rhasspy/piper-voices). Elles n’ont pas été enregistrées auprès d’étudiants de la FSB. Aucune participation des locuteurs des corpus au jeu n’est revendiquée.

Les fichiers livrés sont 89 voix et effets Ogg Vorbis à 22 050 Hz et deux pistes musicales stéréo à 24 000 Hz. Le jeu les lit localement sans reconnaissance vocale, microphone ni connexion Internet. Les enregistrements sources, les modèles et le moteur de synthèse ne sont pas embarqués.

## Sillage

Composition instrumentale originale pour le jeu. Les deux pistes synthétiques de 40 secondes, sillage et sillage_pulse, sont synchronisées à 96 battements par minute. Les percussions réagissent à la course. Aucune musique commerciale n’est utilisée.

## Raghed

Les 8 pistes dont le nom commence par `y_hero_` utilisent [fr_FR-siwis-medium](https://huggingface.co/rhasspy/piper-voices/blob/main/fr/fr_FR/siwis/medium/MODEL_CARD). Crédit du corpus « The SIWIS French Speech Synthesis Database, 2016 » à Junichi Yamagishi, Pierre-Edouard Honnet, Philip Garner et Alexandros Lazaridis, Centre for Speech Technology Research, University of Edinburgh, 2017. [Notice et DOI](https://doi.org/10.7488/ds/1705) · [Licence du corpus](https://datashare.ed.ac.uk/bitstreams/d7204860-2dc9-48e6-bb9a-604a3a49d9ce/download).

Les 8 pistes vocales de Raghed sont diffusées sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.fr). Le texte, la prononciation, le rythme et le mixage ont été adaptés pour FSB Signal.

## Étudiantes et étudiants

Les pistes `f_*.ogg` et `m_*.ogg` utilisent [fr_FR-upmc-medium](https://huggingface.co/rhasspy/piper-voices/blob/main/fr/fr_FR/upmc/medium/MODEL_CARD). Crédits des corpus de 2013 à l’Institut des systèmes intelligents et de robotique, Université Pierre et Marie Curie, MaryTTS, [Jessica Durand](https://github.com/marytts/upmc-jessica-data) et [Pierre Chauvin](https://github.com/marytts/upmc-pierre-data).

Ces 56 pistes et le fond de conversations `murmur.ogg` sont diffusés sous [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.fr). Les scènes ont été écrites pour le jeu, puis synthétisées, découpées, filtrées et équilibrées. Le fond de conversations superpose des répliques de passants avec des variations temporelles et un traitement stéréophonique. Les fiches des deux modèles indiquent une base commune de préentraînement Hi-Fi TTS, lectrice 92, Cori Samuel.

## Ambiances et gestes

Le vent, les véhicules lointains, la ventilation, les bruits de papier, les six appels d’oiseaux, les pas sur deux sols, les réceptions de saut et les deux signaux du testeur sont des créations sonores procédurales pour FSB Signal. Leurs bruits filtrés, enveloppes, résonances et oscillateurs ont été générés numériquement. Ils évoquent les espaces du campus, sans prétendre restituer une prise de son réelle à Zarzouna.

## Réutilisation

Pour réutiliser les pistes vocales, conserver ces crédits et les liens de licence, signaler les modifications et respecter le partage à l’identique des pistes concernées. Les licences indiquées pour les pistes ne définissent pas les droits sur les autres éléments du jeu.



# Façades du campus

Les façades suivent les emprises et hauteurs de la maquette. La position des baies et les seuils d’entrée reprennent les hypothèses de chaque niveau de `floors.json`. Menuiseries, matériaux, pots, couleurs, brise-soleil, équipements et signalétique sont des propositions graphiques à vérifier sur site. La vue intérieure des fenêtres est un effet de parallaxe, avec stores et reflets d’environnement.

## Matériaux

Les trois jeux de textures de Rob Tuytel sont diffusés par [Poly Haven](https://polyhaven.com/license) sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/).

| Préfixe | Source | Utilisation |
|---|---|---|
| `gres` | [White Sandstone Bricks](https://polyhaven.com/a/white_sandstone_bricks) | Soubassements, piliers et appuis |
| `bois` | [Fine Grained Wood](https://polyhaven.com/a/fine_grained_wood) | Portes et panneaux |
| `beton` | [Dirty Concrete](https://polyhaven.com/a/dirty_concrete) | Marches, seuils et patine des enduits |

Les sept fichiers JPEG 1K d’origine ont été contrôlés à partir des empreintes MD5 publiées par Poly Haven. Le suffixe `_normal` indique les normales OpenGL et `_rough` la rugosité. Les références de l’enduit et des toitures figurent dans [la fiche des matériaux](FSB_Godot/assets/materials/SOURCES.md).



# Matériaux du campus

Les six matériaux proviennent de [Poly Haven](https://polyhaven.com/license) et d’[ambientCG](https://docs.ambientcg.com/license/). Les deux bibliothèques les diffusent sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Les textures illustrent la maquette. La composition réelle des surfaces de la FSB reste à vérifier.

Les cartes JPEG du pavage, du sable et de l’asphalte mesurent 2 048 × 2 048 pixels, les autres 1 024 × 1 024 pixels. Ce sont les fichiers d’origine renommés. La largeur est celle de l’échantillon de référence, lorsqu’elle est documentée.

| Fichier | Matériau | Auteurs ou bibliothèque | Largeur | Cartes originales |
|---|---|---|---:|---|
| plaster.jpg | [White Stucco](https://polyhaven.com/a/white_stucco) | Amal Kumar | 2,00 m | [Couleur](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/white_stucco/white_stucco_diff_1k.jpg) · [Normales](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/white_stucco/white_stucco_nor_gl_1k.jpg) |
| roof.jpg | [Concrete025](https://ambientcg.com/a/Concrete025) | ambientCG | — | [Cartes 1K ZIP](https://ambientcg.com/get?file=Concrete025_1K-JPG.zip) |
| paving.jpg | [Square Concrete Pavers](https://polyhaven.com/a/square_concrete_pavers) | Amal Kumar | 1,80 m | [Couleur](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/square_concrete_pavers/square_concrete_pavers_diff_2k.jpg) · [Normales](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/square_concrete_pavers/square_concrete_pavers_nor_gl_2k.jpg) |
| soil.jpg | [Sandy Gravel](https://polyhaven.com/a/sandy_gravel) | Charlotte Baglioni | 2,10 m | [Couleur](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/sandy_gravel/sandy_gravel_diff_2k.jpg) · [Normales](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/sandy_gravel/sandy_gravel_nor_gl_2k.jpg) |
| grass.jpg | [Grass004](https://ambientcg.com/a/Grass004) | ambientCG | 1,40 m | [Cartes 1K ZIP](https://ambientcg.com/get?file=Grass004_1K-JPG.zip) |
| asphalt.jpg | [Clean Asphalt](https://polyhaven.com/a/clean_asphalt) | Dimitrios Savva | 2,10 m | [Couleur](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/clean_asphalt/clean_asphalt_diff_2k.jpg) · [Normales](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/clean_asphalt/clean_asphalt_nor_gl_2k.jpg) |

Pour chaque matériau, le fichier dont le nom se termine par `_normal.jpg` contient les normales OpenGL. Les huit fichiers de Poly Haven ont été contrôlés à partir des empreintes MD5 publiées dans [son API](https://polyhaven.com/our-api). Les deux archives téléchargées sur ambientCG ont passé le contrôle CRC.


# Végétation détaillée

Les cartes JPEG proviennent de [Poly Haven](https://polyhaven.com/license) sous [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Leur intégrité a été vérifiée avec les empreintes MD5 du catalogue. La géométrie, la position des rameaux, la répartition des herbes et les couleurs sont des illustrations procédurales. L’emploi de ces textures ne confirme pas la présence des espèces à la FSB.

| Préfixe | Ressource | Créateurs | Format | Fichiers |
|---|---|---|---|---|
| willow | [Bark Willow 02](https://polyhaven.com/a/bark_willow_02) | Charlotte Baglioni | 1K | [Couleur](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/bark_willow_02/bark_willow_02_diff_1k.jpg) · [Normales](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/bark_willow_02/bark_willow_02_nor_gl_1k.jpg) |
| palm | [Palm Tree Bark](https://polyhaven.com/a/palm_tree_bark) | Dimitrios Savva, Rico Cilliers | 1K | [Couleur](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/palm_tree_bark/palm_tree_bark_diff_1k.jpg) · [Normales](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/palm_tree_bark/palm_tree_bark_nor_gl_1k.jpg) |
| jacaranda | [Jacaranda Tree](https://polyhaven.com/a/jacaranda_tree) | Rob Tuytel, Rico Cilliers | 2K | [Couleur](https://dl.polyhaven.org/file/ph-assets/Models/jpg/2k/jacaranda_tree/jacaranda_tree_leaves_diff_2k.jpg) · [Alpha](https://dl.polyhaven.org/file/ph-assets/Models/jpg/2k/jacaranda_tree/jacaranda_tree_leaves_alpha_2k.jpg) |
| island | [Island Tree 01](https://polyhaven.com/a/island_tree_01) | Rob Tuytel, Rico Cilliers | 1K | [Couleur](https://dl.polyhaven.org/file/ph-assets/Models/jpg/1k/island_tree_01/island_tree_01_leaves_diff_1k.jpg) · [Alpha](https://dl.polyhaven.org/file/ph-assets/Models/jpg/1k/island_tree_01/island_tree_01_leaves_alpha_1k.jpg) |
| fir | [Fir Tree 01](https://polyhaven.com/a/fir_tree_01) | Rob Tuytel, Rico Cilliers | 1K | [Couleur](https://dl.polyhaven.org/file/ph-assets/Models/jpg/1k/fir_tree_01/fir_tree_01_twig_diff_1k.jpg) · [Alpha](https://dl.polyhaven.org/file/ph-assets/Models/jpg/1k/fir_tree_01/fir_tree_01_twig_alpha_1k.jpg) |
| bermuda | [Grass Bermuda 01](https://polyhaven.com/a/grass_bermuda_01) | Rico Cilliers | 1K | [Couleur](https://dl.polyhaven.org/file/ph-assets/Models/jpg/1k/grass_bermuda_01/grass_bermuda_01_diff_1k.jpg) · [Alpha](https://dl.polyhaven.org/file/ph-assets/Models/jpg/1k/grass_bermuda_01/grass_bermuda_01_alpha_1k.jpg) |

## Rugosité des sols

Les trois premières cartes de rugosité proviennent de Poly Haven. La dernière est issue de la bibliothèque [ambientCG](https://docs.ambientcg.com/license/), également sous CC0. Les [autres cartes de sol](FSB_Godot/assets/materials/SOURCES.md) accompagnent ces ressources.

- [paving_rough.jpg](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/square_concrete_pavers/square_concrete_pavers_rough_1k.jpg)
- [soil_rough.jpg](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/sandy_gravel/sandy_gravel_rough_1k.jpg)
- [asphalt_rough.jpg](https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/clean_asphalt/clean_asphalt_rough_1k.jpg)
- [grass_rough.jpg](https://ambientcg.com/get?file=Grass004_1K-JPG.zip)
