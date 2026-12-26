<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/smriti-logo-dark.svg">
    <img src="docs/smriti-logo.svg" alt="Smriti" width="180">
  </picture>

  <h2>Your photo library, on your own drive.</h2>

  <p>
    Smriti is a desktop app for browsing, searching and reliving your photos.
    It works on the folders you already have, finds faces on your own
    computer, and needs no account and no server.
  </p>

  <img src="website/featured.webp" alt="A tour of Smriti: the timeline, a photo, search, people, a collage, a memory, the map and an album" width="820">

  <p>
    <a href="https://github.com/Itapit/photovault/releases/latest"><strong>Download</strong></a>
    &nbsp;·&nbsp;
    <a href="docs/user-guide/portable.md">Run it from a drive</a>
    &nbsp;·&nbsp;
    <a href="docs/README.md">Manual</a>
    &nbsp;·&nbsp;
    <a href="#credits">Credits</a>
  </p>
</div>

---

This is Itamar's version of Smriti. It started from
[the original Smriti](https://github.com/ChivukulaVirinchi/photovault) by
Virinchi Chivukula, Chekka Umesh Kumar and the Smriti contributors, who built
most of what you see here. It is now developed separately; see
[Credits](#credits). *Smriti* (स्मृति) is Sanskrit for memory.

## What is different in this version

- **Runs from an external drive.** A portable Windows version keeps the app,
  its settings and your library together on one drive. Plug it into another
  Windows computer and carry on, with nothing to install. See
  [Portable version](docs/user-guide/portable.md).
- **Place names that work in Israel.** Photos taken in Israel are named after
  the closest town or village, not the closest big city. The Golan, East
  Jerusalem and the West Bank are labelled Israel.
- **The right country near a border.** Country borders are checked, so a photo
  from Tiberias is no longer filed under Irbid, Jordan.
- **Safer with drives that come and go.** Unplugging a drive in the middle of
  a scan no longer erases dates and places, and photos that went missing come
  back from the trash when their files do.
- **Faster scanning and photo search**, and portrait iPhone photos (HEIC) are
  shown the right way up.
- **Its own downloads.** The app, its models and its updates come from this
  repository.

The full list is in the [changelog](CHANGELOG.md).

## What you can do with it

- **Browse everything in one timeline.** Smriti indexes a folder or a whole
  drive in place. Your photos stay in the folders they are in.
- **Find people.** Name a face once and see that person across the library.
- **Search** by person, place, date or album, or describe what is in the photo.
- **See your photos on a map**, and replay a trip over satellite
  imagery that stops at the best photos.
- **Look back** with memories from this day in past years, and collages.
- **Clean up** exact duplicates and bursts side by side. What you remove goes
  to a trash you can restore from.
- **Import Google Photos** straight from Takeout ZIP files.
- **Ask the Assistant** for photos or albums in your own words. It is optional
  and can run entirely on your computer.

## See it

<table>
  <tr>
    <td width="33%"><img src="website/shot-timeline.jpg" alt="Smriti timeline view"></td>
    <td width="33%"><img src="website/shot-people.jpg" alt="Smriti people view"></td>
    <td width="33%"><img src="website/shot-map.jpg" alt="Smriti map view"></td>
  </tr>
  <tr>
    <td align="center"><sub><strong>Timeline</strong><br>Every photo in order, grouped by year, month or day.</sub></td>
    <td align="center"><sub><strong>People</strong><br>Faces found on your computer. Name each one once.</sub></td>
    <td align="center"><sub><strong>Map</strong><br>Every photo with a location. Click a group to open it.</sub></td>
  </tr>
</table>

<sub>The screenshots show a demo library. [Demo photo credits](website/photo-credits.html).</sub>

## Where your library lives

Smriti keeps its index, faces, albums and thumbnails in a `.photovault` folder
on the same drive as your photos. Unplug the drive, plug it into another
computer with Smriti, and the same library opens there with the same people
and albums. There is nothing to sync or upload, and nothing runs when the app
is closed.

## Install

Installers and their checksums are on the [latest release page](https://github.com/Itapit/photovault/releases/latest).

### Windows

- `.exe` installer (recommended) or `.msi` package — Windows 10 / 11, x64.
- `Smriti-Windows-x64-Portable.zip` — nothing to install. Extract it to an
  external drive and open `Smriti.exe` from there. See
  [Portable version](docs/user-guide/portable.md).
- iPhone (HEIC) photos are supported out of the box.

> Smriti does not have a code-signing certificate yet. On the first install,
> Windows may show **Windows protected your PC**: click **More info** →
> **Run anyway**, then approve **Install anyway** or the UAC prompt if shown.
> Finish the installer and launch Smriti from the Start menu. Download only
> from this repository; `SHA256SUMS` is published with every release.

### macOS

- `.dmg` for **Apple Silicon only** (no Intel build yet).

> Smriti is not notarized. Gatekeeper may warn on first launch — try to open
> the app, then allow it under **System Settings → Privacy & Security →
> "Open Anyway"**.

### Linux

- `.deb` for Debian / Ubuntu, `.rpm` for Fedora, `.AppImage` for any other distro (`chmod +x` then run). x64 only.

Every release publishes a `SHA256SUMS` file covering all artifacts. Tagged
releases run build and package checks in CI before publishing.

### Optional smart features

After opening your first library, choose **Enable smart features** in the
one-time dialog, or **Later** to keep browsing without another startup prompt.
Setup shows the download size and runs in the background. People, visual
search, and offline place names start automatically when ready. You can also
enable just one feature in People, Search, Map, or Settings. Downloads are
one-time; photos are processed locally and the rest of the app works without them.

### Automatic updates

Opt-in. Off by default. If enabled, Smriti queries `api.github.com` at most
once every 24 hours. No photo data leaves your machine. See
[PRIVACY.md](PRIVACY.md) for the full disclosure.

If Smriti detects it was installed through a package manager (`apt`, `brew`,
`winget`, `flatpak`, `scoop`, `snap`, Microsoft Store), the update banner shows
the matching upgrade command rather than self-replacing the binary.

> Only GitHub release artifacts are published today — there are no distro
> packages yet, so a normally installed copy will self-update.

<details>
<summary><strong>Build from source</strong></summary>

```bash
git clone https://github.com/Itapit/photovault.git
cd photovault
npm ci --prefix src-ui
./scripts/dev.sh            # Linux / macOS
# .\scripts\dev.ps1         # Windows PowerShell
```

#### HEIC support (optional)

iPhone photos are HEIC. To decode them from a source build, install
`libheif` and rebuild with the `heic` feature:

```bash
# Linux (Debian/Ubuntu)
sudo apt-get install libheif-dev

# macOS
brew install libheif

# then build a production bundle
cd src-tauri
cargo tauri build --features heic
```

Shipped binaries on every platform include HEIC support out of the box
(Windows builds link a decode-only libheif from vcpkg:
`vcpkg install "libheif[core]:x64-windows-static-md"`, then build with
`VCPKG_ROOT` set and `VCPKGRS_TRIPLET=x64-windows-static-md`). Without HEIC enabled, Smriti still
indexes `.heic` files but reports a clear "HEIC support not compiled in"
error when asked to decode one.

#### Local assets

```bash
./scripts/setup_assets.sh      # Linux / macOS
.\scripts\setup_assets.ps1     # Windows
```

See [`docs/BUILD.md`](docs/BUILD.md) for full setup details including the
WSL + Windows development workflow.

#### Installers

```bash
cd src-tauri
cargo tauri build --features heic --bundles deb   # or rpm, appimage, dmg, nsis, msi
```

The official release flow is CI-driven from git tags (`v*`) via
[`.github/workflows/release.yml`](.github/workflows/release.yml).

</details>

## Privacy at a glance

Smriti makes **six kinds of HTTP request, and you can turn off every one that
is not a direct response to something you clicked**. Nothing else leaves your
machine — ever. No telemetry, no analytics, no "anonymous usage statistics."

1. **Map tiles** when you open the Map view (`tile.openstreetmap.org`), and
   satellite imagery and elevation when you watch a journey
   (`server.arcgisonline.com`, `s3.amazonaws.com`). Cached locally. For
   journeys, also the GeoNames place list of each country you have photos in
   (`download.geonames.org`), once per country; the request names only the
   country. Israel's list is also fetched after a scan that finds photos taken
   there, to name them after the closest village. If you turn on **Roads** for
   journeys, the ends of each gap between photos far apart (rounded to about
   1 km) go to the OpenStreetMap route service (`routing.openstreetmap.de`),
   once per journey. Off by default.
2. **Asset pack download** (`github.com/.../releases`, ~285 MB), one-time, opt-in.
   The on-device Assistant is a separate download (~540 MB), only if you set it up.
3. **Visual-search models** (`github.com/.../releases`, ~790 MB), part of the
   same opt-in smart-features setup. Text and photo vectors are computed on your
   machine; only the model files are downloaded.
4. **Update check** (`api.github.com`), opt-in — **off by default**.
5. **Update install** (`github.com/.../releases/download/...`), only when you click Download.
6. **Optional remote inference** — the GPU face-embedding bridge and the
   provider-backed assistant, both off unless you configure an endpoint or a
   provider key. These send photo-derived data (face crops) or conversation and
   library context to a service *you* choose.

Full disclosure, request by request: [PRIVACY.md](PRIVACY.md).

## Documentation

The user guide and contributor docs are in [`docs/`](docs/README.md).

- [Getting Started](docs/user-guide/getting-started.md)
- [Portable version](docs/user-guide/portable.md)
- [Indexing Photos](docs/user-guide/indexing.md)
- [People and Faces](docs/user-guide/people.md)
- [Build Guide](docs/BUILD.md)
- [Architecture Overview](docs/architecture/overview.md)

## Feedback and contributing

- **[Issues](https://github.com/Itapit/photovault/issues)** — bug reports and
  feature requests for this version. Please don't send them to the original
  project.
- **[CONTRIBUTING.md](CONTRIBUTING.md)** — dev setup, commit style, CI gates, architectural rules.
- **[Security advisories](https://github.com/Itapit/photovault/security/advisories/new)** — private reporting path for vulnerabilities (see [SECURITY.md](SECURITY.md)).

> **Note on models.** The face detection + recognition models come from
> [InsightFace](https://github.com/deepinsight/insightface). They are not
> bundled in the installer: the opt-in one-click setup fetches
> them, the visual-search models, ONNX Runtime and the GeoNames database from
> this project's own GitHub releases. See [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) for
> attributions.

## Built with

- [Rust](https://www.rust-lang.org/) — the engine: services, DB, ML, indexing
- [Tauri 2](https://tauri.app/) — native desktop shell (Linux / Windows / macOS)
- [Svelte 5](https://svelte.dev/) + [Vite](https://vitejs.dev/) — frontend
- [SQLite](https://sqlite.org/) — embedded per-drive database
- [ONNX Runtime](https://onnxruntime.ai/) — on-device face detection + recognition
- [MapLibre GL](https://maplibre.org/) — interactive map view
- [GeoNames](https://www.geonames.org/) — offline reverse geocoding
- [OpenStreetMap](https://www.openstreetmap.org/) — map tiles

## Credits

This version is based on
[Smriti](https://github.com/ChivukulaVirinchi/photovault), created by
**Virinchi Chivukula**, **Chekka Umesh Kumar** and the Smriti contributors.
The name, the logo, the design and most of the code are their work. This
version has been changed since and is maintained separately by
[Itamar](https://github.com/Itapit); the original authors are not responsible
for it.

It also relies on open models and data, listed in
[THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

## License

[Apache License 2.0](LICENSE). See
[THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) for the full
third-party attribution list.
