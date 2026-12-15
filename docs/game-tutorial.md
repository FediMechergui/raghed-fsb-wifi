# Raghed · Après les cours

Play as Raghed, a student investigating slow Wi-Fi in room **E012**. Take two readings, work out what limits the connection, then try the timed courtyard run. The dialogue and interface are in French. This guide keeps the French labels so you can match them to the screen.

[Start the game](#start-the-game) · [Solve the E012 case](#solve-the-e012-case) · [Use the scanner](#use-the-scanner) · [Explore the maps](#explore-the-maps) · [Race](#race-around-the-courtyard) · [Take a portrait](#take-a-portrait) · [Troubleshooting](#saves-and-troubleshooting)

![Raghed facing Inès in the central courtyard, with the gold objective and conversation hint visible](images/Raghed.png)

## Start the game

| If you have… | How to play |
|---|---|
| The portable Windows x64 release | Run `Raghed.exe`. It includes the game, engine and assets. |
| The Windows installer | Open `Raghed.msi` and launch the game from the Start menu. You only need one of the two Windows downloads. |
| A source checkout | Open Godot **4.8**, choose **Import**, select [FSB_Godot/project.godot](../FSB_Godot/project.godot), and let the asset import finish. Press **F5 in the editor** to run the project. Once the game window has focus, **F5** controls the race. |

The Windows builds are unsigned. Use a trusted release and compare its SHA-256 with the [published checksums](../Raghed_SHA256.txt). The game uses Godot’s Forward+ renderer and needs a compatible graphics driver with Vulkan support. Give the campus a moment to build at launch. Gameplay is offline. You can complete the investigation without a UniFi account, a live network or a physical scanner.

Watch the short prologue or press **Space** to skip it. When the camera settles behind Raghed, look for the objective at the top left and the circular minimap at the bottom left. A gold diamond marks the current destination.

### Get comfortable on foot

| Action | AZERTY | QWERTY |
|---|---|---|
| Forward / back | **Z / S** | **W / S** |
| Left / right | **Q / D** | **A / D** |
| Run / jump | Hold **Shift** / press **Space** | Hold **Shift** / press **Space** |
| Look around | Click in the scene and move the mouse, or use the arrow keys | Same |
| Move the camera closer or farther away | Mouse wheel | Same |
| Swap shoulders | **Caps Lock** | Same |

Clicking captures the pointer. **Esc** releases it outside, and **Tab** releases it indoors. A second **Esc** outdoors takes you to the campus map. Indoors, **Esc** takes you to the floor cutaway. Close an open dialogue, portrait or help panel first.

Press **F1** for *Commandes*. In the French hints, *Maj* means Shift, *Échap* means Esc, *Espace* means Space, *Molette* means mouse wheel and *Suppr* means Delete. During walks and conversations, the game recognizes the physical number-row positions **1–6**. On AZERTY, use those positions even if the keys also show punctuation.

## Solve the E012 case

### 1. Open the case

Approach Inès in the starting courtyard. When you see **T · Parler à Inès**, press **T**. If she has moved on, another nearby student can start the same case. Come within about four metres and keep the person in clear view.

Let the exchange finish, or advance with **T**, **Space** or **Enter**. **Esc** cuts the conversation short. If you leave before accepting the case, speak to a student again. The message *Dossier ouvert* confirms that the investigation has started.

**Y · Choisir un sujet** opens a separate conversation. Pick **1** for *Les cours*, **2** for *La bibliothèque*, **3** for *Le Wi-Fi* or **4** for *Les relevés*. These chats are optional. Go back to **T** to start the case.

![The first case objective, Relevez le signal près d’AP06, and the confirmation of 420 simulated connections](images/Quest.png)

### 2. Measure the courtyard

The game sets **Ooredoo · fixe** and **Cours · 420** for this comparison. Keep them selected for both readings. They describe a simulated shared connection and 420 active clients. The people you see are only a small part of the simulated load.

1. Follow the gold marker toward **AP06**. To shorten the walk, press **1** outside to reach the forecourt of building 15.
2. Wait for **X · Mesurer le signal**. The game checks Raghed’s horizontal distance to the target, which must be under **6.2 m**. The scanner displays a three-dimensional distance to the selected access point, which can differ from the objective distance.
3. Press **X** once the connection is live. You can take a reading in either camera view.
4. Look for *Cour mesurée / Prochain arrêt, salle E012*. This confirms the objective advanced. A CSV notification alone only confirms that the game logged a sample.

### 3. Find E012

**Walk the route.** Follow the marker to building 15. Press **E** when the prompt names that building. You arrive on the ground floor, *RDC* or *rez-de-chaussée*. Follow the minimap along the corridor and use **P** to open the doors if necessary. This switch changes the doors across the entire level. Step through the doorway until the location reads *Bloc 15 / E012*.

**Use room search.** While walking inside, press **G** to open *Vue en coupe*. Click the field under *Recherche dans le campus*, type `E012` with a zero, and press **Enter**. Press **G · Visiter** to resume on foot at the selected room. From the outdoor campus map, **I** opens the building 15 cutaway directly.

![The open blue door to room E012, the room label at upper right and the X measurement prompt](images/E012.png)

Stand in the room and press **X** again. Wait for Raghed to acknowledge both readings. If you see *Signal perdu*, step away from the wall, let the scanner settle and retry. A reading from the corridor will not satisfy the room objective.

### 4. Read the evidence

Press **T · Voir les mesures**. The panel asks *Qu’est-ce qui limite le débit en E012 ?* Compare the classroom reading with the courtyard reading. The answer is based on the **saved E012 sample**. Changing the current scanner settings after taking it will not rewrite that evidence.

| Choice | Interpretation |
|---|---|
| **1 · La liaison Wi-Fi** | The local wireless link or shared radio airtime is the tighter constraint. The scanner calls this *Radio / partage*. |
| **2 · Le partage de l’accès Internet** | The shared Internet connection gives each client less capacity than the local radio could carry. Look for *Accès Internet*. |

<details>
<summary>Worked example from the game, including the answer</summary>

![Diagnostic panel comparing AP06 at minus 38 dBm with IN-15-0 at minus 52 dBm and the same estimated download rate](images/Case.png)

The courtyard shows **−38 dBm** and E012 shows **−52 dBm**. The classroom signal is weaker. Yet both locations deliver about **0.066 Mb/s** per client. Divide the profile’s **27.74 Mb/s** downstream by **420** simultaneous clients and you get **0.06605 Mb/s**, roughly **66 kb/s** per client. That matches both readings. Pick **2** for this example.

The French UI writes this as *0,066 Mbit/s*. Your measurements may differ. A weak enough radio link could become the limiting factor even with the same provider.

</details>

A correct answer produces *Mission accomplie* and *Dossier résolu*. If you get a hint instead, you can try again. **Esc** closes the comparison and **T** reopens it. **E** takes you back outside.

## Use the scanner

Press **M** on foot to bring the handheld instrument into view. Press **M** again to return to the shoulder camera. Follow the bearing indicator toward the selected access point, or **AP**, and watch its distance change.

![Raghed’s handheld scanner showing AP06, channel 36, a signal of minus 64 dBm and an estimated distance of 27.3 metres](images/Scanner.png)

| Key on foot | What to try |
|---|---|
| **J** | Open *Diagnostic / Simulation*. Read the AP, channel, return signal, student VLAN, switch port, cable, client counts, estimated rates, delay and *Limite*. |
| **R** | Lock the current AP with *Fixer*. Press again for *Libérer* to let the scanner change APs automatically. |
| **F** | Switch between 5 GHz and 2.4 GHz. Hold position and compare signal and rate on the same AP. |
| **V** | Cycle the source view, nearby network, wavelength view and hidden waves. Dotted lines represent simulated associations. |
| **B** | Cycle ten Internet access profiles. The profile changes the shared upstream service, even while you stand still. |
| **N** | Cycle *Passants*, *Cours · 420*, *Pointe · 2 768* and *Seule en ligne*. |
| **K** | Toggle signal-dependent clicks. A faster cadence indicates a stronger signal. |
| **H** | Show or hide the instrument. Close **J** and cycle **V** to the off state as well if you want a clear view. |
| **X** | Append a simulated sample to the session CSV. Only eligible readings also advance the mission. |

### Run a controlled experiment

Before opening the case on a fresh game, press **M**, then **B** twice to move from the pilot profile through the RNU test to *Ooredoo · fixe*. If you already changed profiles, cycle **B** until that name appears. Open **J**.

1. With *Passants* selected, stop moving and press **X**. Note the AP ID, dBm, download arrow and active client count.
2. Press **N** for *Cours · 420*. Let the display refresh and take another sample.
3. Continue cycling **N** to *Seule en ligne*. Take a third sample. Compare the three rows from the same location. A change in client load can change the rate while the signal stays nearly constant.

A less negative dBm value means a stronger received signal. In the screenshot, **−64 dBm** is 3 dB above the instrument’s **−67 dBm** target (*Seuil*). Meeting that target does not guarantee a fast connection. The AP display shows **19 clients** locally while the top bar shows **420 actifs** across the shared access. Those counts describe two different groups.

The **↓** and **↑** rates estimate one terminal’s download and upload separately. The game takes the smaller of the radio share and Internet share in each direction. It caps usable WAN capacity at 940 Mb/s for the nominal 1 Gb/s port. *Itinérance* indicates a handover in progress. *Hors liaison* means the model cannot maintain a usable link.

The provider profiles combine test assumptions, advertised rates and national averages. They do not identify the faculty’s actual subscription. The 4G profiles simulate a possible Internet uplink. The waves you see are Wi-Fi. Their animation is slowed down, and markers can show through walls. See [the simulation notes](simulation.md) for model assumptions and [the provider comparison](../FSB_Etude/Operateurs.html) for sources. Open the HTML file locally to use its calculator.

## Explore the maps

**The keys change meaning with the view.** On foot outside, **1–6** travel to *Bâtiment 15*, *Bibliothèque*, *Département de physique*, *Cour centrale*, *Parvis ouest* and *Amphithéâtres*, in that order. On the campus map, those numbers frame survey stations instead.

| Current view | How to navigate |
|---|---|
| Walking outdoors | **E** enters the nearest building on foot. **I** opens its cutaway. **G** opens the campus map. **C** opens the cable plan. |
| Walking indoors | **Page Up / Page Down** change to an available level. **G** or **Esc** returns to the cutaway. **E** returns outdoors near the entrance. **I** leaves for the campus map. |
| Campus map | **G** returns to walking. Double-click a building footprint to inspect it, or choose *Explorer les intérieurs* with **I**. |
| Floor cutaway | Search for a room and press **G** to visit. **Esc** or **I** returns to the campus. If the search field has focus, **Esc** first releases it. |

The stairs are illustrative. Use the level controls to move between *RDC*, *Étage 1* and *Étage 2* where available. Try `B16` for a building, `A` for an amphitheatre or `Géo 101` for geology. The timetable code `PH08` and the separate *Étude de la salle PHY 08* reference case are different views.

### Compare coverage and cables

- **Both map views** support left-drag to pan, right-drag to orbit and the wheel to zoom. **R** reframes, **T** switches to plan view, **H** toggles the signal layer, **B** toggles labels and **F** changes the frequency band.
- **Campus map** uses **Tab** to switch outdoor layouts A and B. Try **V** to toggle vegetation losses, then switch an AP off and back on by clicking it. **O** starts or stops a flyover.
- **Floor cutaway** offers *Simuler le signal*. Compare **1 AP** and **3 AP**. Click to move the nearest test AP, **Shift + click** to add one up to five, and **Backspace** to remove the last. Pan with the middle mouse button during this test. Changing floors resets the test placement.
- **Cable plan** opens with **C** outdoors. Hover over a route to see its identifier, ports and length including reserve. Buried runs are projected onto the map and may overlap. This plan follows layout B. Moving an AP in a floor test does not automatically reroute the cables.

The handheld scanner can consider transmitters on other floors and outside the room. The floor heatmap evaluates the displayed level in isolation. Neither view synchronizes with a live installation. See [UniFi setup](unifi-setup.md) for the separate design workflow.

## Race around the courtyard

![The timed courtyard challenge with a gold checkpoint ring and the Point 1 sur 6 counter](images/Challenge.png)

1. Go outside. Press **4** to reach *Cour centrale* before starting the timer.
2. Press **F5** to arm *Le tour de la cour*. If the display says *Rendez-vous au départ*, walk into the first gold ring. The clock starts as you reach it.
3. Run through the markers in order. Aim for the centre of each ring and listen for the chime. Once the display reaches *Point 6 sur 6*, return to the start to finish.
4. Look for *Boucle terminée* and your best time, *Record*. Press **F5** again for another attempt.

During a run, **F5** cancels the challenge. Fast travel after the timer starts, going indoors or switching to free roam also interrupts it. Mission readings are suspended while the challenge is active.

## Take a portrait

Stand on the ground and press **U** to open *Portrait / FSB*. Drag with the left mouse button or use the arrows to change the angle and height. Zoom with the wheel. If the camera feels cramped, step farther away from walls before opening the portrait.

![Portrait view with Raghed’s clothing options, six colour swatches and camera controls](images/Portrait.png)

- **Y** cycles three outfit styles. **C** cycles six colours. Both choices persist.
- **L** outdoors cycles *Fin d’après-midi*, *Heure bleue*, *Nuit* and *Fin de matinée*. These are artistic lighting presets.
- **H** hides the portrait panel. **Space** or **Enter** saves a clean PNG without the interface.
- **U** or **Esc** closes the portrait.

## Saves and troubleshooting

### If the game closes during launch

1. [Download Raghed_Compat.zip](https://github.com/FediMechergui/raghed-fsb-wifi/releases/download/v1.1.0/Raghed_Compat.zip) on Windows x64. Choose **Extract all** and start `Raghed_Compat.exe`. Keep the original game installed if you like. Run one edition at a time because they share mission progress.
2. If the OpenGL launch fails, close the error window and run `Jouer_Direct3D11.cmd` from the extracted folder. This uses the bundled ANGLE renderer. The first launch may take a few minutes.
3. If both modes fail, try `Test_sans_son.cmd`. It uses the default graphics settings and disables audio for that run. The French instructions are in `LISEZMOI.txt`.
4. Before trying again, check `%APPDATA%\FSB Signal\logs\compatibility.log`. Save the last few `BOOT` lines and any errors. If the game closes too early to write a log, press **Win + R**, enter `perfmon /rel` and open the technical details for that crash if available. For a support request, include the launcher you used, GPU model, faulting module and exception code. Remove personal paths first.

The compatibility edition caps rendering at 30 FPS. Leave it in *Mode fluidité* for the first launch. **F3** adds shadows and a screen filter in this edition.

### Saved files

On Windows, press **Win + R**, enter `%APPDATA%\FSB Signal` and press **Enter**.

| File | What it contains |
|---|---|
| `raghed.save` | Mission progress, the two case samples, encounters, outfit, best lap and audio preferences. |
| `FSB_*.csv` | One file per recording session. Choose UTF-8 and a semicolon delimiter in a spreadsheet. Positions are local metres. The vertical coordinate is relative to the floor. |
| `Raghed_*.png` | Portraits saved from the game. |

| Symptom | What to do |
|---|---|
| The mission disappears | Press **O** on foot to switch from *Promenade libre* back to *Mission affichée*. Cancel any active race. |
| **X** writes a CSV but the case stays on the same step | Check the prompt, room and floor. Restore *Ooredoo · fixe* with **B** and *Cours · 420* with **N**. Release an unwanted AP lock with **R** and wait for a live link. |
| A student will not talk | Finish or close any open panel, stop jumping and move into clear view. Wait for *Parler à…*. Only **T** starts the main case. |
| A room search fails | Look for *Code introuvable*. Check zeros and letters, then try `E012` or `B15` and press **Enter**. |
| The controls do something unexpected | Check whether you are walking, viewing a map, talking or taking a portrait. **F1** shows walking controls. Close help with **F1**, **Enter** or **Esc**. |
| Performance is poor | Use *Mode fluidité* while walking. **F3** toggles the rendering options. **F11** toggles fullscreen. For launch failures, try the [compatibility edition](#if-the-game-closes-during-launch). |
| Sound is missing | **F2** controls ambience and voices, **F4** controls music, and **K** controls the detector clicks. |
| You want a fresh investigation | Open **F1**, then press **Delete** (*Suppr*). This resets the mission and its two case readings. Your saved outfit and best lap remain. |

The campus is a reconstruction. The people, incidents and dialogue are fictional. Room locations, doorways, cable routes and signal readings are proposals or simulations. Use the game for exploration and comparison, never for navigation in an emergency or for construction decisions.
