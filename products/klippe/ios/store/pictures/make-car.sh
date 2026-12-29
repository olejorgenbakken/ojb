#!/usr/bin/env bash
# Draws the eight pictures for the App Store, 1320 x 2868. A screen from an iPhone in products/klippe/build/store/screens
# with the name of the picture is used in place of what is drawn. All that are marked `screen` must have one before the
# pictures are sent to Apple. Needs Swift, and Playwright with Chromium. WIDTH=330 makes small ones quickly.
set -euo pipefail
cd "$(dirname "$0")"
klippe=$PWD/../../..
width=${WIDTH:-1320}
height=$((width * 2868 / 1320))
screens=$klippe/build/store/screens
out=${OUT:-$klippe/build/store/pictures}
preview=${PREVIEW:-}
if [ -z "$preview" ]; then
  swift build --package-path "$klippe" -c release --product Preview
  preview=$(swift build --package-path "$klippe" -c release --show-bin-path)/Preview
fi
mkdir -p "$out"

# The name, `screen` or `drawn`, the words with a new line at /, how they look, and the moment for `Preview`.
picture() {
  local name=$1 kind=$2 words=$3 look=$4 source more=
  shift 4
  source=$screens/$name.png
  # The workshop is the same colour all the way up, so the words have room over the screen.
  [ "$name" != 4-build ] || more="&down=38.2&behind=%23e3c5af"
  if [ "$kind" = drawn ] || [ ! -f "$source" ]; then
    [ "$kind" = drawn ] || echo "$name is drawn, and needs a screen from an iPhone" >&2
    source=$out/.$name.png
    "$preview" "$source" width="$width" height="$height" weather=none "$@" >/dev/null
  fi
  npx playwright screenshot --viewport-size="$width,$height" --wait-for-timeout=500 \
    "file://$PWD/car.html?picture=file://$source&words=${words// /%20}&look=$look$more" "$out/$name.png" >/dev/null
  rm -f "$out/.$name.png"
}

picture 1-home drawn "Made/at home" "" biome=peaks seed=5 z=112 jump=1 frames=12 altitude=30 azimuth=140 \
  orbit=-3.2,-1.6,5.5
picture 2-leap screen "Leap/the gaps" "" biome=desert seed=34 trait=bumps z=116.3 jump=1 frames=20 altitude=6 azimuth=258
picture 3-parts drawn "Lose/parts" "pale low" biome=canyon seed=5 z=100 steer=-1 frames=58 altitude=26 azimuth=200 \
  parts=1 landing=0 orbit=2.2,6.2,4.2 aim=0,.6,0 roll=.1 \
  loose="0.5,2.1,-1.9,.6,.8,.5;1.5,2.9,-1.1,2.2,-.6,1.1;.1,3.6,-.9,1.3,.5,.3"
picture 4-build screen "Build it/again" "" workshop=1 biome=canyon z=5 altitude=40 azimuth=200 \
  changes=spoiler,turbo,piston selecting=wings
picture 5-signs screen "Read/the signs" "on-road" biome=forest seed=9 choice=1 before=-24 altitude=45 azimuth=205
picture 6-snow screen "Drive/in snow" "pale" biome=peaks seed=5 weather=rain z=109 jump=1 frames=16 altitude=-16 azimuth=330
picture 7-wings drawn "Add/wings" "" biome=sea seed=5 z=100 steer=-1 jump=1 frames=50 altitude=8 azimuth=230 landing=0 \
  changes=wings,spoiler,lamps,turbo,steering orbit=-2.4,3.4,6 aim=0,1.6,0
picture 8-nuts drawn "Pick up/nuts" "pale" biome=roofs seed=5 z=109 jump=1 frames=14 altitude=-16 azimuth=330 landing=0 \
  changes=lamps orbit=3,-.4,6 aim=-.45,.9,0
