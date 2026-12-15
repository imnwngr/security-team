[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Resolve-Python.ps1')
$installer = Join-Path $PSScriptRoot 'Install-Skill.ps1'
$temp = Join-Path ([IO.Path]::GetTempPath()) ('security-team-python-tests-' + [guid]::NewGuid())
[void][IO.Directory]::CreateDirectory($temp)
$script:checks = 0
function Assert($condition, $message) {
    if (!$condition) { throw $message }
    $script:checks++
    Write-Output "PASS: $message"
}
function New-Fixture($name, $body) {
    $path = Join-Path $temp ($name + '.ps1')
    Set-Content -LiteralPath $path -Value $body -Encoding utf8
    return [pscustomobject]@{ Source = $path }
}
try {
    # Exercise an installed interpreter with the real probe before isolating discovery.
    $real = Resolve-Python
    $realArguments = @($real.Arguments)
    $version = & $real.Executable @realArguments -c 'import sys; print(sys.version_info[0])'
    Assert ($LASTEXITCODE -eq 0 -and $version -eq '3') 'real interpreter executes Python 3'

    $log = Join-Path $temp 'arguments.xml'
    $good = New-Fixture 'working interpreter with spaces' @'
if ($args -contains '-c') {
    'skill-installer-python-3'
} else {
    Export-Clixml -WhatIf:$false -LiteralPath '__LOG__' -InputObject @($args)
}
exit 0
'@.Replace('__LOG__', $log.Replace("'", "''"))
    $broken = New-Fixture 'broken Store alias' 'exit 9009'
    $wrong = New-Fixture 'wrong interpreter' "'Python 2.7'; exit 0"
    $nonzero = New-Fixture 'failed probe with valid output' "'skill-installer-python-3'; exit 1"
    $launcher = New-Fixture 'Python launcher with spaces' ("if (`$args[0] -ne '-3') { exit 1 }`n" + (Get-Content -LiteralPath $good.Source -Raw))
    $throws = [pscustomobject]@{ Source = (Join-Path $temp 'missing executable') }
    $state = @{ Commands = @{}; Lookups = @() }
    Set-Item -Path function:Get-Command -Value {
        param($Name, $CommandType, [switch]$All, $ErrorAction)
        if ($Name -eq 'git') {
            return Microsoft.PowerShell.Core\Get-Command git -CommandType Application -ErrorAction SilentlyContinue
        }
        $state.Lookups += $Name
        return $state.Commands[$Name]
    }.GetNewClosure()

    $state.Commands = @{ python = $good; python3 = $broken }
    $selected = Resolve-Python
    Assert ($selected.Executable -eq $good.Source -and $selected.Arguments.Count -eq 0 -and $state.Lookups.Count -eq 1) 'python takes priority and keeps a spaced executable path'

    $state.Commands = @{ python = $broken; python3 = $good }
    $selected = Resolve-Python
    Assert ($selected.Executable -eq $good.Source) 'broken Store alias falls back to python3'

    $state.Commands = @{ python = $throws; python3 = $wrong; py = $launcher }
    $selected = Resolve-Python
    Assert ($selected.Executable -eq $launcher.Source -and @($selected.Arguments).Count -eq 1 -and $selected.Arguments[0] -eq '-3') 'launch errors and invalid probe output fall back to py -3'

    $state.Commands = @{ python = $nonzero; python3 = $good }
    Assert ((Resolve-Python).Executable -eq $good.Source) 'valid output with a nonzero exit code is rejected'

    # Execute the production probe with an older version reported by a real Python.
    $oldPython = New-Fixture 'incompatible Python 3' (@'
$arguments = @(__ARGS__)
& '__PYTHON__' @arguments -c 'import sys; sys.version_info = (3, 6); exec(sys.argv[1])' $args[-1]
exit $LASTEXITCODE
'@.Replace('__PYTHON__', $real.Executable.Replace("'", "''")).Replace('__ARGS__', (($realArguments | ForEach-Object { "'" + $_.Replace("'", "''") + "'" }) -join ', ')))
    $state.Commands = @{ python = $oldPython; python3 = $good }
    Assert ((Resolve-Python).Executable -eq $good.Source) 'Python 3 older than the installer minimum is rejected by execution'

    $state.Commands = @{ python = @($broken, $good) }
    Assert ((Resolve-Python).Executable -eq $good.Source) 'a later application with the same name can be used'

    foreach ($commands in @(@{}, @{ python = $broken; python3 = $wrong; py = $throws })) {
        $state.Commands = $commands
        $failure = $null
        try { $null = Resolve-Python } catch { $failure = $_.Exception.Message }
        Assert ($failure -like '*No working interpreter*python, python3 or py -3*') 'missing or unusable interpreters produce an actionable error'
    }

    # The fixture replaces only the interpreter; run the actual installer in both branches.
    $state.Commands = @{ python = $broken; py = $launcher }
    $destination = Join-Path $temp 'skills with spaces/security-team'
    $null = & $installer -Destination $destination -InstallAllSkills -WhatIf
    $arguments = Import-Clixml -LiteralPath $log
    Assert ($arguments.Count -eq 4 -and $arguments[0] -eq '-3' -and $arguments[1] -eq (Join-Path $PSScriptRoot 'install-skills.py') -and $arguments[2] -eq $destination -and $arguments[3] -eq '--preview') 'preview preserves launcher arguments, script path and spaced destination'
    Assert (!(Test-Path -LiteralPath $destination)) 'preview creates no destination'

    $null = & $installer -Destination $destination -InstallAllSkills
    $arguments = Import-Clixml -LiteralPath $log
    Assert ($arguments.Count -eq 3 -and $arguments[0] -eq '-3' -and $arguments[2] -eq $destination) 'installation preserves launcher arguments without preview flag'
    Assert (Test-Path -LiteralPath (Join-Path $destination 'SKILL.md')) 'coordinator installation still copies the skill'
    $before = (Get-FileHash -LiteralPath (Join-Path $destination 'SKILL.md')).Hash
    $null = & $installer -Destination $destination -InstallAllSkills
    Assert ((Get-FileHash -LiteralPath (Join-Path $destination 'SKILL.md')).Hash -eq $before) 'full installation preserves an existing coordinator'

    $state.Commands = @{}
    $failure = $null
    try { $null = & $installer -Destination $destination } catch { $failure = $_.Exception.Message }
    Assert ($failure -like 'Destination already exists*') 'default installation still refuses overwrites'
    $plain = Join-Path $temp 'coordinator only'
    $null = & $installer -Destination $plain
    Assert (Test-Path -LiteralPath (Join-Path $plain 'SKILL.md')) 'coordinator-only installation does not require Python'
    Write-Output "Python detection OK. $script:checks checks passed; no network or global skill changes."
} finally {
    # Delete only this test's uniquely named temporary workspace.
    if ((Split-Path -Parent $temp) -eq [IO.Path]::GetTempPath().TrimEnd([IO.Path]::DirectorySeparatorChar) -and
        (Split-Path -Leaf $temp) -like 'security-team-python-tests-*') {
        Remove-Item -LiteralPath $temp -Recurse -Force
    }
}
