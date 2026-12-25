# Dybenko Street

Leningrad, winter 1988. Investigator Mikhail receives case 47. The game opens with his 39-second voice memo, staged in real time on the street. At the end you take control of Mikhail beside the stretcher at the apartment entrance. Follow the [cleared pavement](tools/level1/Walkways.jpg) straight out to the street. Across the tram tracks, follow the wide cleared path to **ГАСТРОНОМ**. Walk through the open double doors beneath **ВХОД**. The bread racks are on the left, the sausage counter is on the right, and the egg shelves stand beside the cheese counter at the back. Return to the street through **ВЫХОД** by the checkout.

## Play

Download the [Windows pre-alpha](https://github.com/justaddsomeecho/DybenkoStreet/releases/download/pre-alpha/Dybenko-Windows-x64.zip), extract the ZIP and run `Dybenko.exe` on x86-64 Windows with an OpenGL 3.3 graphics driver. The executable contains the game data. Keep the two license files with the build when distributing it.

![Mikhail approaching the patrol car on Dybenko Street](tools/level1/Ment-gameplay.png)

Walk toward the flashing patrol car and press Left Shift to switch from walking to running. Raise the flashlight at the noticeboard beside an apartment entrance. The board, handles and pipes cast shadows as you move the beam. Leave room to extend his arm. Mikhail pulls the light in when he reaches a wall.

The [RAF ambulance](tools/level1/Ambulance.jpg) waits at the curb with the headlights on. Follow the path from the stretcher to the [rear hatch](tools/level1/Loading.jpg). The engine idles throughout the opening and free exploration.

| Input | Action |
| --- | --- |
| Space | Skip to the same position at the entrance |
| F1 | Switch between Russian and English titles and captions during the opening |
| Left stick or WASD | Walk relative to the camera. Tilt the stick partway to walk slowly. |
| Left Shift or LS (left stick click) | Toggle running on or off. Flashlight inspection keeps its slower pace. |
| Right stick or mouse | Orbit the officer and tilt the camera |
| Hold right mouse button or left trigger | Raise the flashlight and aim it at the centre of the view |
| F or controller A | Knock three times at the closed **СОЮЗПЕЧАТЬ** kiosk. Stand directly in front of the shutter under the opening hours sign, within 1.05 m. |
| Alt + Enter or Alt + keypad Enter | Toggle fullscreen and return to the previous window size or maximized state. |
| START or Esc | Press twice within 1.5 seconds to quit |

## Source and build

Import [game/project.godot](game/project.godot) in Godot 4.8 and run the main scene. The street is built on startup. The briefing and gameplay share Mikhail’s [Ment-MP2-v12 model](game/art/Ment-MP2-v12.glb) and 99-bone skeleton. The street reference photos and video stay outside the export.

- `street.gd` manages input, weather, lighting and the shoulder camera. The camera sweeps a sphere along its path, shifts up and inward around shelves, then eases back into position.
- [The opening](game/level1/opening.gd) follows the Russian soundtrack. [The director](game/level1/film.gd) animates the gameplay officer and camera. Both completion and skip run the final pose before enabling movement. The same stretcher, evidence and flashlight remain in the scene.
- `district.gd` places buildings, tram infrastructure, vehicles and props. Each doorway registers its path with `approach()`. The same rectangles guide snowbanks, kerbs, railings, pavement shading, footprints and footstep sounds. `CLEARING` widens the landing around the stretcher. `batch.gd` assembles meshes for the static sections and moving body parts.
- [Locomotion](game/locomotion.gd) plants each boot in world coordinates, samples the ground under the sole and rolls from heel to toe. [The officer rig](game/officer.gd) samples the gait clips by stride phase and solves both knees to keep the boots on the ground. `tracks.gd` and `ambience.gd` use the same foot contact for prints, powder, droplets and sound.
- `fixtures.gd`, `gutter.gd`, `interiors.gd` and `vehicle_trim.gd` add street fittings, drainage, leaf litter, vehicle interiors, lights and wheels. `grocery.gd` and `stock.gd` furnish the shop, including the shelves, scales, checkout and stock. The street and grocery share one doorway. The main and flashlight cameras independently skip sections beyond their view.
- `winter.gdshader` shades the coat, skin, glazing, metalwork, slush and paving. Street lamps use a baked depth atlas with animated shadows from the character. `torch_shadows.gd` draws a separate 640 × 640 depth view from the hand-held flashlight. The camera pass traces nearby reflections on wet surfaces and shades contact points.
- `ambulance.gd` builds the parked van from the four local references in `skoraya/`. It defines the positions of the engine, tailpipe and lamps. `tools/idle.py` generates its looping sound and `tools/level1/lettering.py` typesets its markings.

[Mikhail’s rig](game/officer.gd) reads six animations directly from the GLB. The opening blends `Hold_Document` onto the upper body for the case file, then uses `Walk` and `Idle` on the way to the stretcher. `Flashlight_Grip` controls the left hand during inspection and free play. The game blends `Idle`, `Walk` and `Run` by movement speed while preserving the grip and aiming the beam.

[The kiosk](game/kiosk.gd) shows the prompt for the last input device only within the width of the closed shutter. Mikhail steps into reach, turns and plays `Knock_Door` once. The [import script](game/ment_import.gd) removes the single rest keys Godot adds outside the clip so the legs can finish their step. Each strike plays a [thud](game/art/kiosk_knock.wav) at Blender frames 11, 16 and 21 (0.333, 0.500 and 0.667 seconds). The [reply](game/art/kiosk_reply.wav) «Иди на хуй!» comes from inside the kiosk after his hand lowers. It uses the same Dmitri voice as the street dialogue, pitched down seven semitones. Movement resumes as the reply starts. The prompt returns once it finishes.

Export the six NLA tracks separately at 30 fps. Keep [the import settings](game/art/Ment-MP2-v12.glb.import) beside the model when refreshing it. They loop all clips except `Flashlight_Grip` and `Knock_Door`. If the rig or props change, check the hand contacts and the two boot profiles in `locomotion.gd` before exporting.

Blender builds Mikhail’s face from two portrait projections, vertex masks, and procedural skin detail. Before exporting a replacement GLB, bake the final Base Color of `Head` (2048 × 2048) and `In` (512 × 512) to sRGB PNGs on `UVMap` using the Cycles Emit pass. In an export copy, connect each bake directly to its Principled Base Color and embed both images. A direct export of the layered materials drops the portrait and iris tint. Run `ment_check.gd` with `-- --profiles` and a graphics display to review the result from both sides.

The optional print and material generators use Python with Pillow, NumPy and SciPy. They look for Noto Sans, Serif and Mono in `/usr/share/fonts/google-noto/`. Run `python3 tools/surfaces.py`, `python3 tools/district_print.py` or `python3 tools/grocery_print.py` from the repository root to regenerate the material tiles, street artwork or grocery labels. All generated assets are already in `game/art/`.

### Verify and export

Install the matching Godot export templates. From the repository root, run these checks and build the Windows executable.

```sh
cd game
godot --headless --import
for test in ment_check grip_check stride_check sole_check ground_check contact_check clearance_check camera_check check controller_check grocery_check kiosk_check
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

The [kiosk check](tools/kiosk_check.gd) exercises keyboard and controller prompts, rejects presses outside the shutter area, and measures the skinned glove against the shutter at each thud. It checks the reply timing and repeat presses. Run it with a display and `DYB_SHOTS` to capture the prompt, impact and rebound.

The grip check samples the animated gloves and cuffs at 60 Hz during the folder pickup, flashlight inspection and first five seconds of play. It checks the prop meshes, the car deck and the distance between each gripping hand and its prop. To capture close-ups, set `DYB_SHOTS` to an output directory and run the check without `--headless`.

The movement checks cover walking, strafing, reversing, turns, stalls, uneven snow, rails, threshold clearance and the grocery aisles. The grocery check verifies the first-entry remark and the one-time ЯЙЦО event. Within three metres of the counter, the flashlight must reach the egg shelves, scale tray or sign. The [orderly’s portrait](game/art/sanitar.jpg) appears as a single silhouette against green light for two seconds. The [outline](game/art/sanitar_mask.svg) follows the photo in pixel coordinates. The figure grows throughout, with a 100 ms fade at each end. The [laugh](game/art/laugh+reverb.mp3) plays once from the start and finishes after control returns. Movement, camera, run and aim pause for the two seconds. Fullscreen and exit shortcuts remain available. The eggs, lighting and body position change 100 ms into the vision. Under the green lights, the orderly hovers upright beside the patrol car, facing along the rails toward the grocery with his feet 1.5 m above the road. A direct flashlight hit makes him disappear and restores normal lighting only when Mikhail is within 3 m, measured horizontally along the ground. The same hit closes both grocery doors for the rest of the playthrough. Dark frosted glass fills the doorway. The interior, window backlights and two lamps beneath the sign go dark, and the lamp hum stops. The ГАСТРОНОМ sign stays lit. Mikhail reacts once, 400 ms later. The check covers continuous growth, the laugh, the empty stretcher, beam obstruction by the car, the reaction, door collision and the release of the interior meshes and their flashlight shadow copies. The camera test checks both travel directions as the player aims and turns beside the shelf edges. The refresh test repeats one input sequence at six frame rates, checking the final position, footfall count and the motion of the camera and wrist.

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

All required game assets are included. Mikhail’s [store remark](game/art/grocery_entry.wav) «Магазин ещё открыт? В такое время?» and [street reaction](game/art/street_reaction.wav) «А что это было?» were generated offline with Piper’s `ru_RU-dmitri-medium.onnx` voice. The MP4s and speech model are only used outside the game.

After moving static geometry or lamps, run `sh tools/bake.sh` from the repository root with a C compiler and Godot on PATH. The optional `GODOT` environment variable selects a specific engine binary. This refreshes the compressed light depth atlas. Changes to static geometry should preserve the generation seed unless you rebake.

The optional source generators in `tools/` recreate the procedural sounds, noise and print atlas. The print generator uses Python with Pillow, a local Noto Sans Condensed Black font and the output of `cc -O3 tools/noise.c -lm -o /tmp/dybenko_noise`. The rendering checks use `tools/photos.gd` and `tools/walk.gd` with `DYB_SHOTS` pointing to an existing output directory.

## Release files

The [pre-alpha release](https://github.com/justaddsomeecho/DybenkoStreet/releases/tag/pre-alpha) includes the Windows executable, controls and engine notices. The [starting view](tools/level1/Start.jpg) is an offline render of the gameplay camera after the handoff. The earlier [street preview](Preview.jpg) shows the patrol car area.

## Level 1 cutscene · Дело № 47

The [shot plan, storyboard and rendering instructions](tools/level1/README.md) cover the shared sequence. The earlier film predates the ambulance. The in-engine opening uses the current level.
