# Builds dist/Lathe-VERSION-windows.zip: Lathe.exe for 64-bit Windows 10 and 11.
#
#   tools/make-release.ps1           uses the version in package.blood
#   tools/make-release.ps1 v1.2.0    also checks that it matches package.blood
#
# Needs Blood, LLVM (clang, lld-link) and the Visual Studio C++ build tools.
param([string]$Tag = "")
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")

function Read-Field([string]$Name) {
    $m = Select-String -Path package.blood -Pattern "^\s*${Name}: `"(.*)`"" | Select-Object -First 1
    if (-not $m) { throw "no $Name in package.blood" }
    $m.Matches[0].Groups[1].Value
}

$version = Read-Field "version"
if ($Tag -and ($Tag -replace '^v', '') -ne $version) {
    throw "the tag is $Tag but package.blood says ${version}: change one of them"
}

if (Test-Path dist) { Remove-Item dist -Recurse -Force }
$app = "dist/Lathe"
New-Item -ItemType Directory -Force "$app/Licenses", "dist/build" | Out-Null

# Also for processors without AVX2.
$env:BLOOD_CPU = "x86-64"
blood build --release -o "$app/Lathe.exe"
if ($LASTEXITCODE -ne 0) { throw "the build failed" }

# Microsoft's runtime isn't part of Windows, so it goes beside the program, as its licence allows.
$redist = $env:VCToolsRedistDir
if (-not $redist) { throw "run this from a Visual Studio developer prompt (VCToolsRedistDir is not set)" }
$crt = Get-ChildItem "$redist/x64" -Directory -Filter "Microsoft.VC*.CRT" | Select-Object -First 1
Copy-Item "$($crt.FullName)/vcruntime140.dll" $app
Set-Content "$app/Licenses/Microsoft.txt" "vcruntime140.dll is the Microsoft Visual C++ runtime, (c) Microsoft Corporation, included as Visual Studio's license terms for redistributable files allow."

# Everything else it loads must come with Windows.
$needs = & dumpbin /nologo /dependents "$app/Lathe.exe" | Select-String '^\s+(\S+\.dll)$' | ForEach-Object { $_.Matches[0].Groups[1].Value }
if (-not $needs) { throw "dumpbin listed no DLLs" }
$ours = $needs | Where-Object { $_ -match '^(vcruntime|msvcp|concrt|vcomp|libomp)' -and -not (Test-Path "$app/$_") }
if ($ours) { throw "Lathe.exe needs $($ours -join ', '), which Windows doesn't have" }

# The program contains parts of Blood, whose licences ask for their notices to come along.
$blood = Split-Path (Split-Path (Get-Command blood).Source)
Copy-Item LICENSE "$app/Licenses/Lathe.txt"
Copy-Item assets/licenses/* "$app/Licenses/"
foreach ($f in @(@("LICENSE", "Blood.txt"), @("THIRD-PARTY-NOTICES.md", "THIRD-PARTY-NOTICES.md"), @("UNICODE-LICENSE.txt", "UNICODE-LICENSE.txt"))) {
    $from = Get-ChildItem $blood -Recurse -File -Filter $f[0] | Select-Object -First 1
    if (-not $from) { throw "Blood's $($f[0]) is not in $blood" }
    Copy-Item $from.FullName "$app/Licenses/$($f[1])"
}

# The packaged program must run and export a real part. It is a windowed program, so PowerShell
# only waits for it when told to.
$run = Start-Process "$app/Lathe.exe" -ArgumentList "export", "examples/planter.json", "-o", "dist/build/planter.stl" -Wait -PassThru
if ($run.ExitCode -ne 0) { throw "Lathe.exe could not export (exit code $($run.ExitCode))" }
if ((Get-Item dist/build/planter.stl).Length -lt 1000) { throw "Lathe.exe exported an empty part" }

$zip = "Lathe-$version-windows.zip"
Compress-Archive -Path $app -DestinationPath "dist/$zip"
$hash = (Get-FileHash "dist/$zip" -Algorithm SHA256).Hash.ToLower()
[IO.File]::WriteAllText((Join-Path (Get-Location) "dist/$zip.sha256"), "$hash  $zip`n")
Remove-Item dist/build -Recurse -Force
Write-Output "dist/$zip"
