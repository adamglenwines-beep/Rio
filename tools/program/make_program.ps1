# EXE1 (29 Dec 2026): makes Borgo as a program of its own on Adam's PC, from the version in this folder. Started by a double click on make-borgo.cmd.
# It uses the Godot 4.8 that is on the PC; when it finds none it fetches one from Godot's own page. From Godot's export templates it fetches the one
# file it needs (36 MB of 1.35 GB). Both are checked against their sums. The game goes into program\Borgo, with a link on the desktop.
# The saves are not touched: the trial start at the end gets a folder of its own for them.
# The same on Linux and on GitHub: make_program.sh. (Plain letters only in this file: Windows' own PowerShell 5.1 reads it.)
param([switch]$NoLink)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$game = Join-Path $root 'godot'
$made = Join-Path $root 'program'
$new = Join-Path $made 'new'
$out = Join-Path $made 'Borgo'
$windows = $env:OS -eq 'Windows_NT'                          # (elsewhere only to try this script out)
$curl = if ($windows) { 'curl.exe' } else { 'curl' }

$engineUrl = 'https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip'
$engineSum = '77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a'
# the one file in the templates: its first and last byte, and its sum once unpacked (template.py has the same)
$partsUrl = 'https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz'
$partFrom = 1313683759; $partTo = 1351034594
$partSum = '6bbdc992fb55e3a318fc557a9db7df25a7255052588abaf1baf11e16218c14e6a8389431e80397306926504fc7dd5d585b5ba97153aee69e5505b2e4d7ae4a0d'

function Say([string]$t) { Write-Host ('{0}  {1}' -f (Get-Date -Format 'HH:mm:ss'), $t) }
function Sum([string]$file) { (Get-FileHash -LiteralPath $file -Algorithm SHA512).Hash.ToLower() }

function Fetch([string]$url, [string]$to, [string[]]$more) {
  & $curl --fail --location --retry 3 --progress-bar @more --output $to $url
  if ($LASTEXITCODE -ne 0) { throw 'The download did not work. Is the internet there? Then try once more.' }
}

function Run([string]$exe, [string[]]$words, [string]$log, [int]$minutes) {      # waits for it, and gives back how it ended
  $p = Start-Process -FilePath $exe -ArgumentList $words -RedirectStandardOutput $log -RedirectStandardError "$log.err" -PassThru
  $null = $p.Handle
  if (-not $p.WaitForExit($minutes * 60000)) { $p.Kill(); throw "It took more than $minutes minutes and was stopped. See $log" }
  $p.WaitForExit()
  return $p.ExitCode
}

function Find-Godot {
  $places = @((Join-Path $made 'godot'), (Split-Path $root), (Split-Path (Split-Path $root)))
  if ($windows) { $places += @("$env:USERPROFILE\Downloads", "$env:USERPROFILE\Desktop", "$env:USERPROFILE\Documents", "$env:LOCALAPPDATA\Programs", $env:ProgramFiles) }
  foreach ($p in $places) {
    if (-not $p -or -not (Test-Path -LiteralPath $p)) { continue }
    $f = @(Get-ChildItem -LiteralPath $p -Recurse -Depth 3 -File -ErrorAction SilentlyContinue |
      Where-Object { $_.Name -match '^Godot_v4\.8-stable_(win64(_console)?\.exe|linux\.x86_64)$' } | Sort-Object { $_.Name -notmatch 'console' })
    if ($f.Count -gt 0) { return $f[0].FullName }
  }
  Say 'No Godot 4.8 found here: fetching one from its own page (about 80 MB)'
  $to = Join-Path $made 'godot'
  New-Item -ItemType Directory -Force $to | Out-Null
  $zip = Join-Path $to 'godot.zip'
  Fetch $engineUrl $zip @()
  if ((Sum $zip) -ne $engineSum) { Remove-Item -LiteralPath $zip; throw 'What came is not Godot as its makers published it. Nothing was started.' }
  Expand-Archive -LiteralPath $zip -DestinationPath $to -Force
  Remove-Item -LiteralPath $zip
  return (Join-Path $to 'Godot_v4.8-stable_win64_console.exe')
}

function Get-Template {
  $data = if ($windows) { Join-Path $env:APPDATA 'Godot' } elseif ($env:XDG_DATA_HOME) { Join-Path $env:XDG_DATA_HOME 'godot' } else { Join-Path $HOME '.local/share/godot' }
  $dir = Join-Path $data 'export_templates/4.8.stable'
  $to = Join-Path $dir 'windows_release_x86_64.exe'
  if ((Test-Path -LiteralPath $to) -and (Sum $to) -eq $partSum) { return }
  Say 'Fetching the empty program from Godot''s page (36 MB, only this once)'
  New-Item -ItemType Directory -Force $dir | Out-Null
  $part = Join-Path $made 'part.bin'
  Fetch $partsUrl $part @('--range', "$partFrom-$partTo")
  if ((Get-Item -LiteralPath $part).Length -ne ($partTo - $partFrom + 1)) { Remove-Item -LiteralPath $part; throw 'The download is not the part that was asked for.' }
  $in = [IO.File]::OpenRead($part)
  try {
    $flat = New-Object IO.Compression.DeflateStream($in, [IO.Compression.CompressionMode]::Decompress)
    $file = [IO.File]::Create($to)
    try { $flat.CopyTo($file) } finally { $file.Close() }
  } finally { $in.Close() }
  Remove-Item -LiteralPath $part
  if ((Sum $to) -ne $partSum) { Remove-Item -LiteralPath $to; throw 'What came is not Godot as its makers published it. Nothing was made.' }
}

try {
  $line = Select-String -LiteralPath (Join-Path $game 'scripts/main.gd') -Pattern '^const VERSION := "(v[0-9.]+)' | Select-Object -First 1
  if (-not $line) { throw 'This is not the folder of the game.' }
  $version = $line.Matches[0].Groups[1].Value
  Say "Borgo $version becomes a program of its own. Some minutes; the first time longer."
  if (@(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'Godot_v*' -or $_.ProcessName -eq 'Borgo' }).Count -gt 0) {
    throw 'Godot or Borgo is open. Close it (save your town first), then double-click make-borgo again.'
  }
  $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($root))).AvailableFreeSpace
  if ($free -lt 3GB) { throw 'There is too little room on this disk: 3 GB are needed.' }
  New-Item -ItemType Directory -Force $made | Out-Null
  $godot = Find-Godot
  Say "Godot: $godot"
  Get-Template
  Say 'Godot prepares its pictures and models (quick when nothing is new)'
  $null = Run $godot @('--headless', '--path', "`"$game`"", '--import') (Join-Path $made 'import.log') 60
  Say 'Making the program'
  if (Test-Path -LiteralPath $new) { Remove-Item -LiteralPath $new -Recurse -Force }
  New-Item -ItemType Directory -Force $new | Out-Null
  $log = Join-Path $made 'export.log'
  $end = Run $godot @('--headless', '--path', "`"$game`"", '--export-release', 'Windows', "`"$(Join-Path $new 'Borgo.exe')`"") $log 30
  $wrong = @(Select-String -LiteralPath $log, "$log.err" -Pattern '^(SCRIPT )?ERROR' | Select-Object -First 5)
  $pack = Join-Path $new 'Borgo.pck'
  if ($end -ne 0 -or $wrong.Count -gt 0 -or -not (Test-Path -LiteralPath (Join-Path $new 'Borgo.exe')) -or -not (Test-Path -LiteralPath $pack) -or (Get-Item -LiteralPath $pack).Length -lt 400MB) {
    $wrong | ForEach-Object { Write-Host "    $($_.Line)" }
    throw "Godot could not make it. What it said is in $log"
  }
  $lic = Join-Path $new 'licences'
  New-Item -ItemType Directory -Force $lic | Out-Null
  Copy-Item -Path (Join-Path $PSScriptRoot 'licences/*') -Destination $lic
  Copy-Item -Path (Join-Path $game 'licences/*.txt') -Destination $lic
  Copy-Item -LiteralPath (Join-Path $root 'CREDITS.md') -Destination (Join-Path $lic 'Borgo-credits.txt')
  Copy-Item -LiteralPath (Join-Path $root 'ASSETS.md') -Destination (Join-Path $lic 'Borgo-pictures-and-models.txt')
  Copy-Item -LiteralPath (Join-Path $game 'sounds/licences.txt') -Destination (Join-Path $lic 'Borgo-sounds.txt')
  Get-ChildItem -Path (Join-Path $game 'music') -Filter *.licence.txt | Get-Content -Encoding UTF8 | Set-Content -Encoding UTF8 (Join-Path $lic 'Borgo-music.txt')
  Get-Content -LiteralPath (Join-Path $PSScriptRoot 'read-me.txt') | ForEach-Object { $_ -replace 'VERSION', $version } | Set-Content (Join-Path $new 'READ ME.txt')

  if ($windows) {
    Say 'A short trial, without a window (your towns are not touched)'
    $try = Join-Path $made 'trial'
    $was = $env:APPDATA
    $env:APPDATA = $try
    New-Item -ItemType Directory -Force $try | Out-Null
    try { $end = Run (Join-Path $new 'Borgo.exe') @('--headless', '--quit-after', '300') (Join-Path $made 'trial.log') 10 } finally { $env:APPDATA = $was }
    $said = Join-Path $try 'Godot\app_userdata\Borgo Godot Test\logs\godot.log'
    if ($end -ne 0 -or -not (Test-Path -LiteralPath $said) -or (Select-String -LiteralPath $said -Pattern 'SCRIPT ERROR|Parse Error|Cannot open file' -Quiet)) {
      throw "It was made, but the trial start did not go well. It is in $new. What it said: $said"
    }
    Remove-Item -LiteralPath $try -Recurse -Force
  }
  if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Recurse -Force }
  Rename-Item -LiteralPath $new -NewName 'Borgo'
  if ($windows -and -not $NoLink) {
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Borgo.lnk'))
    $link.TargetPath = Join-Path $out 'Borgo.exe'
    $link.WorkingDirectory = $out
    $link.Save()
    Say 'Done. Double-click "Borgo" on your desktop. Your towns are in it.'
  } else { Say "Done: $out" }
} catch {
  Write-Host ''
  Write-Host "It did not work: $_" -ForegroundColor Red
  Write-Host 'Nothing you had before is lost: your towns and the program made last time are as they were.'
  exit 1
}
