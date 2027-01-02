/**
 * The `icon.json` Icon Composer reads, which holds the colours of an app icon
 * and names the drawings beside it. Apple makes the clear and tinted ones.
 */

type Platforms = Readonly<Record<string, string | ReadonlyArray<string>>>;

/** One drawing on it, with a fill for each appearance or colours of its own. */
export interface Layer {
  readonly "fill-specializations"?: ReadonlyArray<{
    readonly appearance?: string;
    readonly value: { readonly solid: string };
  }>;
  readonly glass?: boolean;
  readonly "image-name": string;
  readonly name: string;
  readonly opacity?: number;
}

type Point = readonly [number, number];

/** A closed polygon with the corners of the chosen icon, as an SVG path. */
export function roundedPath(
  points: ReadonlyArray<Point>,
  radius: number,
): string {
  const corners = points.map((point, index) => {
    const previous = points[(index + points.length - 1) % points.length];
    const next = points[(index + 1) % points.length];
    if (previous === undefined || next === undefined) {
      throw new Error("A plate needs its neighbours");
    }
    const incoming = unit(previous, point);
    const outgoing = unit(next, point);
    const angle = Math.acos(
      clamp(incoming.x * outgoing.x + incoming.y * outgoing.y),
    );
    const reach = Math.min(
      radius / Math.tan(Math.max(angle / 2, 0.05)),
      length(previous, point) / 2.15,
      length(next, point) / 2.15,
    );
    return {
      start: {
        x: point[0] + incoming.x * reach,
        y: point[1] + incoming.y * reach,
      },
      corner: { x: point[0], y: point[1] },
      end: {
        x: point[0] + outgoing.x * reach,
        y: point[1] + outgoing.y * reach,
      },
    };
  });
  const first = corners[0];
  if (first === undefined) {
    throw new Error("A plate needs corners");
  }
  const parts = [`M${fmt(first.start.x)} ${fmt(first.start.y)}`];
  for (const [index, corner] of corners.entries()) {
    const next = corners[(index + 1) % corners.length];
    if (next === undefined) {
      throw new Error("A plate needs its next corner");
    }
    parts.push(
      `Q${fmt(corner.corner.x)} ${fmt(corner.corner.y)} ${fmt(corner.end.x)} ${fmt(corner.end.y)}`,
      `L${fmt(next.start.x)} ${fmt(next.start.y)}`,
    );
  }
  parts.push("Z");
  return parts.join(" ");
}

/** A mark in one colour, on the brand by day and in the brand by night. */
export function markIcon(
  { brand, ink }: { readonly brand: string; readonly ink: string },
  platforms: Platforms,
  layers: ReadonlyArray<Layer>,
): string {
  // The other way round in the dark, since a bright square would shine there.
  return icon(
    [brand, ink],
    platforms,
    layers.map((layer) => ({
      ...layer,
      "fill-specializations": [
        { value: solid(ink) },
        { appearance: "dark", value: solid(brand) },
        { appearance: "tinted", value: solid("f2f2f2") },
      ],
    })),
  );
}

/** Layers on a colour for light and one for dark, both as hex without `#`. */
export function icon(
  [light, dark]: readonly [light: string, dark: string],
  platforms: Platforms,
  layers: Layer | ReadonlyArray<Layer>,
): string {
  const list = Array.isArray(layers) ? layers : [layers];
  const content = {
    "fill-specializations": [
      { value: solid(light) },
      { appearance: "dark", value: solid(dark) },
    ],
    groups: [
      {
        layers: list,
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

function unit(from: Point, to: Point): { x: number; y: number } {
  const dx = from[0] - to[0];
  const dy = from[1] - to[1];
  const size = Math.hypot(dx, dy) || 1;
  return { x: dx / size, y: dy / size };
}

function length(from: Point, to: Point): number {
  return Math.hypot(from[0] - to[0], from[1] - to[1]);
}

function clamp(value: number): number {
  return Math.max(-1, Math.min(1, value));
}

function fmt(value: number): string {
  return value.toFixed(2).replace(/\.?0+$/u, "");
}
