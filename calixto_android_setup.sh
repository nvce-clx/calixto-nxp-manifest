# This script adds the Calixto board sources to the NXP android source.
# Source it after imx_android_setup.sh, from the same directory (or from android_build).

if [ "x$BASH_VERSION" = "x" ]; then
    echo "ERROR: script is designed to be sourced in a bash shell." >&2
    return 1
fi

calixto_android_setup()
{
    local manifest=calixto-android-16.0.0_2.0.0.xml
    local projects="vendor/nxp-opensource/imx-oei vendor/nxp-opensource/imx-sm vendor/nxp-opensource/uboot-imx vendor/nxp-opensource/kernel_imx device/calixto"
    local manifest_dir builddir untracked p retry

    echo "Start fetching the Calixto source for android build"

    # retrieve path of the Calixto manifest
    manifest_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

    # find the android source fetched by imx_android_setup.sh
    builddir=$PWD
    [ -d "$builddir/.repo" ] || builddir=$PWD/android_build
    if [ ! -d "$builddir/.repo" ]; then
        echo "ERROR: android_build not found. Source imx_android_setup.sh first." >&2
        return 1
    fi
    echo "Setting android_builddir to $builddir"
    cd "$builddir" || return 1

    # repo sync can discard local work, so do not continue if there is any
    # (after the first setup, untracked files are allowed: building creates them)
    untracked=normal
    [ -f .repo/local_manifests/calixto.xml ] && untracked=no
    for p in $projects; do
        if [ -d "$p" ] && [ -n "$(git -C "$p" status --porcelain --untracked-files=$untracked 2>&1)" ]; then
            echo "ERROR: $p has local changes. Nothing was changed." >&2
            return 1
        fi
    done

    # add the Calixto manifest on top of the NXP manifest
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
