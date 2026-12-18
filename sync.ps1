# Pull the latest configs and re-link anything new.
$ErrorActionPreference = 'Stop'
git -C $PSScriptRoot pull --ff-only
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& (Join-Path $PSScriptRoot 'install.ps1') -LinksOnly
