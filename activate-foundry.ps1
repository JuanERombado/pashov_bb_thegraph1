$FoundryBin = Join-Path $PSScriptRoot ".tools\foundry\bin"

if (-not (Test-Path (Join-Path $FoundryBin "forge.exe"))) {
    throw "forge.exe was not found at $FoundryBin"
}

if (($env:Path -split ';') -notcontains $FoundryBin) {
    $env:Path = "$FoundryBin;$env:Path"
}

forge --version
