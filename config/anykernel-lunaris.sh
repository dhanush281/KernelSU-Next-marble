# AnyKernel3: Lunaris-AOSP marble, boot Image only
properties() { '
kernel.string=Lunaris-AOSP 5.10.276 | KernelSU
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=marble
device.name2=marblein
supported.versions=16
supported.patchlevels=
'; }

block=boot;
is_slot_device=auto;
ramdisk_compression=auto;
patch_vbmeta_flag=auto;
. tools/ak3-core.sh;

SRC=lunaris-5.10.276;
name="$(sed -n 's/^manager=//p' "$AKHOME/lunaris-build.txt")";
case "$name" in kernelsu|kernelsu-next) ;; *) abort "Missing or invalid build metadata.";; esac;
lto="$(sed -n 's/^lto=//p' "$AKHOME/lunaris-build.txt")";
case "$lto" in full|thin|none) ;; *) abort "Invalid LTO metadata.";; esac;
ui_print "Lunaris-AOSP | $name | Linux 5.10.276";
ui_print "LTO: $lto";
[ "$lto" = full ] || ui_print "WARNING: Experimental non-stock LTO; module compatibility unverified.";
ui_print "Boot Image only; vendor_boot, DTBO and modules are unchanged.";
[ -s "$AKHOME/Image" ] || abort "Missing kernel Image.";

backup_current_boot() {
  backup_dir="/sdcard/marble-kernel-backup";
  slot_name="${SLOT:-noslot}";
  stamp="$(date +%Y%m%d-%H%M%S 2>/dev/null || date +%s)";
  backup_img="${backup_dir}/boot-marble-${slot_name}-${stamp}.img";
  backup_txt="${backup_dir}/boot-marble-${slot_name}-${stamp}.txt";

  ui_print "Backing up current boot image...";
  mkdir -p "$backup_dir" || abort "Unable to create ${backup_dir}. Aborting...";
  [ -s "$BOOTIMG" ] || abort "Dumped boot image is missing. Backup failed; aborting for safety.";
  cp -f "$BOOTIMG" "$backup_img" || abort "Unable to save boot backup. Aborting...";
  {
    echo "device=marble/marblein";
    echo "slot=${slot_name}";
    echo "source_block=${BLOCK}";
    echo "created=${stamp}";
    echo "backup=${backup_img}";
    echo "installed=${SRC}/${name}";
  } > "$backup_txt" 2>/dev/null || true;
  ui_print "Backup saved:";
  ui_print "  ${backup_img}";
}


dump_boot;
# magiskboot unpack provides the decompressed kernel in SPLITIMG.
[ -s "$SPLITIMG/kernel" ] || abort "Cannot inspect installed boot kernel.";
strings "$SPLITIMG/kernel" | grep -q '^Linux version 5\.10\.276[- +]' || abort "Installed boot is not Linux 5.10.276; use the matching Lunaris ROM first.";
backup_current_boot;
# Explicitly write only boot; never invoke generic partition flashing.
repack_ramdisk;
flash_boot;
