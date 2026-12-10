#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Uso: ./verify-dmg.sh <arquivo.dmg>" >&2
}

if [[ $# -ne 1 ]]; then
  usage
  exit 64
fi

dmg="$1"
if [[ ! -f "$dmg" ]]; then
  echo "Arquivo não encontrado: $dmg" >&2
  exit 1
fi

mount_point="$(mktemp -d)"
cleanup() {
  hdiutil detach "$mount_point" -quiet 2>/dev/null || true
  rmdir "$mount_point" 2>/dev/null || true
}
trap cleanup EXIT

hdiutil attach "$dmg" -readonly -nobrowse -noautoopen -quiet -mountpoint "$mount_point"

app="$mount_point/LG AC.app"
binary="$app/Contents/MacOS/LGACApp"
failed=0

fail() {
  echo "FALHOU: $1"
  failed=1
}

if [[ -d "$app" && -f "$binary" && -f "$app/Contents/Info.plist" && -f "$app/Contents/Resources/AppIcon.icns" ]]; then
  echo "OK: LG AC.app com executável, Info.plist e ícone"
else
  fail "LG AC.app incompleto ou ausente"
fi

if [[ -L "$mount_point/Applications" && "$(readlink "$mount_point/Applications")" == "/Applications" ]]; then
  echo "OK: atalho para a pasta Aplicativos"
else
  fail "atalho para /Applications ausente"
fi

if [[ -f "$binary" ]] && lipo "$binary" -verify_arch arm64 x86_64; then
  echo "OK: executável universal ($(lipo -archs "$binary"))"
else
  fail "o executável não tem as duas arquiteturas (arm64 e x86_64)"
fi

if [[ -d "$app" ]] && codesign --verify --deep --strict "$app" 2>/dev/null; then
  echo "OK: assinatura válida"
else
  fail "assinatura inválida"
fi

if [[ "$failed" -ne 0 ]]; then
  exit 1
fi
