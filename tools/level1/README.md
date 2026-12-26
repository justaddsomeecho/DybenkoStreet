# Level 1 · Дело № 47

[Isolated Russian monologue](Mikhail.wav)

**39 seconds · 24 fps · 1920 × 1080 · H.264 · stereo AAC**

For editing, the [music and effects](music-effects.wav), [Russian transcript](ru.srt) and [English translation](en.srt) all start at the same timeline position as the movie. The dialogue-free audio is the stereo mix before the master fades.

## Scene plan

Mikhail recounts his first look at the case in a voice memo. The click of the recorder on the patrol car starts the narration. The camera follows his attention from the file to the victim and back to the one clue he cannot explain.

The [plot](../../plot-level1.txt) places the discovery in an apartment entrance. The examination takes place a little later, with the victim on a stretcher at the existing threshold opposite the grocery. The stairwell stays offscreen. The numbered file, time of night and duty officer’s remark were written for this scene. Mikhail voices the entire account, including the quotation.

![Twelve shots in order, left to right and top to bottom](Storyboard.jpg)

| Start | Picture | Mikhail’s recording |
| --- | --- | --- |
| 00.00 | Rise from the rails toward the patrol car. The tram bell carries across the street. | |
| 04.25 | Look down at the pocket recorder and the file. Mikhail reaches in and picks up case 47. | В два пятнадцать мне передали дело. |
| 08.25 | Reverse to his face as he looks up from the cover. | Дежурный ещё усмехнулся… «Миша, ты ведь не брезгливый?» |
| 11.75 | Track him along the snow-covered sidewalk. | Улица Дыбенко. |
| 15.50 | Move past his shoulder to reveal the lit doorway and stretcher. | В подъезде нашли убитого. |
| 18.75 | Follow the flashlight onto the shrouded man and his work coat. | Санитар из морга. |
| 19.96 | Close on the orderly’s pass and red cross. | |
| 21.50 | Push in on a cracked, discoloured egg inside the breast pocket. | В нагрудном кармане — яйцо. Тухлое. |
| 25.75 | Mikhail recoils, then turns the light. | Я-то думал, от него так несёт. |
| 28.50 | Frame the stained trousers, the limp hand and evidence marker 2. | А у бедняги штаны полны жидкого кала. |
| 31.75 | Hold on Mikhail as he considers the second clue. | Со штанами-то всё понятно. |
| 35.50 | Tilt from the egg to his face, shift focus and cut the tape. Fade to black. | А вот яйцо… Зачем? |

## Editing the cutscene

The game and the standalone film share one director and one set of props. [opening.gd](../../game/level1/opening.gd) synchronizes the camera and captions to the soundtrack. Space skips the opening and F1 toggles the caption language. When the shot ends, [street.gd](../../game/street.gd) keeps the officer in place and switches his camera and movement to player control. The stretcher has its own collision box. See the [rendered starting view](Start.jpg).

For the offline version, [capture.gd](capture.gd) samples the same actor, camera and level meshes at 24 fps. Its renderer uses an additional shadow map and a higher-resolution lens effect, so the two versions may differ slightly in lighting and focus.

- [film.gd](../../game/level1/film.gd) controls the camera, blocking, gait, two-handed file pickup, flashlight and focus. Times are in seconds. The patrol car and entrance positions are near the top.
- [props.gd](../../game/level1/props.gd) builds the new meshes. [lettering.py](lettering.py) typesets the file, pass, recorder, evidence tents and ruler.
- [shaders.py](shaders.py) adapts the street’s shader code for [offscreen.c](offscreen.c). The renderer uses the original light atlas, a second shadow map for actors and props, and the [lens pass](lens.frag). It renders at 2880 × 1332 before downsampling and letterboxing.
- [cues.json](../../game/level1/cues.json) supplies both languages to the game and [soundtrack.py](soundtrack.py), which builds the score and mix. [titles.ass](titles.ass) supplies the credit and caption styles. The game supplies wind, boot sounds, hum and bell.

Mikhail’s Russian monologue uses the [Dmitri neural voice from Piper](https://huggingface.co/rhasspy/piper-voices/tree/v1.0.0/ru/ru_RU/dmitri/medium). The selected takes were edited for timing, emphasis and pitch across the 13 cues. [Mikhail.wav](Mikhail.wav) contains the finished voice, including the opening silence. Both videos use this same track. Rebuilding the film from the WAV requires no speech engine or model.

### Refreshing the game assets

The game includes [the mix](../../game/level1/mix.wav) and [the prop atlas](../../game/level1/cards.png). After editing the voice, score or lettering, run `tools/level1/assets.sh` from the repository root, then import and export the project as described in the [build instructions](../../README.md). Caption-only edits in the JSON file require just a new export.

## Pharmacy conversation

[Window prompt](Oleg-window.jpg) · [Oleg’s title](Oleg.jpg) · [Basement lighting](Oleg-basement.jpg)

[Oleg’s director](../../game/level1/oleg.gd) borrows the waiting doctor and the player camera. [The lab and basement](../../game/level1/oleg_room.gd) exist only during playback. Both completion and Space restore the player camera and street sound, remove Oleg and start the [heartbeat loop](../../game/art/heartbeat.wav). The street shaders follow the same double beat as the shells. The source loop has thumps at 60 and 232 ms in each 800 ms cycle. After the conversation, horizontal distance to the apartment door opposite the pharmacy controls playback speed. The tempo varies smoothly from 50 BPM at 16 m and beyond to 110 BPM within 2 m. The shaders follow the audio playback position, accounting for playback speed and output latency. The entrance lamp stays yellow-white throughout. The opening and the conversation share title styling and the F1 language setting.

The [49-second mix](../../game/level1/oleg.wav) starts with the morning discovery. The name and occupation appear only on screen. The 17 Russian takes use Piper’s `ru_RU-denis-medium.onnx` at length scale 1.14. [The captions](../../game/level1/oleg.json) are timed to that mix. The shells pulse every 800 ms from 20.00 to 33.60 seconds. Keep the pause before the rupture at 35.04 seconds in sync with the cloud and shell fragments. The heartbeat returns at 44.80, 46.60 and 48.05 seconds as the pocket sags.

The [conversation check](../oleg_check.gd) starts with the pharmacy lit, the doors closed and Vrach absent. It uses a direct flashlight hit on the floating orderly to open the pharmacy and spawn Vrach, then checks both completion and Space. The pharmacy stays open after Oleg disappears. It passed in Godot 4.8 and against the [Windows build](https://github.com/justaddsomeecho/DybenkoStreet/releases/download/pre-alpha/Dybenko-Windows-x64.zip) loaded with `--main-pack`. The mixer and rendered views confirmed both light peaks across the loop. Windows startup still needs a native check because Wine stopped before launch with a system call error. See the [verification commands](../../README.md#verify-and-export).

## Rebuilding the standalone film on Linux

The renderer uses Godot 4.8, a C compiler, libepoxy and libjpeg headers, an EGL OpenGL 4.3 context, FFmpeg with libx264 and libass, Python 3 with Pillow and NumPy, and Fontconfig with Noto Sans, Liberation Mono and Liberation Serif. Mesa llvmpipe works without a display. Allow about 2 GB of scratch space.

Run from the repository root with the game’s resources imported. The check mode samples one frame per second and creates the audio and caption files in a temporary directory. The full command renders all 936 frames and replaces both MP4s at the repository root.

```sh
tools/level1/render.sh --check
tools/level1/render.sh
```

Set `GODOT`, `CC`, `PYTHON` or `NUMPY_PYTHON` to select executables. Set `DYB_FILM` to keep intermediate frames, the stereo mix and both SRT files in a specific working directory. Leave `DYB_VOICE` unset for the finished performance. To audition a new recording, set it to the path of a 39-second mono PCM WAV at 24 kHz, 16 bits. The optional `DYB_VOICE=synthesize` setting generates a scratch track with eSpeak NG.

To change the dialogue or captions after a full render, reuse the same working directory and run the following commands.

```sh
python3 tools/level1/soundtrack.py "$DYB_FILM"
tools/level1/encode.sh "$PWD"
```
