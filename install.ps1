# Instalador do Darkweb para Windows: baixa o executável `darkweb` da última release pública (sem Python, Node nem
# login), confere o SHA-256, extrai os arquivos do programa na pasta de dados (`darkweb setup`), cria o atalho no menu
# Iniciar e instala as dependências (`darkweb setup ...`).
#
# Uso (PowerShell):
#   irm https://raw.githubusercontent.com/thecodecodex/darkweb/main/install.ps1 | iex
#
# Variáveis: DARKWEB_INSTALL_DIR (padrão ~\.darkweb\bin), DARKWEB_HOME (pasta de dados; padrão ~\Darkweb),
# DARKWEB_NO_SETUP=1 (não instala as dependências), DARKWEB_NO_APP=1 (sem atalho), DARKWEB_NO_OPEN=1 (não abre o Darkweb).
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$repo = "thecodecodex/darkweb"
$destDir = if ($env:DARKWEB_INSTALL_DIR) { $env:DARKWEB_INSTALL_DIR } else { Join-Path $HOME ".darkweb\bin" }
$asset = "darkweb-windows-amd64.exe"

if (-not [Environment]::Is64BitOperatingSystem) { throw "O Darkweb precisa do Windows de 64 bits." }

# a release mais nova do canal estável (v<ANO.MES.BUILD>); sem nenhuma, a mais nova do canal dev (-dev)
$releases = Invoke-RestMethod -Uri "https://api.github.com/repos/$repo/releases?per_page=30" -Headers @{ Accept = "application/vnd.github+json" }
$tags = @($releases | Where-Object { -not $_.draft } | ForEach-Object { $_.tag_name })
$tag = $tags | Where-Object { $_ -match '^v[0-9]+\.[0-9]+\.[0-9]+$' } | Select-Object -First 1
if (-not $tag) {
    $tag = $tags | Where-Object { $_ -match '^v[0-9]+\.[0-9]+\.[0-9]+-dev$' } | Select-Object -First 1
    if ($tag) { Write-Warning "Nenhuma versão estável publicada ainda; instalando o canal dev ($tag)." }
}
if (-not $tag) { throw "Nenhuma release do Darkweb encontrada em github.com/$repo." }

$base = "https://github.com/$repo/releases/download/$tag"
$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("darkweb-" + [guid]::NewGuid())
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    Write-Host "Baixando $asset ($tag) de github.com/$repo..."
    Invoke-WebRequest -Uri "$base/$asset" -OutFile (Join-Path $tmp $asset)
    Invoke-WebRequest -Uri "$base/checksums.txt" -OutFile (Join-Path $tmp "checksums.txt")

    $linha = Get-Content (Join-Path $tmp "checksums.txt") | Where-Object { ($_ -split '\s+')[1] -eq $asset } | Select-Object -First 1
    $esperado = if ($linha) { ($linha -split '\s+')[0].ToLower() } else { "" }
    $obtido = (Get-FileHash -Algorithm SHA256 (Join-Path $tmp $asset)).Hash.ToLower()
    if (-not $esperado -or $esperado -ne $obtido) {
        throw "SHA-256 de $asset não confere com o checksums.txt da release: download corrompido ou adulterado."
    }

    New-Item -ItemType Directory -Force -Path $destDir | Out-Null
    $exe = Join-Path $destDir "darkweb.exe"
    Move-Item -Force (Join-Path $tmp $asset) $exe
    Unblock-File $exe
} finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
Write-Host "darkweb instalado em $exe ($(& $exe --version))."

# o executável no PATH do usuário (vale para terminais abertos a partir de agora)
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (-not (($userPath -split ';') -contains $destDir)) {
    [Environment]::SetEnvironmentVariable("Path", (($userPath.TrimEnd(';') + ";" + $destDir).TrimStart(';')), "User")
    Write-Host "Pasta $destDir acrescentada ao PATH do usuário."
}

# pasta de dados (~\Darkweb) com os arquivos do programa: rápido e sem rede
& $exe setup
if ($LASTEXITCODE -ne 0) { throw "darkweb setup falhou." }

if ($env:DARKWEB_NO_APP -ne "1") {
    & $exe app install
    if ($LASTEXITCODE -ne 0) { Write-Warning "Não foi possível criar o atalho (rode 'darkweb app install' depois)." }
}

if ($env:DARKWEB_NO_SETUP -ne "1") {
    # ffmpeg, Node, Python (uv), yt-dlp e edge-tts em ~\.darkweb, em versões fixas (a voz realista fica para depois:
    # `darkweb setup voice`, alguns GB)
    & $exe setup ffmpeg node python ytdlp edge-tts
    if ($LASTEXITCODE -ne 0) { Write-Warning "Parte das dependências falhou; veja 'darkweb setup status'." }
}

if ($env:DARKWEB_NO_OPEN -ne "1" -and [Environment]::UserInteractive) {
    Start-Process -FilePath $exe -ArgumentList "studio" -WindowStyle Hidden
    Write-Host "Darkweb aberto no navegador (darkweb ui)."
}
