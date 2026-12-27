# Progress

Training and food for iPhone and Apple Watch.

This is a sketch. It runs, and every figure in it is made up. Nothing is
stored, and no exercise library, Apple Health or Supabase is connected yet.

## Run it

Boot an iPhone or an Apple Watch simulator, then:

```sh
products/progress/run.sh phone
products/progress/run.sh watch
```

Pages open directly: `-tab training|food|body`, `-session`, `-pain`,
`-changes`, `-icons` and `-how Curl` on the phone, `-show session|food` on the
watch.

## What is where

- `phone/` and `watch/`: the pages of each app
- `shared/`: the 3D body, how it moves, the icons and the colours
- `body/`: what the body is made from. `body/bake.sh` rebuilds it and takes the
  pictures in `stills/`

## The body

The mesh, skeleton and weights in `body/source/` come from
[MakeHuman](https://github.com/makehumancommunity/makehuman) and are CC0. The
muscle map and the movements are made here. The movements have not been checked
by anyone who teaches lifting, so do not learn technique from them yet.
