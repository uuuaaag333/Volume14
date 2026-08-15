#!/usr/bin/env bash
# Assemble a 10-second cinematic clip from AI stills of a green cat
# driving a white left-hand-drive Toyota Yaris.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
FRAMES="$ROOT/frames"
OUT="$ROOT/green-cat-yaris.mp4"

# Narrative order: car approaches, we see the green cat driving LHD,
# close-ups, then the Yaris continues down the road.
# Each still is 1.6s at 30fps with 0.4s crossfades => 10.0s total.
mapfile -t SHOTS <<'EOF'
frame_07.png
frame_01.png
frame_02.png
frame_03.png
frame_05.png
frame_04.png
frame_06.png
frame_08.png
EOF

INPUTS=()
for shot in "${SHOTS[@]}"; do
  INPUTS+=(-loop 1 -t 1.6 -i "$FRAMES/$shot")
done

# Engine/road bed: brown noise, low-passed, plus a low hum.
INPUTS+=(-f lavfi -t 10 -i "anoisesrc=color=brown:amplitude=0.12:sample_rate=44100")
INPUTS+=(-f lavfi -t 10 -i "sine=frequency=72:sample_rate=44100")

FILTER=$(cat <<'EOF'
[0:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='min(1+0.0016*on,1.12)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v0];
[1:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='min(1+0.0014*on,1.10)':x='iw/2-(iw/zoom/2)+on*0.4':y='ih/2-(ih/zoom/2)':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v1];
[2:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='min(1+0.0015*on,1.11)':x='iw/2-(iw/zoom/2)+on*0.6':y='ih/2-(ih/zoom/2)':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v2];
[3:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='min(1+0.0018*on,1.14)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)-on*0.3':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v3];
[4:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='min(1+0.0020*on,1.16)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v4];
[5:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='min(1+0.0012*on,1.08)':x='iw/2-(iw/zoom/2)+on*1.2':y='ih/2-(ih/zoom/2)':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v5];
[6:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='if(eq(on,0),1.12,max(1.12-0.0016*on,1.0))':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v6];
[7:v]scale=2304:1296:force_original_aspect_ratio=increase,crop=2304:1296,zoompan=z='if(eq(on,0),1.10,max(1.10-0.0014*on,1.0))':x='iw/2-(iw/zoom/2)+on*0.5':y='ih/2-(ih/zoom/2)':d=48:s=1920x1080:fps=30,format=yuv420p,setpts=PTS-STARTPTS[v7];
[v0][v1]xfade=transition=fade:duration=0.4:offset=1.2[x1];
[x1][v2]xfade=transition=fade:duration=0.4:offset=2.4[x2];
[x2][v3]xfade=transition=fade:duration=0.4:offset=3.6[x3];
[x3][v4]xfade=transition=fade:duration=0.4:offset=4.8[x4];
[x4][v5]xfade=transition=fade:duration=0.4:offset=6.0[x5];
[x5][v6]xfade=transition=fade:duration=0.4:offset=7.2[x6];
[x6][v7]xfade=transition=fade:duration=0.4:offset=8.4,eq=contrast=1.05:saturation=1.08:gamma=0.98,vignette=PI/5,format=yuv420p[vout];
[8:a]lowpass=f=220,volume=0.55[rumble];
[9:a]volume=0.08[hum];
[rumble][hum]amix=inputs=2:duration=first:dropout_transition=0,alimiter=limit=0.6[aout]
EOF
)

ffmpeg -y "${INPUTS[@]}" \
  -filter_complex "$FILTER" \
  -map "[vout]" -map "[aout]" \
  -c:v libx264 -pix_fmt yuv420p -profile:v high -crf 18 -preset medium \
  -r 30 -t 10 \
  -c:a aac -b:a 128k -ac 2 \
  -movflags +faststart \
  "$OUT"

ffprobe -hide_banner "$OUT"
ls -lh "$OUT"
echo "Wrote $OUT"
