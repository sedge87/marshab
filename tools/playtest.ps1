# Outpost One: Mars - creator playtest in a throwaway profile (M2.1).
#
# Makes a new folder, copies your saves (and the old October habitat library)
# into it, and starts the game pointed at that folder with a fresh settings
# profile. Your real saves and settings are only read, to copy them, never
# written. Delete the folder when you're done.
#
#   powershell -ExecutionPolicy Bypass -File tools\playtest.ps1
#
# Options: -Godot <path to godot.exe>  -Source <your "Outpost One" documents folder>
#          -Root <where playtest folders go>  -NoCopy (start with no saves at all)
param(
	[string]$Godot = "C:\Tools\Godot\godot.exe",
	[string]$Source = (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Outpost One"),
	[string]$Root = (Join-Path $env:USERPROFILE "OutpostOne-Playtest"),
	[switch]$NoCopy,
	[string[]]$GodotArgs = @()   # extra engine options, e.g. --headless --quit-after 600 for a scripted check
)
$ErrorActionPreference = "Stop"
$project = Split-Path -Parent $PSScriptRoot
$profileDir = Join-Path $Root (Get-Date -Format "yyyy-MM-dd_HHmmss")
$docs = Join-Path $profileDir "Documents"
$roaming = Join-Path $profileDir "AppData\Roaming"
$local = Join-Path $profileDir "AppData\Local"
New-Item -ItemType Directory -Force $docs, $roaming, $local | Out-Null

if (-not $NoCopy) {
	foreach ($part in "Saves", "Habitats") {
		$from = Join-Path $Source $part
		if (Test-Path $from) { Copy-Item -Recurse $from (Join-Path $docs $part) }
	}
}
$count = @(Get-ChildItem -Recurse -File $docs -ErrorAction SilentlyContinue).Count
Write-Host "Playtest profile: $profileDir"
Write-Host "Copied $count save files. Your own saves are not used."

# Godot puts user data under APPDATA; pointing it at the throwaway folder
# keeps settings, the migration flag and logs out of your real profile.
$env:APPDATA = $roaming
$env:LOCALAPPDATA = $local
# Start-Process -Wait: godot.exe is a windowed program, so a plain call returns at once.
$arguments = @($GodotArgs | ForEach-Object { $_ -split "," } | Where-Object { $_ }) + @("--path", "`"$project`"", "--", "`"--playtest-profile=$docs`"")
Start-Process -FilePath $Godot -ArgumentList $arguments -Wait -NoNewWindow
Write-Host "Game closed. The playtest folder is still at $profileDir - delete it when you're done."
