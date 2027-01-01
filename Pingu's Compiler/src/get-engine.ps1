# Gets the compiler engine's six files from their author's own release and puts them in bin.
# Nothing else from the download is kept. Each file must match a known checksum, or nothing is installed.
# To use a copy you already have: "Get engine files.cmd" "C:\path\update.zip"
param([string]$Zip)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
$url = 'https://github.com/shiversoftdev/t7-compiler/releases/download/current/update.zip'
$files = @{
    'Ionic.Zip.dll'        = '3b3e541682e48f3fd2872f85a06278da2f3e7877ee956da89b90d732a1eaa0bd'
    'Irony.dll'            = '478bbd56ca1763ac23938919d7c680d7ce734320da83e9147a3a9de324a1b999'
    'T7CompilerLib.dll'    = 'd8419bd128b2807955a162b2112c395e2890151d3b20a94419676ddd8284490b'
    'T89CompilerLib.dll'   = '116fc436f61fa5651d771757071409fe32703986bfbd185f799f57cda8e226b3'
    'TreyarchCompiler.dll' = '73f9872a51c477ddf38fb7baa8677c0e00b3424456110cd9c52aa983b5a35bd8'
    't7pcv2.db'            = 'e4e5a60e3240166c3adf53c899c77f73d95c3992adf10575aa32130342570dcc'
}
$bin = Join-Path (Split-Path $PSScriptRoot) 'bin'
$temp = Join-Path ([IO.Path]::GetTempPath()) ('pingu-engine-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $temp | Out-Null
try {
    if (-not $Zip) {
        $Zip = Join-Path $temp 'update.zip'
        Write-Host "Downloading from $url"
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest $url -OutFile $Zip -UseBasicParsing
    }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Zip).ProviderPath)
    try {
        foreach ($name in $files.Keys) {
            $entry = $archive.Entries | Where-Object { $_.Name -eq $name } | Select-Object -First 1
            if (-not $entry) { throw "$name is not in the download." }
            $to = Join-Path $temp $name
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $to, $true)
            if ((Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash -ne $files[$name]) { throw "$name is not the version this program was made with." }
        }
    } finally { $archive.Dispose() }
    foreach ($name in $files.Keys) { Copy-Item -LiteralPath (Join-Path $temp $name) -Destination (Join-Path $bin $name) -Force }
    Write-Host "Done. All six files are right. You can open Pingu's Compiler now." -ForegroundColor Green
} catch {
    Write-Host "Nothing was installed. $($_.Exception.Message)" -ForegroundColor Red
    exit 1
} finally { Remove-Item -LiteralPath $temp -Recurse -Force }
