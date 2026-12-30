nice bash b.sh | grep -o "main.swift.*\|Build.*"; R=../out/whole/s; mkdir -p $R; W=.build/release/Whole
FINE=1 FIND=1 BIOME=canyon nice $W still $R/find; FINE=1 FIND=1 BACK=22 SEED=9 BIOME=desert nice $W still $R/find2; FINE=1 FIND=1 BACK=28 SEED=20 BIOME=forest nice $W still $R/find3; FINE=1 FIND=1 BACK=45 SEED=40 BIOME=sea nice $W still $R/find4
FINE=1 FIND=1 BIOME=canyon nice $W still $R/find; FINE=1 FIND=1 BACK=22 SEED=9 BIOME=desert nice $W still $R/find2; FINE=1 FIND=1 BACK=28 SEED=20 BIOME=forest nice $W still $R/find3
montage $R/find*/0000.png -geometry 300x+4+4 -tile 7x $R/../s.png; ls ../out/whole/run | wc -l
