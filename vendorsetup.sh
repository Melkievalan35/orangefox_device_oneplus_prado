#
# OrangeFox build settings for prado. Sourced by build/envsetup.sh.
#
FDEVICE="prado"

if [ "$1" = "$FDEVICE" -o "$FOX_BUILD_DEVICE" = "$FDEVICE" ]; then
    export ALLOW_MISSING_DEPENDENCIES=true
    export FOX_AB_DEVICE=1
    export FOX_VIRTUAL_AB_DEVICE=1
    export FOX_USE_BASH_SHELL=1
    export FOX_USE_SED_BINARY=1
    export FOX_USE_TAR_BINARY=1
    export FOX_ENABLE_APP_MANAGER=1
    export OF_MAINTAINER="Melkievalan35"
    # Names ROM zips may check for (also TARGET_OTA_ASSERT_DEVICE in BoardConfig.mk)
    export TARGET_DEVICE_ALT="prado,CPH2805,CPH2805IN,CPH2807,OP6505L1"
    export FOX_TARGET_DEVICES="$TARGET_DEVICE_ALT"

    # -----------------------------------------------------------------------
    # Fixes outside this repo, applied automatically (from the benz port, same
    # OrangeFox revision). Safe to run any number of times.
    # -----------------------------------------------------------------------
    _prado_fixups() {
        local dir top patch f ver
        dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
        top="$(cd "$dir/../../.." && pwd)"

        # 1) foxstart.sh: take the ROM's release (17), not the frozen vendor's
        #    (prado: 14). KeyMint needs the ROM's value to decrypt /data.
        # 2) Per-user temp folder (/tmp/fox-<uid>) for OrangeFox packaging. On a
        #    shared server the fixed /tmp paths can belong to another account.
        for patch in "$dir/patches/vendor_recovery-foxstart-prefer-rom-release.patch:vendor/recovery" \
                     "$dir/patches/vendor_recovery-per-user-tmp.patch:vendor/recovery" \
                     "$dir/patches/build_make-envsetup-per-user-tmp.patch:build/make"; do
            f="${patch##*:}"; patch="${patch%:*}"
            [ -f "$patch" ] && [ -d "$top/$f" ] || continue
            if git -C "$top/$f" apply --reverse --check "$patch" >/dev/null 2>&1; then
                :   # already applied
            elif git -C "$top/$f" apply "$patch" >/dev/null 2>&1; then
                echo "prado: applied $(basename "$patch") to $f"
                [ "$f" = "build/make" ] && echo "prado: run 'source build/envsetup.sh' once more so the change takes effect" >&2
            else
                echo "prado: WARNING: could not apply $(basename "$patch") to $f" >&2
            fi
        done

        # 3) CTS version lists must contain PLATFORM_VERSION from BoardConfig.mk,
        #    or the build stops with 'Could not find version ...'.
        ver="$(sed -n 's/^PLATFORM_VERSION[[:space:]]*:=[[:space:]]*//p' "$dir/BoardConfig.mk" | head -n 1)"
        if [ -n "$ver" ]; then
            for f in "$top/cts/tests/tests/os/assets/platform_releases.txt" \
                     "$top/cts/tests/tests/os/assets/platform_versions.txt"; do
                [ -f "$f" ] || continue
                grep -qx "$ver" "$f" && continue
                [ -n "$(tail -c 1 "$f")" ] && echo >> "$f"
                echo "$ver" >> "$f"
                echo "prado: added $ver to ${f#$top/}"
            done
        fi
    }
    _prado_fixups
    unset -f _prado_fixups
fi
