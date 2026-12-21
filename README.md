# OrangeFox recovery tree — OnePlus Nord CE6 (prado, CPH2805)

Built with OrangeFox `fox_16.0` (https://gitlab.com/OrangeFox/Manifest.git).
Blobs and values come from stock `CPH2805_17.0.0.101(EX01)`.

## Build

```bash
export FOX_BUILD_DEVICE=prado
source build/envsetup.sh
lunch twrp_prado-bp2a-eng
mka adbd recoveryimage
```

Output: `out/target/product/prado/OrangeFox-*-prado.img` (and `.zip`).

## Layout

* The `recovery` partition is ramdisk-only, header v4, like stock: no kernel
  in the image. The bootloader uses the kernel from `boot` and loads the
  recovery-mode modules (touch, display) from `vendor_boot`
  (`modules.load.recovery`).
* Decryption (FBE v2, wrapped keys, metadata encryption) uses
  `device/qcom/twrp-common` with stock vendor `qseecomd`, QTI keymint,
  gatekeeper and the QSEECom AIDL service in `recovery/root`.
* A/B slot control uses the stock recovery AIDL boot HAL.

## Anti-rollback

`recovery.fstab` and `twrp.flags` list OS and kernel partitions only. Never
add xbl, abl, tz, modem, dsp, bluetooth, devcfg or any other bootloader or
firmware partition as a backup or flash target. Restoring them can brick the
phone through anti-rollback.

## Status

Builds and matches the stock recovery layout. **Not yet tested on a phone.**
Unverified on hardware: touch, display, decryption, battery reading, slot
switching, status-bar layout around the camera cutout.
