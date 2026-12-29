#!/bin/bash
# Draws a fixed set of pictures of the game, without a Mac or a graphics card, so that two versions can be
# laid beside each other. Everybody who judges the look judges these.
#
#   ./shots.sh <folder>
#
# It gives four sheets in the folder, and each picture by itself:
#   game.png    12 views of the game, in every place and at every time of day
#   turn.png    the contraption and the rider from 8 sides, without the world
#   things.png  each kind of thing in the world by itself
#   black.png   4 views of the game and 4 of the contraption as black outlines, as in the black test
#
# It needs Swift, and ImageMagick to join the sheets.
set -euo pipefail

to=${1:?"Say which folder: ./shots.sh <folder>"}
mkdir -p "$to"
to=$(cd "$to" && pwd)
cd "$(dirname "$0")"
swift build -c release --product Preview >&2
preview=$(swift build -c release --show-bin-path)/Preview

morning="altitude=2 azimuth=80"
midday="altitude=45 azimuth=160"
sunset="altitude=2 azimuth=280"
night="altitude=-14"
alone="only=Contraption z=40 $midday width=440 height=440"
thing="$midday width=440 height=440"

# The name of a picture, and what `Preview` is asked for. The sheets have them in this order.
shots=$(
  cat << END
game-01-pillows-morning z=120 $morning
game-02-pillows-midday z=220 $midday
game-03-pillows-sunset-avalanche z=300 gap=7 $sunset
game-04-pillows-night-jump z=300 jump=1 $night
game-05-cold-side-morning-fork z=450 seed=7 $morning
game-06-cold-side-midday-bend z=620 $midday
game-07-cold-side-sunset-jump z=700 seed=7 jump=1 $sunset
game-08-cold-side-night-avalanche z=640 seed=5 gap=7 $night
game-09-lamps-morning z=1000 seed=7 $morning
game-10-lamps-into-the-sun z=900 altitude=4 azimuth=163
game-11-lamps-sunset-bend z=1000 $sunset
game-12-lamps-night z=1080 $night
turn-1-behind $alone orbit=0,1.6,-3.4
turn-2-behind-right $alone orbit=2.4,1.4,-2.4
turn-3-right $alone orbit=3.4,1.2,0
turn-4-front-right $alone orbit=2.4,1.4,2.4
turn-5-front $alone orbit=0,1.4,3.4
turn-6-front-left $alone orbit=-2.4,1.4,2.4
turn-7-left $alone orbit=-3.4,1.2,0
turn-8-behind-left $alone orbit=-2.4,1.4,-2.4
thing-01-fir $thing z=220 close=Nature.fir
thing-02-stoop $thing z=620 close=Nature.stoop
thing-03-rock $thing z=220 close=Nature.rock
thing-04-cairn $thing z=220 close=Nature.cairn
thing-05-snowman $thing z=1000 close=Nature.snowman
thing-06-hut $thing z=1000 close=Nature.hut
thing-07-hut-at-night $thing $night z=1000 close=Nature.hut
thing-08-wind-sock $thing z=220 close=Nature.pole
thing-09-lift-post $thing z=220 close=Nature.pylon
thing-10-lift-cabin $thing z=220 close=Nature.cabin
thing-11-bend-sign $thing z=620 close=Nature.chevron
thing-12-fence $thing z=620 close=Nature.fence
thing-13-snow-hand $thing z=220 gap=7 close=Avalanche.hand
thing-14-avalanche-lump $thing z=220 gap=7 close=Avalanche.lump
thing-15-stolen-door $thing z=220 gap=7 close=Avalanche.door
thing-16-stolen-tree $thing z=220 gap=7 close=Avalanche.tree
thing-17-cloud $thing z=220 close=Weather.cloud
thing-18-bird $thing z=620 close=Weather.wing
thing-19-far-mountain $thing z=220 close=Terrain.peak
thing-20-floor-from-the-side $thing z=236 only=Terrain orbit=16,5,-8
black-1-pillows z=220 $midday black=1
black-2-cold-side z=620 $midday black=1
black-3-lamps z=1000 $midday black=1
black-4-jump z=300 jump=1 $midday black=1
black-5-behind $alone width=100 height=100 orbit=0,1.6,-3.4 black=1
black-6-behind-right $alone width=100 height=100 orbit=2.4,1.4,-2.4 black=1
black-7-right $alone width=100 height=100 orbit=3.4,1.2,0 black=1
black-8-front $alone width=100 height=100 orbit=0,1.4,3.4 black=1
END
)

cores=$(getconf _NPROCESSORS_ONLN)
rm -f "$to"/{game,turn,thing,black}*.png
export preview to
# shellcheck disable=SC2016
printf '%s\n' "$shots" | xargs -P "$cores" -L 1 bash -c '
  name=$0
  "$preview" "$to/$name.png" "$@" > "$to/$name.log" || { echo "$name: $(cat "$to/$name.log")" >&2; exit 1; }
  rm "$to/$name.log"'

sheet() { montage -label '%t' "${@:4}" -pointsize 13 -tile "$2" -geometry "$3+6+6" "$to/$1.png"; }
sheet game 6x 430x900 "$to"/game-*.png
sheet turn 4x 440x440 "$to"/turn-*.png
sheet things 5x 440x440 "$to"/thing-*.png
sheet black 4x 430x900 "$to"/black-[1-4]-*.png
# The contraption is about 60 points here, as it is in the black test.
sheet small 4x 430x100 "$to"/black-[5-8]-*.png
convert "$to"/black.png "$to"/small.png -append "$to"/black.png
rm "$to"/small.png
echo "$to"/{game,turn,things,black}.png
