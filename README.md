# KernelSU Next + SUSFS for Poco F5 (marble)

Flashable AnyKernel3 package providing KernelSU Next and SUSFS support for Poco F5 (marble).

### Recommended Recovery:

[OrangeFox Recovery Project (OFRP)](https://github.com/Ctapchuk/android_device_xiaomi_marble-OFRP/releases/download/2025-02-15/OFRP-R11.1_7_RECOVERY-Beta-marble.img)

### Flashing Instructions

1. Reboot to OrangeFox Recovery.
2. Flash the latest `ksun_susfs-marble-YYYY.MM.DD.zip` matching your ROM build date.

For AOSPA-based ROMs flash `aospa-ksun_susfs-marble-YYYY.MM.DD.zip`.

Examples:

- InfinityX 2026-06-09 → `ksun_susfs-marble-2026.06.09.zip`
- AxionOS 2026-06-09 → `ksun_susfs-marble-2026.06.09.zip`
- AOSPA 2026-07-15 → `aospa-ksun_susfs-marble-2026.07.15.zip`
- Neoteric 2026-07-20 → `aospa-ksun_susfs-marble-2026.07.20.zip`

Always use the kernel package corresponding to your ROM's build date.

3. Reboot to System.

## Supported ROMs

- InfinityX (Official)
- AxionOS (Official)
- AOSPA / Paranoid Android
- Neoteric OS

## Lunaris-AOSP (Android 16) — Linux 5.10.276

Use **Build Marble Kernel** with kernel source `lunaris-5.10.276` and source ref empty. Choose KernelSU v3.3.1, KernelSU-Next v3.4.2, or KernelSU-Next + SUSFS (pershoot/dev-susfs pinned commit). Enable Build ALL and SUSFS to generate all three variants; disable SUSFS for the two plain managers. Official KernelSU is always built without SUSFS. The SUSFS Android 12 5.10 patch is checked before application and fails on mismatches; its resolved commit is recorded in build info.

Toolchain auto uses the preset default, and LTO auto retains full LTO with stock CFI. Thin and no LTO are experimental (no LTO disables CFI). Use image-only for a normal boot ZIP; full builds additionally export in-tree .ko modules, Module.symvers when generated, and kernel.config in the workflow artifact. External Qualcomm vendor modules and device trees still require the complete ROM build and are never flashed by this ZIP. All sources remains the legacy AOSP/CLO combined workflow; use Build ALL managers for Lunaris.

The preset uses `dhanush281/android_kernel_xiaomi_sm8450@5.10.276` and the ROM's four GKI fragments. The package replaces only the boot kernel Image, checks for Linux 5.10.276 in the current boot image and saves a boot backup before flashing. It does not replace vendor_boot, DTBO or modules. Use only with the matching Lunaris Android 16 build and kernel source; a version match alone does not establish ABI compatibility. Keep the original boot image available and test boot, Wi-Fi, camera and fingerprint before distributing. The standalone builder toolchain is not guaranteed to match the ROM compiler.

Expected ZIP names: `lunaris-5.10.276-ksun-marble-YYYY.MM.DD.zip`, `lunaris-5.10.276-ksunext-marble-YYYY.MM.DD.zip`, and `lunaris-5.10.276-ksunext_susfs-marble-YYYY.MM.DD.zip`. Non-stock LTO ZIPs carry an experimental suffix. Build options are implemented, not evidence of a successful compile or device boot.

## Downloads

Download the latest release from the [Releases](../../releases) section.

## CI Actions

This repository uses GitHub Actions to build flashable kernel zips.

1. Go to the [Actions](../../actions) tab.
2. Select **Build Marble Kernel** from the workflow list.
3. Click **Run workflow** and fill in the options:

| Option | Description |
|--------|-------------|
| **Kernel source** | `aosp-pablo` for AOSP-based ROMs, `clo-marble` for AOSPA-based ROMs, `lunaris-5.10.276` for Lunaris |
| **Source ref** | Leave empty to use preset default branch, or enter a branch/tag/commit to test |
| **Toolchain** | Leave as `auto` (uses preset's recommended toolchain) |
| **Build: ALL managers** | Build both managers; on Lunaris with SUSFS enabled, also build the plain Next variant |
| **Enable SUSFS** | Leave checked (default), uncheck to build without SUSFS |
| **Create draft release** | Check to auto-create a draft GitHub Release with all ZIPs |

4. Click **Run workflow** to start the build.
5. Download the built ZIPs from the completed run's **Artifacts** section, or publish the draft release.

## Credits

- [Dhanush's marble kernel source](https://github.com/dhanush281/android_kernel_xiaomi_sm8450/tree/5.10.276)
- [KernelSU Next Team](https://github.com/KernelSU-Next/KernelSU-Next)
- [SUSFS Developers](https://gitlab.com/simonpunk/susfs4ksu/-/tree/gki-android12-5.10?ref_type=heads)
- [osm0sis (AnyKernel3)](https://github.com/osm0sis/AnyKernel3)
- [LineageOS](https://github.com/LineageOS)
- [ParanoidAndroid](https://github.com/AOSPA)
- [jinetty](https://github.com/jinetty)
- [mohdakil2426](https://github.com/mohdakil2426)
## Maintainer

PabloEscobar

## Disclaimer

- Flash at your own risk.
- Always keep a backup of your current boot and vendor_boot images.
- Iam not responsible for any damage, data loss, or bootloops caused by flashing this package.
