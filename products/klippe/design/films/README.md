# To draw the films

`Sources/Driving`, `Sky`, `Shapes` and `World` are links to the same folders in `products/klippe/Sources`, and
`Sources/Whole/ShadowView.swift` to the one in `products/klippe/Sources/Klippe`. Make them first, since they are not kept here.

```sh
bash b.sh
SEED=9 .build/release/Whole run frames/run
bash cut.sh finish run 0 226
```

- A part that is bought is frames 205 to 342 of the same run, and the choice of track 340 to 659
- A drive: `BIOME=canyon SEED=29 AT=16.5 LASTS=8.5 .build/release/Whole drive frames/drive`
- A new run: `.build/release/Whole front frames/front`
- Pictures: `cp .build/release/Whole .build/release/WholeB`, `bash stills.sh`, then for each folder
  `node overlay.cjs <folder> 0 1`, and `o0000.png` is laid over `0000.png`
