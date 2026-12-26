// Write where and when a JPEG was taken into it, for test photos:
//   node geotag_jpeg.mjs <file.jpg> <latitude> <longitude> <"YYYY:MM:DD HH:MM:SS">
import { readFileSync, writeFileSync } from "node:fs";

const [file, lat, lon, taken] = process.argv.slice(2);

// TIFF, big-endian. An entry is tag, type, count and a value or its offset.
const ASCII = 2, LONG = 4, RATIONAL = 5;
const entry = (tag, type, count, value) => {
  const b = Buffer.alloc(12);
  b.writeUInt16BE(tag, 0);
  b.writeUInt16BE(type, 2);
  b.writeUInt32BE(count, 4);
  if (typeof value === "string") b.write(value, 8, "latin1");
  else b.writeUInt32BE(value, 8);
  return b;
};
const ifd = (entries) => {
  const count = Buffer.alloc(2);
  count.writeUInt16BE(entries.length);
  return Buffer.concat([count, ...entries, Buffer.alloc(4)]);
};
const size = (entries) => 2 + entries * 12 + 4;
const degrees = (value) => {
  const b = Buffer.alloc(24);
  [Math.round(Math.abs(value) * 1e6), 1e6, 0, 1, 0, 1].forEach((n, i) => b.writeUInt32BE(n, i * 4));
  return b;
};

const exifAt = 8 + size(2);
const gpsAt = exifAt + size(1);
const dateAt = gpsAt + size(4);
const latAt = dateAt + 20;
const tiff = Buffer.concat([
  Buffer.from([0x4d, 0x4d, 0, 42, 0, 0, 0, 8]),
  ifd([entry(0x8769, LONG, 1, exifAt), entry(0x8825, LONG, 1, gpsAt)]),
  ifd([entry(0x9003, ASCII, 20, dateAt)]),
  ifd([
    entry(1, ASCII, 2, Number(lat) < 0 ? "S" : "N"),
    entry(2, RATIONAL, 3, latAt),
    entry(3, ASCII, 2, Number(lon) < 0 ? "W" : "E"),
    entry(4, RATIONAL, 3, latAt + 24),
  ]),
  Buffer.from(`${taken}\0`, "latin1"),
  degrees(Number(lat)),
  degrees(Number(lon)),
]);
const head = Buffer.from([0xff, 0xe1, 0, 0]);
head.writeUInt16BE(2 + 6 + tiff.length, 2);
const jpeg = readFileSync(file);
writeFileSync(file, Buffer.concat([jpeg.subarray(0, 2), head, Buffer.from("Exif\0\0", "latin1"), tiff, jpeg.subarray(2)]));
