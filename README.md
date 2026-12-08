# CAPSImg plugin for FS-UAE

This repository builds the CAPSImg plugin, which gives FS-UAE support for IPF floppy images (and the other formats of the SPS Decoder Library), and packages it in FS-UAE's plugin layout.

It holds no code of the library. The plugin is FrodeSolheim's version of the SPS Decoder Library, [FrodeSolheim/capsimg](https://github.com/FrodeSolheim/capsimg), with a build process adapted for FS-UAE. `build.sh` fetches it at the commit `plugin.env` pins (`CAPSIMG_COMMIT`) and builds it.

## Building

On Linux, install a C++ compiler, `make` and `autoconf` (on Debian and Ubuntu: `build-essential autoconf`). On macOS, install the Xcode command line tools and `autoconf` (Homebrew's `autoconf`). On Windows, use an MSYS2 CLANG64 or CLANGARM64 shell with the packages the workflow installs (`CI_MSYS2_PACKAGES` and `CI_MSYS2_PACBOY` in `plugin.env`). Then run:

```sh
make
```

(`make` runs `./build.sh`; `make JOBS=8` limits the build jobs, which default to all CPUs, and `make clean` removes `build/`, `dist/` and `archives/`.)

This fetches capsimg at the pinned commit into `build/capsimg`, builds it in a copy (`build/capsimg-build`) with its autoconf build, and writes the plugin to `dist/CAPSImg/`:

```
CAPSImg/Plugin.ini
CAPSImg/ReadMe.txt
CAPSImg/Licences/CAPSImg.txt
CAPSImg/Libs/x86_64-linux-gnu/capsimg.so
```

The plugin goes in `Libs/<triplet>/`, named by the triplet FS-UAE's dists use for the platform, as their own libraries do. Building on several systems into the same `dist` directory adds a folder per platform: `Libs/aarch64-linux-gnu/capsimg.so`, `Libs/x86_64-w64-mingw32/capsimg.dll`, `Libs/arm64-apple-darwin/capsimg.so` and so on. `./build.sh --help` lists the options; `--source-dir` builds with a local capsimg checkout as it is (in a copy, leaving the checkout as it was).

The library is C++. On Linux it uses the system's C++ runtime (`libstdc++`), as FS-UAE's Linux dist does; on Windows the C++ runtime and the rest are linked statically. The macOS plugin is for macOS 10.13 (11.0 on ARM64), as FS-UAE (`MACOS_DEPLOYMENT_TARGET` in `plugin.env`).

`./check.sh dist/CAPSImg/Libs/<triplet>/capsimg.so` (`.dll` on Windows) checks that the plugin runs on other systems than the one it was built on: that it only links libraries every system of its kind has, and on macOS that it is for the deployment target.

`./package.sh archive OUT_DIR` puts `dist/CAPSImg` in a zip archive, and `./package.sh bundle OUT_DIR ARCHIVE...` merges archives of several platforms into one (`./package.sh --help`).

## Shared with the other plugins

[fs-uae-plugin-qemu-uae](https://github.com/FrodeSolheim/fs-uae-plugin-qemu-uae) and [fs-uae-plugin-floppybridge](https://github.com/FrodeSolheim/fs-uae-plugin-floppybridge) build the QEMU-UAE and FloppyBridge plugins the same way, and these files are the same in all three repositories: `build.sh`, `check.sh`, `package.sh`, `macos-sign.sh`, `.github/workflows/build.yml`, `Makefile`, `.gitattributes` and `.gitignore`. What differs is in `plugin.env` (the plugin's name, what it is built from, and the packages the workflow installs) and `build-plugin.sh` (how it is built, its version and its readme text), which `build.sh` sources. Change the shared files in every repository, and check that they are still the same with `diff -r`, or:

```sh
for f in build.sh check.sh package.sh macos-sign.sh .github/workflows/build.yml Makefile .gitattributes .gitignore; do
    cmp "$f" ../fs-uae-plugin-qemu-uae/"$f"
    cmp "$f" ../fs-uae-plugin-floppybridge/"$f"
done
```

## Workflow

`.github/workflows/build.yml` builds the plugin for Linux, Windows and macOS, each on x86-64 and ARM64, for pushes and pull requests to `main` and by hand. Each build job checks its plugin and keeps its archive, `CAPSImg_<version>_<triplet>.zip` (underscores between the parts, since the triplet has hyphens), as an artifact; the bundle job then merges them into `CAPSImg_<version>.zip`, with every platform, kept as an artifact too. Linux is built on Ubuntu 24.04, as FS-UAE's Linux dists, and Windows natively with MSYS2 (CLANG64 and CLANGARM64).

For a tag `v<version>` (such as `v5.1fs3`), the workflow also puts the bundle, the archives and `SHA256SUMS` in the tag's GitHub Release. Either push the tag, and the workflow makes a draft release, with the bundle's `ReadMe.txt` as its notes, to be checked and published by hand; or make the release on GitHub's release page, which makes the tag, and the workflow adds the files to it (and the notes, when it has none). The workflow replaces the files of a draft when it runs again, but never those of a published release.

### Signing the macOS plugin

The signed FS-UAE app for macOS runs with the hardened runtime and library validation, and loads only libraries signed with its own Team ID. `macos-sign.sh` signs the macOS plugin with FrodeSolheim's Developer ID and notarizes it, with the secrets FS-UAE's workflow uses (`MACOS_CERTIFICATE_P12`, `MACOS_CERTIFICATE_PASSWORD`, `NOTARYTOOL_APPLE_ID`, `NOTARYTOOL_PASSWORD` and `NOTARYTOOL_TEAM_ID`; see `./macos-sign.sh --help`). The workflow signs tag builds, which fail without the secrets, and other pushes and manual runs when the secrets are there (`MACOS_SIGNING`); pull requests are never signed.

## Installing

Copy the `CAPSImg` folder into the `Plugins` folder of FS-UAE's data directory.

## Versions

A package version such as `5.1fs3` has two parts: the library's version (`5.1`, from capsimg's `CAPSImg/configure.in`) and the package revision (`PACKAGE_REVISION` in `plugin.env`, which counts packages made from the same library version). `5.1fs2` was the last package of the old packaging, which had capsimg as a git submodule.

## Updating capsimg

Change `CAPSIMG_COMMIT` in `plugin.env` and build. When the library's version changes, set `PACKAGE_REVISION` back to 1; otherwise count it up.

## Debian packaging

`debian/` is still the old packaging, which built the plugin from the capsimg submodule this repository no longer has (installed in `/usr/lib/fs-uae/plugins/capsimg/`), and does not build this one yet.

## Licence

The SPS Decoder Library has a licence of its own, for non-commercial use (`LICENCE.txt` in capsimg, `Licences/CAPSImg.txt` in the plugin). The scripts in this repository are licensed under the GNU General Public License, version 2 or later, as in fs-uae-plugin-qemu-uae.
