$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path (Join-Path $root 'project.godot'))) { throw 'Pasta do projeto invalida.' }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$temp = Join-Path ([IO.Path]::GetTempPath()) ('DeadMistModels-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
$dest = Join-Path $root 'assets/models'
$errors = @()
function Install-Kit($name,$url,$files) {
    $zip = Join-Path $temp ($name+'.zip')
    $dir = Join-Path $temp $name
    Write-Host "Baixando $name..."
    Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
    Expand-Archive -LiteralPath $zip -DestinationPath $dir
    $out = Join-Path $dest $name
    New-Item -ItemType Directory -Path $out -Force | Out-Null
    foreach ($file in $files) {
        $source = Get-ChildItem -LiteralPath $dir -Filter $file -File -Recurse | Select-Object -First 1
        if (-not $source) { throw "Modelo ausente no pacote: $file" }
        Copy-Item -LiteralPath $source.FullName -Destination (Join-Path $out $file) -Force
    }
    # Survival Kit models may reference their shared palette.
    $texture = Get-ChildItem -LiteralPath $dir -Directory -Recurse | Where-Object { $_.Name -eq 'Textures' -and $_.Parent.Name -eq 'GLB format' } | Select-Object -First 1
    if ($texture) { Copy-Item -LiteralPath $texture.FullName -Destination $out -Recurse -Force }
    Write-Host "$name instalado." -ForegroundColor Green
}
try {
    try {
        Install-Kit 'nature' 'https://kenney.nl/media/pages/assets/nature-kit/37ac38a37b-1677698939/kenney_nature-kit.zip' @('tree_pineTallA.glb','tree_oak.glb','rock_largeA.glb','rock_largeB.glb','plant_bush.glb','crop_carrot.glb')
    } catch { $errors += $_.Exception.Message; Write-Warning $_.Exception.Message }
    try {
        Install-Kit 'survival' 'https://kenney.nl/media/pages/assets/survival-kit/4065a8185b-1712149243/kenney_survival-kit.zip' @('bottle.glb','chest.glb')
    } catch { $errors += $_.Exception.Message; Write-Warning $_.Exception.Message }
    $characterDir = Join-Path $dest 'characters'
    New-Item -ItemType Directory -Path $characterDir -Force | Out-Null
    $base = 'https://media.githubusercontent.com/media/series-ai/jam-ready-assets/main/quaternius-zombie-apocalypse/3D/post-apocalypse/Characters/glTF/'
    $checks = @{
        'Characters_Matt.gltf'='43aa41cca71c27ac079758bf6a38ff1449c9cec7eee85de612c614bbf29b1ef0'
        'Zombie_Basic.gltf'='c6eab64ef87f89cbd6862b59964b20024ca7e329d3d44f72c76fced6c24861c8'
    }
    foreach ($file in $checks.Keys) {
        try {
            $part = Join-Path $temp $file
            Invoke-WebRequest -Uri ($base+$file) -OutFile $part -UseBasicParsing
            if ((Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash -ne $checks[$file]) { throw "Hash invalido: $file" }
            $json = Get-Content -LiteralPath $part -Raw | ConvertFrom-Json
            if (-not $json.asset.version) { throw "glTF invalido: $file" }
            Copy-Item -LiteralPath $part -Destination (Join-Path $characterDir $file) -Force
            Write-Host "Instalado: $file" -ForegroundColor Green
        } catch { $errors += $_.Exception.Message; Write-Warning $_.Exception.Message }
    }
    if ($errors.Count -gt 0) {
        Write-Warning 'Alguns modelos nao foram instalados. Os modelos antigos continuarao funcionando. Consulte assets/README.md para instalacao manual.'
        exit 1
    }
    Write-Host 'Modelos instalados. Abra o Godot e aguarde a importacao.' -ForegroundColor Green
    exit 0
} finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
