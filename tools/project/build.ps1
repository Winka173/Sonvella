param(
    [Parameter(Mandatory)]
    [ValidateSet('web','apk','appbundle','ios','windows')]
    [string]$Target,
    [string]$Flutter = 'flutter',
    [string]$Python = 'py',
    [switch]$Development
)

$buildArgs = @($Target, '--flutter', $Flutter)
if ($Development) { $buildArgs += '--development' }
& $Python (Join-Path $PSScriptRoot 'build.py') @buildArgs
if ($LASTEXITCODE) { throw "Sonvella build failed for $Target with exit code $LASTEXITCODE." }
