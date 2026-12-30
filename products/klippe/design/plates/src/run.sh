cd "$(dirname "$0")"; node page.js; node svg.js; node shots.js; node board.js final; node board.js all; node board.js places; echo boards done
for x in "DRAGON film-dragon day" "EAGLE film-eagle day" "HOMESICK film-homesick-legendary night"; do set -- $x; node film.js $1 ../$2.mp4 $3; done
node look.js w1.png 393 852 2; node look.js w2.png 393 852 2 night; node look.js w3.png 852 393 2; node look.js w4.png 1024 1366 1.5; node look.js w5.png 1440 900 1.5 night; node board.js open; echo all done
node tryout.js m2.png '{"bg":"#F0C3AE"}' 560 1 BICYCLE EAGLE PUZZLE COURIER CARAVAN SOGGY BUBBLES FLEET CHARTER TIPTOE; node cars.js
for i in 0 1 2 3 4 5; do node contrast.js $i; done; node trial.js; echo finished
