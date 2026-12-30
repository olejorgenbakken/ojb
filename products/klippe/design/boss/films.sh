cd /tmp/claude-0/s/717211567707/scratchpad/boss
bash film.sh bridge "boss=bridge seed=5 biome=peaks altitude=42 difficulty=1" "hud=a" 200 5.0 1795 1.4
bash film.sh blackout "boss=blackout seed=5 biome=roofs altitude=-16 difficulty=.43" "hud=a" 72 4.6 1330 1.9
bash film.sh back "boss=back seed=5 biome=sea altitude=42 difficulty=1" "hud=a" 610 4.6 1625 1.9
mkdir -p fr/h
for x in "bridge peaks 1 42" "blackout roofs .43 -16" "turnpike canyon .43 42" "back sea 1 42"; do set -- $x
nice ./pv fr/h/$1.png width=402 height=874 omen=$1 seed=8 biome=$2 altitude=42 z=70 difficulty=$3 hud=a time=midday 2>&1 | cut -c1-60; done
echo ok > fr/done
