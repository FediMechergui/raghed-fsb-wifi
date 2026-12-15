# UniFi setup for the FSB campus

[Back to the project](../README.md) · [All 47 APs](access-points.md) · [Play the case](game-tutorial.md) · [Radio model](simulation.md) · [Dossier technique en français](../FSB_Etude/Configuration.md)

Start with **FSB - Campus 47 AP - Etude** in [UniFi Design Center](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/36dcf5b4-3b1a-431b-8fde-53dc11b79a24). The fastest way to understand this design is to follow Raghed from AP06 to E012. Two radios, one access switch and a shared upstream path explain why a strong signal can still feel slow.

- **Review the saved project** in [sections 1 and 2](#1-open-the-correct-project). You need access through the UI account that owns the design or a collaborator invitation. GitHub membership grants no UniFi permissions.
- **Rebuild or adjust a study** in [sections 3 through 6](#3-reconstruct-the-three-floor-stack). Use a separate copy so you can compare the results.
- **Prepare an isolated UniFi Network lab** in [section 7](#7-translate-the-proposal-into-a-lab). A drawing alone cannot configure a controller.
- **Compare with the game and record a decision** in [sections 8 and 9](#8-run-the-e012-comparison). The repository and game work without UniFi access.

> **Scope.** This is a feasibility study of a reconstructed campus. Room positions, construction, pathways, available power and user density need a survey. Nothing in this repository provisions hardware. No production addresses, passwords, controller backup or live configuration are supplied. Treat all addresses in the tables as proposed private lab values.

## 1. Open the correct project

The consolidated design has **one gateway, one aggregation switch, 21 access switches and 47 APs**. That gives 70 devices and 69 modeled connections, excluding the operator handoff. The earlier A/B comparisons and building 15 trials are separate experiments. Their APs do not belong in this count.

| Saved view | What to look for |
|---|---|
| [Murs RDC - Hypothese](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/36dcf5b4-3b1a-431b-8fde-53dc11b79a24) | Floor 1/3. Ground level, 21 indoor APs plus 8 exterior APs |
| [Murs Etage 1 - Hypothese](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/1a6175c0-ae5d-4e44-803d-a227b2b8985d) | Floor 2/3. First storey, 14 indoor APs |
| [Murs Etage 2 - Hypothese](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/plans/3116e443-0113-4bf7-b8f0-6bcbc0e2a4ce) | Floor 3/3. Second storey, 4 indoor APs |
| [Topology](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/topology) | Follow the connection from A to B and then to C through W |
| [Ports](https://design.ui.com/projects/be21f988-d17a-4c67-b44d-27f07be22fe5/ports) | Inspect the AP labels attached to the 21 Pro 8 PoE switches |

**What was checked for v1.1.0.** Navigating with **Floor up** and **Floor down** showed all three named levels in one stack. The Ports view showed 47 distinct AP labels, the Dream Machine Pro, Hi-Capacity Aggregation and 21 Pro 8 PoE entries. Switch Q showed the three expected radios, uplink B16 and a modeled 39 / 120 W. Earlier [study notes](../FSB_Etude/Mesures.md) record the topology and the [configuration record](../FSB_Etude/Configuration.md) distinguishes checks at entry from the six radio profiles rechecked after reload. This release did not reread every individual channel from the cloud.

**What travels with a clone.** The drawings, data, documentation, Godot model and proposed connection schedules are included. [Reperes_UniFi.csv](../FSB_Etude/Reperes_UniFi.csv) is a manually prepared cross-reference, not an importable native project. If a link asks for access, use the local references below. Opening the French [interactive campus plan](../FSB_Etude/Campus.html) works best by opening the file from a downloaded checkout. GitHub displays its source.

## 2. Trace one connection end to end

![Proposed star layout, building numbers and cable routes. Enlarge the map to follow building 15 back to 09.](../FSB_Etude/Plan_cablage.png)

[Scalable drawing](../FSB_Etude/Plan_cablage.svg) · [Full project study](../FSB_Etude/FSB_Pilote.pdf) · [Building schedules](../FSB_Etude/Batiments.csv)

1. Open **Ports** and find the Pro 8 PoE labeled **Q**. The local switch name is **SW-15**. The same device may have a different letter if you rebuild in a different order. Prefer its connected AP names if the letters differ.
2. Locate **AP06** on copper port 4, **IN-15-0** on 1 and **IN-15-1** on 2. Port 3 has no second-storey AP at this building. Follow the uplink on port 9 back to port 16 of switch B.
3. Open **Topology** and follow B to A. Aggregation port 1 connects to the LAN SFP+ port 11 of the gateway. The modeled Internet handoff is A9, outside the 69-link inventory.
4. Compare each hop with [the AP directory](access-points.md), [the patch list](../FSB_Etude/Liaisons.csv) and [the port profiles](../FSB_Etude/Profils.csv). In a CSV reader choose UTF-8 and the semicolon delimiter. Preserve two-digit building IDs.

```text
Operator scenario
        │ WAN A9
  GW-09 · A11
        │ DAC-28  ·  1 m
 AGG-09 · B1
        ├── B10 ── DAC-09 ── K9   SW-09 in the same hub
        ├── B13 ── FO-12  ── N9   SW-12 ── N4 ── CU-46 ── AP07
        └── B16 ── FO-15  ── Q9   SW-15
                                    ├── Q1 ── CU-29 ── IN-15-0  ·  E012 level
                                    ├── Q2 ── CU-30 ── IN-15-1  ·  upper level
                                    └── Q4 ── CU-45 ── AP06     ·  courtyard
```

*Selected branches only.* The numeric suffix of a cable is an identifier. For example, DAC-28 uses B1, and the cable CU-45 on Q4 is 37.2 m including patch cords.

| Endpoint | Switch | Fixed run | With cords | Radio channels 2.4 / 5 GHz | Proposed student VLAN |
|---|---|---:|---:|---|---:|
| AP06 | Q4 | 32.2 m | 37.2 m | 6 / 36 | 38 |
| IN-15-0 | Q1 | 14.2 m | 18.2 m | 11 / 44 | 36 |
| IN-15-1 | Q2 | 19.1 m | 23.1 m | 1 / 48 | 36 |
| AP07 | N4 | 81.4 m | 86.4 m | 11 / 48 | 38 |

**Why the distinction matters.** Both E012 and the courtyard share Q9, B16 and A11. An uplink limit can affect both while their signal readings differ. In the game, the software calculates radio and shared Internet limits. The cable inventory provides context. The game does not emulate Ethernet queues, switches, VLAN enforcement or physical cable faults.

## 3. Reconstruct the three-floor stack

### Choose the right drawings

Use the monochrome images for wall recognition and the detailed sheets for inspection. Each row spans the entire campus. The 39 building-storeys are distributed across these three sheets.

| Level | Import for wall tracing | Detailed drawing | Shared storey height | Reference base |
|---|---|---|---:|---:|
| RDC | [Ground](../FSB_UniFi/FSB_Reconnaissance_0.png) | [Annotated ground](../FSB_Etude/RDC.jpg) | 3.8 m | 0 m |
| R+1 | [First](../FSB_UniFi/FSB_Reconnaissance_1.png) | [Annotated first](../FSB_Etude/Etage1.png) | 3.6 m | 3.8 m |
| R+2 | [Second](../FSB_UniFi/FSB_Reconnaissance_2.png) | [Annotated second](../FSB_Etude/Etage2.png) | 3.6 m | 7.4 m |

1. Create an empty project in [Design Center](https://design.ui.com/) for the comparison, or duplicate the study before editing. Record the variant, date, and what you intend to change. Skip **Provision**.
2. Use **Upload Floor Plan** for the ground recognition image. Select metric units. Calibrate the entire width to **400 m** or the scale bar to **100 m**. Check that the height works out to **340 m**. Avoid trimming margins, stretching to fit a window, or calibrating from the building outline alone.
3. Add the first and second sheets to the same multi-floor building in that order. Keep north up and the original frame on all three. Set the storey heights in the table. The AP mount height is local to each floor and is a different setting.
4. Use **3D** and the multi-floor view. Check that the sequence goes from 1/3 through 3/3. Align the shared ground and first-floor corners of block 15. Check another distant building that appears on all three sheets, such as block 03 or 12. A rotation error grows away from the first corner. An offset of the same size everywhere points to translation.
5. Inspect the [room atlas](../FSB_Atlas_interieurs.pdf) and [index](../FSB_UniFi/Index_salles.csv). Search for E012 on the ground sheet. Its position is an educational hypothesis derived in part from a timetable label. The room number alone cannot prove its floor.
6. For a single-block recognition experiment, extract [the 39-plan pack](../FSB_UniFi/Import_39_niveaux.zip). Use the individual sheet dimensions from `Calibrage.csv` in the archive. Only the campus-wide sheets use the 400 m width. Keep these experiments outside the baseline stack.

### Position an AP without relying on the zoom level

The three 7200 × 6120 recognition images have **18 pixels per metre**. [The directory](access-points.md) gives the target distance right and down from the top left of those full sheets. The detailed first-floor sheet has a different pixel density. Multiply by the actual image width divided by 400 when using that sheet.

```text
Projected grid         UTM zone 32N, EPSG 32632
Godot x                East − 578100
Godot z                4124870 − North
Sheet right in metres  200 + x
Sheet down in metres   170 + z
```

**Worked check.** AP06 is at x = −32 and z = 28, so its target is 168 m right and 198 m down, or (3024, 3564) px on the original recognition sheet. IN-15-0 and IN-15-1 share a horizontal target of (152.73, 184.28) m. At that point the two symbols should align vertically. These positions are targets. Snapping and inferred footprints can introduce offsets.

Godot places IN-15-1 at 6.5 m above the ground, from the building’s own estimated floor heights. The shared Design Center stack gives 3.8 + 2 = 5.8 m. The difference of 0.7 m is a known modeling choice. Changing the horizontal alignment to compensate would move the AP into the wrong room.

### Review the wall recognition before adding radios

| Level | Wall segments | Door objects | Drawn openings |
|---|---:|---:|---:|
| Ground | 849 | 133 | 214 |
| First | 669 | 79 | 126 |
| Second | 164 | 13 | 31 |
| Total | 1,682 | 225 | 371 |

These are [earlier recognition audit counts](../FSB_UniFi/Guide_UniFi.md). A combined object count of 1,907 already includes the 225 door objects. The numerical difference of 146 between openings and door objects is a review queue, not a one-to-one list of missing doors.

- Trace a continuous corridor from the entrance to E012. Inspect door swings, gaps near corners, intersecting partitions, stair landings and perimeter walls on both sides of the corridor.
- Look for double lines that would apply propagation loss twice. Inspect the actual radio obstacle at each opening. A printed door symbol can remain visible beneath an uninterrupted blocking wall.
- The earlier interior comparison used **Brick** and **Door (Wood)** presets at 5 dB each. The exterior-only trial used **Concrete** at 15 dB per crossing. Treat these as different trials. Record which presets the copy actually uses before editing. Neither is a measurement of the materials at FSB.
- Save a reference view of each band and note the floor, wall changes and selection. Repeat the comparison after one edit so the effect is interpretable.

## 4. Place and label the radios

Use [AP.csv](../FSB_Etude/AP.csv) for each radio’s model, coordinate, height, channel pair and proposed profile. Use [Reperes_UniFi.csv](../FSB_Etude/Reperes_UniFi.csv) to translate an older autogenerated label. Avoid inferring the switch from a legacy name such as an “Outd” prefix.

1. Select the intended floor and **Add Devices**. Place one **U6 Pro** for each existing building-storey. Name it `IN-BB-L`, with a two-digit block and a zero-based floor. For example, block 03 has IN-03-0, IN-03-1 and IN-03-2. Use a local mount height of 2 m for this comparison.
2. Return to RDC and place eight **U6 Mesh** units at 3 m using the B columns of [Implantations.csv](../FSB_UniFi/Implantations.csv). Use AP01 through AP08. The word “Mesh” is the device model. Each one has a wired uplink here.
3. Inspect the selected device settings and set both simulated radios from its row. Use **20 MHz** on each band, Low on 2.4 GHz and Medium on 5 GHz. The study uses channels 1, 6 or 11 and 36, 40, 44 or 48 respectively. Use the listed channel per device. Low and Medium are device settings, not exact radiated powers.
4. Use **Channel Plan** to inspect reuse near adjacent rooms and between floors. Select **WiFi**, **Primary Coverage**, then **5 GHz**. Compare with **2.4 GHz** at the same zoom. The interface also offers 6 GHz. This design contains no 6 GHz APs.
5. Record a reference screenshot and the AP name, mount height, width, channel, power, band and floor for every changed device. Reopen the design, check the changed rows and confirm the total remains **29 / 14 / 4** by sheet.

**Keep comparisons separate.** The initial eight outdoor sites and variant B are alternatives. B moves AP02, AP03, AP05, AP06 and AP07. The enlarged building 15 tests used one and three APs. The consolidated study retains only one indoor AP per level in that building. If your count is 51, check for the four trial radios on the enlarged plans.

The channel choices are simulation inputs. Keep outdoor transmissions disabled pending site approval and verification of the permitted country profile, hardware, channels and power. The proposed [radio plan and readiness checks](../FSB_Etude/Configuration.md) explain which assumptions need review.

## 5. Assemble the logical topology

Place one **Dream Machine Pro** and one **Hi-Capacity Aggregation** switch for the proposed MDF in building 09. Add a **Pro 8 PoE** switch for each of the 21 buildings, including 09. [Coeur.csv](../FSB_Etude/Coeur.csv) identifies the actual port pairs in this design. [Baies.csv](../FSB_Etude/Baies.csv) connects the UniFi letters to building names and port allocations.

| Link | First end | Second end | Proposed medium |
|---|---|---|---|
| Gateway to core | A11 | B1 | DAC-28, 1 m |
| Core to access in 09 | B10 | K9 | DAC-09, 1 m |
| Core to every other building BB | B port BB + 1 | SW-BB port 9 | 20 separate OS2 runs |
| Indoor AP | SW-BB ports 1, 2, 3 | RDC, R+1, R+2 if present | Dedicated copper per AP |
| Outdoor B AP | Assigned SW-BB port 4 | AP01 through AP08 according to the schedule | Dedicated exterior copper |
| Operator | A9 | To be established | Outside the cable estimate |

Use **Ports** to assign the two endpoints in each row. If an automatic connection occupies a different port, first identify that link and its remote endpoint. Correct only that link in your working copy. **Remove All Connections** would also clear unrelated work.

- Read the 21 access switches in order from C to W. Each has one uplink. Its port 10 is reserved. A missing floor leaves a gap in the copper ports. An outdoor AP always uses port 4 in this design.
- A building with APs on all three floors and one outside has four modeled loads. The study counts 13 W per radio, or 52 W on that switch. A separate allowance of 15.4 W per port gives 61.6 W. The full-campus figures are 611 W at the radios and 723.8 W allocated. These omit switch consumption and conversion losses.
- In **Topology**, look for one path from each AP to A, 47 AP links, 21 access uplinks and the one gateway link. There is no redundant core or second provider path in this pilot.

## 6. Audit cable paths and quantities

The cloud port map represents logical connections. The local [cabling map](../FSB_Etude/Campus.html), [vertices](../FSB_Etude/Sommets.csv) and [3D paths](../FSB_Etude/Cables.json) describe proposed routes. Confirm the media and quantities in [Materiel.csv](../FSB_Etude/Materiel.csv) separately. The bill of materials is not a purchase order.

| Schedule | Fixed route including allowance | Additional cords |
|---|---:|---:|
| 39 indoor copper links | 764.4 m | 156 m |
| 8 outdoor copper links | 382.9 m | 40 m |
| 20 OS2 cable runs | 3,182.8 m | 80 m |
| 2 local direct attach cables | 2 m | 0 m |

For **CU-45**, combine 18.317 m horizontally with 8.15 m vertically. Add the modeled reserve of 5.733 m and get a 32.2 m fixed route. Add 5 m of cords for 37.2 m overall. Count the channel once. Summing both the fixed and channel columns would double count most of the run.

Start a survey at **FO-12 → SW-12 → CU-46 → AP07**. The proposed 81.4 m fixed copper route leaves just 8.6 m against the study’s 90 m planning limit. A long detour to an actual riser could consume that margin. Measure the usable route, endpoint elevations, terminations and cords before confirming equipment. Shared ducts, access restrictions, power and environmental protection need a site review. The line on the drawing does not establish a viable trench or a certified link.

## 7. Translate the proposal into a lab

This section is a **proposed test plan for an isolated UniFi Network environment**. The saved Design Center project does not apply these settings. Work on a spare gateway and switch with a known recovery path, disconnected from production. Record the controller version and export a restorable baseline before changing management or port assignments. Do not reuse a campus identity provider or real credentials in a demonstration.

### Step A · Prepare the networks

Review [VLAN.csv](../FSB_Etude/VLAN.csv). It provides 15 non-overlapping example networks with gateways, reserved addresses, lease pools and lease durations. Check for conflicts with the actual lab and any VPN. In **Settings → Networks**, create the required virtual networks with their specific IDs. The first usable IP is the proposed gateway. The next two addresses are reserved for a potential future design. The lab uses a single gateway. [Ubiquiti virtual network guide](https://help.ui.com/hc/en-us/articles/9761080275607-Creating-Virtual-Networks-VLANs).

| Function | VLAN | Proposed subnet or source | DHCP decision |
|---|---:|---|---|
| Management | 99 | 192.168.36.0/24 | .180 through .254 for staging. Keep fixed devices outside that pool |
| Administration | 10 | 192.168.37.0/24 | 205 leases |
| Teaching staff | 20 | 192.168.32.0/22 | 973 leases |
| Students | 31–39 | Nine /22 networks indexed by access point group | 1,013 leases per group with separate timers |
| Guests | 40 | 192.168.38.0/25 | 117 leases, one hour |
| Devices | 50 | 192.168.38.128/25 | 107 leases, one day |
| Reserved services | 100 | 192.168.39.0/28 | Fixed addresses only |

For the case study, VLAN 36 is 192.168.20.0/22, with gateway 192.168.20.1. VLAN 38 is 192.168.28.0/22, with gateway 192.168.28.1. The AP’s own management IP belongs to VLAN 99. **IN-15-0 uses 192.168.36.79 for management even though its student clients belong to VLAN 36.** The third octet does not encode the VLAN ID.

### Step B · Validate one switch branch

Start with an isolated switch and a reachable management session. Verify management before and after each change. In the switch’s port settings compare the native network and the custom tagged list with [Profils.csv](../FSB_Etude/Profils.csv). Native management must agree at both ends. If a change loses the switch, use the preserved local recovery path and restore the previous port profile before continuing. [UniFi port VLAN assignment](https://help.ui.com/hc/en-us/articles/26136855808919-Switch-Port-VLAN-Assignment-Trunk-Access-Ports).

| Port or pair | Proposed native | Proposed allowed tags |
|---|---:|---|
| A11 ↔ B1 | 99 | 10, 20, 31–39, 40, 50, 100 |
| B16 ↔ Q9 | 99 | 10, 20, 36, 38, 40, 50 |
| Q1 and Q2 | 99 | 10, 20, 36, 40, 50 |
| Q4 | 99 | 10, 20, 38, 40, 50 |

Q1 needs student tag 36, Q4 needs 38 and the common uplink needs both. Each student AP profile carries one student network. Reserve VLAN 100 for the branch to SW-09. The proposed service port K5 remains disabled. Keep unused ports disabled in the bench design. Confirm a client can receive the expected lease before enabling further radios.

### Step C · Create and scope the SSIDs

In **Settings → WiFi**, select the intended client network and restrict each broadcast to its AP group. Verify every upstream port permits the selected VLAN. Do not broadcast the management VLAN as a client SSID. [UniFi WiFi and AP selection](https://help.ui.com/hc/en-us/articles/26136823938583-Creating-UniFi-WiFi-SSIDs).

| SSID | Intended clients and bands | Proposed policy to test |
|---|---|---|
| FSB-Admin | VLAN 10 · 5 GHz | Enterprise group for approved administrative applications |
| FSB-Staff | VLAN 20 · 5 GHz | Enterprise group for teaching resources and Internet |
| FSB-Etudiants | One of VLANs 31–39 · both | Enterprise group, scoped by the AP’s RAD profile |
| FSB-Guest | VLAN 40 · both | Captive portal, Internet only, client isolation, proposed 5 Mb/s limit |
| FSB-IoT | VLAN 50 · 2.4 GHz | Individual device credentials where supported, required services only |

The proposed Enterprise SSIDs depend on a working RADIUS service, group authorization, a trusted server certificate and compatible clients. Prefer test certificates and confirm server validation. Do not weaken the test to a shared campus password. Record a missing identity service as an unmet prerequisite.

**Student roaming deserves its own test.** RAD-31 through RAD-39 are disjoint AP groups. Check whether your controller version accepts the repeated student SSID across disjoint groups. If it does not, validate an identity-based assignment in the lab before choosing an alternative. Keep tag permissions consistent. A move from AP06 to IN-15-0 crosses from the proposed VLAN 38 to 36. A lease change can interrupt an application session. The game’s short handover timer does not demonstrate real session continuity.

### Step D · Test isolation and recovery

Define explicit policy for traffic to the gateway as well as traffic between client networks. The pilot requires client access to approved DHCP, DNS, time services and authorized applications, with management limited to designated operators. Apply equivalent controls to IPv6 before enabling it. Test with authorized lab devices and controlled endpoints. [UniFi zone policies](https://help.ui.com/hc/en-us/articles/115003173168-Zone-Based-Firewalls-in-UniFi) · [Client and network isolation](https://help.ui.com/hc/en-us/articles/18965560820247-Implementing-Network-and-Client-Isolation-in-UniFi) · [Guest portals](https://help.ui.com/hc/en-us/articles/115000166827-UniFi-Hotspots-and-Captive-Portals).

| Test | Expected result | Evidence to retain |
|---|---|---|
| Enroll a lab AP | Management remains reachable from the operations workstation | Device name, port and IP |
| Join through Q1 then Q4 | A student receives the intended VLAN 36 then 38 lease | Before/after addresses and any session interruption |
| Use an unapproved identity | The protected SSID refuses admission | Sanitized authentication outcome |
| Test guests on one AP and on two APs | Guests can reach only onboarding resources before login, then permitted Internet destinations. Peer and management access stays blocked | Same-AP and cross-AP results |
| Test an IoT device | Only its approved service is reachable | Service result and policy name |
| Restore the lab baseline | Management and expected original connectivity return | Backup identifier and recovery time |

Stop the rollout if a management path fails, a client lands in the wrong subnet, or isolation is incomplete. Restore the last verified configuration on the isolated bench. Document any gaps before considering a real campus pilot.

## 8. Run the E012 comparison

![Raghed compares the two simulated readings.](images/Case.png)

1. In Godot, approach Inès at the starting position and press **T**. Let the mission set its comparison load. Keep the same provider and crowd through the two readings.
2. Walk to the gold AP06 objective. Use **M** for the handheld display, **J** for the link details and **X** to record. Note the actual serving AP, band, channel, RX, return path, rate and limiting factor.
3. Use **1** to reach building 15 and **E** to enter. Locate E012 on the ground floor. Take the second reading with **X**. Read the serving AP from the scanner rather than assuming proximity guarantees association.
4. Open the corresponding cloud floor, select **WiFi** and the same band, and compare the spatial pattern near both points. The UI coverage colors describe the radio layer. The game’s throughput additionally depends on shared load and its operator scenario. Keep separate columns for the two sources.
5. After the mission, hold the position and change only the simulated user count with **N**. Then hold the count and change the access profile with **B**. If RX is stable while rates change, investigate the sharing assumptions before adding APs.
6. For an indoor placement test, switch to the building cutaway and run the same floor with one and then three APs. Hold the band, door state and floor fixed. The extra radios are temporary. They have no entries in the baseline port map.

The earlier exterior-only calculation found 45.67% of sampled cells at or above −67 dBm for A and 68.59% for B on 5 GHz. Both runs used 20 dBm EIRP and the same vegetation grid. This is a gain of 22.92 percentage points. It is a local model result. It is neither the cloud heatmap percentage nor a site survey. See [simulation assumptions and numerical checks](simulation.md) for a reproducible comparison.

**Capacity check.** 2,768 simultaneous users at 5 Mb/s would require 13.84 Gb/s before overhead if all traffic went off campus. That exceeds both the pilot’s single 1 Gb/s WAN handoff and the 10 Gb/s core-to-gateway link. More coverage alone cannot meet that workload. Verify busy-hour concurrency, local versus Internet traffic and the contracted uplink before sizing the next design.

## 9. Record and verify changes

Keep the original versioned schedules intact. For a new variant, note the floor, coordinate system, wall assumptions, affected APs and reasons for movement. Make a separate copy of any real observations using [the worksheet](measurement-template.csv). Distinguish **Design Center prediction**, **Godot estimate** and **site observation** in the source column. Never fill an unmeasured observation with an estimate. Avoid collecting usernames, device identifiers or credentials.

From the checkout root, run the offline consistency check with Python 3.10 or newer.

```sh
python tools/verify_study.py
```

The expected baseline is **39 building-storeys, 47 APs, 21 access switches, 69 links and 15 proposed VLANs**. The script compares the schedules and Godot data, checks endpoint pairs and allowed tags, verifies address pools and confirms that the directory matches. It makes no network calls. After intentional, coordinated edits, regenerate the directory with `python tools/verify_study.py --write-index` and review the diff. It cannot check the cloud canvas or a physical switch.

| Symptom | First check |
|---|---|
| Only eight APs appear | Open the consolidated project. The exterior A/B studies are independent |
| 39 APs appear | Check for the eight B masts on the ground plan and verify the project title |
| The floor stack drifts apart | Confirm the 400 m width and unchanged margins on each full sheet, then align two distant corners |
| A door looks open but the heatmap has a hard boundary | Inspect the wall object beneath the drawing, material and any double wall |
| A client joins but receives no lease | Compare the AP group and the VLAN allowed at every hop, then check the intended DHCP pool |
| Strong RSSI with slow downloads | Hold the serving AP and band fixed, vary user count, then vary the WAN scenario |
| Results disagree between tools | Check heights, wall material, clients, selection of floor, band, antenna and power assumptions before comparing |

**For a field review**, use repeatable locations at both ends of a corridor, beside an exterior AP, across a floor boundary and in a busy public space. Include points outside those used to tune B. Record client type, time, crowd, test endpoint and the signal in each direction where available. Separate a local throughput test from an Internet test. Repeat at peak and off-peak hours. Save the evidence behind any recommendation to move, add or remove an AP.
