# Open the portable package from two drive letters, as two computers would:
#   smoke_portable.ps1 <Smriti-Windows-x64-Portable.zip>
# Passes when the library opens both times and nothing is left in the
# user's profile. Meant for CI: needs drive letters S: and T: free.
param([Parameter(Mandatory)][string]$Zip)
$ErrorActionPreference = "Stop"

$disk = Join-Path ([IO.Path]::GetTempPath()) "smriti-ssd-$PID"
Expand-Archive -LiteralPath $Zip -DestinationPath $disk
Get-ChildItem -Recurse -File $disk | ForEach-Object { "{0,12:N0}  {1}" -f $_.Length, $_.FullName.Substring($disk.Length + 1) }

New-Item -ItemType Directory "$disk\Photos", "$disk\Smriti\SmritiData" | Out-Null
Add-Type -AssemblyName System.Drawing
$bitmap = New-Object System.Drawing.Bitmap 1200, 900
$bitmap.Save("$disk\Photos\test.jpg", [System.Drawing.Imaging.ImageFormat]::Jpeg)
$bitmap.Dispose()
# A library remembered on another computer.
@{
    theme = "dark"; thumbnail_size = 500; face_detection_confidence = 0.25
    face_clustering_threshold = 0.5; burst_time_window_seconds = 3
    trash_auto_delete_days = 30; scan_hidden_folders = $false
    date_format = "locale"; remembered_drives = @("<app-drive>\Photos")
    window_width = 1280; window_height = 800; sidebar_collapsed = $false
} | ConvertTo-Json | ForEach-Object { [IO.File]::WriteAllText("$disk\Smriti\SmritiData\config.json", $_) }

$profileFolders = "$env:APPDATA\smriti", "$env:LOCALAPPDATA\Smriti", "$env:LOCALAPPDATA\in.smriti.app", "$env:LOCALAPPDATA\in.smriti.app.portable"
$before = @($profileFolders | Where-Object { Test-Path $_ })

foreach ($letter in "S:", "T:") {
    subst $letter $disk
    if ($LASTEXITCODE -ne 0) { throw "Couldn't map $letter" }
    try {
        $started = Get-Date
        $app = Start-Process "$letter\Smriti\Smriti.exe" -WorkingDirectory "$letter\Smriti" -PassThru
        # The library database is touched once the window is up and its page
        # has asked for the remembered library.
        $db = "$letter\Photos\.photovault"
        $opened = $false
        for ($i = 0; $i -lt 60 -and -not $opened -and -not $app.HasExited; $i++) {
            Start-Sleep -Seconds 1
            $opened = [bool](Get-ChildItem $db -File -Force -ErrorAction SilentlyContinue | Where-Object LastWriteTime -ge $started)
        }
        if ($app.HasExited) { throw "Smriti closed by itself from ${letter}, exit code $($app.ExitCode)" }
        if (-not $opened) { throw "The library didn't open from $letter" }
        Start-Sleep -Seconds 5
        if (-not $app.CloseMainWindow() -or -not $app.WaitForExit(30000)) {
            $app.Kill()
            throw "Smriti didn't close from $letter"
        }
        "Opened the library from $letter"
    } finally {
        if (Test-Path "$letter\Smriti\SmritiData\crash.log") { Get-Content "$letter\Smriti\SmritiData\crash.log" }
        subst $letter /d
    }
}

$saved = (Get-Content -Raw "$disk\Smriti\SmritiData\config.json" | ConvertFrom-Json).remembered_drives
if (@($saved).Count -ne 1 -or $saved[0] -ne "<app-drive>\Photos") { throw "Library remembered as: $saved" }
if (-not (Test-Path "$disk\Smriti\SmritiData\webview")) { throw "The window's storage isn't on the drive" }
$left = @($profileFolders | Where-Object { (Test-Path $_) -and $_ -notin $before })
if ($left) { throw "Left on the computer: $left" }
"The portable package works."
