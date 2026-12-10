#!/usr/bin/env bash
# Compila, monta "LG AC.app", assina ad-hoc e instala em /Applications.
set -euo pipefail
cd "$(dirname "$0")"

usage() {
  echo "Uso: ./build-app.sh [--no-install | --dmg]" >&2
}

if [[ $# -gt 1 ]]; then
  usage
  exit 64
fi

mode="install"
case "${1:-}" in
  "") ;;
  --no-install) mode="no-install" ;;
  --dmg) mode="dmg" ;;
  *)
    usage
    exit 64
    ;;
esac

app="dist/LG AC.app"
dmg="dist/LG-AC-macos.dmg"

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"

if [[ "$mode" == "dmg" ]]; then
  slices=()
  for arch in arm64 x86_64; do
    swift build -c release --product LGACApp --arch "$arch"
    slices+=("$(swift build -c release --arch "$arch" --show-bin-path)/LGACApp")
  done
  lipo -create "${slices[@]}" -output "$app/Contents/MacOS/LGACApp"
else
  swift build -c release --product LGACApp
  bin_dir="$(swift build -c release --show-bin-path)"
  cp "$bin_dir/LGACApp" "$app/Contents/MacOS/LGACApp"
fi
cp Resources/Info.plist "$app/Contents/Info.plist"
cp Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"

# Com o certificado local (scripts/make-signing-cert.sh) a assinatura é a mesma a cada build e o
# Keychain reconhece o app depois de reinstalar. Sem ele, ad-hoc: o Keychain pede a senha de novo.
identity="-"
if [[ "$mode" != "dmg" ]] && security find-identity -p codesigning | grep -F "\"LG AC Dev\"" >/dev/null; then
  identity="LG AC Dev"
fi
codesign --force --sign "$identity" "$app"
echo "✓ $app (assinatura: $([[ "$identity" == "-" ]] && echo ad-hoc || echo "$identity"))"

if [[ "$mode" == "no-install" ]]; then
  exit 0
fi

if [[ "$mode" == "dmg" ]]; then
  staging="$(mktemp -d dist/.dmg-XXXXXX)"
  cleanup() {
    rm -rf "$staging"
  }
  trap cleanup EXIT
  chmod 755 "$staging"
  mv "$app" "$staging/LG AC.app"
  ln -s /Applications "$staging/Applications"
  rm -f "$dmg"
  attempt=1
  until hdiutil create -volname "LG AC" -srcfolder "$staging" -fs HFS+ -format UDZO -ov -quiet "$dmg"; do
    if [[ "$attempt" -ge 3 ]]; then
      echo "Não foi possível criar $dmg." >&2
      exit 1
    fi
    attempt=$((attempt + 1))
    sleep 2
  done
  echo "✓ $dmg"
  exit 0
fi

# Fecha a versão antiga, se estiver aberta, antes de substituir.
pkill -x LGACApp 2>/dev/null || true
rm -rf "/Applications/LG AC.app"
# Move em vez de copiar: uma cópia em dist/ apareceria no Spotlight/Launchpad
# com o mesmo bundle id e poderia ser aberta (ou registrada no login) por engano.
mv "$app" "/Applications/LG AC.app"
rmdir dist 2>/dev/null || true
echo "✓ Instalado em /Applications/LG AC.app"
open "/Applications/LG AC.app"
