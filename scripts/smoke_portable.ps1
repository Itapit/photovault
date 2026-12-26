# Use the portable package from two drive letters, as two computers would:
#   smoke_portable.ps1 <Smriti-Windows-x64-Portable.zip> [folder for screenshots]
# Each time, portable_ui.mjs clicks through the app. Passes when everything
# done the first time is still there the next times, and nothing is left in
# the user's profile. Meant for CI: needs drive letters S: and T: free, and
# playwright-core installed.
param([Parameter(Mandatory)][string]$Zip, [string]$Shots = [IO.Path]::GetTempPath())
$ErrorActionPreference = "Stop"

$disk = Join-Path ([IO.Path]::GetTempPath()) "smriti-ssd-$PID"
Expand-Archive -LiteralPath $Zip -DestinationPath $disk
Get-ChildItem -Recurse -File $disk | ForEach-Object { "{0,12:N0}  {1}" -f $_.Length, $_.FullName.Substring($disk.Length + 1) }

New-Item -ItemType Directory "$disk\Photos", "$disk\Smriti\SmritiData" | Out-Null
Add-Type -AssemblyName System.Drawing
# Pictures from Tiberias that look nothing alike, taken days apart, so none
# are stacked. Five, because Smriti looks up a country's towns from there on.
foreach ($n in 1..5) {
    $bitmap = New-Object System.Drawing.Bitmap 1200, 900
    $canvas = [System.Drawing.Graphics]::FromImage($bitmap)
    $canvas.Clear(@([System.Drawing.Color]::SteelBlue, [System.Drawing.Color]::Goldenrod, [System.Drawing.Color]::SeaGreen, [System.Drawing.Color]::White, [System.Drawing.Color]::Black)[$n - 1])
    switch ($n) {
        1 { $canvas.FillEllipse([System.Drawing.Brushes]::White, 100, 100, 500, 500) }
        2 { $canvas.FillRectangle([System.Drawing.Brushes]::Black, 700, 0, 300, 900) }
        3 { foreach ($x in 0..5) { $canvas.FillRectangle([System.Drawing.Brushes]::Navy, 0, $x * 150, 1200, 60) } }
        4 { $canvas.FillEllipse([System.Drawing.Brushes]::Crimson, 600, 300, 550, 550) }
        5 { foreach ($x in 0..4) { $canvas.FillRectangle([System.Drawing.Brushes]::Orange, $x * 240, 0, 120, 900) } }
    }
    $canvas.Dispose()
    $bitmap.Save("$disk\Photos\photo$n.jpg", [System.Drawing.Imaging.ImageFormat]::Jpeg)
    $bitmap.Dispose()
    node "$PSScriptRoot\geotag_jpeg.mjs" "$disk\Photos\photo$n.jpg" 32.794 35.5308 "2024:05:0$n 10:00:00"
    if ($LASTEXITCODE -ne 0) { throw "Couldn't geotag photo $n" }
}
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

# Window processes that still use this drive's SmritiData.
function Get-Webview {
    Get-CimInstance Win32_Process -Filter "Name = 'msedgewebview2.exe'" |
        Where-Object CommandLine -like "*SmritiData*"
}

# Lets portable_ui.mjs reach the window. CI runs as administrator, and there
# WebView2 ignores WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS but not this.
$debugKey = "HKLM:\SOFTWARE\Policies\Microsoft\Edge\WebView2\AdditionalBrowserArguments"
$state = Join-Path ([IO.Path]::GetTempPath()) "smriti-ui-$PID.json"
$round = 0
foreach ($letter in "S:", "T:", "S:", "T:") {
    $round++
    subst $letter $disk
    if ($LASTEXITCODE -ne 0) { throw "Couldn't map $letter" }
    # The app's own log says when the library is open. File times don't:
    # Windows updates them late while a file is in use.
    $log = Join-Path ([IO.Path]::GetTempPath()) "smriti-$PID-$round.log"
    $app = $null
    $works = $false
    try {
        $port = 9300 + $round
        if (-not (Test-Path $debugKey)) { New-Item -Force $debugKey | Out-Null }
        Set-ItemProperty $debugKey "Smriti.exe" "--remote-debugging-port=$port"
        $app = Start-Process "$letter\Smriti\Smriti.exe" -WorkingDirectory "$letter\Smriti" -RedirectStandardError $log -PassThru
        $opened = $false
        for ($i = 0; $i -lt 60 -and -not $opened -and -not $app.HasExited; $i++) {
            Start-Sleep -Seconds 1
            $opened = [bool](Select-String -LiteralPath $log -SimpleMatch "Library opened: $letter\Photos" -Quiet)
        }
        if ($app.HasExited) { throw "Smriti closed by itself from ${letter}, exit code $($app.ExitCode)" }
        if (-not $opened) { throw "The library didn't open from $letter" }
        "Round ${round}: opened from $letter after about $i s"
        node "$PSScriptRoot\portable_ui.mjs" $port $state $Shots
        if ($LASTEXITCODE -ne 0) { throw "Using the app from $letter failed" }
        if (-not $app.CloseMainWindow() -or -not $app.WaitForExit(30000)) { throw "Smriti didn't close from $letter" }
        # Windows won't eject a drive while the window's processes use it.
        $wait = [Diagnostics.Stopwatch]::StartNew()
        while ((Get-Webview) -and $wait.Elapsed.TotalSeconds -lt 30) { Start-Sleep -Milliseconds 250 }
        if (Get-Webview) { throw "The drive is still in use 30 seconds after closing" }
        "  closed, drive free after $([math]::Round($wait.Elapsed.TotalSeconds, 1)) s"
        $works = $true
    } finally {
        Remove-ItemProperty $debugKey "Smriti.exe" -ErrorAction SilentlyContinue
        if (-not $works) {
            "--- Smriti's log"; Get-Content $log
            "--- Window processes"; Get-Webview | ForEach-Object { "$($_.ProcessId) $($_.CommandLine)" }
            "--- Library files"; Get-ChildItem -Force "$letter\Photos\.photovault" | Out-String
            if ($app -and -not $app.HasExited) { $app.Kill() }
        }
        if (Test-Path "$letter\Smriti\SmritiData\crash.log") { "--- crash.log"; Get-Content "$letter\Smriti\SmritiData\crash.log" }
        subst $letter /d
    }
}

$saved = (Get-Content -Raw "$disk\Smriti\SmritiData\config.json" | ConvertFrom-Json).remembered_drives
if (@($saved).Count -ne 1 -or $saved[0] -ne "<app-drive>\Photos") { throw "Library remembered as: $saved" }
if (-not (Test-Path "$disk\Smriti\SmritiData\webview")) { throw "The window's storage isn't on the drive" }
if (-not (Test-Path "$disk\Smriti\SmritiData\assets\data\geonames.db")) { throw "The place names weren't downloaded to the drive" }
if (-not (Get-ChildItem -Recurse "$disk\Smriti\SmritiData" -Filter places.db)) { throw "Israel's towns weren't downloaded to the drive" }
$left = @($profileFolders | Where-Object { (Test-Path $_) -and $_ -notin $before })
if ($left) { throw "Left on the computer: $left" }
"The portable package works."
