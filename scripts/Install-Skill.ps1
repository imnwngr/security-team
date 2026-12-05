[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$Destination = (Join-Path ([Environment]::GetFolderPath('UserProfile')) '.agents/skills/security-team'),
    [switch]$InstallAllSkills
)
$ErrorActionPreference = 'Stop'
$source = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../skills/security-team')).Path
if (-not (Test-Path -LiteralPath (Join-Path $source 'SKILL.md'))) { throw 'Skill source is missing.' }
$target = [IO.Path]::GetFullPath($Destination)
if ((Test-Path -LiteralPath $target) -and !$InstallAllSkills) {
    throw "Destination already exists; inspect and back it up before updating: $target"
}
$separator = [IO.Path]::DirectorySeparatorChar
if ($target -eq $source -or $target.StartsWith("$source$separator", [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Choose a destination outside the source skill directory.'
}
if ($InstallAllSkills) {
    $python = Get-Command python3 -ErrorAction SilentlyContinue
    if (!$python) { $python = Get-Command python -ErrorAction SilentlyContinue }
    if (!$python) { throw 'Python 3 is required to install all skills.' }
    if (!(Get-Command git -ErrorAction SilentlyContinue)) { throw 'Git is required to install all skills.' }
    if ($WhatIfPreference) {
        & $python.Source (Join-Path $PSScriptRoot 'install-skills.py') $target --preview
        if ($LASTEXITCODE -ne 0) { throw 'Could not preview skill installation.' }
        return
    }
}
if (!(Test-Path -LiteralPath $target) -and $PSCmdlet.ShouldProcess($target, 'Copy security-team skill; no hooks or dependencies')) {
    $parent = Split-Path -Parent $target
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    Copy-Item -LiteralPath $source -Destination $target -Recurse
    Write-Output "Installed: $target"
} elseif ($InstallAllSkills -and (Test-Path -LiteralPath $target)) {
    Write-Output "Skipped ${target}: already exists (version not checked)"
}
if ($InstallAllSkills -and $PSCmdlet.ShouldProcess((Split-Path -Parent $target), 'Copy pinned skill directories')) {
    & $python.Source (Join-Path $PSScriptRoot 'install-skills.py') $target
    if ($LASTEXITCODE -ne 0) { throw 'Skill installation failed; existing skills were not replaced.' }
}
