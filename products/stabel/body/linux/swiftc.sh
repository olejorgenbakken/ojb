#!/bin/bash
# swiftc for the body on Linux, from the Docker picture of the Swift project. Run from products/stabel.
set -e
swift=swift:6.4.4
build=body/build/linux
mkdir -p $build
docker run --rm -i -v "$PWD:/work" -w /work -u "$(id -u):$(id -g)" $swift bash -s -- "$@" <<'END'
set -e
build=body/build/linux
common=(-O -swift-version 5 -parse-as-library -module-cache-path $build/cache -I $build)
for name in simd AppKit SceneKit SwiftUI; do
  [ $build/$name.o -nt body/linux/$name.swift ] ||
    swiftc "${common[@]}" -wmo -emit-object -emit-module -module-name $name body/linux/$name.swift \
      -o $build/$name.o -emit-module-path $build/$name.swiftmodule
done
exec swiftc -static-executable -module-cache-path $build/cache -I $build $build/{simd,AppKit,SceneKit,SwiftUI}.o "$@"
END
