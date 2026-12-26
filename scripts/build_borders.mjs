// Builds assets/borders/countries.bin, the country borders the geocoder
// uses, from Natural Earth 1:10m data (public domain).
//
//   npm pack world-atlas@2.0.2 i18n-iso-countries@7.14.0   # and unpack both
//   node scripts/build_borders.mjs <countries-10m.json> <codes.json> assets/borders/countries.bin
//
// Format, all integers LEB128 varints ("s" = zigzag signed):
//   "SBR1", then scale x, scale y, translate x, translate y as f64 LE
//   arc count, then per arc: point count, then (s dx, s dy) per point
//   country count, then per country: 2-byte ISO code, polygon count, then per
//   polygon: ring count, then per ring: arc count, then s arc index per arc
//   (~i means arc i reversed, as in TopoJSON)
import fs from "node:fs";

const [topoPath, codesPath, outPath] = process.argv.slice(2);
const topo = JSON.parse(fs.readFileSync(topoPath, "utf8"));
const iso = new Map(JSON.parse(fs.readFileSync(codesPath, "utf8")).map((c) => [c[2], c[0]]));
// Natural Earth gives these no ISO number. Areas left out (bases, buffer
// zones, reefs) are named after the nearest town instead.
const byName = { Kosovo: "XK", Somaliland: "SO", "N. Cyprus": "CY" };

const out = [];
const varint = (n) => {
  while (n > 127) {
    out.push((n & 127) | 128);
    n >>>= 7;
  }
  out.push(n);
};
const signed = (n) => varint(((n << 1) ^ (n >> 31)) >>> 0);

out.push(...Buffer.from("SBR1"));
for (const v of [...topo.transform.scale, ...topo.transform.translate]) {
  const b = Buffer.alloc(8);
  b.writeDoubleLE(v);
  out.push(...b);
}
varint(topo.arcs.length);
for (const arc of topo.arcs) {
  varint(arc.length);
  for (const [dx, dy] of arc) {
    signed(dx);
    signed(dy);
  }
}
const countries = topo.objects.countries.geometries
  .map((g) => ({
    code: iso.get(g.id) ?? byName[g.properties.name],
    polygons: g.type === "Polygon" ? [g.arcs] : (g.arcs ?? []),
  }))
  // Antarctica circles the pole, which a flat point-in-polygon can't follow.
  .filter((c) => c.code && c.code !== "AQ" && c.polygons.length);
varint(countries.length);
for (const c of countries) {
  out.push(...Buffer.from(c.code));
  varint(c.polygons.length);
  for (const rings of c.polygons) {
    varint(rings.length);
    for (const ring of rings) {
      varint(ring.length);
      ring.forEach(signed);
    }
  }
}
fs.writeFileSync(outPath, Buffer.from(out));
console.log(`${countries.length} countries, ${out.length} bytes`);
