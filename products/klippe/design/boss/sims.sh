. /tmp/claude-0/s/717211567707/scratchpad/boss/env.sh; S=/tmp/claude-0/s/717211567707/scratchpad/boss/simbuild
O=$B/sims; mkdir -p $O
export SALT=31
RUNS=400 LEVEL=new,middling,good WHAT=1 tst bossRuns | grep "^[RKW]" > $O/runs-with.txt
BOSSES=no RUNS=400 LEVEL=new,middling,good tst bossRuns | grep "^[RKW]" > $O/runs-without.txt
BOSS=400 AT=0.29,0.43,0.57 LEVEL=new tst BossTests/measure | grep "^B" > $O/new.txt
PARTS=2 BOSS=400 AT=0.43,1 LEVEL=middling tst BossTests/measure | grep "^B" > $O/middling.txt
PARTS=1 BOSS=400 AT=0.43,1 LEVEL=good tst BossTests/measure | grep "^B" > $O/good.txt
PARTS=2 BOSS=300 AT=1 LEVEL=middling SETS=springs:2/wings:2/airjump/rumble:2/lamps:3/steering:2/magnet:2/priority/hoarder/turbo:2/garage/splash:2 tst BossTests/measure | grep "^B" > $O/fit.txt
PARTS=2 BOSS=300 AT=1 LEVEL=middling SETS=monster/soapbox/trike/buggy/bus/paper tst BossTests/measure | grep "^B" > $O/cars.txt
RUNS=300 LEVEL=middling CARS=monster,soapbox,trike,buggy,bus,paper tst bossRuns | grep "^R" > $O/carruns.txt
BOSSES=no RUNS=300 LEVEL=middling CARS=monster,soapbox,trike,buggy,bus,paper tst bossRuns | grep "^R" > $O/carruns-without.txt
echo done > $O/done
