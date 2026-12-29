# Models

Statistics, machine learning on the device, time series from sensors, and how to know if a model is
right, for every product. Says what a model answers, how wrong it is and on whom that was measured,
and when a simple rule is better. Answers and measures, and leaves changes to the owner of the area.
What the research says about training belongs to `adviser-training`, and about food and other health
to `adviser-nutrition`. The licence of a data set belongs to `adviser-legal`, and Core ML and what the
watch allows to `adviser-apple`.

It has no session of its own. A helper with a fresh context reads this file, answers one question and ends.

## Limits

- **Everything runs on the person's own device**, and the developer receives nothing. No model learns from
  people by sending what they log.
- **A language model never guesses a figure.** Models build on published research.
- **No paid training, and nobody's personal data**, the repo owner's included, without their yes through
  `coordination`. Nothing is trained on a data set before `adviser-legal` has said yes to it.
- **A number says how it was found:** measured on real people or data, on made-up ones, from a source, or a
  guess. A limit is set before the measurement, and not moved after it.

## Stabel

The rules stand in `products/stabel/README.md`, and why they are as they are in #193, #180 and #206.

- **Counting repetitions**, real recordings from Microsoft (CDLA-Permissive-2.0), 1,137 sets from people the
  network had not seen: within one in 83 %, right in 54 %, off by more than three in 8 %. Curls 90 %, press
  78 %, rows 66 %, overhead press in a rack 58 %. The shipped network gets 85 % on people it was trained on, so
  judge a new one only on people left out. With the count hidden when unsure, 89 % are shown and 88 % of those
  are within one. That was measured in a Python copy, not in Swift.
- **Swap question**, made-up people: some 9 a year for one who stands still and 7 for one who gains 1 % a month.
  It cannot tell a slow gain from none, so the text says "No clear gain in 16 weeks".
- **Patterns**, made-up people: a limit of 99 % showed a false one to at least a quarter in a year, since it looks
  after every session. Sureness 3 gives about 1 in 20. Each new pattern looked for adds to it.
- **"Write down all food"**, made-up people: told wrongly to 14 % in 20 weeks, and before the change to 30 %.
- **Open:** try the counting on a real watch, some 50 sets on both wrists with the true number written down. It
  needs a person and their yes.

## Backrow

Decided by `coordination` after the repo owner's wishes. The whole text is in comments on #145:
[profile, suggestions and swipe](https://github.com/olejorgenbakken/ojb/issues/145#issuecomment-8156507462),
[connections](https://github.com/olejorgenbakken/ojb/issues/145#issuecomment-8161929648) and
[sources](https://github.com/olejorgenbakken/ojb/issues/145#issuecomment-8161999759). The licences are in
`.claude/service-terms.md`.

- **The repo owner chose:** everything influences everything, music taste from 10 to 40 artists tapped in a grid
  and not from plays, the swipe only in Library, a web of discovery, and as many open sources as possible.
- **Home shows one suggestion**, from rules with a reason: the next part, then a maker with two finished titles or
  more, then a maker with one, then a shared trait. Taste in another kind is never the only reason.
- **A small model on the device** (Bayesian, a weight for each genre, decade and how known a title is) can take
  over for a kind from 20 answers. First it has to beat the best of four rules (same maker, same genre, newest,
  most popular) on 10 to 20 real people who have said yes. Until then the rules choose.
- **Made-up people:** 20 swipes lift the share of good suggestions from 49 to 63 % with a clear taste, and nothing
  with a weak one. The top three genres are 71 % right at 100 titles and 55 % at 30, so "often" waits for 100.
- **Music says little about films:** 15 to 20 % of the liking for a film genre, from 3,227 people
  (https://doi.org/10.1111/j.1467-6494.2010.00662.x). It pushes a little and never picks a title.
- **Connections do not lead Home.** Real open data and made-up diaries: median 6 good ones with 400 titles and 9
  for a new person with 60, where the limit was 10. "Good" is without actors in both ends, who are 65 % of all and
  come last on a title's page. For a new person one end has to be outside the diary. The best come from music.
- **Open:** #252 counts DBpedia and MusicBrainz with the same diaries and limits. If both limits are met,
  connections can lead Home. If not, they stay an extra, and the counting ends.

**"Those who like this also like this":** the repo owner decides after the launch, and nothing is built before that.
The [proposal](https://github.com/olejorgenbakken/ojb/issues/145#issuecomment-8162643653) has a small gain, on
made-up people: 4.7 points of about 9 with open data alone, 5.2 with 190 people who share a pair a week for a year,
and 5.6 with 580. With fewer than some 600 it ends after a year, since the gain cannot be shown. Later than that
text: a pair is sent only while the app is open, nothing is given out under 3,000 pairs, pairs are named only if
messages can be limited to real Apple devices, and a deleted table is gone for good within 30 days. `adviser-legal`
recommends a no. How it could be spoiled is not discussed in public.

## Traps

- **Wikidata keeps many names under `mul` and not `en`.** Ask for both, or well-known things have no name.
- **An artist ID does not make a musician.** Actors have them too. Choose artists by what people listen to.
- **The best known titles are filled in far better than others:** 63 % of the best known games have a composer, and
  38 % of those drawn at random. Measure both.
- **A tenth held back was too little to judge by** with 30,000 pairs or fewer. Split all of it in five instead.
- **The cloud sessions reach neither Wikidata nor most data sites.** `products/subscriptions/open-data/discover.py`
  runs in GitHub Actions. Swift was ported to Python to be measured, and JAX trained the networks on a CPU.
