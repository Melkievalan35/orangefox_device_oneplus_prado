#!/system/bin/sh
# OrangeFox prado diagnostics. Collects everything needed to debug boot,
# decryption, USB/OTG, touch, MicroSD and slot switching into one file.
# Read-only: it changes nothing on the phone.
#
#   adb push diag.sh /tmp/
#   adb shell sh /tmp/diag.sh
#   adb pull /tmp/diag.txt
OUT=/tmp/diag.txt
sec() { echo; echo "===== $1 ====="; }
{
sec "build and slot"
getprop ro.build.date
getprop ro.bootmode
getprop ro.boot.slot_suffix
getprop orangefox.rom.sdk
for k in ro.build.version.release ro.build.version.security_patch ro.vendor.build.security_patch \
         keymaster_ver crypto.ready hwservicemanager.ready vendor.sys.listeners.registered \
         twrp.modules.loaded sys.usb.config sys.usb.state sys.usb.controller ro.crypto.state; do
    echo "$k=$(getprop $k)"
done
sec "services"
getprop | grep -E "init.svc\.(qseecomd|keymint|gatekeeper|qseecom|vendor.boot|health|touch|vendor.touch|adbd|logd|hwservicemanager|servicemanager)"
sec "ADSP and Type-C"
for r in /sys/class/remoteproc/remoteproc*; do echo "$r: $(cat $r/name 2>/dev/null) $(cat $r/state 2>/dev/null)"; done
ls -l /sys/kernel/boot_adsp 2>&1
ls /sys/class/typec 2>&1
mount | grep -E "firmware|modem"
grep -E "adsp_loader|pmic_glink|ucsi" /proc/modules
sec "USB and storage devices"
cat /proc/partitions
ls -l /dev/block/by-name 2>/dev/null | grep -iE "usb|sd" | head
sec "MicroSD"
ls -l /sys/class/mmc_host/ 2>&1
grep -iE "mmc|sdhc|8804000" /proc/interrupts
for r in /sys/class/regulator/regulator.*; do n=$(cat $r/name 2>/dev/null); case "$n" in *sd*|*SD*|*l9b*|*l6b*) echo "$n: $(cat $r/state 2>/dev/null) users=$(cat $r/num_users 2>/dev/null)";; esac; done
sec "touch"
ls -l /dev/tcm_hbp0 /dev/hbp_core /dev/hbp0 /dev/hbp1 2>&1
ls /vendor/firmware/tp/prado 2>&1 | head -3
grep -iE "touch|synaptics|tcm|hbp" /proc/modules | head
sec "TEE nodes"
ls -l /dev/smcinvoke /dev/qseecom /dev/0:0:0:49476 /dev/dma_heap/ 2>&1
sec "mounts"
mount
sec "recovery.log (decryption and errors)"
grep -iE "qseecomd-wrapper|my_manifest|keymint|keymaster|gatekeeper|decrypt|prepdecrypt|rpmb|upgrade|Keymaster_Ver|modules|E:|error" /tmp/recovery.log | tail -200
sec "dmesg (errors)"
dmesg | grep -iE "error|fail|denied|adsp|remoteproc|typec|ucsi|dwc3|qseecom|smcinvoke|rpmb|mmc|touch|tcm" | tail -300
} > "$OUT" 2>&1
echo "Saved $OUT ($(wc -l < "$OUT") lines). Pull it with: adb pull $OUT"
