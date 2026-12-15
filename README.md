# Raghed · Après les cours

Explore a reconstruction of the Faculté des Sciences de Bizerte in Zarzouna, Tunisia. Help Inès work out why her connection slows down in E012. Use the same access point identifiers in the game, the cabling schedules and the UniFi Design Center study.

[Download v1.1.0](https://github.com/FediMechergui/raghed-fsb-wifi/releases/tag/v1.1.0) · [All documentation (ZIP)](https://github.com/FediMechergui/raghed-fsb-wifi/releases/download/v1.1.0/Raghed_FSB_Documentation.zip) · [UniFi setup](docs/unifi-setup.md) · [Game tutorial](docs/game-tutorial.md) · [Guide en français](Raghed_guide.md)

![Raghed in the opening sequence on the FSB campus](docs/images/Prologue.png)

## Quick start

Choose the portable `Raghed.exe` or the per-user installer `Raghed.msi`. Both include the Godot runtime. Use Windows x64 with a Vulkan-capable driver. The files are unsigned. The game runs offline with French dialogue and subtitles.

**If the game closes before Raghed appears**, [download the Windows x64 compatibility edition](https://github.com/FediMechergui/raghed-fsb-wifi/releases/download/v1.1.0/Raghed_Compat.zip). Extract the ZIP and open `Raghed_Compat.exe`. It starts in a 960 × 600 window using OpenGL with lighter effects. The ZIP includes a [Direct3D 11 fallback](docs/game-tutorial.md#if-the-game-closes-during-launch) and a French troubleshooting guide. Both editions use the same saved game.

Press **T** by Inès, **M** to raise the meter, **J** for link details and **X** to record a reading. Start near AP06, then use **1** and **E** to enter building 15 and find E012. Use **F1** for help and **U** for portrait mode.

## Find what you need

| I want to… | Start here |
|---|---|
| Follow the investigation or learn the controls | [Illustrated game tutorial](docs/game-tutorial.md) · [Solve E012](docs/game-tutorial.md#solve-the-e012-case) |
| Open the design, align three floors and check coverage | [UniFi Design Center setup](docs/unifi-setup.md) · [Ground floor in Design Center](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/36dcf5b4-3b1a-431b-8fde-53dc11b79a24) |
| Find an AP and its cable or switch port | [47-AP directory](docs/access-points.md) · [Cabling plan](FSB_Etude/Plan_cablage.svg) · [Patch list](FSB_Etude/Liaisons.csv) |
| Understand the proposed VLANs, SSIDs and port policies | [Isolated lab walkthrough](docs/unifi-setup.md#7-translate-the-proposal-into-a-lab) · [Configuration en français](FSB_Etude/Configuration.md) |
| Reproduce the radio calculations or test different loads | [Simulation and experiments](docs/simulation.md) · [Blank measurement worksheet](docs/measurement-template.csv) |
| Look up a room or building | [Interior atlas](FSB_Atlas_interieurs.pdf) · [Room index](FSB_UniFi/Index_salles.csv) · [Scale checks](FSB_Etude/Mesures.md) |
| Build, test or adapt the project | [Developer instructions](docs/development.md) · [Third-party credits](Raghed_credits.md) · [Release checksums](Raghed_SHA256.txt) |

## Offline documentation

Extract the [complete documentation ZIP](https://github.com/FediMechergui/raghed-fsb-wifi/releases/download/v1.1.0/Raghed_FSB_Documentation.zip) and open **START.html**. It includes both illustrated guides, the game walkthrough, an interactive campus map, the room atlas, cabling and port schedules, the radio model and developer instructions. In the map, search for **SW-15** to see all three radios that share the switch.

[UniFi design PDF](https://github.com/FediMechergui/raghed-fsb-wifi/releases/download/v1.1.0/FSB_UniFi_Design_Guide.pdf) · [UniFi-only documentation ZIP](https://github.com/FediMechergui/raghed-fsb-wifi/releases/download/v1.1.0/FSB_UniFi_Documentation.zip) · [Game and network field guide](docs/Raghed_Field_Guide.pdf)

The [release](https://github.com/FediMechergui/raghed-fsb-wifi/releases/tag/v1.1.0) also includes the portable game, installer and checksums. For the full tagged repository choose **Source code (zip)**. For the game source and development helpers alone choose **Raghed_Godot.zip**.

## One investigation, two access points

![A comparison of simulated courtyard and classroom readings in the case notebook](docs/images/Case.png)

In the reference run, AP06 in the courtyard and IN-15-0 in the classroom serve different parts of the campus. Both connect to switch Q. Compare the received power with the per-user Internet share before deciding where to add another radio.

**For a design review**, open the 47-AP project with an authorized UniFi account. The older experiments in [FSB_UniFi](FSB_UniFi/Guide_UniFi.md) provide comparison views and the original drawings. Use the [consolidated study](docs/unifi-setup.md) as the baseline. The game and downloaded documentation work independently of that account.

## Study boundaries

The 47 access points, three aligned floor plans and 69 connections form an educational design. Location, room assignments, cable runs, access-control policy and performance are modeled. No controller backup, production credentials or campus measurements are included. Godot runs its own model and never connects to the campus or to Design Center.

The [source project](FSB_Godot/project.godot) opens in Godot 4.8. Assets have individual terms recorded in the credits and source notices. No blanket license is granted for the repository.

Campus geography includes © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) under ODbL 1.0, modeled heights informed by [Google Open Buildings](https://sites.research.google/gr/open-buildings/temporal/) and modified Copernicus Sentinel-2 data. [Data provenance](FSB_Godot/LISEZMOI.md) · [Godot notices](FSB_Godot/LICENCES_GODOT.txt).
