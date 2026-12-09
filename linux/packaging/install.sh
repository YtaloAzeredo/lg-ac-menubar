#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  echo "Uso: ./install.sh [--no-open]" >&2
}

open_app=1
while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-open)
      open_app=0
      shift
      ;;
    *)
      usage
      exit 64
      ;;
  esac
done

if [[ "$(id -u)" -eq 0 ]]; then
  echo "Rode o instalador sem sudo: o app é instalado só para o seu usuário." >&2
  exit 1
fi

source_binary="$script_dir/lg-ac"
source_icon="$script_dir/lg-ac.png"

if [[ ! -f "$source_binary" || ! -f "$source_icon" ]]; then
  echo "Arquivos do app não encontrados ao lado do instalador." >&2
  echo "Extraia o pacote inteiro e rode o install.sh de dentro da pasta extraída." >&2
  exit 1
fi

chmod u+x "$source_binary" 2>/dev/null || true
if ! check_output="$("$source_binary" --version 2>&1)"; then
  echo "Este pacote não roda neste computador (sistema $(uname -s), arquitetura $(uname -m))." >&2
  echo "Baixe o pacote da sua arquitetura: x64 para x86_64, arm64 para aarch64." >&2
  if [[ -n "$check_output" ]]; then
    echo "Erro ao iniciar o app: $check_output" >&2
  fi
  exit 1
fi

escape_exec() {
  local input="$1" output='"' char i
  for ((i = 0; i < ${#input}; i++)); do
    char="${input:i:1}"
    case "$char" in
      '\') output+='\\\\' ;;
      '"' | '`' | '$') output+="\\\\$char" ;;
      '%') output+='%%' ;;
      $'\n') output+='\n' ;;
      $'\r') output+='\r' ;;
      $'\t') output+='\t' ;;
      *) output+="$char" ;;
    esac
  done
  output+='"'
  printf '%s' "$output"
}

bin_dir="${XDG_BIN_HOME:-$HOME/.local/bin}"
data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
installed="$bin_dir/lg-ac"
icon_dir="$data_home/icons/hicolor/256x256/apps"
applications_dir="$data_home/applications"

if command -v pkill >/dev/null 2>&1 && command -v pgrep >/dev/null 2>&1; then
  echo "Fechando o app em execução..."
  pkill -u "$(id -u)" -x lg-ac || true
  for _ in $(seq 1 50); do
    pgrep -u "$(id -u)" -x lg-ac >/dev/null || break
    sleep 0.1
  done
fi

mkdir -p "$bin_dir" "$icon_dir" "$applications_dir"
install -m 755 "$source_binary" "$installed"
install -m 644 "$source_icon" "$icon_dir/lg-ac.png"

desktop_file="$applications_dir/lg-ac.desktop"
{
  printf '[Desktop Entry]\n'
  printf 'Type=Application\n'
  printf 'Name=LG AC\n'
  printf 'Comment=Controle do ar-condicionado LG\n'
  printf 'Exec=%s\n' "$(escape_exec "$installed")"
  printf 'Icon=lg-ac\n'
  printf 'Terminal=false\n'
  printf 'Categories=Utility;\n'
  printf 'StartupNotify=false\n'
} > "$desktop_file"

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$applications_dir" >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f "$data_home/icons/hicolor" >/dev/null 2>&1 || true
fi

echo "Instalado em $installed"
echo "Atalho criado em $desktop_file"

case ":$PATH:" in
  *":$bin_dir:"*) ;;
  *) echo "Aviso: $bin_dir não está no PATH; abra o app pelo menu de aplicativos." ;;
esac

if [[ "$open_app" -eq 0 ]]; then
  exit 0
fi

if command -v setsid >/dev/null 2>&1; then
  setsid -f "$installed" >/dev/null 2>&1 < /dev/null
else
  nohup "$installed" >/dev/null 2>&1 < /dev/null &
  disown
fi
