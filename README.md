# Raghed · Après les cours

Explore a reconstruction of the Faculté des Sciences de Bizerte in Zarzouna, Tunisia. Help Inès work out why her connection slows down in E012. Use the same access point identifiers in the game, the cabling schedules and the UniFi Design Center study.

[Windows release](https://github.com/FediMechergui/raghed-fsb-wifi/releases/tag/v1.1.0) · [Guide en français](Raghed_guide.md) · [Étude réseau](FSB_Etude/Configuration.md) · [Credits](Raghed_credits.md)

![Raghed in the opening sequence on the FSB campus](docs/images/Prologue.png)

## Quick start

Choose the portable `Raghed.exe` or the per-user installer `Raghed.msi`. Both include the Godot runtime. Use Windows x64 with a Vulkan-capable driver. The files are unsigned. The game runs offline with French dialogue and subtitles.

Press **T** by Inès, **M** to raise the meter, **J** for link details and **X** to record a reading. Start near AP06, then use **1** and **E** to enter building 15 and find E012. Use **F1** for help and **U** for portrait mode.

## Study boundaries

The 47 access points, three aligned floor plans and 69 connections form an educational design. Location, room assignments, cable runs, access-control policy and performance are modeled. No controller backup, production credentials or campus measurements are included. Godot runs its own model and never connects to the campus or to Design Center.

The [source project](FSB_Godot/project.godot) opens in Godot 4.8. Assets have individual terms recorded in the credits and source notices. No blanket license is granted for the repository.
