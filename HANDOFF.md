# OrangeFox prado: handoff

Use this when resuming in a new chat or on a new build server. It follows the
structure of the benz (OnePlus Nord CE 4) port playbook; "benz vN" points at
a fix that was verified on that phone's hardware.

## 1. Device and build target

- **Device:** OnePlus Nord CE6, codename `prado`, `ro.product.device=OP6505L1`,
  model `CPH2805`, name `CPH2805IN`, Oplus project `25861`.
- **SoC:** Snapdragon 7s Gen 4, Qualcomm platform `volcano`, A/B with virtual A/B
  dynamic partitions.
- **Stock firmware used for every blob and value:** `CPH2805_17.0.0.101(EX01)`
  (ColorOS 17, India; SHA-256 of the OTA zip
  `69b0854314713828b7cdb04e7a7087c18df8447bd98ea2af662556d965b0a260`).
- **Stock images backup:** private repo
  https://github.com/Melkievalan35/prado_stock_images, release
  `stock-CPH2805-17.0.0.101-EX01`: the 16 images recovery work needs
  (recovery, boot, init_boot, vendor_boot, dtbo, vbmeta x3, vendor, odm,
  vendor_dlkm, system_dlkm, system, system_ext, my_manifest, my_region),
  byte-identical to the payload dump, with `SHA256SUMS`. No bootloader or
  modem firmware. Fetch with
  `gh release download stock-CPH2805-17.0.0.101-EX01 -R Melkievalan35/prado_stock_images`,
  then extract with `fsck.erofs --extract=<dir>` / `unpack_bootimg`. The
  full OTA zip is not on GitHub; keep your own copy.
- **Region:** India only. Stock markers: `ro.product.name=CPH2805IN`,
  `ro.vendor.oplus.regionmark=IN`, `ro.oplus.image.my_region.type=IN_all`;
  security patch 2026-11-01 everywhere (system, vendor, my_manifest, boot
  headers). `EX01` is the build series, not a region. Global / EU builds were
  never checked: they likely share the hardware but have another product name
  (e.g. `CPH2805EEA`). If their ROM zips fail the device check, add that model
  name to `TARGET_OTA_ASSERT_DEVICE` (BoardConfig.mk) and `TARGET_DEVICE_ALT`
  (vendorsetup.sh). The release notes ask testers to report their region.
- **Recovery partition:** `recovery_a` / `recovery_b`, 104857600 bytes, boot
  header v4, ramdisk only (kernel_size 0), lz4 legacy ramdisk, AVB chained at
  location 1 with rollback index 1 (never lower it).
- **Source:** OrangeFox `fox_16.0` (https://gitlab.com/OrangeFox/Manifest.git).
  Same revisions as the benz port: `bootable/recovery` `39d5a53`,
  `vendor/recovery` `1998cfc`.
- **Repo:** https://github.com/Melkievalan35/orangefox_device_oneplus_prado,
  branch `fox_16.0`.

## 2. Build

```bash
export FOX_BUILD_DEVICE=prado
source build/envsetup.sh
source build/envsetup.sh   # second time only after a fresh sync (see below)
lunch twrp_prado-bp2a-eng
mka adbd recoveryimage
```

`vendorsetup.sh` applies the three patches in `patches/` to `vendor/recovery`
and `build/make` and adds `PLATFORM_VERSION` to the CTS version lists. After a
fresh sync the `build/make` patch only takes effect on the second
`source build/envsetup.sh`; it says so. Watch for `prado: WARNING`.

Output: `out/target/product/prado/OrangeFox-*-prado.img` and `.zip`.

Check every build (playbook section 9): `avbtool info_image`, the `.img` and
the image inside the zip are identical, and the expected change is in the
ramdisk. Record SHA-256 and MD5 for each tester build.

## 3. What is in the tree and why

### Boot and image layout
- Ramdisk-only header v4 image, LZ4, exact stock partition size.
- `/sbin` tools are made executable in `on early-init` (mkbootfs gives them
  0644; benz v2 hung on the splash without this).
- `task_profiles.json` (from this source tree's `system/core`) so logd and
  cgroups work (benz v4).
- Main VINTF manifests: `system/etc/vintf/manifest.xml` (declares
  `android.hidl.manager`; from benz) and `vendor/etc/vintf/manifest.xml`
  (empty, target-level 8 like stock). Android reads the fragment files in
  `.../vintf/manifest/` only when the main file exists, and twrp-common starts
  qseecomd only on `hwservicemanager.ready=true`.

### USB, ADB, fastbootd
- `init.recovery.usb.rc` sets up configfs gadgets (benz file, same Oplus dwc3
  controller), with `TW_EXCLUDE_DEFAULT_USB_INIT := true`.
- `start health-hal-2-1` on boot so fastbootd can bring up USB (benz v14).
  On Windows fastbootd (`18D1:D00D`) needs a driver once.

### Decryption (FBE v2, wrapped keys, metadata encryption)
- twrp-common (`BOARD_USES_QCOM_FBE_DECRYPTION`) with stock `qseecomd`,
  `keymint-service-qti`, `gatekeeper-service-qti` and their libraries.
- All 8 qseecomd listener libraries it loads at runtime (`librpmb`, `libgpt`,
  `libssd`, `libspl`, `libdrmtime`, `libqisl`, `libops`, `libGPreqcancel`)
  plus their dependencies, from stock vendor (benz v5 had to stage `libgpt`
  at runtime; prado's vendor has it, so no runtime copy).
- Device nodes: `vendor/etc/ueventd.rc` with stock lines for `smcinvoke`,
  `qseecom` and the UFS RPMB node `/dev/0:0:0:49476` (benz v6, v10).
- Version props: `prepdecrypt.setpatch true`, `qseecomd-wrapper.sh` copies
  `ro.build.version.release` and both security patches from
  `my_manifest<slot>/build.prop`, and the foxstart patch makes OrangeFox keep
  the ROM's release. Prado's vendor says release **14** while the ROM is
  **17**: this is exactly benz's v11 failure (benz v12 fix).
- `OF_DEFAULT_KEYMASTER_VERSION := keymint`: prado's vendor declares no HIDL
  keymaster.
- Build-time fallbacks stay `99.87.36` / `2099-12-31` (benz v13).
- Not copied from benz: `hdrsync.sh` (benz v9 showed header values don't
  matter; it also rewrites the recovery partition at runtime) and the KeyMint
  shim (benz v11 dropped it).

### A/B slots
- Stock recovery's Qualcomm AIDL boot HAL
  (`android.hardware.boot-service.qti.recovery` with `libboot_control_qti`),
  which writes the GPT slot flags ABL reads (benz v16 needed the same).

### Touch
- Synaptics S3910 with host-based processing: the OPLUS touch HAL and
  `touchDaemon` run in recovery, with the panel files from
  `/odm/firmware/tp/prado` in `/vendor/firmware/tp/prado`, as stock recovery.

### ADSP and USB OTG
- Stock `vendor_boot` `modules.load.recovery` has no `adsp_loader_dlkm.ko`.
  `OF_LOAD_ROM_MODULES := 1` with `TW_LOAD_VENDOR_MODULES := "adsp_loader_dlkm.ko"`
  loads it from the ROM's own `vendor_dlkm` (no modules in the image).
- **No `vendor_dlkm/lib/modules` in the image, on purpose** (benz shipped 378
  modules, about 100 MB). Keeps the ramdisk at 46 MB and the modules always
  match the running kernel, which is the ROM's (an image copy can go stale
  after an OTA or on another ROM). How it loads:
  1. First-stage init loads `vendor_boot`'s recovery list (462 modules: touch,
     display). No `vendor_dlkm` involved.
  2. OrangeFox mounts the ROM's `vendor` and `vendor_dlkm` and loads what is
     missing: only `adsp_loader_dlkm.ko`.
  3. The ROM's `modules.dep` lists dependencies as `/vendor/lib/modules/...`;
     libmodprobe uses absolute paths as they are, and on the ROM
     `/vendor/lib/modules` is a link to `/vendor_dlkm/lib/modules`. All 18
     dependencies are in the ROM's `vendor_dlkm`; five audio-DSP ones
     (`spf_core_dlkm`, `gpr_dlkm`, `snd_event_dlkm`, `q6_notifier_dlkm`,
     `q6_pdr_dlkm`) exist only there.
  4. OrangeFox unmounts `vendor` and `vendor_dlkm` (so the recovery's own
     `/vendor` is visible again), and only then sets `twrp.modules.loaded=true`
     (`partitionmanager.cpp`, `OF_LOAD_ROM_MODULES` block).
- Catch: if the ROM's `vendor_dlkm` can't be mounted, the ADSP doesn't start
  and OTG won't work; the recovery still boots with touch and display.
  Traced through the source and stock firmware only, not tested on hardware.
- On `twrp.modules.loaded=true`: the modem partition stays mounted read-only
  at `/firmware_mnt`, the firmware path points at `/firmware_mnt/image`, then
  `boot_adsp` is written (benz v15, `ab877bc`).
- `/usb_otg` is the static `/dev/block/sdg1` entry (benz v15, verified).

### Storage entries
- `init_boot` can be backed up and flashed (slotselect).
- MicroSD: hotplug entry for `8804000.sdhci` (stock vendor fstab). Unsolved on
  benz: check it early (playbook section 8).
- No bootloader, TrustZone or modem partition is a backup or flash target
  (anti-rollback). `/firmware` is mount-only for decryption.

### Display
- Brightness starts at the stock panel default 1638 of 4094.

### Build server
- `patches/*per-user-tmp*`: OrangeFox packaging uses `/tmp/fox-<uid>`.
  On this server `/tmp/fox_build_tmp`, `/tmp/Fox_000_tmp` and
  `/tmp/fox_build_000tmp.txt` belong to another account (uid 2080).

## 4. Builds

| Build | Date | Commit | Release | Image SHA-256 / MD5 | Zip SHA-256 / MD5 | Hardware |
|---|---|---|---|---|---|---|
| test build 1: benz playbook fixes (clean build) | 2026-12-21 | `c646a3d` | [ofox-prado-R12.0-test1](https://github.com/Melkievalan35/orangefox_device_oneplus_prado/releases/tag/ofox-prado-R12.0-test1) (pre-release) | `ea452d5ae1f40b9970a5e21ae114db2acb7c47cd8fbff39dfc859e5bba21f27a` / `bb39e3ba1fd7e787e30ed6e68cde17fc` | `19049a4940fad8644ad275d4fe3bb55f76641172fe38f86a784b6da996e6ac79` / `92b33ae9c333832b24d26e3133085610` | not tested |

The release has `recovery.img` (this image), the zip as
`OrangeFox-R12.0-Unofficial-prado-test1.zip` (same file, renamed) and
`tools/diag.sh`. Its tag points at the commit the image was built from. When
a tester confirms what works, update the release notes and mark it a normal
release.

Checks on this build: header v4, kernel_size 0, 104857600 bytes, AVB
SHA256_RSA4096 rollback index 1; image in the zip identical; all 26 added
binaries and libraries resolve every library and symbol (readelf against the
ramdisk); `host_init_verifier` passes the prado rc files; no firmware
partition can be backed up or flashed.

## 5. Status

**Nothing has been tested on a phone yet.** Each item below needs a hardware
test, one change per build, and a commit only once it is confirmed
(playbook section 10).

| Item | Status |
|---|---|
| Boots to UI (no bootloader hang) | untested |
| ADB in recovery; fastbootd with USB | untested |
| Touch | untested |
| `/data` decrypts | untested |
| Slot switch and ROM zip flash | untested |
| `init_boot` flash | untested |
| ADSP `running`, USB OTG drive mounts | untested |
| MicroSD | untested (unsolved on benz) |
| Tested on stock and a custom ROM | untested |

## 6. Testing

Give testers `tools/diag.sh` rather than instructions:

```
adb push tools/diag.sh /tmp/
adb shell sh /tmp/diag.sh
adb pull /tmp/diag.txt
```

Also ask for `recovery.log`, the ROM, the active slot, the build date, and
whether a PC or a drive was plugged in. For decryption failures, read the
`qseecomd-wrapper` lines first (`my_manifest override`, `RPMB node`), then
KeyMint errors (`-62`, `-38`, `-8`). If OTG fails, check it works in the ROM
first: recovery uses the ROM's kernel.
