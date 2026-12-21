#!/system/bin/sh
# Starts qseecomd after two fixes from the OnePlus Nord CE 4 (benz) port.
#
# 1. Oplus ROMs keep the real ro.build.version.release and security patches in
#    my_manifest<slot>/build.prop. The stock vendor is frozen (prado: release
#    14 while the ROM is 17). keymint-qti reads these props; with the vendor
#    values the TA asks to upgrade the /data metadata key and refuses, so /data
#    stays locked. Runs after prepdecrypt (qseecomd starts on crypto.ready=1)
#    and before keymint-qti (started once qseecomd registers its listeners).
#    ROMs without my_manifest are skipped.
# 2. qseecomd's RPMB listener runs as system: the UFS RPMB node must be
#    system-owned, as stock ueventd sets it.
LOGFILE="/tmp/recovery.log"
log_msg() {
    echo "I:qseecomd-wrapper: $1" >> "$LOGFILE" 2>/dev/null || true
    log -t qseecomd-wrapper "$1" 2>/dev/null || true
}

apply_my_manifest_props() {
    SLOT="$(getprop ro.boot.slot_suffix)"
    MDEV=""
    for _i in 1 2 3 4 5 6 7 8 9 10; do
        for cand in "/dev/block/mapper/my_manifest${SLOT}" "/dev/block/mapper/my_manifest"; do
            [ -e "$cand" ] && { MDEV="$cand"; break; }
        done
        [ -n "$MDEV" ] && break
        sleep 0.2
    done
    [ -z "$MDEV" ] && { log_msg "No my_manifest partition; keeping prepdecrypt props"; return; }
    MMNT="/tmp/my_manifest_ro"
    mkdir -p "$MMNT"
    if ! mount -t erofs -o ro "$MDEV" "$MMNT" 2>/dev/null && ! mount -t ext4 -o ro "$MDEV" "$MMNT" 2>/dev/null; then
        log_msg "Failed to mount $MDEV read-only"
        rmdir "$MMNT" 2>/dev/null
        return
    fi
    MPROP=""
    for f in "$MMNT/build.prop" "$MMNT/etc/build.prop"; do
        [ -f "$f" ] && { MPROP="$f"; break; }
    done
    if [ -n "$MPROP" ]; then
        RESETPROP="$(command -v resetprop 2>/dev/null)"
        for key in ro.build.version.release ro.build.version.security_patch ro.vendor.build.security_patch; do
            # Last definition wins, as when the ROM loads its props.
            val="$(grep "^${key}=" "$MPROP" 2>/dev/null | tail -n 1 | cut -d= -f2- | tr -d '\r')"
            [ -z "$val" ] && continue
            if [ -n "$RESETPROP" ]; then
                "$RESETPROP" "$key" "$val" 2>/dev/null
            else
                setprop "$key" "$val" 2>/dev/null
            fi
            log_msg "my_manifest override: $key=$val (now $(getprop "$key"))"
        done
        # foxstart.sh reads ro.build.version.release later; keep its copy in step.
        val="$(getprop ro.build.version.release)"
        [ -n "$val" ] && setprop orangefox.system.release "$val" 2>/dev/null
    else
        log_msg "No build.prop in $MDEV"
    fi
    umount "$MMNT" 2>/dev/null || true
    rmdir "$MMNT" 2>/dev/null || true
}
apply_my_manifest_props

# qseecomd drops to uid system; benz's working fix (v6) also opened these up.
chmod 0666 /dev/smcinvoke /dev/qseecom /dev/dma_heap/qcom,qseecom /dev/dma_heap/qcom,qseecom-ta 2>/dev/null || true

for n in /dev/0:0:0:49476 /dev/bsg/0:0:0:49476; do
    if [ -e "$n" ]; then
        chown system:system "$n" 2>/dev/null && chmod 0600 "$n" 2>/dev/null
        log_msg "RPMB node $n -> $(ls -l "$n" 2>/dev/null | cut -d' ' -f1-4)"
    fi
done

exec /system/bin/qseecomd
