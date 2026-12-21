# OrangeFox recovery tree — OnePlus Nord CE6 (prado, CPH2805)

Built with OrangeFox `fox_16.0` (https://gitlab.com/OrangeFox/Manifest.git).
Blobs and values come from stock `CPH2805_17.0.0.101(EX01)`.

## Download

Latest build: [ofox-prado-R12.0 test build 1](https://github.com/Melkievalan35/orangefox_device_oneplus_prado/releases/tag/ofox-prado-R12.0-test1)
(pre-release, **not yet tested on a phone**). It has `recovery.img`, the
flashable zip, checksums, flashing steps and `diag.sh` for reporting problems.
All releases: https://github.com/Melkievalan35/orangefox_device_oneplus_prado/releases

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
* Touch is a Synaptics S3910 with host-based processing: the kernel driver
  alone is not enough. As in stock recovery, the touch HAL
  (`vendor-oplus-hardware-touch-V2-hbp5-service`) and `touchDaemon` run in
  recovery, with the panel files from `/odm/firmware/tp/prado` copied to
  `/vendor/firmware/tp/prado`.
* USB uses configfs gadgets with the dwc3 controller set to peripheral mode,
  like stock recovery.
* Brightness starts at the stock panel default (1638 of 4094) rather than max.

## Checks done on each build

Every added stock binary and the touch processing libraries were checked with
`readelf` against the built ramdisk: all their libraries are present and every
symbol they import is defined. The extra libraries this needed
(`libdmabufheap`, `libion`, `android.hardware.common-V2-ndk`) are built from
source; `libqtigatekeeper.so` is also placed in `/vendor/lib64` because the
decrypt services' library path does not include `/vendor/lib64/hw`.

## Anti-rollback

`recovery.fstab` and `twrp.flags` list OS and kernel partitions only. Never
add xbl, abl, tz, modem, dsp, bluetooth, devcfg or any other bootloader or
firmware partition as a backup or flash target. Restoring them can brick the
phone through anti-rollback.

## Status

See `HANDOFF.md` for every fix, where it came from, the build hashes and the
test plan (`tools/diag.sh`).

Builds and matches the stock recovery layout. **Not yet tested on a phone.**
Unverified on hardware: touch, display, decryption, battery reading, USB
(ADB/MTP), slot switching, status-bar layout around the camera cutout.
