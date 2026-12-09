# https://github.com/ggml-org/llama.cpp/releases

# build_variant: "" (cpu/base), "vulkan", "rocm-7.14", "openvino-2026.3.1", "sycl-fp16", "sycl-fp32"
build_variant="vulkan"

# Auto-detect target architecture from build host
case "$(uname -m)" in
x86_64) build_arch="x64" ;;
aarch64) build_arch="arm64" ;;
s390x) build_arch="s390x" ;;
*)
  echo "Error: Unsupported architecture $(uname -m)"
  exit 1
  ;;
esac

pkgname="llama.cpp-bin-local"
pkgver=b13101
pkgrel=1
pkgdesc="LLM inference in C/C++ (precompiled Linux binaries)${build_variant:+ (with ${build_variant} optimizations)}"
arch=("x86_64" "aarch64" "s390x")
url="https://github.com/ggml-org/llama.cpp"
license=('MIT')
provides=("llama.cpp-bin")
conflicts=("llama.cpp" "llama.cpp-bin" "llama.cpp-git" "llama.cpp-vulkan")
# Never build a debug package: these are prebuilt/release binaries without debug info.
options=('!debug')

[[ ${build_variant} == "vulkan" ]] && depends+=(vulkan-icd-loader)

# Construct asset name based on variant and detected architecture
if [[ -z "$build_variant" ]]; then
  asset_name="llama-${pkgver}-bin-ubuntu-${build_arch}.tar.gz"
else
  asset_name="llama-${pkgver}-bin-ubuntu-${build_variant}-${build_arch}.tar.gz"
fi
source=("${asset_name}::https://github.com/ggml-org/llama.cpp/releases/download/${pkgver}/${asset_name}")
sha256sums=('SKIP')

package() {
  local runtime_installdir="/opt/${pkgname}"
  local staged_installdir="${pkgdir}${runtime_installdir}"
  local bindir="${pkgdir}/usr/bin"
  local licensedir="${pkgdir}/usr/share/licenses/${pkgname}"
  local srcroot

  srcroot="$(find . -maxdepth 1 -mindepth 1 -type d -name 'llama-*' | head -n1)"
  [[ -n ${srcroot} ]] || {
    echo "Could not find extracted llama.cpp directory" >&2
    return 1
  }

  install -dm755 "$staged_installdir" "$bindir" "$licensedir"

  install -Dm644 "${srcroot}/LICENSE" "${licensedir}/LICENSE"
  cp -a "${srcroot}/." "$staged_installdir/"

  while IFS= read -r -d '' exe; do
    local basename runtime_exe
    basename="$(basename "$exe")"
    runtime_exe="${runtime_installdir}/${basename}"

    cat >"${bindir}/${basename}" <<EOF
#!/bin/bash
export LD_LIBRARY_PATH="${runtime_installdir}\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"
exec "${runtime_exe}" "\$@"
EOF
    chmod 755 "${bindir}/${basename}"
  done < <(find "$staged_installdir" -maxdepth 1 -type f -executable -print0)
}
