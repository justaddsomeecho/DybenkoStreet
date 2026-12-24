# Dybenko Street

Leningrad, winter 1988. Investigator Mikhail receives case 47. The game opens with his 39-second voice memo, staged in real time on the street. At the end you take control of Mikhail beside the stretcher at the apartment entrance. Follow the [cleared pavement](tools/level1/Walkways.jpg) straight out to the street. Across the tram tracks, follow the wide cleared path to **ГАСТРОНОМ**. Walk through the open double doors beneath **ВХОД**. The bread racks are on the left, the sausage counter is on the right, and the egg shelves stand beside the cheese counter at the back. Return to the street through **ВЫХОД** by the checkout.

## Play

Download the [pre-alpha ZIP](https://github.com/justaddsomeecho/DybenkoStreet/releases/tag/pre-alpha), extract it and launch `Dybenko.exe` on x86-64 Windows with an OpenGL 3.3 graphics driver. The release includes the game data inside the executable. Keep the two license files with the build when distributing it.

The [RAF ambulance](tools/level1/Ambulance.jpg) waits at the curb with the headlights on. Follow the path from the stretcher to the [rear hatch](tools/level1/Loading.jpg). The engine idles throughout the opening and free exploration.

| Input | Action |
| --- | --- |
| Space | Skip to the same position at the entrance |
| F1 | Switch between Russian and English titles and captions during the opening |
| Left stick or WASD | Walk relative to the camera. Tilt the stick partway to walk slowly. |
| Left Shift or LS (left stick click) | Toggle running on or off. Flashlight inspection keeps its slower pace. |
| Right stick or mouse | Orbit the officer and tilt the camera |
| Hold right mouse button or left trigger | Raise the flashlight and aim it at the centre of the view |
| Alt + Enter or Alt + keypad Enter | Toggle fullscreen and return to the previous window size or maximized state. |
| START or Esc | Press twice within 1.5 seconds to quit |

## Source and build

Import [game/project.godot](game/project.godot) in Godot 4.8 and run the main scene. The street is built on startup. The briefing and gameplay share Mikhail’s [Ment-MP2-v11 model](game/art/Ment-MP2-v11.glb) and 99-bone skeleton. The street reference photos and video stay outside the export.

- `street.gd` manages input, weather, lighting and the shoulder camera. The camera sweeps a sphere along its path, shifts up and inward around shelves, then eases back into position.
- [The opening](game/level1/opening.gd) follows the Russian soundtrack. [The director](game/level1/film.gd) animates the gameplay officer and camera. Both completion and skip run the final pose before enabling movement. The same stretcher, evidence and flashlight remain in the scene.
- `district.gd` places buildings, tram infrastructure, vehicles and props. Each doorway registers its path with `approach()`. The same rectangles guide snowbanks, kerbs, railings, pavement shading, footprints and footstep sounds. `CLEARING` widens the landing around the stretcher. `batch.gd` assembles meshes for the static sections and moving body parts.
- [Locomotion](game/locomotion.gd) plants each boot in world coordinates, samples the ground under the sole and rolls from heel to toe. [The officer rig](game/officer.gd) samples the gait clips by stride phase and solves both knees to keep the boots on the ground. `tracks.gd` and `ambience.gd` use the same foot contact for prints, powder, droplets and sound.
- `fixtures.gd`, `gutter.gd`, `interiors.gd` and `vehicle_trim.gd` add street fittings, drainage, leaf litter, vehicle interiors, lights and wheels. `grocery.gd` and `stock.gd` furnish the shop, including the shelves, scales, checkout and stock. The street and grocery share one doorway. The main and flashlight cameras independently skip sections beyond their view.
- `winter.gdshader` shades the coat, skin, glazing, metalwork, slush and paving. Street lamps use a baked depth atlas with animated shadows from the character. `torch_shadows.gd` draws a separate 640 × 640 depth view from the hand-held flashlight. The camera pass traces nearby reflections on wet surfaces and shades contact points.
- `ambulance.gd` builds the parked van from the four local references in `skoraya/`. It defines the positions of the engine, tailpipe and lamps. `tools/idle.py` generates its looping sound and `tools/level1/lettering.py` typesets its markings.

[Mikhail’s rig](game/officer.gd) reads the five animations directly from the GLB. The opening blends `Hold_Document` onto the upper body for the case file, then uses `Walk` and `Idle` on the way to the stretcher. `Flashlight_Grip` controls the left hand during inspection and free play. The game blends `Idle`, `Walk` and `Run` by movement speed while preserving the grip and aiming the beam.

Keep [the import settings](game/art/Ment-MP2-v11.glb.import) beside the model when refreshing it. They set the sample rate to 30 fps and loop all clips except the static flashlight grip. If the rig or props change, check the hand contacts and the two boot profiles in `locomotion.gd` before exporting.

From the project directory, with the matching Godot export templates installed, run

```sh
cd game
godot --headless --import
godot --headless --export-release "Windows Desktop" ../Windows/Dybenko.exe
```

All required game assets are included. The MP4s and speech model are only used outside the game. After moving static geometry or lamps, run `sh tools/bake.sh` from the repository root with a C compiler and Godot on PATH. The optional `GODOT` environment variable selects a specific engine binary. This refreshes the compressed light depth atlas. Changes to static geometry should preserve the generation seed unless you rebake.

The optional source generators in `tools/` recreate the procedural sounds, noise and print atlas. The print generator uses Python with Pillow, a local Noto Sans Condensed Black font and the output of `cc -O3 tools/noise.c -lm -o /tmp/dybenko_noise`. The rendering checks use `tools/photos.gd` and `tools/walk.gd` with `DYB_SHOTS` pointing to an existing output directory.

## Release files

[Windows ZIP](https://github.com/justaddsomeecho/DybenkoStreet/releases/download/pre-alpha/Dybenko-Windows-x64.zip) includes the executable, controls and engine notices. The [starting view](tools/level1/Start.jpg) is an offline render of the gameplay camera after the handoff. The earlier [street preview](Preview.jpg) shows the patrol car area.

## Level 1 cutscene · Дело № 47

The [shot plan, storyboard and rendering instructions](tools/level1/README.md) cover the shared sequence. The earlier film predates the ambulance. The in-engine opening uses the current level.
