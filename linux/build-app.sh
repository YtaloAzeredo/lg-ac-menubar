#!/usr/bin/env bash
set -euo pipefail

export AVALONIA_TELEMETRY_OPTOUT=1

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  echo "Uso: ./build-app.sh [--no-install] [--runtime linux-x64|linux-arm64]" >&2
}

no_install=0
runtime=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-install)
      no_install=1
      shift
      ;;
    --runtime)
      if [[ $# -lt 2 ]]; then
        usage
        exit 64
      fi
      runtime="$2"
      shift 2
      ;;
    *)
      usage
      exit 64
      ;;
  esac
done

case "$runtime" in
  ""|linux-x64|linux-arm64) ;;
  *)
    usage
    exit 64
    ;;
esac

case "$(uname -m)" in
  x86_64) machine_runtime="linux-x64" ;;
  aarch64|arm64) machine_runtime="linux-arm64" ;;
  *) machine_runtime="" ;;
esac

if [[ -z "$runtime" ]]; then
  if [[ -z "$machine_runtime" ]]; then
    echo "Arquitetura $(uname -m) sem suporte. Use --runtime linux-x64 ou --runtime linux-arm64." >&2
    exit 1
  fi
  runtime="$machine_runtime"
fi

if [[ "$no_install" -eq 0 ]]; then
  if [[ "$(uname -s)" != "Linux" ]]; then
    echo "A instalação só funciona em Linux. Use --no-install para apenas gerar o executável." >&2
    exit 1
  fi
  if [[ "$runtime" != "$machine_runtime" ]]; then
    echo "Só é possível instalar o app da própria arquitetura ($machine_runtime). Use --no-install para gerar $runtime." >&2
    exit 1
  fi
fi

arch="${runtime#linux-}"
dist="$script_dir/dist"
artifact="$dist/LG-AC-linux-$arch"
archive="$artifact-executable.tar.gz"
installer_name="LG-AC-linux-$arch-installer"
installer_archive="$dist/$installer_name.tar.gz"

mkdir -p "$dist"
publish_dir="$(mktemp -d "$dist/.publish-XXXXXX")"
cleanup() {
  rm -rf "$publish_dir"
}
trap cleanup EXIT

echo "Compilando o app ($runtime)..."
cd "$script_dir"
dotnet publish src/LGAC.Linux \
  -c Release \
  -r "$runtime" \
  --self-contained true \
  -p:PublishSingleFile=true \
  -p:IncludeNativeLibrariesForSelfExtract=true \
  -p:EnableCompressionInSingleFile=true \
  -p:DebugType=none \
  -p:PublishTrimmed=true \
  -o "$publish_dir"

if [[ ! -f "$publish_dir/lg-ac" ]]; then
  echo "Executável não encontrado em $publish_dir/lg-ac." >&2
  exit 1
fi

rm -f "$artifact"
cp "$publish_dir/lg-ac" "$artifact"
chmod 755 "$artifact"
echo "OK: $artifact"

if tar --version 2>/dev/null | grep -q "GNU tar"; then
  tar_flags=(--owner=0 --group=0 --numeric-owner)
else
  tar_flags=(--uid 0 --gid 0 --numeric-owner --no-xattrs)
fi

chmod 755 "$publish_dir/lg-ac"
rm -f "$archive"
COPYFILE_DISABLE=1 tar -czf "$archive" "${tar_flags[@]}" -C "$publish_dir" lg-ac
echo "OK: $archive"

installer_dir="$publish_dir/$installer_name"
mkdir "$installer_dir"
cp "$publish_dir/lg-ac" "$installer_dir/lg-ac"
cp "$script_dir/packaging/install.sh" "$installer_dir/install.sh"
cp "$script_dir/src/LGAC.Linux/Assets/lg-ac.png" "$installer_dir/lg-ac.png"
chmod 755 "$installer_dir" "$installer_dir/lg-ac" "$installer_dir/install.sh"
chmod 644 "$installer_dir/lg-ac.png"
rm -f "$installer_archive"
COPYFILE_DISABLE=1 tar -czf "$installer_archive" "${tar_flags[@]}" -C "$publish_dir" "$installer_name"
echo "OK: $installer_archive"

if [[ "$no_install" -eq 1 ]]; then
  exit 0
fi

"$installer_dir/install.sh"
