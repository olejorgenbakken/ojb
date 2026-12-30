cd /tmp/claude-0/s/717211567707/scratchpad/transitions/whole; R=../out/whole/still; W=.build/release/WholeB; mkdir -p $R
one() { n=$1; shift; env "$@" nice $W $S $R/$n; }
at() { echo "FROM=$(echo "scale=4;($1-0.5)/30"|bc) TO=$(echo "scale=4;($1+0.5)/30"|bc)"; }
for h in light dark; do [ $h = light ] && A="ALT=28 AZ=150" || A="ALT=-16 AZ=330"
S=front; one front-$h $A $(at 5)
S=still; one driving-$h $A BIOME=canyon SEED=29 Z=440
[ $h = light ] && one find-light $A FIND=1 BACK=28 SEED=20 BIOME=forest || one find-dark $A FIND=1 BACK=35 BIOME=canyon
S=run; one finish-$h $A SEED=9 $(at 92); one workshop-$h $A SEED=9 $(at 215); one choice-$h $A SEED=9 $(at 400); one chosen-$h $A SEED=9 $(at 500)
S=end; one end-$h $A $(at 75)
S=still; one rain-$h $A WEATHER=1 BIOME=roofs; one snow-$h $A WEATHER=1 BIOME=peaks
done
S=still; one fog-light AZ=100 ALT=14 FOG=streetfog SEED=3 BIOME=roofs; one fog-dark ALT=-16 AZ=330 FOG=fogsea BIOME=peaks
