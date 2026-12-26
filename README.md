# Dybenko Street

Leningrad, winter 1988. Investigator Mikhail receives case 47. The game opens with his 39-second voice memo, staged in real time on the street. At the end you take control of Mikhail beside the stretcher at the apartment entrance. Follow the [cleared pavement](tools/level1/Walkways.jpg) straight out to the street. Across the tram tracks, follow the wide cleared path to **ГАСТРОНОМ**. Walk through the open double doors beneath **ВХОД**. The bread racks are on the left, the sausage counter is on the right, and the egg shelves stand beside the cheese counter at the back. Inspect the eggs, then turn the camera to trigger the vision. Return to the street through **ВЫХОД** by the checkout.

The pharmacy and its **АПТЕКА** sign stay lit throughout the level. The doors start closed and the pharmacy is empty. Find the floating orderly beside the patrol car. From within 3 m, aim the flashlight directly at him until he disappears. The grocery closes, the pharmacy doors open and Oleg appears inside.

Follow the sidewalk past **СОЮЗПЕЧАТЬ** to [**АПТЕКА**](tools/level1/Pharmacy.jpg). Enter through the open double doors. After one or two reaches for medicine, Oleg, the doctor, walks to **ВЫДАЧА ЛЕКАРСТВ** and asks «Что Вы хотели?» once per visit. Stand in front of his window and press **F** or **A** when **Поговорить** appears to hear his account. Go around the right end of the glass counter to explore the dispensary and medicine cabinets.

After Oleg’s story, walk straight across the tracks from the pharmacy to the brightly lit apartment entrance. The tram is parked near the barrier at the far end of the street.

## Play

Download the [Windows pre-alpha](https://github.com/justaddsomeecho/DybenkoStreet/releases/download/pre-alpha/Dybenko-Windows-x64.zip), extract the ZIP and run `Dybenko.exe` on x86-64 Windows with an OpenGL 3.3 graphics driver. The executable contains the game data. Keep the two license files with the build when distributing it.

![Mikhail approaching the patrol car on Dybenko Street](tools/level1/Ment-gameplay.png)

Walk toward the flashing patrol car and press Left Shift to switch from walking to running. Raise the flashlight at the noticeboard beside an apartment entrance. The board, handles and pipes cast shadows as you move the beam. Leave room to extend his arm. Mikhail pulls the light in when he reaches a wall.

The [RAF ambulance](tools/level1/Ambulance.jpg) waits at the curb with the headlights on. Follow the path from the stretcher to the [rear hatch](tools/level1/Loading.jpg). The engine idles throughout the opening and free exploration.

| Input | Action |
| --- | --- |
| Space | Skip the opening or return to the pharmacy window during Oleg’s account |
| F1 | Switch between Russian and English titles and captions in either cutscene |
| Left stick or WASD | Walk relative to the camera. Tilt the stick partway to walk slowly. |
| Left Shift or LS (left stick click) | Toggle running on or off. Flashlight inspection keeps its slower pace. |
| Right stick or mouse | Orbit the officer and tilt the camera |
| Hold right mouse button or left trigger | Raise the flashlight and aim it at the centre of the view |
| F or controller A | Stand within 1.05 m of the egg counter in **ГАСТРОНОМ** to take an egg («Осмотреть яйца»), in front of the shutter at **СОЮЗПЕЧАТЬ** to knock three times («Постучать»), or at the pharmacy window to speak to Oleg («Поговорить»). |
| Alt + Enter or Alt + keypad Enter | Toggle fullscreen and return to the previous window size or maximized state. |
| START or Esc | Press twice within 1.5 seconds to quit |

## Source and build

Import [game/project.godot](game/project.godot) in Godot 4.8 and run the main scene. The street is built on startup. The briefing and gameplay share Mikhail’s [Ment-MP2-v12 model](game/art/Ment-MP2-v12.glb) and 99-bone skeleton. The street reference photos and video stay outside the export.

- `street.gd` manages input, weather, lighting and the shoulder camera. The camera sweeps a sphere along its path, shifts up and inward around shelves, then eases back into position.
- The officer slides along walls with a grounded 0.40 m radius capsule. Three waist-height rays steer forward movement away from obstacle edges. Tune `avoidance_steer_strength` (2.5) and `avoidance_probe_distance` (0.65 m) on the Dybenko scene root. Wall proximity leaves the torso and head alone. [The officer rig](game/officer.gd) sweeps the glove and reflector toward the intended grip, then shortens the left-hand IK reach if either would hit a wall.
- [The opening](game/level1/opening.gd) follows the Russian soundtrack. [The director](game/level1/film.gd) animates the gameplay officer and camera. Both completion and skip run the final pose before enabling movement. The same stretcher, evidence and flashlight remain in the scene.
- `district.gd` places buildings, tram infrastructure, vehicles and props. Each doorway registers its path with `approach()`. The same rectangles guide snowbanks, kerbs, railings, pavement shading, footprints and footstep sounds. `CLEARING` widens the landing around the stretcher. `batch.gd` assembles meshes for the static sections and moving body parts.
- [Locomotion](game/locomotion.gd) plants each boot in world coordinates, samples the ground under the sole and rolls from heel to toe. [The officer rig](game/officer.gd) samples the gait clips by stride phase and solves both knees to keep the boots on the ground. `tracks.gd` and `ambience.gd` use the same foot contact for prints, powder, droplets and sound.
- `fixtures.gd`, `gutter.gd`, `interiors.gd` and `vehicle_trim.gd` add street fittings, drainage, leaf litter, vehicle interiors, lights and wheels. `grocery.gd` and `stock.gd` furnish the shop, including the shelves, scales, checkout and stock. The street and grocery share one doorway. The main and flashlight cameras independently skip sections beyond their view.
- [The pharmacy](game/pharmacy.gd) replaces the closed Хлеб frontage in `district.gd`. [The print atlas](game/art/pharmacy.png) supplies the labels and notices. When the flashlight hits the floating orderly at close range, `street.gd` closes the grocery and opens the pharmacy. Both door leaves move with their glass and collision. Vrach spawns once. The interior, lettering, crosses and canopy lamps stay on throughout.
- [Vrach](game/vrach.gd) uses the [masked doctor model](game/art/vrach.glb) with the shared rig and foot placement. From the street, the routine runs while Mikhail is nearby and the camera faces the storefront. Vrach walks to a randomly chosen stocked bay, turns to the cabinet and plays `Grab_Shelf_Item`, blending in `Grab_Floor_Item` for the lower row. The right hand targets a package or bottle registered by `pharmacy.gd`. The stock stays in place. Once Mikhail crosses the doorway, Vrach makes one or two shelf grabs even if the camera turns away. Only hand contacts after entry count. Vrach favors shelves toward the dispensing window, yields to Mikhail in the aisle, then steps up to the window and plays the [greeting](game/art/vrach_greeting.wav) from his head position. He waits there until Mikhail leaves or starts the conversation. Leaving early cancels the greeting.
- [Oleg’s account](game/level1/oleg.gd) follows [the pharmacy plot](plot-vrach-cutscene.txt). The 49-second sequence uses the dim green light from the grocery vision. On completion or Space, Mikhail returns to an empty window. Oleg, his collision and the conversation prompt disappear for the rest of the level. The pharmacy stays open. The lights, including the flashlight, pulse green in time with the [heartbeat](game/art/heartbeat.wav). The apartment entrance directly across the street from the pharmacy keeps a steady, bright yellow-white light. The heartbeat speeds up smoothly from 50 BPM at 16 m or farther to 110 BPM within 2 m of that door. It slows again as Mikhail moves away.
- `winter.gdshader` shades the coat, skin, glazing, metalwork, slush and paving. Street lamps use a baked depth atlas with animated shadows from the character. `torch_shadows.gd` draws a separate 640 × 640 depth view from the hand-held flashlight. The camera pass traces nearby reflections on wet surfaces and shades contact points.
- `ambulance.gd` builds the parked van from the four local references in `skoraya/`. It defines the positions of the engine, tailpipe and lamps. `tools/idle.py` generates its looping sound and `tools/level1/lettering.py` typesets its markings.

[Mikhail’s rig](game/officer.gd) reads eight animations directly from the GLB. The opening blends `Hold_Document` onto the upper body for the case file, then uses `Walk` and `Idle` on the way to the stretcher. `Flashlight_Grip` controls the left hand during inspection and free play. The game blends `Idle`, `Walk` and `Run` by movement speed while preserving the grip and aiming the beam.

The [interaction prompt](game/interaction.gd) follows the last input device. At [the kiosk](game/kiosk.gd), it appears only within the width of the closed shutter under the opening hours sign. Mikhail steps into reach, turns and plays `Knock_Door` once, stretching the clip by 30% to leave 217 ms between knocks. The [import script](game/ment_import.gd) removes the single rest keys Godot adds outside the clip so the legs can finish their step. Each strike plays a [thud](game/art/kiosk_knock.wav) at Blender frames 11, 16 and 21 (0.433, 0.650 and 0.867 seconds into playback). The [reply](game/art/kiosk_reply.wav) «Иди на хуй!» comes from inside the kiosk after his hand lowers. It uses the same Dmitri voice as the street dialogue, pitched down seven semitones. Movement resumes as the reply starts. The prompt returns once it finishes.

`Grab_Shelf_Item` (frames 1–42) moves the upper spine, neck and right arm over the current gait. `Grab_Floor_Item` (frames 1–48) includes hip translation and both legs for a planted crouch. At the egg counter Mikhail steps into reach of the nearest top tray and uses the shelf clip. The right hand closes on a front egg at frame 20 and holds it at chest height using frame 27. The floor clip remains available to the rig.

Export the eight NLA tracks separately at 30 fps. Keep [the import settings](game/art/Ment-MP2-v12.glb.import) beside the model when refreshing it. Only `Idle`, `Walk`, `Run` and `Hold_Document` loop. The import script removes extra single-key rest tracks from the knock and both grabs. If the rig or props change, check the hand contacts and the two boot profiles in `locomotion.gd` before exporting.

Blender builds Mikhail’s face from two portrait projections, vertex masks, and procedural skin detail. Before exporting a replacement GLB, bake the final Base Color of `Head` (2048 × 2048) and `In` (512 × 512) to sRGB PNGs on `UVMap` using the Cycles Emit pass. In an export copy, connect each bake directly to its Principled Base Color and embed both images. A direct export of the layered materials drops the portrait and iris tint. Run `ment_check.gd` with `-- --profiles` and a graphics display to review the result from both sides.

The optional print and material generators use Python with Pillow, NumPy and SciPy. They look for Noto Sans, Serif and Mono in `/usr/share/fonts/google-noto/`. Run `python3 tools/surfaces.py`, `python3 tools/district_print.py` or `python3 tools/grocery_print.py` from the repository root to regenerate the material tiles, street artwork or grocery labels. All generated assets are already in `game/art/`.

### Verify and export

Install the matching Godot export templates. From the repository root, run these checks and build the Windows executable.

```sh
cd game
godot --headless --import
for test in ment_check grip_check stride_check sole_check ground_check contact_check clearance_check camera_check check controller_check grocery_check kiosk_check oleg_check
do
  godot --headless --fixed-fps 60 --script "../tools/$test.gd" || exit 1
done
for rate in 24 30 60 90 120 144
do
  godot --headless --fixed-fps "$rate" --script ../tools/refresh_check.gd || exit 1
done
godot --headless --export-release "Windows Desktop" ../Windows/Dybenko.exe
cd ../Windows
zip -9 ../Dybenko-Windows-x64.zip Dybenko.exe COPYRIGHT.txt LICENSE.txt README.txt
```

[The level check](tools/check.gd) verifies the pharmacy is lit, closed and empty after both opening paths. It then opens the pharmacy and walks from the street inside, behind the counter and back out across the tracks to the apartment steps. It checks collisions at the window, counter and cabinets, dry footsteps and the absence of the grocery entry trigger. It also checks Vrach’s distance and camera triggers, yielding in the aisle, turns and hand placement at two shelf heights. It exercises both grab counts, the greeting at the dispensing window, the route behind Vrach and the reset on exit. The [conversation check](tools/oleg_check.gd) covers the position and timing of both prompts, switching captions, skipping and full playback. It checks the flashlight trigger before the conversation, the empty pharmacy on re-entry and both peaks of the heartbeat across a loop boundary. It checks the pulse rate on approach and retreat. Run it on a display with `DYB_SHOTS` and `--disable-render-loop --audio-driver Dummy` to capture both prompts and selected shots.

The [kiosk check](tools/kiosk_check.gd) exercises keyboard and controller prompts, rejects presses outside the shutter area, and measures the skinned glove against the shutter at each thud. It checks the reply timing and repeat presses. Run it with a display and `DYB_SHOTS` to capture the prompt, impact and rebound.

The grip check samples the animated gloves and cuffs at 60 Hz during the folder pickup, flashlight inspection and first five seconds of play. It checks the prop meshes, the car deck and the distance between each gripping hand and its prop. To capture close-ups, set `DYB_SHOTS` to an output directory and run the check without `--headless`.

The [clearance check](tools/clearance_check.gd) replays the same pose with a wall enabled and disabled. Only the flashlight arm's IK chain may change. It also checks the handoff, wrist, elbow and reflector clearance, steering at both edges of a wall, a centered approach and diagonal sliding.

The movement checks cover walking, strafing, reversing, turns, stalls, uneven snow, rails, threshold clearance and the grocery aisles. The [grocery check](tools/grocery_check.gd) verifies the first-entry remark and the one-time ЯЙЦО event. Append `-- --controller` to test A and the right stick. With a display and `DYB_SHOTS`, it captures the prompt, reach, grasp, carry, silhouette and green lighting. After F or controller A, Mikhail takes an egg and holds it until mouse movement or the right stick turns the camera. Walking, the pickup camera movement and stick drift inside the dead zone leave the vision pending. The [orderly’s portrait](game/art/sanitar.jpg) appears as a single silhouette against green light for two seconds. The [outline](game/art/sanitar_mask.svg) follows the photo in pixel coordinates. The figure grows while the green light behind it stays the same size. The vision fades in and out over 100 ms at each end. The [laugh](game/art/laugh+reverb.mp3) plays once from the start and finishes after control returns. Movement, camera, run and aim pause for the two seconds. Fullscreen and exit shortcuts remain available. At 100 ms the silhouette hides the transition back to flashlight idle. The held egg disappears, the trays spoil, the lighting changes and the body moves. Under the green lights, the orderly hovers upright beside the patrol car, facing along the rails toward the grocery with his feet 1.5 m above the road. A direct flashlight hit makes him disappear only when Mikhail is within 3 m, measured horizontally along the ground. This restores normal street lighting and opens the pharmacy. The same hit closes both grocery doors for the rest of the playthrough. Dark frosted glass fills the doorway. The interior, window backlights and two lamps beneath the sign go dark, and the lamp hum stops. The ГАСТРОНОМ sign stays lit. Mikhail reacts once, 400 ms later. The check covers continuous growth, the laugh, the empty stretcher, beam obstruction by the car, the reaction, door collision and the release of the interior meshes and their flashlight shadow copies. The camera test checks both travel directions as the player aims and turns beside the shelf edges. The refresh test repeats one input sequence at six frame rates, checking the final position, footfall count and the motion of the camera and wrist.

[The sole check](tools/sole_check.gd) follows each skinned boot along flat pavement between the rails. After one second of acceleration, it measures the horizontal movement of the lowest tread point between adjacent frames. Selecting the same vertex in both frames allows the support point to roll forward. These results cover five seconds at each speed, sampled at 60 Hz.

| Pace | Mean movement per frame before | Mean movement per frame with MP2 v11 |
| --- | ---: | ---: |
| Walk at 1.94 m/s | 4.683 mm | 0.004 mm |
| Run at 2.70 m/s | 6.579 mm | 0.005 mm |

To measure a previous build, run `godot --headless --main-pack /path/to/previous/Dybenko.exe --fixed-fps 60 --script "$PWD/tools/sole_check.gd" -- --measure` from the repository root. Measurement mode reports the values without applying the current thresholds.

The following checks need a graphics display. Run them from the repository root. The window test sends Alt+Enter with the main and keypad Enter keys during the opening and gameplay. It checks that the game fills the screen, ignores repeated presses while the key is held and returns to the previous window size or maximized state. The next three verify the flashlight, surface effects and doorway visibility. The last two save stills and a 60 Hz image sequence. Set `DYB_SHOTS` to an absolute output directory.

```sh
export DYB_SHOTS="$PWD/.ment-build/shots"
mkdir -p "$DYB_SHOTS"
godot --path game --disable-render-loop --script ../tools/window_test.gd
godot --path game --fixed-fps 60 --script ../tools/light_check.gd
godot --path game --fixed-fps 60 --disable-render-loop --script ../tools/contact_check.gd
godot --path game --fixed-fps 60 --disable-render-loop --script ../tools/visibility_check.gd
godot --path game --fixed-fps 60 --script ../tools/study.gd -- street entrance kiosk checkout
godot --path game --fixed-fps 60 --disable-render-loop --script ../tools/showcase.gd -- street
```

[The capture script](tools/showcase.gd) drives the normal movement, camera and inspection code. Choose `pickup` or `file` for the opening, `stride` or `snow` for the side views, and `street`, `turn`, `tram`, `booth`, `shop`, `aisle` or `landing` for the player camera. Each complete take also saves a JSON file with the frame number, side, speed and surface for every footfall. You can give a start frame, exclusive end frame and stride after the take name. For example, `-- aisle 0 180 15` captures every fifteenth frame of the first three seconds.

All required game assets are included. Mikhail’s [store remark](game/art/grocery_entry.wav) «Магазин ещё открыт? В такое время?» and [street reaction](game/art/street_reaction.wav) «А что это было?» were generated offline with Piper’s `ru_RU-dmitri-medium.onnx` voice. Vrach’s «Что Вы хотели?» was synthesized offline with Piper’s `ru_RU-denis-medium.onnx` at a length scale of 1.08 and volume of 0.87. Oleg’s [account](game/level1/oleg.wav) uses the same Denis voice. The MP4s and speech models are only used outside the game.

After moving static geometry or lamps, run `sh tools/bake.sh` from the repository root with a C compiler and Godot on PATH. The optional `GODOT` environment variable selects a specific engine binary. This refreshes the compressed light depth atlas. Changes to static geometry should preserve the generation seed unless you rebake.

The optional source generators in `tools/` recreate the procedural sounds, noise and print atlas. The print generator uses Python with Pillow, a local Noto Sans Condensed Black font and the output of `cc -O3 tools/noise.c -lm -o /tmp/dybenko_noise`. The rendering checks use `tools/photos.gd` and `tools/walk.gd` with `DYB_SHOTS` pointing to an existing output directory.

## Release files

The [pre-alpha release](https://github.com/justaddsomeecho/DybenkoStreet/releases/tag/pre-alpha) includes the Windows executable, controls and engine notices. The [starting view](tools/level1/Start.jpg) is an offline render of the gameplay camera after the handoff. The earlier [street preview](Preview.jpg) shows the patrol car area.

## Level 1 cutscene · Дело № 47

The [shot plan, storyboard and rendering instructions](tools/level1/README.md) cover the shared sequence. The earlier film predates the ambulance. The in-engine opening uses the current level.
