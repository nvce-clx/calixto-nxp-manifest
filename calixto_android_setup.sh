# This script fetches the NXP android source and adds the Calixto board sources.
# Extract the NXP release package first, then source this script from the
# directory that contains it:
#   source calixto-nxp-manifest/calixto_android_setup.sh

if [ "x$BASH_VERSION" = "x" ]; then
    echo "ERROR: script is designed to be sourced in a bash shell." >&2
    return 1
fi

calixto_android_setup()
{
    local release=16.0.0_2.0.0
    local manifest=calixto-android-$release.xml
    local nxp_script=$PWD/imx-android-$release/imx_android_setup.sh
    local builddir=$PWD/android_build
    local projects="vendor/nxp-opensource/imx-oei vendor/nxp-opensource/imx-sm vendor/nxp-opensource/uboot-imx vendor/nxp-opensource/kernel_imx device/calixto"
    local manifest_dir untracked p retry

    # retrieve path of the Calixto manifest
    manifest_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

    if [ ! -f "$nxp_script" ]; then
        echo "ERROR: $nxp_script not found. Extract the NXP release package here first." >&2
        return 1
    fi

    # repo sync can discard local work, so do not continue if there is any
    # (after the first setup, untracked files are allowed: building creates them)
    untracked=normal
    [ -f "$builddir/.repo/local_manifests/calixto.xml" ] && untracked=no
    for p in $projects; do
        if [ -d "$builddir/$p" ] && [ -n "$(git -C "$builddir/$p" status --porcelain --untracked-files=$untracked 2>&1)" ]; then
            echo "ERROR: $p has local changes. Nothing was changed." >&2
            return 1
        fi
    done

    echo "Step 1: run the NXP setup script, unmodified"
    # in a subshell, so its variables, cd and exit do not affect this script
    if ! ( unset WORKSPACE android_builddir REL_PACKAGE_DIR; source "$nxp_script" ); then
        echo "ERROR: the NXP setup script failed. Calixto sources were not added." >&2
        return 1
    fi
    if ! grep -qs "imx-android-$release.xml" "$builddir/.repo/manifest.xml" || [ ! -d "$builddir/device/nxp" ]; then
        echo "ERROR: the NXP $release source is not complete in $builddir." >&2
        return 1
    fi

    echo "Step 2: add the Calixto sources"
    cd "$builddir" || return 1
    mkdir -p .repo/local_manifests
    cp "$manifest_dir/$manifest" .repo/local_manifests/calixto.xml || return 1

    retry=0
    until repo sync -c --force-sync $projects; do
        if [ $retry -ge 3 ]; then
            echo "---------------------------------------------------"
            echo "------Repo sync failure"
            echo "---------------------------------------------------"
            return 1
        fi
        retry=$((retry+1))
        echo "Try repo sync $retry time(s)"
    done

    echo "Calixto android source is ready for the build"
}

calixto_android_setup
