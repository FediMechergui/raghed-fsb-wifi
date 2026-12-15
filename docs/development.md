# Build and verify Raghed 1.1

[Overview](../README.md) · [Player guide](game-tutorial.md) · [Study checks](unifi-setup.md#9-record-and-verify-changes) · [Simulation model](simulation.md)

## Get a working copy

For the complete project, use the source archive attached automatically to the GitHub tag or clone the repository using an account that has access.

```sh
git clone https://github.com/FediMechergui/raghed-fsb-wifi.git
cd raghed-fsb-wifi
git switch --detach v1.1.0
```

Create a branch before editing. The following commands assume a checkout root containing `FSB_Godot`, `FSB_Etude`, `FSB_UniFi`, `docs`, `tools` and `work`. The release’s separate `Raghed_Godot.zip` contains the original standalone game tree and authoring helpers. Use the full checkout for the updated helper paths and cross-file study checks.

1. Open the project manager in Godot **4.8 stable**. Import [project.godot](../FSB_Godot/project.godot) and let asset import finish. The first run builds a local `.godot` cache.
2. Open [main.tscn](../FSB_Godot/main.tscn). The scene initially has a small root because [main.gd](../FSB_Godot/src/main.gd) builds the campus when you run it. Use **F5** in the editor. In the game window, **F5** toggles the timed run.
3. Check for Raghed’s prologue, the gold mission objective and the outdoor minimap. Press **U** and rotate the portrait. Return with **U** and talk to Inès using **T**. [The walkthrough](game-tutorial.md) covers the two measurements.
4. Keep personal measurements, photos and saves out of version control. The Windows build uses `%APPDATA%\FSB Signal`. An existing save can make the starting objective differ.

## Source map

| Change | Start with |
|---|---|
| Story, prompts, camera and portraits | [story.gd](../FSB_Godot/src/story.gd), [journal.gd](../FSB_Godot/src/journal.gd), [cinema.gd](../FSB_Godot/src/cinema.gd) |
| Characters, faces, hair and audio | [people.gd](../FSB_Godot/src/people.gd), [visage.gd](../FSB_Godot/src/visage.gd), [salon.gd](../FSB_Godot/src/salon.gd), [soundscape.gd](../FSB_Godot/src/soundscape.gd) |
| Outdoor walk, floor transitions and interior geometry | [walk.gd](../FSB_Godot/src/walk.gd), [indoor_walk.gd](../FSB_Godot/src/indoor_walk.gd), [explorer.gd](../FSB_Godot/src/explorer.gd), [floors.json](../FSB_Godot/data/floors.json) |
| Handheld network simulation | [network.gd](../FSB_Godot/src/network.gd), [field.gd](../FSB_Godot/src/field.gd), [profiles.json](../FSB_Godot/data/profiles.json), [providers.json](../FSB_Godot/data/providers.json) |
| Maps, radio overlays and cables | [radio.gd](../FSB_Godot/src/radio.gd), [indoor_signal.gd](../FSB_Godot/src/indoor_signal.gd), [waves.gd](../FSB_Godot/src/waves.gd), [cables.gd](../FSB_Godot/src/cables.gd) |

## Verify data without a GPU

Run `python tools/verify_study.py` from the root using Python 3.10 or later. The [validator](../tools/verify_study.py) uses the standard library and fails on inconsistent inventory, duplicate AP or port records, addressing problems, missing tags and stale directory rows. A successful run does not assert that the hardware is installed. The [simulation guide](simulation.md) has additional calculations for the binary grids.

When editing an AP location, change its target coordinates in the appropriate schedule and JSON inputs, check the affected cable endpoints and lengths, update the port cross-reference if the device moved to another switch, then regenerate the directory. Changes in the cloud do not automatically enter Git. Keep files from each variant together and compare the diff before committing.

## Export on Windows

Install matching 4.8 export templates for a build machine. The player needs only the compiled game and compatible graphics drivers. The PowerShell example assumes the Godot console executable is available as `godot`. Substitute its full path if needed.

```powershell
$godot = (Get-Command godot).Source
$project = (Resolve-Path FSB_Godot).Path
$destination = (New-Item -ItemType Directory -Force outputs).FullName
& $godot --headless --path $project --import
if ($LASTEXITCODE -ne 0) { throw 'Asset import failed' }
& $godot --headless --path $project --export-release "Windows Desktop" "$destination\Raghed.exe"
if ($LASTEXITCODE -ne 0) { throw 'Windows export failed' }
Get-FileHash -Algorithm SHA256 -LiteralPath "$destination\Raghed.exe"
```

The [export preset](../FSB_Godot/export_presets.cfg) embeds the pack. Keep its JSON, BIN and CSV filters so the runtime can load its raw tables. To build an optional MSI, use **64-bit CPython 3.12 on Windows** and run `py -3.12 work/installer/raghed_msi.py --verify`. The [installer builder](../work/installer/raghed_msi.py) compares a Windows Installer administrative extraction with the executable. It does not perform a normal installation. Increment the three-part `--version` when distributing a later build. Published [SHA-256 values](../Raghed_SHA256.txt) apply to the exact downloadable files. Local builds can have different hashes.

## Build the Windows compatibility edition

The optional [compatibility ZIP](https://github.com/FediMechergui/raghed-fsb-wifi/releases/download/v1.1.0/Raghed_Compat.zip) was published after the original v1.1.0 tag. Use [build_compat.py](../tools/build_compat.py) from the default branch with the v1.1.0 game sources. The same script is included under `Source` in the compatibility ZIP. With Python 3.12, run the following command at the repository root on the default branch.

```sh
python tools/build_compat.py FSB_Godot outputs/FSB_Compat
```

Use a new destination each time. The script copies the project, selects the Compatibility renderer before startup, reduces the terrain mask and texture sizes, and adds a loading screen and startup logging. Import `outputs/FSB_Compat/project.godot` with Godot 4.8 stable. Export the **Windows Desktop** release preset with the matching templates to `outputs/Raghed_Compat.exe`. The executable includes its game pack and engine.

Launch normally for OpenGL. Pass `--rendering-driver opengl3_angle` for Direct3D 11 or `--audio-driver Dummy` to test a launch without sound. The [troubleshooting guide](game-tutorial.md#if-the-game-closes-during-launch) lists the startup log and launcher names.

The SHA-256 of the published `Raghed_Compat.zip` is `96aac020d9e5fedc5159f36d38674bfece75705ace4236d1f859ca74db629c7d`. The executable checksum is inside the ZIP in `Notices/SHA256.txt`.

## Exercise the exported game

Run in a graphics-capable desktop session with a separate capture directory. The automated route opens a game window and writes screenshots. It takes longer than an ordinary launch. Use a fresh folder to avoid mixing old and new captures.

```powershell
$env:FSB_CAPTURE_DIR = (New-Item -ItemType Directory -Path ("outputs/qa-" + (Get-Date -Format yyyyMMdd-HHmmss))).FullName
$run = Start-Process -FilePath "$PWD/outputs/Raghed.exe" -ArgumentList @(
    '--resolution','1600x1000','--audio-driver','Dummy',
    '--log-file',('"' + $env:FSB_CAPTURE_DIR + '/game.log"'),
    '--','--episode','--cast','--intro','--all-floors'
) -PassThru -Wait
$run.ExitCode
Select-String -Path "$env:FSB_CAPTURE_DIR/game.log" -Pattern 'ERROR|CAST COMPLETE|STORY FINISH|ROUTE FINISH|AUDIO true|Tous les niveaux'
```

The reference run exited with code 0 and included `CAST COMPLETE`, `STORY FINISH 4`, `ROUTE FINISH -1`, `AUDIO true` and `Tous les niveaux contrôlés.` Inspect the prologue, classroom and diagnosis captures, and check for script errors. A dummy audio driver checks loading only. Listen to dialogue and music during an ordinary playthrough. Screenshot timings are unsuitable for benchmarking.

## Optional asset regeneration

The game already contains the assets it needs. These scripts replace generated files. Run them on an editing branch after saving any hand-authored changes.

- [precompute.py](../FSB_Godot/tools/precompute.py) rebuilds the outdoor grid using NumPy and Shapely 2. Run it once with no option for A and once with `--alt` for B. Review the grid and survey CSV changes together.
- [floors.py](../FSB_Godot/tools/floors.py) regenerates hypothetical floors from local data with Shapely 2. It can overwrite manual room changes.
- [faces.py](../work/sim/faces.py) uses NumPy, SciPy and supplied landmarks to reconstruct ten meshes. [measure_faces.py](../work/sim/measure_faces.py) is optional and requires Pillow, NumPy, MediaPipe 0.10.32 and a separate Face Landmarker model at `work/heads/landmarks.task`. Retain the published landmarks unless changing the source portraits.
- [score.py](../work/sim/score.py) regenerates the two music stems with NumPy and SoundFile. Offline voice recordings and resulting assets have their own [credits](../FSB_Godot/assets/audio/CREDITS.md).

Read the [attributions](../Raghed_credits.md) before redistributing code, geographic data, audio or artwork. The individual notices remain in the asset directories.
