# Progress

Training and food for iPhone and Apple Watch.

This is a sketch. It runs, and every figure in it is made up. Nothing is
stored, and no exercise library, Apple Health or Supabase is connected yet.

## Run it

Boot an iPhone or an Apple Watch simulator, then run this. `watch` is both watch
apps, and `training` or `food` is one of them:

```sh
products/progress/run.sh phone
products/progress/run.sh watch
```

Pages open directly: `-tab training|food|body`, `-session`, `-pain`,
`-changes`, `-icons`, `-add`, `-session -kg 60` and `-how Curl` on the phone, `-show session`
and `-top 1` in Training on the watch, and `-show amount` in Food.

## What is where

- `phone/`: the app for iPhone, with everything in it
- `watch/training/` and `watch/food/`: two apps, so each opens where it is used
- `shared/`: the 3D body, how it moves, the icons and the colours
- `body/`: what the body is made from. `body/bake.sh` rebuilds it and takes the
  pictures in `stills/`. `shared/Theatre.swift` is the room it stands in, for the
  apps and the pictures alike

## The body

The mesh, skeleton and weights in `body/source/` come from
[MakeHuman](https://github.com/makehumancommunity/makehuman) and are CC0.
`bake.mjs` makes every muscle larger than in the source. The
muscle map and the movements are made here. The
head has no face on purpose: the body shows a movement, not a person. The bar is
loaded with the plates the chosen weight needs. The movements have not been checked
by anyone who teaches lifting, so do not learn technique from them yet.
