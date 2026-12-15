function Resolve-Python {
    # Keep the executable and launcher arguments separate: paths may contain spaces.
    $probe = 'import sys; sys.exit(1) if sys.version_info[0] != 3 or sys.version_info < (3, 7) else None; print("skill-installer-python-3")'
    foreach ($candidate in @(
        @{ Name = 'python'; Arguments = @() },
        @{ Name = 'python3'; Arguments = @() },
        @{ Name = 'py'; Arguments = @('-3') }
    )) {
        foreach ($command in @(Get-Command $candidate.Name -CommandType Application -All -ErrorAction SilentlyContinue)) {
            if (!$command) { continue }
            $executable = $command.Source
            $arguments = @($candidate.Arguments)
            try {
                # Store aliases, missing runtimes and non-Python commands can be
                # discoverable but unusable. Require a successful Python 3.7+ probe.
                $output = @(& $executable @arguments -c $probe 2>$null)
                if ($LASTEXITCODE -eq 0 -and $output -contains 'skill-installer-python-3') {
                    return [pscustomobject]@{ Executable = $executable; Arguments = $arguments }
                }
            } catch {
                # A launch failure must not prevent trying the next interpreter.
            }
        }
    }
    throw 'Python 3.7+ is required to install upstream skills. No working interpreter found using python, python3 or py -3.'
}
