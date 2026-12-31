/**
 * The `icon.json` Icon Composer reads, which holds the colours of an app icon
 * and names the drawing beside it. Apple makes the clear and tinted ones.
 */

type Platforms = Readonly<Record<string, string | ReadonlyArray<string>>>;

/** The one drawing on it, with a fill for each appearance or colours of its own. */
interface Layer {
  readonly "fill-specializations"?: ReadonlyArray<{
    readonly appearance?: string;
    readonly value: { readonly solid: string };
  }>;
  readonly glass?: boolean;
  readonly "image-name": string;
  readonly name: string;
}

/** A mark in one colour, on the brand by day and in the brand by night. */
export function markIcon(
  { brand, ink }: { readonly brand: string; readonly ink: string },
  platforms: Platforms,
): string {
  // The other way round in the dark, since a bright square would shine there.
  return icon([brand, ink], platforms, {
    "fill-specializations": [
      { value: solid(ink) },
      { appearance: "dark", value: solid(brand) },
      { appearance: "tinted", value: solid("f2f2f2") },
    ],
    "image-name": "icon.svg",
    name: "icon",
  });
}

/** One layer on a colour for light and one for dark, both as hex without `#`. */
export function icon(
  [light, dark]: readonly [light: string, dark: string],
  platforms: Platforms,
  layer: Layer,
): string {
  const content = {
    "fill-specializations": [
      { value: solid(light) },
      { appearance: "dark", value: solid(dark) },
    ],
    groups: [
      {
        layers: [layer],
        shadow: { kind: "neutral", opacity: 0.5 },
        translucency: { enabled: false, value: 0.5 },
      },
    ],
    "supported-platforms": platforms,
  };
  return `${JSON.stringify(content, undefined, 2)}\n`;
}

function solid(hex: string) {
  const channels = [0, 2, 4].map((at) =>
    (Number.parseInt(hex.slice(at, at + 2), 16) / 255).toFixed(5),
  );
  return { solid: `srgb:${channels.join(",")},1.00000` };
}
