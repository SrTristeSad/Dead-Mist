param([string]$ZipFolder)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path -LiteralPath (Join-Path $root 'project.godot'))) { throw 'Pasta Dead Mist invalida.' }
if (-not $ZipFolder) {
    Add-Type -AssemblyName System.Windows.Forms
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Selecione a pasta onde estao os ZIPs POLYGON originais'
    if ($dialog.ShowDialog() -ne 'OK') { exit 1 }
    $ZipFolder = $dialog.SelectedPath
}
$starter = Get-ChildItem -LiteralPath $ZipFolder -Filter 'POLYGON_Starter_Godot_4_6_2*.zip' -File | Select-Object -First 1
if (-not $starter) { throw 'ZIP POLYGON Starter Godot 4.6.2 nao encontrado.' }
$temp = Join-Path ([IO.Path]::GetTempPath()) ('DeadMistPolygon-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    Expand-Archive -LiteralPath $starter.FullName -DestinationPath (Join-Path $temp 'starter')
    $source = Join-Path $temp 'starter/polygon-starter/Assets/Synty/PolygonStarter'
    if (-not (Test-Path -LiteralPath (Join-Path $source 'Prefabs/Characters/SM_Character_Male_01.tscn'))) { throw 'Estrutura inesperada no ZIP Starter.' }
    $target = Join-Path $root 'Assets/Synty/PolygonStarter'
    $null = New-Item -ItemType Directory -Path $target -Force
    foreach ($dir in @('Models','Materials','Textures','Prefabs')) {
        $from = Join-Path $source $dir
        if (Test-Path -LiteralPath $from) {
            Copy-Item -LiteralPath $from -Destination $target -Recurse -Force
        }
    }
    # Fix text resource paths in the original pack without modifying binary meshes.
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    Get-ChildItem -LiteralPath $target -Recurse -File | Where-Object { $_.Extension -in @(".tscn",".tres",".import") } | ForEach-Object {
        $original = [IO.File]::ReadAllText($_.FullName)
        $fixed = $original -creplace "res://assets/Synty/", "res://Assets/Synty/"
        if ($fixed -cne $original) { [IO.File]::WriteAllText($_.FullName,$fixed,$utf8) }
    }
    $extras = @{'POLYGON_BowAndCrossbow_SourceFiles*.zip'='bow';'POLYGON_AdultFacePlates_SourceFiles*.zip'='faces';'POLYGON_QuadBike_SourceFiles*.zip'='quad';'POLYGON_BubblegumKillStick_SourceFiles*.zip'='killstick'}
    foreach ($pattern in $extras.Keys) {
        $file = Get-ChildItem -LiteralPath $ZipFolder -Filter $pattern -File | Select-Object -First 1
        if ($file) {
            $out = Join-Path $root ('assets/synty_source/'+$extras[$pattern])
            Expand-Archive -LiteralPath $file.FullName -DestinationPath $out -Force
            Write-Host ('Arquivos locais preparados: '+$extras[$pattern])
        }
    }
    Write-Host 'Starter instalado. Abra o projeto com Godot 4.6.2 ou superior e aguarde a importacao.' -ForegroundColor Green
    Write-Host 'Os outros pacotes foram extraidos localmente, mas ainda nao possuem mecanicas integradas.'
} finally {
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
