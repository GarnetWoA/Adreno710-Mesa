#!/usr/bin/env bash
# Offline ARM64 build. Reuse Meson objects across package builds.
set -euo pipefail
umask 077
repo=$(cd "$(dirname "$0")" && pwd)
out=${GARNET_UMD_OUT:?set an absolute output directory}
[[ $out == /* && ! -e $out/libvulkan_freedreno.dll && ! -L $out/libvulkan_freedreno.dll ]] || { echo "Use a fresh absolute output directory"; exit 1; }
mkdir -p "$out"
host=$(realpath "$repo/.deps/host")
cd -P "$repo/.deps/mesa"
export MESA_GIT_SHA1_OVERRIDE=31ffcd5c60 PYTHONDONTWRITEBYTECODE=1
export PATH="$HOME/.local/opt/llvm-mingw-20261215-ucrt-ubuntu-22.04-x86_64/bin:$host/bin:/usr/bin" PYTHONPATH="$host/lib/python3/dist-packages"
export LD_LIBRARY_PATH="$host/lib/x86_64-linux-gnu" BISON_PKGDATADIR="$host/share/bison" M4="$host/bin/m4" TMPDIR="$out"
unset CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH PKG_CONFIG_PATH PKG_CONFIG_SYSROOT_DIR
b=build-wddm-cache
inc=$PWD/$b/kmtinc
mkdir -p "$inc"
for h in "$repo"/../GarnetKit/sdk/c/Include/10.0.26100.0/shared/{d3dkmthk,d3dukmdt,d3dkmdt}.h "$repo/.deps/ov/d3dumddi.h"; do
  cmp -s "$h" "$inc/${h##*/}" || cp -L "$h" "$inc/"
done
export CPLUS_INCLUDE_PATH=$inc
# Shader cache on (GARNET_CACHE). The build id comes from the sources: cached shaders of another build are never used.
id=$({ find src include meson.build meson.options VERSION -type f ! -path '*/__pycache__/*' -print0 | LC_ALL=C sort -z | xargs -0 sha256sum
   aarch64-w64-mingw32-clang --version; cat "$repo/build-turnip.sh" "$repo/windows-arm64.ini"; } | sha256sum | cut -c1-64)
if [[ -f $b/build.ninja ]]; then
  meson configure "$b" -Dtu-build-id="$id"
else
  meson setup "$b" -Dc_args=-DGARNET_CACHE -Dtu-build-id="$id" --wrap-mode=nodownload --force-fallback-for=DirectX-Headers --cross-file "$repo/windows-arm64.ini" \
   -Dvulkan-drivers=freedreno -Dfreedreno-kmds=win32 -Dgallium-drivers= -Dplatforms=windows -Dglx=disabled -Degl=disabled -Dgbm=disabled \
   -Dgles1=disabled -Dgles2=disabled -Dopengl=false -Dllvm=disabled -Dbuild-tests=false -Dvulkan-layers= -Dzlib=disabled -Dzstd=disabled \
   -Dexpat=disabled -Dxmlconfig=disabled -Dshader-cache=disabled -Dbuildtype=release -Db_ndebug=true
fi
ninja -C "$b" -j8 src/freedreno/vulkan/libvulkan_freedreno.dll
f=$b/src/freedreno/vulkan/libvulkan_freedreno.dll
llvm-readobj --file-headers --coff-imports --coff-exports "$f" > "$out/turnip.pe"
grep 'Machine: IMAGE_FILE_MACHINE_ARM64' "$out/turnip.pe"
grep 'Name: vk_icdGetInstanceProcAddr$' "$out/turnip.pe"
cp "$f" "$out/"
sha256sum "$out/libvulkan_freedreno.dll"
