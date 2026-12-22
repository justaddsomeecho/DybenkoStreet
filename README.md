# Dybenko Street

Leningrad, winter 1988. Investigator Mikhail receives case 47. The game opens with his 39-second voice memo, staged in real time on the street. At the end you take control of Mikhail beside the stretcher at the apartment entrance. Follow the [cleared pavement](tools/level1/Walkways.jpg) straight out to the street. Across the tram tracks, follow the wide cleared path to **ГАСТРОНОМ**. Walk through the open double doors beneath **ВХОД**. The bread racks are on the left, the juice counter on the right, and the deli and dairy cases at the back. Return to the street through **ВЫХОД** by the checkout.

## Play

Download the [pre-alpha ZIP](https://github.com/justaddsomeecho/DybenkoStreet/releases/tag/pre-alpha), extract it and launch `Dybenko.exe` on x86-64 Windows with an OpenGL 3.3 graphics driver. The release includes the game data inside the executable. Keep the two license files with the build when distributing it.

The [RAF ambulance](tools/level1/Ambulance.jpg) waits at the curb with the headlights on. Follow the path from the stretcher to the [rear hatch](tools/level1/Loading.jpg). The engine idles throughout the opening and free exploration.

| Input | Action |
| --- | --- |
| Space | Skip to the same position at the entrance |
| F1 | Switch between Russian and English titles and captions during the opening |
| Left stick or WASD | Walk relative to the camera. Tilt the stick partway to walk slowly. |
| Left Shift or LS (left stick click) | Toggle fast walking on or off. Flashlight inspection keeps its slower pace. |
| Right stick or mouse | Orbit the officer and tilt the camera |
| Hold right mouse button or left trigger | Raise the flashlight and aim it at the centre of the view |
| Alt + Enter | Toggle fullscreen |
| START or Esc | Press twice within 1.5 seconds to quit |

## Source and build

Import [game/project.godot](game/project.godot) in Godot 4.7.2 and run the main scene. The street is built on startup. Both the [briefing](tools/level1/Ment-briefing.png) and [gameplay](tools/level1/Ment-gameplay.png) use the same skinned officer from [Ment.blend](Ment.blend). The street reference photos and video stay outside the export.

- `street.gd` manages the camera, movement, collision queries, weather and lights.
- [The opening](game/level1/opening.gd) follows the Russian soundtrack. [The director](game/level1/film.gd) animates the gameplay officer and camera. Both completion and skip run the final pose before enabling movement. The same stretcher, evidence and flashlight remain in the scene.
- `district.gd` places buildings, tram infrastructure, vehicles and props. Each doorway registers its path with `approach()`. The same rectangles guide snowbanks, kerbs, railings, pavement shading, footprints and footstep sounds. `CLEARING` widens the landing around the stretcher. `batch.gd` assembles meshes for the static sections and moving body parts.
- `officer.gd` binds the officer mesh to the walking and cinematic pivots. The director applies the folder and flashlight poses before the skeleton updates. `tracks.gd` and `ambience.gd` synchronize boot prints and sound to the walking cycle.
- `grocery.gd` builds the shop in the street scene from the storefront transform. The local photographs in `gastronom/` informed the layout. To regenerate the sign and package atlas, run `python3 tools/grocery_print.py` from the repository root with Pillow and Noto Sans Condensed Black installed.
- `winter.gdshader` evaluates street lighting, surface detail, fog, baked shadows and the moving character shadow.
- `ambulance.gd` builds the parked van from the four local references in `skoraya/`. It defines the positions of the engine, tailpipe and lamps. `tools/idle.py` generates its looping sound and `tools/level1/lettering.py` typesets its markings.

The native mesh and texture are included in `game/art/ment.res` and `game/art/ment.png`. To refresh them after editing the Blender model, run these two commands from the repository root. The exporter evaluates the active facial shape key, fits the T-pose to the game joints, and uses the original collection names, numbered materials and clothing part names to assign weights and surfaces. It writes intermediate arrays to `.ment-build/`.

```sh
blender --background Ment.blend --python-exit-code 1 --python tools/ment.py
godot --headless --path game --script ../tools/ment.gd
```

From the project directory, with the matching Godot export templates installed, run

```sh
cd game
godot --headless --import
godot --headless --fixed-fps 60 --script ../tools/ment_check.gd
godot --headless --fixed-fps 60 --script ../tools/grip_check.gd
godot --headless --fixed-fps 60 --script ../tools/check.gd
godot --headless --fixed-fps 60 --script ../tools/controller_check.gd
godot --headless --fixed-fps 60 --script ../tools/grocery_check.gd
godot --headless --export-release "Windows Desktop" ../Windows/Dybenko.exe
```

The grip check samples the animated gloves and cuffs at 60 Hz during the folder pickup, flashlight inspection and first five seconds of play. It checks the prop meshes, the car deck and the distance between each gripping hand and its prop. To capture close-ups, set `DYB_SHOTS` to an output directory and run the check without `--headless`.

The movement checks walk the officer from each playable entrance, the newsstand and the tram stop to the road. They also test collision clearance on either side of the centre line and check that boots leave prints only in snow.

All required game assets are included. The MP4s and speech model are only used outside the game. After moving static geometry or lamps, run `sh tools/bake.sh` from the repository root with a C compiler and Godot on PATH. The optional `GODOT` environment variable selects a specific engine binary. This refreshes the compressed light depth atlas. Changes to static geometry should preserve the generation seed unless you rebake.

The optional source generators in `tools/` recreate the procedural sounds, noise and print atlas. The print generator uses Python with Pillow, a local Noto Sans Condensed Black font and the output of `cc -O3 tools/noise.c -lm -o /tmp/dybenko_noise`. The rendering checks use `tools/photos.gd` and `tools/walk.gd` with `DYB_SHOTS` pointing to an existing output directory.

## Release files

[Windows ZIP](https://github.com/justaddsomeecho/DybenkoStreet/releases/download/pre-alpha/Dybenko-Windows-x64.zip) includes the executable, controls and engine notices. The [starting view](tools/level1/Start.jpg) is an offline render of the gameplay camera after the handoff. The earlier [street preview](Preview.jpg) shows the patrol car area.

## Level 1 cutscene · Дело № 47

The [shot plan, storyboard and rendering instructions](tools/level1/README.md) cover the shared sequence. The earlier film predates the ambulance. The in-engine opening uses the current level.
