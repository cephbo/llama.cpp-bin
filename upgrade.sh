#!/bin/bash
set -e # Exit on any error

cleanup() {
  echo "Cleaning up build files"
  rm -rf pkg src
  rm -f llama-*.tar.gz
}
trap cleanup EXIT

# Clean up
echo "Removing old packages"
rm -f llama.cpp-*.pkg.tar.zst

# Source PKGBUILD to get build_variant
source PKGBUILD

# Detect architecture for API check (matches PKGBUILD logic)
case "$(uname -m)" in
  x86_64) check_arch="x64" ;;
  aarch64) check_arch="arm64" ;;
  s390x) check_arch="s390x" ;;
  *) echo "Error: Unsupported architecture $(uname -m)"; exit 1 ;;
esac

# Construct expected asset pattern
if [[ -z "$build_variant" ]]; then
  asset_pattern="llama-*-bin-ubuntu-${check_arch}.tar.gz"
else
  asset_pattern="llama-*-bin-ubuntu-${build_variant}-${check_arch}.tar.gz"
fi

# Fetch releases, find latest b* tag with matching asset
RELEASES_JSON=$(curl -s "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=20")
LATEST_TAG=$(echo "$RELEASES_JSON" | jq -r --arg pattern "$asset_pattern" '
  .[] 
  | select(.tag_name | test("^b[0-9]+$")) 
  | select(.assets[].name | test($pattern | gsub("\\*"; ".*"))) 
  | .tag_name' | head -1)

# Validation with helpful error
if [[ -z "$LATEST_TAG" ]]; then
  echo "Error: No build found for variant='${build_variant:-cpu}' arch='${check_arch}'" >&2
  echo "Available linux artifacts in recent builds:" >&2
  echo "$RELEASES_JSON" | jq -r '
    .[] 
    | select(.tag_name | test("^b[0-9]+$")) 
    | .tag_name as $tag 
    | .assets[] 
    | select(.name | test("llama-.*-bin-ubuntu")) 
    | "\($tag): \(.name)"' | sort -u | head -30 >&2
  exit 1
fi

echo "Latest llama.cpp build: $LATEST_TAG"

# Check PKGBUILD exists
if [[ ! -f "PKGBUILD" ]]; then
  echo "Error: PKGBUILD not found in current directory" >&2
  exit 1
fi

# Update pkgver
sed -i "s/^pkgver=.*/pkgver=${LATEST_TAG}/" PKGBUILD
echo "Updated PKGBUILD to pkgver=${LATEST_TAG}"

# Build the package
makepkg -si --noconfirm

# Install the built package (exclude debug packages)
PKG_FILE=$(ls ./*.pkg.tar.zst 2>/dev/null | grep -v '\-debug-' | head -1)

if [[ -z "$PKG_FILE" ]]; then
  echo "Error: No package file found after build" >&2
  exit 1
fi

echo "Installing: $PKG_FILE"
sudo pacman -U "$PKG_FILE" --noconfirm

# Done
echo "Done!"