# cut.sh <name> <frames folder> <from> <to> : lays the interface over the pictures and writes a film
cd /tmp/claude-0/s/717211567707/scratchpad/transitions/whole; R=../out/whole/$2; O=/tmp/claude-0/s/717211567707/scratchpad/whole/$1.mp4
[ -f "$R/o$(printf %04d $(($4-1))).png" ] || nice node overlay.cjs $R $3 $4
nice ffmpeg -y -loglevel error -framerate 30 -start_number $3 -i $R/%04d.png -framerate 30 -start_number $3 -i $R/o%04d.png -frames:v $(($4-$3)) -filter_complex "[0][1]overlay=format=auto,format=yuv420p" -c:v libx264 -preset slow -crf ${CRF:-20} -maxrate 6M -bufsize 8M -movflags +faststart $O; ls -la $O
