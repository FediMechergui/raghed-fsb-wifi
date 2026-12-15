# How the campus network simulation works

Raghed can stand in a courtyard with a good Wi-Fi signal and receive only **0.066 Mbit/s**. In the 420-client exercise, a 27.74 Mbit/s Internet line gives each concurrent download at most 27.74 ÷ 420. Moving closer to the access point (AP) can improve the radio link while leaving that limit unchanged.

Use the [game tutorial](game-tutorial.md) for movement and the story, and the [UniFi setup guide](unifi-setup.md) for the proposed network. This guide explains the calculations behind the French interface and gives checks you can repeat locally. All readings are simulations. The game runs offline and sends no test traffic to the campus, providers or UniFi.

## Pick the right view

| Question | Where to go | What the result represents |
|---|---|---|
| Which arrangement reaches more outdoor ground? | Press **G** during an outdoor walk. Use **H** for the signal layer and **Tab** to switch layouts. | Best downlink from enabled outdoor masts in each eligible square metre |
| Where should I try an indoor AP? | From the campus map press **I**, search for a room and choose **Simuler le signal**. | Best downlink from the test APs on that floor only |
| What would one connected student experience? | Press **G** from either map to walk, then **J** for diagnostics. **M** switches to the handheld view. | The serving AP, return link, channel sharing, Internet share and estimated round-trip time |
| Where does the cable go? | On the campus map press **C** and hover over a route. | The proposed wiring for layout B. Closing the overlay restores the previous layout. |

The two coverage maps count samples at **−67 dBm or stronger**. A reading of −60 dBm is stronger than −70 dBm. The walking model can still supply service below −67 dBm. Conversely, a green map cell says nothing about the number of concurrent transfers.

The normal launch selects layout **B**, 5 GHz, vegetation loss enabled and a 20 dBm power setting. **Réinitialiser** on the outdoor map restores **A** with all eight masts enabled. Check the highlighted layout after a reset. The number keys also depend on context. **1–6** select survey sites on the map and travel destinations during a walk. Walking destination **4** is the central courtyard at survey point **P1**.

## A first experiment in two minutes

1. Before starting the conversation with Inès, stay at the opening position or press **4** outside. Open **J**. For the baseline, use layout B and 5 GHz with AP06 selected. Wait briefly after changing settings.
2. Use **B** during the walk to select **Ooredoo · fixe**. From **FSB · test WAN** this takes two presses. Use **N** to select **Seule en ligne**. Press **R** once to hold AP06 if it is currently selected automatically. The action **Libérer** means the lock is already on.
3. Press **X**. Record the signal, the two client counts, the two rates and **Limite**. Use **N** to reach **Cours · 420**. Wait two seconds and press **X** again. Repeat with **Pointe · 2 768**.
4. Keep 2,768 active clients and use **B** to select **FSB · test WAN**. Take another sample. Release the AP lock before walking away.

At a fixed position on the same AP, changing **B** or **N** leaves its received power unchanged. Rates can change dramatically. The following are **per-client WAN ceilings**, calculated before the radio limit. Values use decimal Mbit/s. The last two columns use the simulated 940 Mbit/s usable cap in each direction.

| Concurrent clients | Ooredoo fixed down | Ooredoo fixed up | FSB test down | FSB test up |
|---:|---:|---:|---:|---:|
| 1 | 27.740000 | 21.660000 | 940.000000 | 940.000000 |
| 420 | 0.066048 | 0.051571 | 2.238095 | 2.238095 |
| 2,768 | 0.010022 | 0.007825 | 0.339595 | 0.339595 |

The handheld rounds rates to three decimals. A single client cannot actually reach the 940 figure with this radio model. Its best possible downlink before contention is 287 × 0.56 = **160.72 Mbit/s**. The [saved 2,768-client comparison](../FSB_Etude/Charge_2768.csv) gives an example for all ten Internet profiles in E012 on 2.4 GHz, with IN-15-0 selected and a rounded reading of −52 dBm.

## What the diagnostic panel means

| French label or value | Interpretation |
|---|---|
| **Canal**, **20 MHz** | The AP's assigned channel for the selected band. Channel width is fixed. |
| **PIRE** | Modelled AP transmit power including antenna gain, expressed as equivalent isotropically radiated power in dBm |
| **dBm** and **retour** | Downlink received at Raghed's device and estimated uplink received back at the AP. The downlink display bottoms out at −110 dBm. |
| **Clients sur cet AP** | Concurrent users sharing this AP, including Raghed |
| **Clients WAN** | All active clients sharing the common Internet connection, including Raghed |
| **Charge co-canal** | A dimensionless penalty from other APs on the same channel. It can exceed 1. A value of 1 halves the radio share. |
| **Bascules** | Count of changes from a previously selected AP to a different AP |
| Provider name and rate pair | Assumed aggregate download and upload for that profile before capping or sharing |
| **↓**, **↑**, **ms** | One client's estimated download, upload and round-trip time |
| **Accès Internet** | The download is limited by its WAN share. |
| **Radio / partage** | The download is limited by signal, AP sharing or co-channel contention. Equal radio and WAN shares also select this label. |
| **Itinérance** | The link passes the power checks but traffic is paused during an AP change. |
| **Hors liaison** | At least one direction fails its power check. |

**Limite describes the download only.** The upload gets its own radio and WAN comparison. During an interruption the CSV contains zeros for both rates and RTT. Filter by state before averaging delay, since a zero in these rows means there was no service.

## How the radio calculation changes between views

The common direct-path expression uses base-10 logarithms, frequency in GHz, distance in metres and losses in dB.

```text
path_loss = 32.45 + 20 log10(f) + 22 log10(d) + obstacle_losses
received_dBm = transmit_dBm − path_loss
```

The model uses representative frequencies of 5.2 and 2.4 GHz and a distance exponent of 2.2. A direct line crossing a façade loses 15 dB, an interior partition 5 dB, a window 3 dB and a closed door or entrance 5 dB. An open door contributes zero. Each intersected segment contributes separately where the model has those segments.

### Outdoor map

[The grid builder](../FSB_Godot/tools/precompute.py) tests cell centres on a 400 × 340 grid. It retains the campus boundary interior and excludes building footprints. This leaves **45,904 one-square-metre cells**. The area includes places where people rarely walk. It gives equal weight to a quiet edge and a crowded entrance.

The builder uses a 3 m mast, a 1.5 m receiver and the resulting 1.5 m vertical separation. Each footprint boundary crossing costs 15 dB. It also samples a [10 m vegetation grid](../FSB_Godot/data/ndvi.json) along the horizontal path at intervals of at most 2 m. The three classes contribute 0, 0.07 or 0.22 dB/m, capped at 18 dB for the whole path. The classification is a sensitivity assumption. The individual rendered tree trunks and leaves do not block rays.

For each mast the file stores the negative of the baseline 5 GHz received power at 20 dBm and a separate vegetation loss, each rounded to whole dB. [The outdoor renderer](../FSB_Godot/src/radio.gd) subtracts those values, applies the change from 20 dBm and adds 7 dB when switching to 2.4 GHz. The strongest enabled mast wins. For example, AP06 at P1 in B gives −59 − 5 = **−64 dBm**. Disabling vegetation at that point gives −59 dBm.

### Floor cutaway

[The floor model](../FSB_Godot/src/indoor_signal.gd) samples inside the selected floor polygon on an adaptive grid. Its nominal cell size is the greater of 0.18 m and the square root of the padded bounding area divided by 17,500. The percentage counts sample centres, including corridors. It uses a fixed 20 dBm on either band and an assumed vertical separation of 1.5 m. At 10 m horizontal distance, a clear 5 GHz path gives about −48.88 dBm, rounded to −49 dBm. A single closed door on the ray gives −54 dBm.

[The explorer](../FSB_Godot/src/explorer.gd) loads the floor's pilot position when available. The three-AP preset places test sources along the longest footprint edge direction, snapping targets to interior grid points. Switching from one to three can move the original AP. To isolate the benefit of **adding** a source without moving the first one, use **Shift + click** instead.

### Walking across the campus

[The walking model](../FSB_Godot/src/network.gd) combines 39 indoor profiles with the enabled outdoor masts. Its receiver is 1.45 m above Raghed's local position. The displayed distance is the straight-line separation in 3D. An eligible outdoor mast-to-pedestrian link uses the precomputed cell value, so small movements within one cell can change distance without changing dBm.

Other ordinary links use 3D distance with a 1 m minimum. The engine checks each intersected wall at the height of the ray and adds 20 dB at each crossed upper-floor boundary inside the footprint. A path crossing two such slabs incurs 40 dB. Doors on the visited level follow **P**. Doors elsewhere are treated as closed. Vegetation loss applies to the outdoor grid path only.

The power setting ranges from 10 to 26 dBm on the outdoor map. Call this value `P`. The walking transmitter uses `P` at 5 GHz and `P − 7` at 2.4 GHz. At default power those are 20 and 13 dBm. For outdoor grid links, the 7 dB lower power **exactly cancels** the 7 dB band correction. A locked outdoor AP can therefore give the same walking dBm on both bands even though the two map percentages differ. The channel, return link and contention can still change.

The current floor's test layout replaces that floor's ordinary AP when walking. The first source keeps its profile, including its cable reference, even if moved. Additional sources are virtual and have no assigned switch port. Changing floors reloads the test placement. The separate **PHY 08** study uses only its own test sources and the floor ray calculation with the walking power adjustment. Its connection to the timetable label PH08 is unconfirmed.

## How the game chooses a connection

The player evaluates all enabled outdoor APs and nearby indoor APs within 130 m. A locked AP remains a candidate. With automatic selection, the current AP is retained while its downlink is at least −88 dBm and a competitor is less than 4 dB better. A change of AP starts a 190 ms interruption. **R** holds the current AP even if another gets stronger, which is useful for a range test. Leaving walk mode clears the association and lock.

If `D` is the downlink in dBm, the return estimate is `D − 5 − (P − 20)` at 5 GHz and `D − 1 − (P − 20)` at 2.4 GHz. This corresponds to fixed device powers of 15 and 12 dBm. Service needs **both** a downlink of at least −88 dBm and a return of at least −91 dBm. At default 5 GHz power, −87 dBm on the device implies −92 dBm at the AP, so that link fails. Increasing AP power alone cannot increase the device's transmit power.

The simulation refreshes the player's radio estimate about every 0.14 seconds and peer associations about every 1.3 seconds. Screen refresh and sample timing can lengthen a visible pause. Wait at least two seconds after arriving or changing a setting for a steady reading. When deliberately measuring transitions, record the interruption separately.

### Who counts as a client?

**N** cycles through four states. **Seule en ligne** counts only the player. **Passants** adds connected simulated pedestrians. **Cours · 420** and **Pointe · 2 768** first count those same users, then distribute the remaining virtual clients evenly over active sources. The first sources in the list receive any remainder. The two target counts include the player.

Each pedestrian checks up to five nearest candidates within 70 m at 1.4 m above the ground and joins the strongest one above −88 dBm. Pedestrians do not perform the player's full return-link or handover test. Their positions change over time. Fixed total load therefore does not guarantee fixed occupancy on a specific AP. Disabling an AP or adding a virtual test AP redistributes the extra clients.

### Radio share, WAN share and delay

In the formulas below, `C` includes the player on the serving AP, `N` counts all active WAN clients, and `S` is the sum of co-channel penalties. Each other evaluated AP on the same channel with received power `A > −82` dBm contributes the following term, where `u` is its peer count.

```text
contribution = clamp((A + 82) / 21, 0, 1) × (0.03 + 0.65 × u / (u + 3))
```

An idle AP can therefore contribute a small penalty. The rate curve represents a two-stream 20 MHz client with a −94 dBm noise assumption and a 56% efficiency multiplier. It estimates each direction separately. For received power `r`, the implementation uses the following arithmetic.

```text
snr(r)      = r + 94
phy(r)      = clamp((2 ^ min(snr(r) / 12, 3.2) − 1) × 37, 1, 287)
share(r)    = phy(r) × 0.56 / (1 + S) / C
radio_down  = share(downlink_dBm)
radio_up    = share(return_dBm) × 0.93
wan_down    = min(940, provider_down) / N
wan_up      = min(940, provider_up) / N
client_down = min(radio_down, wan_down)
client_up   = min(radio_up, wan_up)
```

The same estimate assumes continuous, simultaneous transfers and equal sharing. The ten [provider profiles](../FSB_Godot/data/providers.json) supply aggregate rates and a base round-trip time. The FSB and RNU entries are test assumptions. The other entries include national averages and an illustrative offer. A 4G entry changes the Internet backhaul only. The game still models the campus access link as Wi-Fi.

```text
signal_ms = clamp((−62 − downlink_dBm) × 1.18, 0, 45)
queue_ms  = min(140, (C − 1) × 1.45 + 8 × S + (N − 1) × 0.13)
RTT_ms    = provider_rtt + 2 + signal_ms + queue_ms
```

For the saved E012 example with Ooredoo fixed and 2,768 clients, −52 dBm gives no signal penalty. The WAN client term alone reaches the queue cap. The result is 45.48 + 2 + 140 = **187.48 ms**.

### Reconstruct a courtyard reading

In a reference run at P1, AP06 served channel 36 at −64 dBm. The return was −69 dBm. With eight clients on that AP and co-channel load 0.02013, the radio shares worked out to **11.823 Mbit/s down and 7.645 Mbit/s up**. With the FSB test line and a small crowd the radio was the limit.

A second reading at exactly the same signal used Ooredoo fixed, 420 total clients, 16 on the AP and co-channel load 0.33732. The radio still offered about **4.509 down and 2.916 up** per client. The WAN offered just **0.066 down and 0.052 up**. The **Accès Internet** label follows directly from the smaller download value. Moving pedestrians can change both example AP counts, so use the values on your own diagnostic panel when checking the arithmetic.

## Comparison experiments

### 1. Compare layouts and look for local regressions

Open the outdoor map, click **Réinitialiser** and leave the power at 20 dBm. Use **Tab** for A/B, **F** for band and **V** for vegetation. Check all eight APs are on. These counts were recomputed from the two bundled binary grids. The interface rounds percentages to one decimal place.

| Band | Vegetation loss | A passing area | A share | B passing area | B share |
|---|---|---:|---:|---:|---:|
| 5 GHz | On | 20,965 m² | 45.67% | 31,484 m² | 68.59% |
| 5 GHz | Off | 24,273 m² | 52.88% | 35,100 m² | 76.46% |
| 2.4 GHz | On | 29,821 m² | 64.96% | 37,675 m² | 82.07% |
| 2.4 GHz | Off | 33,580 m² | 73.15% | 39,819 m² | 86.74% |

At 5 GHz with vegetation, 12,914 m² cross the threshold upward and 2,395 m² cross downward. The net gain is **10,519 m²**, with **14,420 m²** still below target in B. Only AP01, AP04 and AP08 retain their original positions.

Check P2 with the survey buttons. A gives −34 dBm and B gives −61 dBm, both from AP06. Both pass the threshold despite a 27 dB drop. P3 improves from −59 to −52 dBm and changes from AP03 to AP02. The six sites helped shape B, so reserve other locations for independent field checks. The [A survey](../FSB_Godot/data/Releves.csv) and [B survey](../FSB_Godot/data/Releves_B.csv) leave actual field RSSI to be measured.

### 2. Test an outdoor outage

Select B, 5 GHz, 20 dBm and vegetation on. Click AP07 to disable it. The passing area drops by **8,658 m²** to **22,826 m²**, about 49.73%. Restore AP07 before repeating with another mast. Summing separate outage losses will miss cells that rely on a combination of masts. To test a multiple outage, disable those APs together. The walking result can differ because indoor APs can serve outdoor users.

### 3. Isolate doors from AP placement

From the outdoor map press **I** and search for **E012** in building 15 on the ground floor. Leave search focus and turn on **Simuler le signal**. Use 5 GHz. Start with the original single AP and use **P** to compare both door states. Then try **3 AP**.

| Ground floor of block 15 | Doors closed | Doors open |
|---|---:|---:|
| Original AP | 2,535 / 4,389 samples, 57.8% | 2,578 / 4,389 samples, 58.7% |
| Three-source preset | 4,389 / 4,389 samples, 100% | 4,389 / 4,389 samples, 100% |

A door change only matters where a ray crosses a door segment. A percentage changes only when the best signal crosses the threshold. Full coverage in the three-source test makes no capacity guarantee.

For custom trials, click inside the footprint to move the nearest AP. **Shift + click** adds a source up to five in total. **Backspace** removes the last while keeping at least one. Use the middle mouse button to pan while the heatmap is active. Press **G** to walk the same layout and inspect **J**. Save a screenshot or note the positions before changing floors.

### 4. Separate roaming from weak signal

Start outdoors at **4** with 5 GHz and **Seule en ligne**. Walk toward the building 15 entrance with automatic selection. Observe the AP ID, handover counter and return power. Repeat the route with AP06 locked using **R**. Compare samples at matching positions. Holding the AP can expose a failed return link that automatic selection avoided. The handover counter is cumulative, so compare the difference over each route.

During a walk, **V** cycles through source, network, wavelength and hidden overlays. The network view can show the serving AP plus up to three other candidates above −94 dBm, along with simulated peer associations. The rate calculation can include more neighbors than are drawn. The ordinary wavefronts are spaced 5 m apart and move at an illustrative 2.5 m/s. The [wavelength view](../FSB_Godot/src/waves.gd) uses 299.792458 divided by the channel centre frequency in MHz. Channel 36 gives 5,180 MHz and about 5.79 cm. Animation time is slowed. Neither the lines nor the sound clicks measure delay or multipath.

### 5. Repeat the story diagnosis

The mission selects Ooredoo fixed and 420 users. Keep those settings for both readings. With objectives visible and the race stopped, press **X** within 6.2 m horizontally of the B-layout AP06 position at `x = −32, z = 28`. Walking destination **1** is close enough. Then enter block 15, find E012 and take the second reading inside it. The [story code](../FSB_Godot/src/story.gd) requires live service at both stops. It checks the limiting factor captured in the second reading. The first stop is a location check, so inspect the actual serving AP in the log. A CSV row can still be recorded when the mission rejects a sample.

## Save and audit a run

[The recorder](../FSB_Godot/src/field.gd) creates one semicolon-delimited CSV per session on the first **X** sample. On Windows, open `%APPDATA%\FSB Signal` and look for `FSB_<date>T<time>.csv`. Timestamps come from the local system clock.

| CSV fields | How to use them |
|---|---|
| `Heure`, `Emplacement simulé`, `Niveau` | Match the time and room. Outside, the location is Campus and the level is sol. Indoor levels start at 0. |
| `x_m`, `y_local_m`, `z_m` | Receiver coordinates in metres, rounded to 0.01 m. Positive x goes east and positive z south. Height is relative to the current floor. |
| `AP`, `Canal`, `Bande`, `dBm`, `Distance_m` | Identify the serving AP and band. RSSI is rounded to whole dBm and distance to 0.1 m. |
| `Accès`, `Clients AP`, `Clients actifs` | Identify the WAN scenario and the two sharing denominators. |
| `Desc_Mbps`, `Mont_Mbps`, `RTT_ms` | Per-client predictions to 0.001 Mbit/s and 0.1 ms |
| `Câble`, `État` | Join the proposed link to the wiring study and separate valid transfers from interruptions. |

Keep a short run sheet with the layout, active APs, power, vegetation, door state, placement changes, lock status and route. The CSV omits these settings as well as return power and co-channel penalty. Capture **J** if you want to reproduce the exact rate curve. For a comparison, vary one setting at a time and group readings by location, band and serving AP. Report the share of disconnected readings separately from the median rate while connected.

The local origin is UTM zone 32N at easting 578100 m and northing 4124870 m. For a horizontal comparison with the study, use `E = 578100 + x` and `N = 4124870 − z`. For example, layout B AP06 maps to 578068 E and 4124842 N. In [AP.csv](../FSB_Etude/AP.csv) it uses SW-15 port 4, cable CU-45 and student VLAN 38. [Liaisons.csv](../FSB_Etude/Liaisons.csv) lists a proposed 32.2 m fixed run plus 5 m of cords. IN-15-0 instead uses SW-15 port 1, CU-29 and VLAN 36. The diagnostics show the planned path through AGG-09 and GW-09. Cable length, switch queueing and VLAN policy are not inputs to the throughput calculation. Changing to layout A or moving a test AP does not redesign the cable routes.

## Reproduce the outdoor totals from source

Run this read-only Python example from the repository root with NumPy installed. Each binary contains a mask followed by eight pairs of power and vegetation layers. Convert to a signed type before subtracting. The threshold is inclusive.

```python
from pathlib import Path
import numpy as np

data = Path("FSB_Godot/data")
passing = {}
for layout, filename in [("A", "radio.bin"), ("B", "alt.bin")]:
    grid = np.fromfile(data / filename, dtype=np.uint8)
    grid = grid.reshape(17, 340, 400).astype(np.int16)
    mask = grid[0] != 0
    assert mask.sum() == 45904
    for foliage in [True, False]:
        best = (-grid[1::2] - int(foliage) * grid[2::2]).max(axis=0)
        for band, adjustment in [("5 GHz", 0), ("2.4 GHz", 7)]:
            ok = mask & (best + adjustment >= -67)
            print(layout, band, foliage, ok.sum(), round(100 * ok.sum() / mask.sum(), 2))
            if foliage and adjustment == 0:
                passing[layout] = ok

print("Gained", (passing["B"] & ~passing["A"]).sum())
print("Lost", (passing["A"] & ~passing["B"]).sum())
```

The source positions are in [aps.json](../FSB_Godot/data/aps.json) and [alt.json](../FSB_Godot/data/alt.json). Editing positions alone leaves the old grid in place. To regenerate grids in a working copy with NumPy and Shapely 2 installed, run `python FSB_Godot/tools/precompute.py` for A and add `--alt` for B. Each command replaces its binary and survey CSV, so preserve field measurements separately. Reconcile changes to B with [profiles.json](../FSB_Godot/data/profiles.json) and the wiring study manually.

## Where field verification matters

The campus outlines, proposed [floor geometry](../FSB_Godot/data/floors.json) and room labels have different levels of certainty. A timetable label supports the existence of a room name. Its floor, dimensions, wall construction, doorway position and use in this reconstruction remain assumptions. The UniFi plans have their own coverage calculations and no live synchronization with the game.

The model uses direct paths, fixed losses, simple sharing and assumed delay. It does not resolve reflections, diffraction, changing device orientation, detailed antenna patterns, packet retries, external interference, real application traffic or measured provider performance. Before using these results for a deployment, verify room and AP locations, link routes and actual access capacity. Survey both directions on the intended bands, include busy periods and sample locations beyond the six design points. Compare signal, load and connectivity separately so a strong downlink cannot conceal a congested Internet line.
