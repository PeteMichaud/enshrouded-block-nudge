<#
.SYNOPSIS
Copies BlockNudge into the Enshrouded game folder.

.DESCRIPTION
Finds the Steam install of Enshrouded, then copies POWRPROF.dll and, if the game folder has none
yet, BlockNudge.ini next to enshrouded.exe. Run it through install.cmd (or uninstall.cmd).

Works from an extracted release zip (the DLL next to this script) and from a checkout (the DLL
in dist\).

Older BlockNudge versions installed as dinput8.dll. That copy is removed, which frees the name for
mods that need it (Building Tools); a dinput8.dll that belongs to another mod is left alone.

.PARAMETER GameDir
The folder that holds enshrouded.exe. Only needed if it is not found through Steam.

.PARAMETER Uninstall
Removes BlockNudge's DLLs (POWRPROF.dll, or an old dinput8.dll) and BlockNudge.ini. Logs are kept.

.PARAMETER ResetIni
Overwrites the game folder's BlockNudge.ini with the default one next to this script.

.PARAMETER Force
Replaces a POWRPROF.dll in the game folder even if it belongs to another mod.
#>
[CmdletBinding()]
param(
    [string]$GameDir,
    [switch]$Uninstall,
    [switch]$ResetIni,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$SteamAppId = '1203620'   # Enshrouded
$Here = $PSScriptRoot
# The release zip has the DLL next to this script; a checkout has it in dist\.
$sourceDll = Join-Path $Here 'POWRPROF.dll'
if (-not (Test-Path -LiteralPath $sourceDll)) { $sourceDll = Join-Path $Here 'dist\POWRPROF.dll' }
$sourceIni = Join-Path $Here 'BlockNudge.ini'

function Find-GameDir {
    $steamRoots = @()
    foreach ($key in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam') {
        $props = Get-ItemProperty -Path $key -ErrorAction SilentlyContinue
        if (-not $props) { continue }
        foreach ($name in 'SteamPath', 'InstallPath') {
            $value = $props.PSObject.Properties[$name]
            if ($value -and $value.Value) { $steamRoots += ($value.Value -replace '/', '\') }
        }
    }

    # Each Steam library is listed in the main one's libraryfolders.vdf.
    $libraries = @()
    foreach ($root in $steamRoots) {
        $libraries += $root
        $vdf = Join-Path $root 'steamapps\libraryfolders.vdf'
        if (-not (Test-Path -LiteralPath $vdf)) { continue }
        $text = Get-Content -LiteralPath $vdf -Raw
        foreach ($match in [regex]::Matches($text, '"path"\s+"([^"]+)"')) {
            $libraries += ($match.Groups[1].Value -replace '\\\\', '\')
        }
    }

    foreach ($library in ($libraries | Select-Object -Unique)) {
        $manifest = Join-Path $library "steamapps\appmanifest_$SteamAppId.acf"
        if (-not (Test-Path -LiteralPath $manifest)) { continue }
        $match = [regex]::Match((Get-Content -LiteralPath $manifest -Raw), '"installdir"\s+"([^"]+)"')
        if (-not $match.Success) { continue }
        $dir = Join-Path $library (Join-Path 'steamapps\common' $match.Groups[1].Value)
        if (Test-Path -LiteralPath (Join-Path $dir 'enshrouded.exe')) { return $dir }
    }
    return $null
}

# BlockNudge's DLL carries its name in its log messages; another mod's dinput8.dll does not.
function Test-IsBlockNudge([string]$Path) {
    $text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($Path))
    return $text.Contains('BlockNudge')
}

if (-not $GameDir) { $GameDir = Find-GameDir }
if (-not $GameDir) {
    throw "Enshrouded was not found through Steam. Run again with the folder that holds enshrouded.exe: install.cmd -GameDir ""D:\Games\Enshrouded"""
}
if (-not (Test-Path -LiteralPath (Join-Path $GameDir 'enshrouded.exe'))) {
    throw "There is no enshrouded.exe in $GameDir"
}
Write-Host "Game folder: $GameDir"

if (Get-Process -Name 'enshrouded' -ErrorAction SilentlyContinue) {
    throw 'Enshrouded is running. Close the game and run this again.'
}

$targetDll = Join-Path $GameDir 'POWRPROF.dll'
$legacyDll = Join-Path $GameDir 'dinput8.dll'
$targetIni = Join-Path $GameDir 'BlockNudge.ini'
$dllExists = Test-Path -LiteralPath $targetDll
$legacyIsOurs = (Test-Path -LiteralPath $legacyDll) -and (Test-IsBlockNudge $legacyDll)

if ($dllExists -and -not $Force -and -not (Test-IsBlockNudge $targetDll)) {
    throw @"
$targetDll belongs to another mod, so it was left alone.
Either load BlockNudge through that mod's loader (copy BlockNudge's POWRPROF.dll there under
another name, such as BlockNudge.dll), or run again with -Force to replace the other mod's DLL.
"@
}

function Remove-LegacyDll {
    if ($legacyIsOurs) {
        Remove-Item -LiteralPath $legacyDll
        Write-Host 'Removed the old BlockNudge dinput8.dll (dinput8.dll is free for other mods now)'
    }
}

if ($Uninstall) {
    Remove-LegacyDll
    if ($dllExists) {
        Remove-Item -LiteralPath $targetDll
        Write-Host 'Removed POWRPROF.dll'
    } elseif (-not $legacyIsOurs) {
        Write-Host 'BlockNudge was not installed'
    }
    if (Test-Path -LiteralPath $targetIni) {
        Remove-Item -LiteralPath $targetIni
        Write-Host 'Removed BlockNudge.ini'
    }
    Write-Host 'BlockNudge is uninstalled. The game is vanilla again.'
    return
}

if (-not (Test-Path -LiteralPath $sourceDll)) {
    throw "POWRPROF.dll was not found next to this script. Extract the whole zip, then run install.cmd from there."
}

function Test-SamePath([string]$A, [string]$B) {
    return [IO.Path]::GetFullPath($A).TrimEnd('') -ieq [IO.Path]::GetFullPath($B).TrimEnd('')
}

# Someone may have extracted the zip straight into the game folder: then the files are already there.
if (Test-SamePath $sourceDll $targetDll) {
    Write-Host 'POWRPROF.dll is already in the game folder'
} else {
    Copy-Item -LiteralPath $sourceDll -Destination $targetDll -Force
    $hash = (Get-FileHash -LiteralPath $targetDll -Algorithm SHA256).Hash.Substring(0, 12)
    Write-Host "Copied POWRPROF.dll (sha256 $hash...)"
}
# A DLL from a downloaded zip carries the "came from the internet" mark; clear it on the copy.
Unblock-File -LiteralPath $targetDll -ErrorAction SilentlyContinue
Remove-LegacyDll

if (Test-SamePath $sourceIni $targetIni) {
    Write-Host 'BlockNudge.ini is already in the game folder'
} elseif ($ResetIni -or -not (Test-Path -LiteralPath $targetIni)) {
    Copy-Item -LiteralPath $sourceIni -Destination $targetIni -Force
    Write-Host 'Copied BlockNudge.ini'
} else {
    Write-Host 'Kept the BlockNudge.ini already in the game folder (-ResetIni replaces it)'
}

Write-Host ''
Write-Host 'BlockNudge is installed.'
Write-Host ''
Write-Host 'Before playing, change two of the game''s own key bindings (Settings > Keyboard & Mouse >'
Write-Host 'Keyboard & Mouse Bindings):'
Write-Host '  - H opens the skills page: move it to another key.'
Write-Host '  - Clear the second binding (the arrow keys) of the four walking actions.'
Write-Host ''
Write-Host 'In game: aim a block with the Construction Hammer, press H to lock it, nudge it with the'
Write-Host 'arrow keys and Home / End, left click to place. Settings are in BlockNudge.ini.'
Write-Host "If nothing happens, see the log: $(Join-Path $GameDir 'BlockNudge.log')"
