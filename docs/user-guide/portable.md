# Portable version

The portable version for Windows is one folder. Put it on an external drive
with your photos and open them on any Windows 10 or 11 computer (x64) without
installing anything.

1. Extract `Smriti-Windows-x64-Portable.zip` and copy the `Smriti` folder to
   the drive.
2. Open `Smriti.exe` from there. If SmartScreen shows **Windows protected your
   PC**, click **More info** → **Run anyway**.
3. Choose the photo folder on the drive, or the whole drive.

On the next computer, open `Smriti.exe` from the drive again. Your library
opens by itself, even when Windows gives the drive another letter.

## What is kept where

- **Beside `Smriti.exe`, in `SmritiData`** — settings, the optional feature
  downloads (faces, photo search, place names) and the crash log. Collages are
  saved in `Smriti Collages`, also beside `Smriti.exe`.
- **With your photos, in `.photovault`** — the photo index, faces, albums and
  thumbnails, the same as in the installed version. Both versions can open the
  same library, but don't open it in both at once.
- **On the computer** — only an API key for an online Assistant service, if you
  add one. It goes to Windows' own credential store, because anyone who finds
  the drive could read it there. Each computer asks for its own.

## Good to know

- Smriti needs Microsoft's WebView2, which is part of Windows 11 and of
  up-to-date Windows 10.
- Close Smriti and use **Safely Remove Hardware** before you unplug the drive.
- To update, copy the new files over the old ones and keep `SmritiData`.
- `portable.txt` tells Smriti to keep everything on the drive. If both it and
  `SmritiData` are gone, Smriti uses the computer's own settings folder.
