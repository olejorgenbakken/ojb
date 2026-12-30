ffmpeg -y -loglevel error -i $1 -vf "select='not(mod(n,$3))',scale=300:-1,tile=9x3" -frames:v 1 $2
