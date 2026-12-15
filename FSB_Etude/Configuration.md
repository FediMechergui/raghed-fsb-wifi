# FSB · Configuration proposée du pilote Wi-Fi

Faculté des sciences de Bizerte, Zarzouna · 15 décembre 2026

**Pour la simulation et la recette sur banc.** Le scénario relie 39 U6 Pro, à raison d’un par plateau, et les 8 U6 Mesh de la variante extérieure B. Les quatre positions comparatives du bâtiment 15 sont exclues. Les fichiers décrivent des choix d’étude. Aucune adresse, baie, entrée de câble ou autorisation d’émission n’a été vérifiée sur place. Ce dossier ne contient aucun identifiant d’accès, aucune sauvegarde UniFi Network et aucun fichier d’import de configuration.

**Décision proposée.** Valider d’abord un tronçon complet de la bibliothèque au bâtiment 12 et à AP07. Ce départ cumule un passage près du terrain sportif T2 et le canal cuivre le plus long du projet. Étendre l’essai aux amphithéâtres après une mesure de charge. Le pilote à cœur unique ne démontre ni la haute disponibilité ni la capacité finale du campus.

## État de la maquette enregistrée

[Plan du RDC](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/36dcf5b4-3b1a-431b-8fde-53dc11b79a24) · [Topologie](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/topology) · [Ports](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/ports) · [Table de correspondance](Reperes_UniFi.csv) · [Étude PDF](FSB_Pilote.pdf)

Le projet distinct **FSB - Campus 47 AP - Etude** comprend 70 équipements et 69 interconnexions logiques. Les noms, les hauteurs, les ports et les deux profils radio des 47 AP ont été vérifiés dans l’éditeur. Les canaux et niveaux de puissance de chaque appareil ont été contrôlés à la saisie. Une réouverture a confirmé les 47 repères de connexion. Six profils relus après rechargement correspondaient aux valeurs saisies.

**En dehors de Design Center** — La carte locale contient les tracés, longueurs et réserves estimés. L’adressage, les VLAN, les SSID et les règles d’accès ci-dessous constituent une proposition pour UniFi Network. Aucun paramètre n’a été appliqué à une infrastructure en service.

## Lire les plans et les métrés

[Plan numéroté en SVG](Plan_cablage.svg) · [Version PNG](Plan_cablage.png) · [Bâtiments](Batiments.csv) · [Espaces](Espaces.csv) · [Surfaces](Surfaces.csv)

L’échelle du plan est de 1/1 000 sur A2 imprimé à 100 %. La barre de 50 m doit mesurer 50 mm. L’emprise du site couvre environ **64 376 m²**, dont **18 459 m² bâtis**. Le cumul de planchers bruts est estimé à **34 689 m²** sur 39 plateaux. Les aires de végétation, places et allées peuvent se recouper. Leurs surfaces ne s’additionnent pas pour former le campus.

Les contours des 21 bâtiments proviennent d’[OpenStreetMap, site 256592032](https://www.openstreetmap.org/way/256592032), © contributeurs OpenStreetMap sous [ODbL](https://www.openstreetmap.org/copyright). Les hauteurs sont des valeurs du modèle de campus, éclairées par [Open Buildings 2.5D Temporal](https://sites.research.google/gr/open-buildings/temporal/), millésime 2023. Les longueurs et largeurs correspondent au plus petit rectangle orienté englobant chaque polygone. L’aire et le périmètre suivent le polygone réel du modèle, y compris ses retraits. Les planchers reprennent la même emprise à chaque étage.

Les 345 espaces sont des subdivisions hypothétiques, sans épaisseur de paroi. Les liens d’emploi du temps documentent 126 codes et leur usage possible. Ils ne permettent pas de localiser les salles. Le repère d’une pièce est un point intérieur. Les hauteurs de plancher à plancher ne représentent pas la hauteur libre. Les décimales servent au recalcul et ne traduisent pas une précision de relevé.

## Architecture de la variante à 47 AP

[Baies et ports d’accès](Baies.csv) · [Ports du cœur](Coeur.csv) · [Matériel indicatif](Materiel.csv)

- Dans **MDF-09**, la passerelle [UDM-Pro](https://dl.ui.com/qsg/UDM-Pro/UDM-Pro_FR.html) **GW-09 (A)** rejoint **AGG-09 (B)** par le câble DAC-28 de 1 m, du port LAN SFP+ 11 au port SFP+ 1 du cœur. L’entrée WAN par défaut de la maquette UniFi est le **port RJ45 9 à 1 Gb/s**. L’amont opérateur reste à identifier, hors métrés.
- Le [USW-Pro-Aggregation](https://techspecs.ui.com/unifi/switching/usw-pro-aggregation) propose 28 ports SFP+ et quatre SFP28. Les ports **2 à 22** rejoignent chacun le port 9 d’un commutateur d’accès SW-01 à SW-21, dans cet ordre. Les lettres **C à W** suivent ce même ordre sur la vue des ports UniFi. Le port 10 rejoint SW-09 (K) par DAC-09. Les 20 autres départs d’accès sont optiques. Les ports 23 à 28 et 29 à 32 restent libres. Les repères de câbles DAC-28 et DAC-09 ont été conservés pour la traçabilité. Pour les ports, se reporter à Coeur.csv.
- Chaque **SW-xx** est un [USW-Pro-8-PoE](https://techspecs.ui.com/unifi/switching/usw-pro-8-poe) sur tablette. Le [port 9](https://cdn.ecomm.ui.com/products/37c8c814-f786-4f8a-ac58-96525f22e029/d4a21d75-7b98-43d5-9868-36cab2ba8161.png) est la montée SFP+. Les ports cuivre 1 à 3 correspondent au RDC et aux deux étages lorsqu’ils existent. Le 4 dessert le point extérieur affecté. Réserver le 10 à une future seconde liaison.
- Les références [U6 Pro](https://techspecs.ui.com/unifi/wifi/u6-pro) et [U6 Mesh](https://techspecs.ui.com/unifi/wifi/u6-mesh) indiquent chacune 13 W au maximum. Les 47 AP représentent 611 W aux appareils. L’étude provisionne 15,4 W par port, soit 723,8 W en sortie PoE pour le campus et au plus 61,6 W dans une baie de quatre AP sur 120 W disponibles. Contrôler la classe et le courant réels au démarrage collectif. Un budget conservateur de 30 W par port occuperait les 120 W de ces baies. Ajouter la consommation des équipements actifs et les pertes pour dimensionner les onduleurs à 15–30 minutes.
- Les U6 Mesh sont spécifiés IPX5. Si l’objectif IP67 du rapport est retenu pour l’exposition réelle, sélectionner et resimuler un matériel conforme avant achat.

## Comment les longueurs sont calculées

[Liaisons](Liaisons.csv) · [Sommets UTM](Sommets.csv) · [Polylignes 3D](Cables.json)

Les 69 références regroupent **47 départs cuivre**, **20 départs OS2** et **2 DAC**. Une liaison inclut ses terminaisons et cordons dans la colonne « Canal ». La longueur fixe exclut les cordons. Les chemins partagés ne constituent pas des épissures en cascade.

| Poste | Support fixe avec réserve | Cordons supplémentaires |
|---|---:|---:|
| 39 intérieurs | 764,4 m | 156 m |
| 8 extérieurs | 382,9 m | 40 m |
| 20 fibres à quatre brins | 3 182,8 m de câble | 80 m |
| 2 DAC locaux | 2 m | 0 m |

Les axes enterrés suivent une grille de 1 m orientée sur les bâtiments. La recherche pénalise les changements de direction et les traversées de végétation, favorise les allées supposées et contourne les autres bâtiments, les deux terrains et les arbres modélisés. L’intérieur suit des tronçons orthogonaux entre la baie et la projection de l’AP, en privilégiant le couloir. La montée est supposée dans une gaine près de la baie. Il faut réserver un espace ventilé et fermé distinct des activités de la pièce indiquée. La pièce désigne le secteur où rechercher ce local.

Le tracé extérieur commun représente **environ 1 526 m d’axes** après déduction des superpositions exactes. Ce chiffre ne donne ni le linéaire des tranchées à ouvrir ni celui des fourreaux. Les réseaux enterrés existants, les racines, les chambres de tirage, les pentes et les traversées de voirie restent à relever. La cote −0,60 m est une hypothèse graphique, sans valeur de prescription de pose. Les réservations de façade et les cheminements intérieurs nécessitent un contrôle structurel et coupe-feu.

- Sommets en mètres UTM 32N, EPSG:32632. Dans le JSON, les triplets sont ordonnés x, y, z. Est = 578100 + x, Nord = 4124870 − z, y = cote relative au sol plat. Départ du switch à 1,25 m, agrégation à 1,50 m, passerelle à 1,70 m. Chemin de câble à 2,60 m du plancher, AP intérieur à 2 m et extérieur à 3 m. Ces hauteurs reprennent le scénario pour comparaison.
- Longueur géométrique = projection horizontale + somme des montées et descentes. Le cuivre ajoute 10 % et 3 m par lien. La fibre ajoute 5 % et 5 m à chaque extrémité. Les longueurs fixes sont arrondies au décimètre supérieur. Les DAC sont des cordons préfabriqués [UACC-DAC-SFP10](https://techspecs.ui.com/unifi/accessories/10gbps-direct-attach-cable) de 1 m. Le champ JSON `length` comprend la réserve et `channel` ajoute les cordons.
- **CU-46**, de SW-12 à AP07, atteint 81,4 m fixes et 86,4 m avec cordons. Il reste 8,6 m sur la cible fixe de 90 m. Contrôler séparément les limites de [90 m fixes et 100 m en canal](https://www.flukenetworks.com/blog/cabling-chronicles/channel-permanent-link-patch-cords-mptl-e2e-oh-my), les connexions, la température et les résultats de certification. Si une contrainte impose un détour excessif, rapprocher le point de distribution ou étudier une déportation optique alimentée localement.
- Chaque liaison OS2 utilise deux brins et en réserve deux dans le même câble. La paire [UACC-OM-SM-10G-D](https://techspecs.ui.com/unifi/accessories/uacc-om-sm-10g-d) fonctionne sur connecteurs duplex LC/UPC à 1 310 nm. Prévoir le croisement émission/réception, un tiroir à chaque extrémité et deux jarretières de 2 m. Vérifier le bilan d’atténuation et les mesures optiques même sur ces distances courtes. [Compatibilité des modules et DAC](https://help.ui.com/hc/en-us/articles/212561258-SFP-Modules-and-DAC-Cables).
- Pour les liaisons extérieures, prévoir des conduits dédiés, du câble cuivre plein adapté aux milieux humides et deux protections Ethernet par départ à étudier, côté bâtiment et côté support. Vérifier avec un spécialiste les liaisons équipotentielles, le risque foudre, la mise à la terre, les raccords et la tenue du canal complet. [Référence ETH-SP-G2](https://techspecs.ui.com/uisp/accessory-tech/ethernet-surge-protector). Le lot de matériel exclut génie civil, énergie amont, abonnements, licences, services externes et variantes de secours.


## Réseaux, profils et contrôle d’accès

[Adressage et baux](VLAN.csv) · [Profils par port](Profils.csv) · [Réglages par AP](AP.csv)

Le plan proposé conserve les plages IPv4, durées DHCP et noms de réseaux du [rapport d’avancement, pages 4, 5 et 7](../Rapport_avancement_WiFi_FSB_actualise.pdf). Vérifier tout chevauchement avec le réseau universitaire et les VPN avant raccordement. Le fonctionnement de cette variante diffère du modèle initial à deux cœurs et contrôleurs CAPWAP.

1. **Routage.** GW-09 héberge UniFi Network, les interfaces des VLAN, le DHCP local et le relais DNS des clients. Utiliser la première adresse disponible de chaque réseau comme passerelle et serveur DNS proposé. Les deux suivantes sont réservées à une éventuelle évolution redondante. Aucun VRRP, relais DHCP externe ou double cœur n’est actif dans ce pilote. Réserver le VLAN 100 aux services fixes. Si le DHCP migre vers ce VLAN, valider les relais puis désactiver les étendues concurrentes.
2. **Gestion.** Le VLAN 99 utilise 192.168.36.0/24. GW-09 prend .1, AGG-09 prend .4, les SW-01 à SW-21 prennent .11 à .31 et les AP prennent .51 à .97 dans l’ordre CU-01 à CU-47. Réserver les adresses fixes hors de la plage .180–.254. Confirmer les identités et numéros de série avant adoption. Préparer la gestion et la reprise sur un banc isolé.
3. **Brassage logique.** Dans cette variante, les AP envoient le trafic utilisateur balisé vers les commutateurs. Le VLAN de gestion 99 reste non balisé sur les ports AP et les liaisons entre commutateurs. Le VLAN natif doit correspondre aux deux bouts. Un port AP accepte uniquement 10, 20, 40, 50 et le VLAN étudiant de son profil. Chaque montée regroupe les VLAN nécessaires à ses AP. Le lien au cœur porte aussi le VLAN 100 vers SW-09. Maintenir les ports libres hors service. Contrôler la gestion avant tout changement de VLAN natif. [Règles UniFi de balisage](https://help.ui.com/hc/en-us/articles/26136855808919-Switch-Port-VLAN-Assignment-Trunk-Access-Ports).
4. **Accès.** Appliquer un refus inter-VLAN par défaut. Autoriser les retours de connexions établies, puis les flux indispensables vers DHCP, DNS, la synchronisation horaire et les applications explicitement approuvées. Interdire l’interface de gestion aux réseaux utilisateurs. L’accès aux équipements est réservé aux postes d’exploitation autorisés avec authentification multifacteur. Limiter les services exposés sur la passerelle. Reproduire les restrictions en IPv6 avant son ouverture.

| SSID proposé | VLAN | Bandes simulées | Accès |
|---|---|---|---|
| FSB-Admin | 10 | 5 GHz | 802.1X, groupe administration, applications de gestion universitaire uniquement |
| FSB-Staff | 20 | 5 GHz | 802.1X, groupe enseignants, ressources pédagogiques et Internet |
| FSB-Etudiants | 31 à 39 | 2,4 et 5 GHz | 802.1X, services pédagogiques autorisés et Internet |
| FSB-Guest | 40 | 2,4 et 5 GHz | Portail captif, clients isolés, Internet seul, plafond proposé de 5 Mb/s par client |
| FSB-IoT | 50 | 2,4 GHz | Clés individuelles par objet si compatible, accès aux seuls services requis, sinon accès désactivé |

Pour les trois profils Enterprise, préférer une authentification par certificat EAP-TLS avec validation du certificat serveur et WPA3 Enterprise lorsque le parc le permet. Tester la compatibilité WPA2 Enterprise si nécessaire. Un profil RADIUS doit vérifier l’appartenance au groupe et le SSID demandé avant acceptation. Refuser tout profil inconnu. Ne pas autoriser une affectation de VLAN qui contredit le profil du port. L’autorité de certification et le service d’identité sont des prérequis à valider avec la FSB. Le port 5 de SW-09 est prévu uniquement comme option d’extension pour un serveur sur le VLAN 100, hors liaisons et quantités actuelles. Il reste désactivé. [RADIUS dans UniFi](https://help.ui.com/hc/en-us/articles/360015268353-Configuring-a-RADIUS-Server-in-UniFi) · [Affectation de réseaux](https://help.ui.com/hc/en-us/articles/29887064407319-Using-PPSK-RADIUS-for-Multiple-VLANs-On-an-SSID-in-UniFi-Network).

Associer les invités à la zone Hotspot. Avant authentification, limiter les flux aux services de connexion et au portail. Après validation, bloquer les destinations internes, y compris les sous-réseaux de gestion, et isoler les clients sur le même AP et entre AP avec les contrôles de niveau 2 appropriés. Vérifier l’isolation d’un étage à l’autre. [Portail UniFi](https://help.ui.com/hc/en-us/articles/115000166827-UniFi-Hotspots-and-Captive-Portals) · [Isolation des réseaux et des clients](https://help.ui.com/hc/en-us/articles/18965560820247-Implementing-Network-and-Client-Isolation-in-UniFi).

## Affectation des AP et essai radio

Les profils RAD-31 à RAD-39 désignent neuf groupes d’AP disjoints. Chaque AP diffuse une seule version de FSB-Etudiants avec le VLAN indiqué dans AP.csv. Vérifier sur banc le paramétrage d’un nom identique sur plusieurs groupes disjoints. Si la version du contrôleur l’empêche, étudier une affectation RADIUS fondée sur le groupe de l’AP et l’identité du client. Un passage entre deux VLAN peut changer l’adresse et interrompre les sessions.

Les regroupements D1 à D6 du rapport sont fonctionnels. Les correspondances de bâtiments restent hypothétiques. On distingue notamment la bibliothèque du 09, les extérieurs B et le RDC du 16 pour les VLAN 37, 38 et 39. L’étage du 16 passe dans le groupe recherche 33. Le suffixe d’un ancien nom automatique dans Design Center ne détermine pas le commutateur retenu. AP.csv et Liaisons.csv font foi pour la variante B.

Limiter la diffusion à trois SSID sur 2,4 GHz et quatre sur 5 GHz dans le scénario complet. Désactiver le maillage sans fil pour tester les montées filaires. Couper les SSID inutiles par zone après inventaire. [Limites de diffusion par radio](https://help.ui.com/hc/en-us/articles/15320966415127-Broadcasting-Multiple-WiFi-SSIDs).

**Les canaux sont des valeurs de simulation.** Le calcul répartit 1, 6 et 11 en 2,4 GHz et 36, 40, 44 et 48 en 5 GHz, à 20 MHz. Une pénalité inversement proportionnelle au carré de la distance 3D évite de réutiliser le même canal entre niveaux du même bâtiment. Cet algorithme ignore les voisins réels et l’occupation du spectre. Les puissances « faible » et « moyenne » sont des points de départ, sans valeur de PIRE garantie.

Avant toute émission, valider le profil pays Tunisie, l’homologation des références, les bandes, les puissances et les obligations locales auprès de l’[Agence nationale des fréquences](https://www.anf.tn/fr/faq). **Garder les radios extérieures hors émission en attendant cette validation.** Les valeurs du modèle extérieur ne valent pas autorisation d’utiliser les canaux d’intérieur dehors. Après confirmation, refaire le plan à partir des canaux disponibles et des mesures de bruit, puis comparer le 20 MHz et le 40 MHz dans les zones peu denses.

## Dimensionnement et variante de capacité

Le rapport envisageait 113 AP, 28 commutateurs d’accès, six distributions et une architecture redondante. Le pilote chiffre 47 positions et 21 commutateurs. Il ne remplace pas le dimensionnement à partir des effectifs et des plans confirmés. Un point d’accès par plateau est particulièrement insuffisant comme preuve de capacité pour les amphis et les longues ailes.

- **Pointe.** 2 768 appareils à 5 Mb/s représentent 13,84 Gb/s, puis environ 18 Gb/s avec 30 % de croissance. Distinguer le trafic local du trafic qui traverse réellement la passerelle et l’opérateur. Le lien LAN unique DAC-28, entre B1 et A11, plafonne à 10 Gb/s nominaux. Le WAN par défaut A9 à 1 Gb/s permettrait au mieux 200 clients à 5 Mb/s vers Internet avant surcoûts. Les [spécifications UDM-Pro](https://techspecs.ui.com/unifi/cloud-gateways/udm-pro) annoncent 3,5 Gb/s avec IDS/IPS. La marge du pilote ne permet pas de garantir la pointe.
- **Option de production, hors devis.** Étudier une montée à 25 Gb/s sur SFP28, des cœurs redondants et deux pare-feu actif/secours dimensionnés chacun pour la totalité du trafic inspecté. Premier essai possible sur le port 29 de l’agrégateur, avec commutation et optiques adaptées. Une paire de [FortiGate 2600F](https://www.fortinet.com/content/dam/fortinet/assets/data-sheets/fortigate-2600f-series.pdf) constitue un exemple à comparer. Le fabricant annonce 25 Gb/s en protection contre les menaces selon son protocole. Tester le trafic universitaire, l’inspection TLS, la latence et la bascule avant choix. Héberger UniFi Network séparément si GW-09 est remplacée. Adapter aussi le contrat opérateur si le trafic sortant l’exige.
- **Continuité.** Prévoir deux chemins physiques indépendants, une seconde liaison fibre depuis le port 10 de chaque SW et deux domaines d’alimentation. Les deux fibres de réserve du même câble ne protègent pas d’une coupure de fourreau. Valider la prévention des boucles et la convergence des liens redondants sur banc. Ne pas agréger deux commutateurs indépendants sans prise en charge vérifiée.
- **Adresses.** Chaque /22 étudiant fournit 1 013 baux. La pointe théorique de 1 062 sur le VLAN 31 demanderait 49 baux de plus. Revoir la séparation des amphis D et E. Le VLAN 39 pourrait nécessiter 192.168.48.0/21 si cette plage reste libre. Le VLAN 40 limite les invités à 117 baux. Pour 130 invités simultanés, réserver un nouveau /24 libre sans recouvrir le VLAN 50.

## Recette avant extension

| Essai | Résultat à consigner |
|---|---|
| Relevé sur place | Dimensions par aile, altitude des planchers, emplacements de baies, cheminements accessibles, état des terrains et longueurs utiles |
| Cuivre et fibre | Certification Cat. 6A de chaque lien et du canal avec ses accessoires, repérage des brins, polarité, pertes mesurées dans les deux sens, synchronisation 1G et 10G |
| Alimentation | Charge au démarrage simultané, autonomie sur coupure, température des coffrets et disponibilité après retour du courant |
| VLAN et identité | Adresse, masque, bail, résolution DNS et droits depuis chaque groupe. Vérifier les refus intergroupes, l’isolation entre invités et l’impossibilité d’atteindre la gestion |
| Radio | Mesurer du côté client dans chaque salle, aux extrémités, aux escaliers et dans les cours aux heures pleines. Cibles du rapport de −67 dBm ou mieux, SNR de 25 dB ou plus et 5 Mb/s par appareil actif |
| Roaming et charge | Tracer les interruptions lors des changements d’AP, d’étage et de VLAN. Relever latence, pertes, occupation, réémissions, utilisation PoE et débit du lien cœur-passerelle |
| Reprise | Sauvegarder et tester une restauration sur banc. Documenter le périmètre interrompu par une panne du cœur, de la passerelle ou d’une fibre. Tester séparément la variante redondante |

Les tableaux utilisent le séparateur point-virgule, l’encodage UTF-8 et le point décimal. Les liens vers les fiches techniques et la documentation ont été consultés le 15 décembre 2026.

