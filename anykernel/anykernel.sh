# AnyKernel3 Ramdisk Mod Script
# osm0sis @ xda-developers
#
# reVeniR 2.0 - Xiaomi Mi 9 (cepheus). build.sh copies this file over the
# AnyKernel3 template and fills in kernel.string.

## AnyKernel setup
# begin properties
properties() { '
kernel.string=@KERNEL_STRING@
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=cepheus
device.name2=Cepheus
device.name3=cepheus-user
device.name4=Mi 9
device.name5=Mi9
supported.versions=
supported.patchlevels=
'; } # end properties

# shell variables
block=/dev/block/bootdevice/by-name/boot;
is_slot_device=0;
ramdisk_compression=auto;
patch_vbmeta_flag=auto;
no_block_display=true;


## AnyKernel methods (DO NOT CHANGE)
# import patching functions/variables - see for reference
. tools/ak3-core.sh;

## dtbo
# The cepheus overlay has to match the base dtbs appended to this kernel, so
# the zip carries the LineageOS dtbo built from the same tree, and write_boot
# flashes it. The dtbo on the phone (e.g. from crDroid) is saved first, as
# going back to another kernel needs it again. Without a backup nothing is
# flashed, unless the zip name contains "nobackup".
dtbo_part=/dev/block/bootdevice/by-name/dtbo;
backup_dir=/sdcard/reVeniR;
if [ -f $AKHOME/dtbo.img ]; then
  [ -e $dtbo_part ] || abort "dtbo partition not found. Aborting...";
  cur=$AKHOME/dtbo-current.img;
  dd if=$dtbo_part of=$cur bs=1048576 2>/dev/null || abort "Reading the dtbo partition failed. Aborting...";
  newsize=$(wc -c < $AKHOME/dtbo.img);
  if head -c $newsize $cur | cmp -s - $AKHOME/dtbo.img; then
    ui_print "  • dtbo is already the one of this kernel, no backup needed";
  else
    case "$ZIPFILE" in
      *nobackup*)
        ui_print "  • \"nobackup\" in the zip name: dtbo not saved";
        ;;
      *)
        # /sdcard is only usable when /data is decrypted
        if [ ! -d /sdcard/Android ]; then
          ui_print " ";
          ui_print "  /sdcard is not readable (/data not decrypted?),";
          ui_print "  so the current dtbo cannot be saved.";
          ui_print "  Decrypt /data in recovery, or add \"nobackup\"";
          ui_print "  to the zip name to flash without a backup.";
          abort "Nothing has been flashed. Aborting...";
        fi;
        mkdir -p $backup_dir || abort "Creating $backup_dir failed. Aborting...";
        backup=$backup_dir/dtbo-backup-$(date +%Y%m%d-%H%M%S).img;
        cp -f $cur $backup && cmp -s $cur $backup || abort "Saving the dtbo to $backup failed. Aborting...";
        ui_print "  • Current dtbo saved to $backup";
        ;;
    esac;
  fi;
  rm -f $cur;
fi;

## AnyKernel boot install
dump_boot;

# reVeniR 2.0 has no display overclock; drop a setting left by 1.x
patch_cmdline "msm_drm.framerate_override" "";

write_boot;
## end boot install
