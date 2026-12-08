# What build.sh builds the CAPSImg plugin from, and how; build.sh sources this file. The other
# plugin repository (fs-uae-plugin-qemu-uae) has its own, with the same functions.
# shellcheck shell=bash
# The variables are build.sh's: it sets those used here, and uses those set here.
# shellcheck disable=SC2034,SC2154

# What --source-dir is a checkout of (build.sh's help).
PLUGIN_SOURCE="capsimg (FrodeSolheim's version of the SPS Decoder Library)"
# Where build.sh's arguments after -- go (its help).
PLUGIN_ARGUMENTS="capsimg's configure script"

# More of build.sh's help, for the variables only this plugin uses (none).
plugin_usage_environment() {
    :
}

# Builds the plugin into built_plugin from capsimg (CAPSIMG_URL at CAPSIMG_COMMIT, or the checkout
# --source-dir names), with its autoconf build in CAPSImg/; its arguments go to configure. The
# build is made in a copy of the sources, so that a checkout given with --source-dir is not
# changed. Sets upstream_version and licence_file.
plugin_build() {
    for var in CAPSIMG_URL CAPSIMG_COMMIT; do
        [[ -n "${!var:-}" ]] || die "${var} is not set in plugin.env"
    done
    local capsimg_dir="${source_dir}"
    if [[ -z "${capsimg_dir}" ]]; then
        capsimg_dir="${work_dir}/capsimg"
        fetch_source "${CAPSIMG_URL}" "${CAPSIMG_COMMIT}" "${capsimg_dir}"
    fi
    local build_dir="${work_dir}/capsimg-build"
    rm -rf "${build_dir}"
    mkdir -p "${build_dir}"
    (cd "${capsimg_dir}" && tar --exclude=.git -cf - .) | tar -C "${build_dir}" -xf -

    # The library's version (5.1), the package version's first part.
    local major minor
    major="$(sed -n 's/^MAJOR_VERSION=\([0-9][0-9]*\)$/\1/p' "${build_dir}/CAPSImg/configure.in")"
    minor="$(sed -n 's/^MINOR_VERSION=\([0-9][0-9]*\)$/\1/p' "${build_dir}/CAPSImg/configure.in")"
    [[ -n "${major}" && -n "${minor}" ]] ||
        die "could not read the version from CAPSImg/configure.in"
    upstream_version="${major}.${minor}"
    licence_file="${build_dir}/LICENCE.txt"

    # As capsimg's bootstrap and configure scripts do.
    (
        cd "${build_dir}/CAPSImg" || exit 1
        autoheader
        autoconf
        ./configure "$@"
    )
    local make_jobs="${jobs}"
    if [[ -z "${make_jobs}" ]]; then
        make_jobs="$(getconf _NPROCESSORS_ONLN 2> /dev/null || sysctl -n hw.ncpu 2> /dev/null ||
            echo 4)"
    fi
    local -a make_args=(-C "${build_dir}/CAPSImg" -j "${make_jobs}")
    local library
    case "${os}" in
        Windows)
            # The C++ runtime and the rest linked statically, so that the DLL needs only Windows'
            # own (check.sh). This replaces configure's link flags for MinGW, which are for GNU ld
            # (-soname, --version-script) and not LLD: the DLL exports what the sources mark
            # with __declspec(dllexport).
            make_args+=(LDFLAGS="-shared -static")
            library=capsimg.dll
            ;;
        macOS)
            library=libcapsimage.dylib
            ;;
        *)
            library="libcapsimage.so.${upstream_version}"
            ;;
    esac
    make "${make_args[@]}"
    cp "${build_dir}/CAPSImg/${library}" "${built_plugin}"
    if [[ "${os}" == "macOS" ]]; then
        install_name_tool -id "${plugin_file}" "${built_plugin}"
    fi
}

# The rest of the plugin folder's ReadMe.txt, after its first line (the name and version).
plugin_readme() {
    cat <<EOF
The CAPSImg plugin gives FS-UAE support for IPF floppy images (and the other formats of the
SPS Decoder Library). Extract this folder into FS-UAE's Plugins folder.

It is the SPS Decoder Library ${upstream_version}, built by
https://github.com/FrodeSolheim/fs-uae-plugin-capsimg from:

- ${CAPSIMG_URL%.git} at commit ${CAPSIMG_COMMIT}

The SPS Decoder Library is licensed under its own licence, for non-commercial use
(Licences/CAPSImg.txt).
EOF
}
