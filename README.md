# Turnip for Garnet (Windows ARM64)

[GarnetWoA](https://github.com/GarnetWoA/GarnetWoA) · [Installation guide](https://github.com/GarnetWoA/GarnetWoA/blob/main/docs/INSTALL.md)

Development source for the [Adreno 710 graphics stack](https://github.com/GarnetWoA/GarnetWoA#graphics). A standalone checkout lacks some required build inputs.

Use a private working copy and the sibling GarnetKit SDK. Keep one build
at a time per Mesa tree. Under the ignored `.deps/`, link:

- `mesa`: a dedicated Mesa tree at `31ffcd5c6056fe6c07d7fca86ecef1ba7fc49183`
  with `mesa-t3.diff` applied once (`patch -p1` from the tree root).
  Extract DirectX-Headers `61c7718954ec73dbdd43c723240fe1a0452a3724`
  into `subprojects/DirectX-Headers-1.0`. Keep the base revision in sync
  with `MESA_GIT_SHA1_OVERRIDE` for archives without Git metadata.
  `tree.sha256` records the patched sources; the KMD packager refuses any
  other tree. Update it together with `mesa-t3.diff`.
- `host`: the shader tools prefix with `bin/`, `lib/` and `share/`.
- `ov`: the D3D11 overlay containing `d3dumddi.h`.

With llvm-mingw 20261215 UCRT, Meson, Ninja, Python 3 and llvm-readobj:

```bash
export GARNET_UMD_OUT="$(mktemp -d "$PWD/.deps/output.XXXXXXXX")"
bash build-turnip.sh
```

Keep the script in this checkout. Only `build-wddm-cache/` under the Mesa
tree needs write access. Reuse it for incremental builds; use a fresh tree
when changing the toolchain. Each output contains `libvulkan_freedreno.dll`
and `turnip.pe`. The shader cache ID includes the recipe, cross file,
compiler version and Mesa sources. Recipe edits invalidate old shaders.

The PC checks ARM64 and the Vulkan entry point. Before deployment, run the
targeted Vulkan CTS list on the device and compare with known failures.

## License

Original project code and documentation are available under the [MIT license](LICENSE).
Keep the copyright and permission notices when redistributing copies or substantial portions.
Mesa and DirectX-Headers retain their upstream terms. Check the original file headers and [Mesa licensing guidance](https://docs.mesa3d.org/license.html) for the code touched by the patch.
