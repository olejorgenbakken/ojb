cd /tmp/claude-0/s/717211567707/scratchpad/transitions
t() { rm -rf raw/$1; nice build/release/Preview film $1 raw/$1 fine=2 only=$2; }
t today-front 15,29,30,36,45,60,75,90,105,120
t today-finish 10,25,45,65,85,105,106,115,125,135
t today-choice 10,23,24,40,59,60,75,90,96,110
t today-fall 5,14,20,26,31,33,34,35,60,75
t today-again 5,20,29,30,45,59,60,70,85,100
nice build/release/Preview film stills raw/stills fine=2
