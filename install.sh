#!/usr/bin/env bash
# Instalador do Darkweb para macOS e Linux: baixa o executável `darkweb` da última release pública (sem Python, Node
# nem login), confere o SHA-256, extrai os arquivos do programa na pasta de dados (`darkweb setup`), cria o atalho do
# Studio e instala as dependências (`darkweb setup all`).
#
# Uso:
#   curl -fsSL https://raw.githubusercontent.com/thecodecodex/darkweb/main/install.sh | bash
#
# Variáveis: DARKWEB_INSTALL_DIR (padrão ~/.darkweb/bin), DARKWEB_HOME (pasta de dados; padrão ~/Darkweb),
# DARKWEB_NO_SETUP=1 (não instala as dependências), DARKWEB_NO_APP=1 (sem atalho), DARKWEB_NO_OPEN=1 (não abre o Studio).
set -euo pipefail

REPO="thecodecodex/darkweb"
DEST_DIR="${DARKWEB_INSTALL_DIR:-$HOME/.darkweb/bin}"

case "$(uname -s)" in
  Darwin) os="darwin" ;;
  Linux) os="linux" ;;
  *) echo "Sistema não suportado: $(uname -s). No Windows use o install.ps1." >&2; exit 1 ;;
esac
case "$(uname -m)" in
  arm64 | aarch64) arch="arm64" ;;
  x86_64 | amd64) arch="amd64" ;;
  *) echo "Arquitetura não suportada: $(uname -m)" >&2; exit 1 ;;
esac
if [ "$os" = "linux" ] && [ "$arch" = "arm64" ]; then
  echo "Ainda não há executável para Linux arm64." >&2
  exit 1
fi
asset="darkweb-${os}-${arch}"

command -v curl >/dev/null 2>&1 || { echo "curl não encontrado." >&2; exit 1; }

# a release mais nova do canal estável (v<ANO.MES.BUILD>); sem nenhuma, a mais nova do canal dev (-dev)
tags="$(curl -fsSL -H "Accept: application/vnd.github+json" "https://api.github.com/repos/$REPO/releases?per_page=30" \
  | grep -o '"tag_name": *"[^"]*"' | sed 's/.*"\([^"]*\)"$/\1/')"
tag="$(printf '%s\n' "$tags" | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -1 || true)"
if [ -z "$tag" ]; then
  tag="$(printf '%s\n' "$tags" | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+-dev$' | head -1 || true)"
  [ -n "$tag" ] && echo "Aviso: nenhuma versão estável publicada ainda; instalando o canal dev ($tag)."
fi
if [ -z "$tag" ]; then
  echo "Nenhuma release do Darkweb encontrada em github.com/$REPO." >&2
  exit 1
fi

base="https://github.com/$REPO/releases/download/$tag"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
echo "Baixando $asset ($tag) de github.com/$REPO..."
curl -fSL --progress-bar "$base/$asset" -o "$tmp/$asset"
curl -fsSL "$base/checksums.txt" -o "$tmp/checksums.txt"

esperado="$(awk -v a="$asset" '$2 == a { print $1 }' "$tmp/checksums.txt")"
if command -v sha256sum >/dev/null 2>&1; then
  obtido="$(sha256sum "$tmp/$asset" | awk '{ print $1 }')"
else
  obtido="$(shasum -a 256 "$tmp/$asset" | awk '{ print $1 }')"
fi
if [ -z "$esperado" ] || [ "$esperado" != "$obtido" ]; then
  echo "SHA-256 de $asset não confere com o checksums.txt da release: download corrompido ou adulterado." >&2
  exit 1
fi

mkdir -p "$DEST_DIR"
mv "$tmp/$asset" "$DEST_DIR/darkweb"
chmod +x "$DEST_DIR/darkweb"
[ "$os" = "darwin" ] && xattr -d com.apple.quarantine "$DEST_DIR/darkweb" 2>/dev/null || true
echo "darkweb instalado em $DEST_DIR/darkweb ($("$DEST_DIR/darkweb" --version))."
echo

# pasta de dados (~/Darkweb) com os arquivos do programa: rápido e sem rede
"$DEST_DIR/darkweb" setup

if [ "${DARKWEB_NO_APP:-}" != "1" ]; then
  "$DEST_DIR/darkweb" app install || echo "Aviso: não foi possível criar o atalho (rode 'darkweb app install' depois)." >&2
fi

case ":$PATH:" in
  *":$DEST_DIR:"*) echo "Comando disponível como \`darkweb\`." ;;
  *)
    echo "O comando \`darkweb\` ainda não está no PATH. Acrescente ao perfil do shell (~/.zshrc ou ~/.bashrc) e abra um terminal novo:"
    echo "  export PATH=\"$DEST_DIR:\$PATH\""
    ;;
esac
echo

if [ "${DARKWEB_NO_SETUP:-}" != "1" ]; then
  # ffmpeg, Node, Python (uv), yt-dlp e edge-tts em ~/.darkweb, em versões fixas (a voz realista fica para depois:
  # `darkweb setup voice`, alguns GB)
  "$DEST_DIR/darkweb" setup ffmpeg node python ytdlp edge-tts || echo "Aviso: parte das dependências falhou; veja 'darkweb setup status'." >&2
fi

if [ "${DARKWEB_NO_OPEN:-}" != "1" ] && (: </dev/tty) 2>/dev/null; then
  "$DEST_DIR/darkweb" studio >/dev/null 2>&1 &
  echo "Studio aberto no navegador (darkweb studio)."
fi
