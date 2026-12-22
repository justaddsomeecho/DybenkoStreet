#!/bin/bash
# Finish both language versions with the same film frames and Russian audio.
set -euo pipefail
out=$(cd "$1" && pwd)
cd "${DYB_FILM:?Set DYB_FILM to the folder containing the rendered sequence}"
test -s frames/shot00935.jpg
test "$(find frames -maxdepth 1 -name 'shot?????.jpg' -type f | wc -l)" -eq 936
video="scale=1920:888:flags=lanczos+accurate_rnd:in_range=pc:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,setsar=1,pad=1920:1080:0:96:color=black,fade=t=in:s=0:n=16,fade=t=out:s=916:n=18"
for captions in captions english; do
    name="Dybenko-Level1"
    title="Улица Дыбенко — Дело № 47"
    language=rus
    if [[ $captions = english ]]; then
        name="Dybenko-Level1-EN"
        title="Dybenko Street — Case 47"
        language=eng
    fi
    ffmpeg -y -hide_banner -loglevel error -stats -nostdin -threads 5 -framerate 24 -i frames/shot%05d.jpg \
        -i mix.wav -map 0:v:0 -map 1:a:0 -vf "$video,ass=filename=$captions.ass" \
        -c:v libx264 -preset slow -tune film -crf 15 -profile:v high -level:v 4.1 \
        -pix_fmt yuv420p -colorspace bt709 -color_trc bt709 -color_primaries bt709 -color_range tv \
        -g 48 -force_key_frames "4.25,8.25,11.75,15.5,18.75,19.958333,21.5,25.75,28.5,31.75,35.5" \
        -c:a aac -ar 48000 -b:a 192k -af volume=-1.5dB -metadata:s:a:0 language=rus \
        -metadata:s:v:0 language="$language" -metadata title="$title" -movflags +faststart -t 39 "$name.mp4"
    cp "$name.mp4" "$out/$name.mp4"
done
