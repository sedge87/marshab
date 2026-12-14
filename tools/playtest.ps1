# Outpost One: Mars - creator playtest in a throwaway profile (M2.1).
#
# Makes a new folder, copies your saves (and the old October habitat library)
# into it, and starts the game pointed at that folder with a fresh settings
# profile. Your real saves and settings are only read, to copy them, never
# written. Delete the folder when you're done.
#
#   powershell -ExecutionPolicy Bypass -File tools\playtest.ps1
#       fresh tutorial profile (the default): every how-it-works card and
#       first-time hint shows again, as for a new player
#   powershell -ExecutionPolicy Bypass -File tools\playtest.ps1 -KeepSeenCards
#       (D-132) the cards and hints you have already seen stay seen: only the
#       [seen] list of your how_it_works.cfg is read (never written) and copied
#       into the throwaway profile; nothing else of your settings comes along
#
# Options: -Godot <path to godot.exe>  -Source <your "Outpost One" documents folder>
#          -Root <where playtest folders go>  -NoCopy (start with no saves at all)
#          -KeepSeenCards  -SeenFrom <a how_it_works.cfg> (default: your own)
param(
	[string]$Godot = "C:\Tools\Godot\godot.exe",
	[string]$Source = (Join-Path ([Environment]::GetFolderPath("MyDocuments")) "Outpost One"),
	[string]$Root = (Join-Path $env:USERPROFILE "OutpostOne-Playtest"),
	[switch]$NoCopy,
	[switch]$KeepSeenCards,
	[string]$SeenFrom = (Join-Path $env:APPDATA "Outpost One\how_it_works.cfg"),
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

# D-132: carry forward only the seen-card list, read-only, if asked. Lines of
# the [seen] section that say <card id>=true; anything else is left behind.
if ($KeepSeenCards) {
	$seen = @()
	if (Test-Path -LiteralPath $SeenFrom -PathType Leaf) {
		$section = ""
		foreach ($line in [System.IO.File]::ReadAllLines($SeenFrom)) {
			$line = $line.Trim()
			if ($line -match '^\[(.+)\]$') { $section = $Matches[1]; continue }
			if ($section -eq "seen" -and $line -match '^([A-Za-z0-9_]+)=true$') { $seen += $Matches[1] }
		}
	}
	if ($seen.Count -gt 0) {
		$userDir = Join-Path $roaming "Outpost One"
		New-Item -ItemType Directory -Force $userDir | Out-Null
		$text = "[seen]`n`n" + (($seen | ForEach-Object { "$_=true" }) -join "`n") + "`n"
		[System.IO.File]::WriteAllText((Join-Path $userDir "how_it_works.cfg"), $text)
		Write-Host "Kept $($seen.Count) seen tutorial cards (read from your settings, not changed)."
	} else {
		Write-Host "No seen tutorial cards found to keep: starting with a fresh tutorial profile."
	}
} else {
	Write-Host "Fresh tutorial profile: every first-time card shows again (-KeepSeenCards keeps the ones you've seen)."
}

# Godot puts user data under APPDATA; pointing it at the throwaway folder
# keeps settings, the migration flag and logs out of your real profile.
$env:APPDATA = $roaming
$env:LOCALAPPDATA = $local
# Start-Process -Wait: godot.exe is a windowed program, so a plain call returns at once.
$arguments = @($GodotArgs | ForEach-Object { $_ -split "," } | Where-Object { $_ }) + @("--path", "`"$project`"", "--", "`"--playtest-profile=$docs`"")
Start-Process -FilePath $Godot -ArgumentList $arguments -Wait -NoNewWindow
Write-Host "Game closed. The playtest folder is still at $profileDir - delete it when you're done."
