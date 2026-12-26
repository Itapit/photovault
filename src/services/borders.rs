//! Offline country borders: which country a coordinate is in.
//!
//! The borders are Natural Earth 1:10m, bundled as a compact binary built
//! by `scripts/build_borders.mjs`. They can be off by a few km right at a
//! border, so [`super::geocoding`] checks them against the towns nearby.

use std::sync::OnceLock;

static DATA: &[u8] = include_bytes!("../../assets/borders/countries.bin");

/// An area whose country people label differently.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DisputedArea {
    Golan,
    EastJerusalem,
    WestBank,
}

impl DisputedArea {
    /// The country code to label photos in this area with. `None` goes by
    /// the border data and the towns nearby, like everywhere else.
    ///
    /// This is the one place to change how these areas are labelled. After
    /// a change, bump `GEOCODING_VERSION` in `geocoding.rs` so libraries
    /// name their photos again.
    pub fn label(self) -> Option<&'static str> {
        match self {
            Self::Golan => None,
            Self::EastJerusalem => None,
            Self::WestBank => None,
        }
    }
}

/// Simplified outlines, (latitude, longitude), good to about 1 km.
const GOLAN: &[(f64, f64)] = &[
    (33.245, 35.655),
    (33.335, 35.790),
    (33.300, 35.830),
    (33.110, 35.845),
    (32.930, 35.880),
    (32.740, 35.775),
    (32.690, 35.690),
    (32.740, 35.665),
    (32.890, 35.650),
    (33.050, 35.630),
];
const EAST_JERUSALEM: &[(f64, f64)] = &[
    (31.870, 35.205),
    (31.868, 35.235),
    (31.825, 35.255),
    (31.785, 35.265),
    (31.735, 35.250),
    (31.722, 35.215),
    (31.745, 35.222),
    (31.772, 35.229),
    (31.7775, 35.2265),
    (31.783, 35.2285),
    (31.800, 35.224),
    (31.815, 35.190),
];

/// Towns in Israel that the border data puts inside the West Bank, as
/// (south, west, north, east) boxes: west Jerusalem, Modiin, Kafr Qasim.
const NOT_WEST_BANK: &[(f64, f64, f64, f64)] = &[
    (31.735, 35.140, 31.810, 35.232),
    (31.865, 34.960, 31.935, 35.027),
    (32.100, 34.955, 32.128, 34.988),
];

/// The disputed area a spot is in, if any.
pub fn disputed_area(lat: f64, lon: f64) -> Option<DisputedArea> {
    let within = |outline: &[(f64, f64)]| {
        let ring: Vec<(f32, f32)> = outline
            .iter()
            .chain(outline.first())
            .map(|&(lat, lon)| (lon as f32, lat as f32))
            .collect();
        crossings_odd(&ring, lon as f32, lat as f32)
    };
    if within(EAST_JERUSALEM) {
        Some(DisputedArea::EastJerusalem)
    } else if within(GOLAN) {
        Some(DisputedArea::Golan)
    } else if lon > 34.7
        && country_code(lat, lon) == Some("PS")
        && !NOT_WEST_BANK.iter().any(|&(south, west, north, east)| {
            (south..=north).contains(&lat) && (west..=east).contains(&lon)
        })
    {
        // Gaza, the rest of "PS", lies west of 34.7°.
        Some(DisputedArea::WestBank)
    } else {
        None
    }
}

/// The ISO code of the country whose borders hold the spot. `None` at sea
/// and in the few areas the data gives to no country.
pub fn country_code(lat: f64, lon: f64) -> Option<&'static str> {
    static BORDERS: OnceLock<Option<Vec<Polygon>>> = OnceLock::new();
    let polygons = BORDERS
        .get_or_init(|| {
            let parsed = parse(DATA);
            if parsed.is_none() {
                tracing::error!("bundled country borders could not be read");
            }
            parsed
        })
        .as_ref()?;
    let (x, y) = (lon as f32, lat as f32);
    polygons
        .iter()
        // Polygons crossing the antimeridian run past ±180°.
        .find(|p| p.contains(x, y) || p.contains(x + 360.0, y) || p.contains(x - 360.0, y))
        .map(|p| p.code)
}

struct Polygon {
    code: &'static str,
    min: (f32, f32),
    max: (f32, f32),
    /// The outline and any holes, as closed (longitude, latitude) rings.
    rings: Vec<Vec<(f32, f32)>>,
}

impl Polygon {
    fn contains(&self, x: f32, y: f32) -> bool {
        x >= self.min.0
            && x <= self.max.0
            && y >= self.min.1
            && y <= self.max.1
            && self
                .rings
                .iter()
                .fold(false, |inside, ring| inside ^ crossings_odd(ring, x, y))
    }
}

/// Whether a ray from the spot crosses a closed ring an odd number of times.
fn crossings_odd(ring: &[(f32, f32)], x: f32, y: f32) -> bool {
    ring.windows(2).fold(false, |odd, edge| {
        let ((ax, ay), (bx, by)) = (edge[0], edge[1]);
        odd ^ ((ay > y) != (by > y) && x < (bx - ax) * (y - ay) / (by - ay) + ax)
    })
}

struct Reader<'a>(&'a [u8]);

impl<'a> Reader<'a> {
    fn bytes(&mut self, n: usize) -> Option<&'a [u8]> {
        let (head, rest) = self.0.split_at_checked(n)?;
        self.0 = rest;
        Some(head)
    }

    fn f64(&mut self) -> Option<f64> {
        Some(f64::from_le_bytes(self.bytes(8)?.try_into().ok()?))
    }

    fn varint(&mut self) -> Option<u32> {
        let mut value = 0;
        for shift in (0..32).step_by(7) {
            let byte = self.bytes(1)?[0];
            value |= u32::from(byte & 127) << shift;
            if byte < 128 {
                return Some(value);
            }
        }
        None
    }

    fn signed(&mut self) -> Option<i32> {
        let n = self.varint()?;
        Some((n >> 1) as i32 ^ -((n & 1) as i32))
    }
}

/// Reads the format described in `scripts/build_borders.mjs`.
fn parse(data: &'static [u8]) -> Option<Vec<Polygon>> {
    let mut r = Reader(data);
    if r.bytes(4)? != b"SBR1" {
        return None;
    }
    let (sx, sy, tx, ty) = (r.f64()?, r.f64()?, r.f64()?, r.f64()?);

    let mut arcs: Vec<Vec<(f32, f32)>> = Vec::new();
    for _ in 0..r.varint()? {
        let (mut x, mut y) = (0i32, 0i32);
        let mut arc = Vec::new();
        for _ in 0..r.varint()? {
            x += r.signed()?;
            y += r.signed()?;
            arc.push((
                (f64::from(x) * sx + tx) as f32,
                (f64::from(y) * sy + ty) as f32,
            ));
        }
        arcs.push(arc);
    }

    let mut polygons = Vec::new();
    for _ in 0..r.varint()? {
        let code = std::str::from_utf8(r.bytes(2)?).ok()?;
        for _ in 0..r.varint()? {
            let mut rings = Vec::new();
            for _ in 0..r.varint()? {
                let mut ring: Vec<(f32, f32)> = Vec::new();
                for _ in 0..r.varint()? {
                    let index = r.signed()?;
                    let reversed = index < 0;
                    let arc = arcs.get(if reversed { !index } else { index } as usize)?;
                    // Each arc starts where the last one ended.
                    let skip = usize::from(!ring.is_empty());
                    if reversed {
                        ring.extend(arc.iter().rev().skip(skip));
                    } else {
                        ring.extend(arc.iter().skip(skip));
                    }
                }
                unwrap_longitudes(&mut ring);
                rings.push(ring);
            }
            let points = || rings.iter().flatten();
            let min = points().fold((f32::MAX, f32::MAX), |m, p| (m.0.min(p.0), m.1.min(p.1)));
            let max = points().fold((f32::MIN, f32::MIN), |m, p| (m.0.max(p.0), m.1.max(p.1)));
            polygons.push(Polygon {
                code,
                min,
                max,
                rings,
            });
        }
    }
    Some(polygons)
}

/// Keeps a ring that crosses the antimeridian in one piece, instead of
/// jumping from 180° to -180°.
fn unwrap_longitudes(ring: &mut [(f32, f32)]) {
    for i in 1..ring.len() {
        let previous = ring[i - 1].0;
        while ring[i].0 - previous > 180.0 {
            ring[i].0 -= 360.0;
        }
        while ring[i].0 - previous < -180.0 {
            ring[i].0 += 360.0;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn spots_fall_in_their_country() {
        for (lat, lon, code) in [
            (32.794, 35.532, "IL"), // Tiberias
            (29.558, 34.952, "IL"), // Eilat
            (31.955, 35.945, "JO"), // Amman
            (33.510, 36.291, "SY"), // Damascus
            (33.893, 35.502, "LB"), // Beirut
            (48.857, 2.352, "FR"),  // Paris
            (-29.61, 28.23, "LS"),  // Lesotho, a hole in South Africa
            (66.0, -172.0, "RU"),   // Chukotka, past the antimeridian
            (68.5, 170.0, "RU"),    // and before it
            (59.33, 18.07, "SE"),   // Stockholm, at Chukotka's latitudes
        ] {
            assert_eq!(country_code(lat, lon), Some(code), "{lat}, {lon}");
        }
        assert_eq!(country_code(0.0, -150.0), None, "open ocean");
    }

    #[test]
    fn disputed_areas_are_recognised() {
        use DisputedArea::*;
        assert_eq!(disputed_area(32.990, 35.691), Some(Golan)); // Katzrin
        assert_eq!(disputed_area(31.7767, 35.2345), Some(EastJerusalem)); // Old City
        assert_eq!(disputed_area(32.221, 35.254), Some(WestBank)); // Nablus
        assert_eq!(disputed_area(31.7815, 35.2100), None); // Mahane Yehuda
        assert_eq!(disputed_area(31.8980, 35.0100), None); // Modiin
        assert_eq!(disputed_area(33.2073, 35.5700), None); // Kiryat Shmona
        assert_eq!(disputed_area(32.782, 35.638), None); // Ein Gev
        assert_eq!(disputed_area(31.5017, 34.4667), None); // Gaza
    }
}
