// What each achievement is for, in one sentence, checked against the rule for it in achievements.md. The same words before and after it is found.
// Third field: what is said before, for those with a hint. No third field on a hidden one means that nothing is said.
const TEXTS = `
THUNDER|Drive for five seconds in thunder, in rain and wind
BLIZZARD|Drive for five seconds in snow and wind in the Peaks
DUSTSTORM|Drive for five seconds in dust and wind at once
RAINBOW|Drive for five seconds with a rainbow over the Forest, on a rainy morning or evening
FOGSEA|Drive for five seconds above a sea of fog in the Peaks, in clear weather
MUDRAIN|Drive for five seconds in rain and dust at once
SEAGLOW|Drive for five seconds over shining water, on the Sea at night
ICE|Drive for five seconds with ice on the road, on a clear morning in the Canyon or the Forest
MIRAGE|Drive for five seconds on a dry road that looks wet, in the Desert at midday
DUSTDEVIL|Drive for five seconds among whirls of dust, in the Canyon at midday
AURORA|Drive for five seconds under northern lights, in the Peaks at night
STREETFOG|Drive for five seconds above fog in the streets, on the Roofs in the morning
SKIPSTONE|Fly over a whole platform at 108 km/h or more, so that the car skips on over the next ones|A very fast car can fly over a whole platform
GRAVITY|Fall at the first gap of a run
CHINUP|Hit the front of a platform, and get up on it anyway
CONFETTI|Lose three parts or more on one track, and finish it
TYPICAL|Get a part back, and fall again before the car has landed on two more platforms
STUBBORN|Fall at the same gap three times or more on one track, and then get over it
REGRET|Fall with × at 3 or more
ALMOST|Lose the last part of the car at the last gap before the finish
SQUIRREL|Take every nut on a Forest track with four nuts or more, and finish it
CAMEL|Finish a long track in the Desert
CAT|Reach the finish on the Roofs at night, without a fall on the track
GOAT|Reach the finish in the Peaks in wind, without a fall on the track
DUCK|Bounce off the water at the Sea|A very fast car can survive a fall at the Sea
EAGLE|Fly 30 metres or more in one jump in the Canyon
DOWNHILL|Finish track 8
WRECK|Finish a track with one part left
UPHILL|Drive a hard way to its end
ESCAPE|Take a way without a sign, further on and lower down than the others|Some ways have no sign
TOURIST|Finish a track in all six places in one run
JETLAG|Drive in the morning, at midday, in the evening and at night in one run
BICYCLE|Finish a track with Lowrider on a Trike|A Trike can also be made to jump higher
CARSICK|Drive through bend after bend in a Bus, and finish the track|Not all roads suit a Bus
SOGGY|Reach the finish in a Paper car in rain or snow|Not all weather suits a Paper car
TIPTOE|Drive a narrow way to its end in a Monster|Not all ways suit a Monster
OPTIMIST|Leave the workshop with Hoarder on the car and 0 nuts
BAREFOOT|Finish track 8 without one upgrade in the whole run
HOVER|Pause while the car is in the air|The game can be paused at any time
NAMESAKE|Start a run with the code K11PPE, and finish track 1|A name can also be a code
MINT|Finish track 8 without one fall in the whole run
OVERTIME|Finish track 12 in one run, four tracks after the last one
HOMESICK|Finish track 8 in the Canyon
SOUVENIR|Lose a part in each of the six places, in any number of runs
EXCUSE|Fall on an easy road in clear weather
DRAGON|Leave the workshop with 60 nuts or more, and nothing bought there|Nuts do not have to be spent
BOOMERANG|Remove an upgrade, and buy it again in the same run
LATER|Finish track 8 with two road signs still not used
SCENIC|Put up Viewpoint at a track that begins in dust, and finish it|Viewpoint can also be put up where nothing is seen
BUBBLES|Reach the finish in a Soapbox in rain or snow|One kind of weather suits a Soapbox
CHARTER|Finish a track in a Bus with Wings on it|A Bus has room on its roof
CARAVAN|Finish a track with Camper on the roof and a Trailer behind|There is also room for something behind the car
OASIS|Finish a track in the Desert with Chaser on the car|It can also rain in the Desert
PARROT|Use Copy on Echo|Copy can be used on any upgrade
BARGAIN|Use Weld so that a legendary upgrade is lost and a common one is raised
HOMEMADE|Finish track 8 with common upgrades only in the whole run, and none at the fourth level
TIGHTROPE|Drive a narrow way to its end in wind, without a fall on the track
WINDFALL|Earn 40 nuts or more on one Forest track, with wind at the finish|There is more to earn in the Forest when it is windy
APRIL|Drive in three kinds of weather on one track
MOODY|Drive for five seconds in a rainbow and in thunder, on one Forest track
UNCANNY|Earn exactly as many nuts in a run as there are whole metres in its longest jump
DIZZY|Turn the car three times round, one way, in one workshop|The car can be turned in the workshop
MONDAY|Lose the last part of the car on the first track of a daily run
ONCE|Finish all eight tracks of a daily run
PENPAL|Finish a track in a run started from a code
FLEET|Finish a track in each of the seven cars, in any number of runs
ALMANAC|Drive for five seconds in all twelve kinds of special weather, in any number of runs
CASTAWAY|Land on both of two small islands beside the road
BASEMENT|Fall, and land on the road below without losing a part
REUNION|Pick up a part that the car has lost
PUZZLE|Pick up three parts that the car has lost, in one run|A lost part can be found again
DONOR|Get a part from the old car beside the road
POLITE|Drive up to the old car with no part missing|There is an old car beside the road
PROUD|Finish a track with one part left, past the old car and without a stop there
MOLE|Drive through the tunnel to another place
COURIER|Bring the crate all the way to the house
SORRY|Fall with the crate on the car
ELSEWHERE|Use Detour on a track to a place that was seen on the horizon
OH|See a trace of something very large in each of the six places, in any number of runs`;
// These two are said nowhere before they are found, not in a store text, a picture, a hint or a release note.
const SECRET = ["BASEMENT", "OH"];
// A new name for one, since what it counts has changed. Decided by the repo owner. Bicycle was for a Trike that had lost a wheel.
const NAMES = { BICYCLE: "Hopscotch" };
const texts = Object.fromEntries(
  TEXTS.trim()
    .split("\n")
    .map((l) => {
      const [k, text, hint] = l.split("|");
      return [k, { text, hint }];
    }),
);
module.exports = { texts, NAMES, SECRET };
if (require.main === module) {
  const L = require("../../achievements/list2.js");
  for (const a of L) {
    const t = texts[a.key];
    if (!t) console.log("missing", a.key);
    if (!!t.hint != (a.state == "H")) console.log("hint?", a.key, a.state);
    if (/you|your|[A-Z]{4}|[.!]$/.test(t.text + " "))
      console.log("?", a.key, t.text);
  }
  const n = Object.values(texts)
    .map((t) => t.text.length)
    .sort((a, b) => b - a);
  console.log(Object.keys(texts).length, "longest", n.slice(0, 5));
}
