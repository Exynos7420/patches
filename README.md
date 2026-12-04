# Exynos 7420 patches for LineageOS 20.0

Patches that the Exynos 7420 devices (Galaxy S6 family) need on top of a
LineageOS 20.0 source tree. The device runs a 3.10 kernel with old vendor
blobs, so a few framework expectations have to be relaxed for the ROM to
build and boot.

The patches are applied to the working trees and are **not committed**, so
`repo sync` and your own commits never pick them up. Apply them before a
build and revert them afterwards.

## Usage

Run the script from the root of the LineageOS tree (or set `ANDROID_ROOT`):

```
/path/to/patches/apply.sh apply      # apply the required patches
/path/to/patches/apply.sh status     # show applied / clean / conflict per patch
/path/to/patches/apply.sh revert     # put every repository back as it was
```

`apply` stops and undoes its own work if any patch does not apply cleanly.

## Required patches

| Patch | Repository | Purpose |
|---|---|---|
| `system_security/0001-keystore-hackup.patch` | `system/security` | The old Keymaster blob does not support every key purpose and digest Android 13 asks for. The Keymaster-to-KeyMint compatibility layer reports those two cases as OK instead of failing, so keystore comes up. Note that this hides "unsupported" errors from the caller. |
| `frameworks_base/0001-Revert-fp-always-on-changes.patch` | `frameworks/base` | Reverts the Android 13 change that moved the fingerprint "touch to unlock" handling into a new provider class, restoring the older keyguard code path that works with the home-button fingerprint sensor. |
| `frameworks_base/0002-hwui-reset-to-android-13.0.0_r13.patch` | `frameworks/base` | Resets `libs/hwui` to its android-13.0.0_r13 state, dropping later readback, jank-tracking and pipeline changes that cause rendering problems with legacy GPU drivers. |

## Optional: build without cellular support

`no-cellular/` holds three extra patches that build the ROM with no modem and
no telephony stack. Use them for a device without a SIM or with a broken
modem; leave them out for a normal phone build.

```
/path/to/patches/apply.sh apply --no-cellular
/path/to/patches/apply.sh status --no-cellular
/path/to/patches/apply.sh revert --no-cellular
```

| Patch | Repository | Purpose |
|---|---|---|
| `no-cellular/kernel.patch` | `kernel/samsung/universal7420` | Turns off the modem interface drivers in `exynos7420-zeroflte_defconfig` (`CONFIG_SEC_MODEM_V1`, the link devices, `CONFIG_MIPI_LLI`). |
| `no-cellular/device-common.patch` | `device/samsung/universal7420-common` | Removes the CP boot daemon (`cbd`) and its init service, drops the GSM/CDMA telephony feature declarations and sets `ro.radio.noril=yes`. |
| `no-cellular/vendor.patch` | `vendor/samsung` | Stops copying `rild` and its init scripts into the vendor image. |

The kernel patch only touches the zeroflte defconfig; other variants need the
same options turned off in their own defconfig.

## Building

```
source build/envsetup.sh
breakfast zeroflte userdebug
mka bacon -j6
```

A higher job count can run a 32 GB machine out of memory near the end of the
build.

Validated on LineageOS 20.0 with the `lineage-20.0` branches of the
Exynos7420 repositories.
