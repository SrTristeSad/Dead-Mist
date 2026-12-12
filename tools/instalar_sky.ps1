param([string]$ZipPath)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath (Join-Path $root 'project.godot'))) { throw 'Pasta Dead Mist invalida.' }
if (-not $ZipPath) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.OpenFileDialog
    $dialog.Title = 'Selecione o ZIP SIMPLE Sky original'
    $dialog.Filter = 'SIMPLE Sky (*.zip)|*.zip'
    if ($dialog.ShowDialog() -ne 'OK') { exit 1 }
    $ZipPath = $dialog.FileName
}
$temp = Join-Path ([IO.Path]::GetTempPath()) ('DeadMistSky-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    Expand-Archive -LiteralPath $ZipPath -DestinationPath $temp
    $source = Join-Path $temp 'SourceFiles'
    $files = @('Cloud_01.fbx','Cloud_02.fbx','Cloud_03.fbx','Cloud_04.fbx','Cloud_05.fbx','Cloud_06.fbx','SkyDome.fbx')
    foreach ($file in $files) {
        if (-not (Test-Path -LiteralPath (Join-Path $source ('FBX/'+$file)))) { throw ('Modelo ausente: '+$file) }
    }
    $texture = Join-Path $source 'Textures/SimpleSky.png'
    if (-not (Test-Path -LiteralPath $texture)) { throw 'Textura SimpleSky.png ausente.' }
    $target = Join-Path $root 'assets/synty_source/sky'
    New-Item -ItemType Directory -Path (Join-Path $target 'FBX') -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $target 'Textures') -Force | Out-Null
    foreach ($file in $files) {
        Copy-Item -LiteralPath (Join-Path $source ('FBX/'+$file)) -Destination (Join-Path $target ('FBX/'+$file)) -Force
    }
    Copy-Item -LiteralPath $texture -Destination (Join-Path $target 'Textures/SimpleSky.png') -Force
    # Also provide the texture beside FBX files for importers resolving relative paths.
    Copy-Item -LiteralPath $texture -Destination (Join-Path $target 'FBX/SimpleSky.png') -Force
    Write-Host 'SIMPLE Sky instalado localmente. Abra o Godot 4.6.2+ e aguarde a importacao.' -ForegroundColor Green
} finally {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
