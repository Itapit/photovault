#!/usr/bin/env bash
# Zip the portable Windows version: package_portable.sh <smriti.exe> <out.zip>
# Run on Windows in Git Bash, after `tauri build`.
set -euo pipefail

exe="$1"
out="$2"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
app="$stage/Smriti"
mkdir "$app"
cp "$exe" "$app/Smriti.exe"

# ONNX Runtime needs the Visual C++ runtime, which not every computer has.
# Windows looks beside the program first.
vswhere="$(cygpath -u 'C:\Program Files (x86)')/Microsoft Visual Studio/Installer/vswhere.exe"
vs="$(cygpath -u "$("$vswhere" -latest -products '*' -property installationPath | tr -d '\r')")"
crt=("$vs"/VC/Redist/MSVC/*/x64/Microsoft.VC*.CRT)
crt="${crt[${#crt[@]}-1]}"
for dll in msvcp140.dll msvcp140_1.dll vcruntime140.dll vcruntime140_1.dll; do
  cp "$crt/$dll" "$app/"
done

# This file is also what tells Smriti that it is portable: see src/portable.rs.
cat > "$app/portable.txt" <<'TXT'
Smriti, portable version

1. Copy this whole folder to your SSD.
2. Open Smriti.exe from there.
3. Choose the photo folder on the SSD.

Settings and feature downloads are kept in the SmritiData folder beside
Smriti.exe. The photo index is kept with your photos, in a hidden
.photovault folder.

Close Smriti and use "Safely Remove Hardware" before unplugging the SSD.

To update, copy the new files over the old ones and keep SmritiData.
Don't delete this file: it tells Smriti to keep everything on the drive.
TXT
sed -i 's/$/\r/' "$app/portable.txt"

mkdir -p "$(dirname "$out")"
out="$(cd "$(dirname "$out")" && pwd)/$(basename "$out")"
rm -f "$out"
(cd "$stage" && 7z a -tzip -bso0 "$out" Smriti)
