# film.sh name "options of the picture" "options of the drive" z1 seconds1 z2 seconds2
B=/tmp/claude-0/s/717211567707/scratchpad/boss; cd $B; n=$1; o=$2; d=$3
rm -rf fr/$n; mkdir -p fr/$n/a fr/$n/b
nice ./pv fr/$n/p.png width=402 height=874 $o preview=1 z=1 >/dev/null &
nice ./pv fr/$n/xa.png width=402 height=874 $o $d z=$4 seconds=$5 film=fr/$n/a > fr/$n/a.txt &
nice ./pv fr/$n/xb.png width=402 height=874 $o $d z=$6 seconds=$7 film=fr/$n/b > fr/$n/b.txt &
wait; cat fr/$n/a.txt fr/$n/b.txt
