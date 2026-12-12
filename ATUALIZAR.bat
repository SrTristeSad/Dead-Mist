@echo off
setlocal
set "DEAD_MIST_UPDATER=%~f0"
set "DEAD_MIST_ROOT=%~dp0"
title Dead Mist - Atualizador
echo Feche o jogo e o editor Godot antes de atualizar.
echo.
powershell.exe -NoLogo -NoProfile -Command "$ErrorActionPreference='Stop'; $lines=Get-Content -LiteralPath $env:DEAD_MIST_UPDATER; $index=[Array]::IndexOf($lines,'# POWERSHELL_PAYLOAD'); if($index -lt 0){throw 'Updater invalid'}; & ([scriptblock]::Create(($lines[($index+1)..($lines.Length-1)] -join [Environment]::NewLine)))"
set "UPDATE_EXIT=%ERRORLEVEL%"
echo.
if not "%UPDATE_EXIT%"=="0" echo Atualizacao nao concluida. Confira a mensagem acima.
pause
exit /b %UPDATE_EXIT%
# POWERSHELL_PAYLOAD
$ErrorActionPreference = 'Stop'
$root = (Get-Item -LiteralPath $env:DEAD_MIST_ROOT).FullName
$repo = 'https://github.com/SrTristeSad/Dead-Mist.git'
$archive = 'https://codeload.github.com/SrTristeSad/Dead-Mist/zip/refs/heads/main'
$temp = $null
$backup = $null
$changed = New-Object 'System.Collections.Generic.List[object]'

try {
    if (-not (Test-Path -LiteralPath (Join-Path $root 'project.godot') -PathType Leaf)) {
        throw 'Coloque ATUALIZAR.bat na pasta que contem project.godot.'
    }
    $project = Get-Content -LiteralPath (Join-Path $root 'project.godot') -Raw
    if ($project -notmatch 'config/name="Dead Mist"') {
        throw 'Esta pasta nao parece ser o projeto Dead Mist.'
    }

    if (Test-Path -LiteralPath (Join-Path $root '.git')) {
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
            throw 'Este projeto usa Git, mas git.exe nao foi encontrado.'
        }
        $branch = & git -C $root branch --show-current
        if ($LASTEXITCODE -ne 0 -or $branch -ne 'main') {
            throw 'Use a branch main antes de atualizar.'
        }
        $status = & git -C $root status --porcelain
        if ($LASTEXITCODE -ne 0 -or $status) {
            throw 'Existem alteracoes locais. Salve ou guarde suas alteracoes no Git antes de atualizar.'
        }
        Write-Host 'Buscando a versao oficial...'
        & git -C $root fetch --no-tags $repo main
        if ($LASTEXITCODE -ne 0) { throw 'Falha ao baixar a versao pelo Git.' }
        & git -C $root merge --ff-only FETCH_HEAD
        if ($LASTEXITCODE -ne 0) { throw 'Historico divergente. Nenhuma mesclagem forcada foi realizada.' }
        Write-Host 'Projeto atualizado pelo Git.' -ForegroundColor Green
        exit 0
    }

    $id = [Guid]::NewGuid().ToString('N')
    $temp = Join-Path ([IO.Path]::GetTempPath()) ('DeadMist-update-' + $id)
    New-Item -ItemType Directory -Path $temp | Out-Null
    $zip = Join-Path $temp 'main.zip'
    $expanded = Join-Path $temp 'expanded'
    Write-Host 'Baixando a ultima versao do Dead Mist...'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $archive -OutFile $zip -UseBasicParsing
    Expand-Archive -LiteralPath $zip -DestinationPath $expanded
    $source = Join-Path $expanded 'Dead-Mist-main'
    $downloadedProject = Join-Path $source 'project.godot'
    if (-not (Test-Path -LiteralPath $downloadedProject -PathType Leaf) -or
        -not (Test-Path -LiteralPath (Join-Path $source 'scenes/main.tscn') -PathType Leaf)) {
        throw 'O ZIP baixado nao contem um projeto completo.'
    }
    if ((Get-Content -LiteralPath $downloadedProject -Raw) -notmatch 'config/name="Dead Mist"') {
        throw 'O ZIP baixado nao corresponde ao Dead Mist.'
    }

    $backup = Join-Path (Split-Path -Parent $root) ('Dead-Mist-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $id.Substring(0,8))
    $files = @(Get-ChildItem -LiteralPath $source -Recurse -File -Force)
    foreach ($file in $files) {
        $relative = $file.FullName.Substring($source.Length + 1)
        # Keep the running updater intact. It can be replaced manually later.
        if ($relative -ieq 'ATUALIZAR.bat' -or $relative -match '^(\.git|\.godot)(\\|/|$)') { continue }
        $dest = Join-Path $root $relative
        $exists = Test-Path -LiteralPath $dest
        if ($exists) {
            if (-not (Test-Path -LiteralPath $dest -PathType Leaf)) {
                throw ('Uma pasta bloqueia o arquivo: ' + $relative)
            }
            if ((Get-FileHash -LiteralPath $dest).Hash -eq (Get-FileHash -LiteralPath $file.FullName).Hash) { continue }
            $saved = Join-Path $backup $relative
            New-Item -ItemType Directory -Path (Split-Path -Parent $saved) -Force | Out-Null
            Copy-Item -LiteralPath $dest -Destination $saved -Force
        }
        $changed.Add([pscustomobject]@{ Relative = $relative; Existed = $exists })
        New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force | Out-Null
        Copy-Item -LiteralPath $file.FullName -Destination $dest -Force
    }

    Write-Host ('Atualizacao concluida. Arquivos atualizados: ' + $changed.Count) -ForegroundColor Green
    if (Test-Path -LiteralPath $backup) {
        Write-Host ('Backup dos arquivos substituidos: ' + $backup)
    }
    Write-Host 'Arquivos locais extras e salvamentos nao foram apagados.'
    exit 0
} catch {
    Write-Host ('ERRO: ' + $_.Exception.Message) -ForegroundColor Red
    if ($changed.Count -gt 0) {
        Write-Host 'Restaurando arquivos anteriores...'
        $rollbackFailed = $false
        for ($i = $changed.Count - 1; $i -ge 0; $i--) {
            $entry = $changed[$i]
            $dest = Join-Path $root $entry.Relative
            try {
                if ($entry.Existed) {
                    Copy-Item -LiteralPath (Join-Path $backup $entry.Relative) -Destination $dest -Force
                } elseif (Test-Path -LiteralPath $dest -PathType Leaf) {
                    Remove-Item -LiteralPath $dest -Force
                }
            } catch {
                $rollbackFailed = $true
                Write-Host ('Falha ao restaurar: ' + $entry.Relative) -ForegroundColor Red
            }
        }
        if ($rollbackFailed) {
            Write-Host ('Confira o backup manualmente: ' + $backup)
        } else {
            Write-Host 'Arquivos anteriores restaurados.'
        }
    }
    exit 1
} finally {
    if ($temp -and (Test-Path -LiteralPath $temp)) {
        Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
