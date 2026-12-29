### AnyKernel3 Ramdisk Mod Script
## osm0sis @ xda-developers

### AnyKernel setup
# global properties
properties() { '
kernel.string=Nova Kernel by dre698
do.devicecheck=1
do.modules=0
do.systemless=1
do.cleanup=1
do.cleanuponabort=0
device.name1=miatoll
device.name2=curtana
device.name3=joyeuse
device.name4=excalibur
device.name5=gram
device.name6=curtana_in_rf
supported.versions=
supported.patchlevels=
supported.vendorpatchlevels=
'; } # end properties


# boot shell variables
BLOCK=boot
IS_SLOT_DEVICE=0
RAMDISK_COMPRESSION=auto;
PATCH_VBMETA_FLAG=auto;
NOVA_FLAVOR=NadekoSU

# import functions/variables and setup patching - see for reference (DO NOT REMOVE)
. tools/ak3-core.sh;

ui_print " ";
ui_print "  Project    : Nova Kernel";
ui_print "  Device     : miatoll (AOSP 4.14 OSS)";
ui_print "  Kernel     : Linux 4.14.357 (5.15.207)";
ui_print "  Root       : NadekoSU + SUSFS";
ui_print "  Maintainer : dre698";
ui_print "  ─────────────────────────────────";
ui_print " ";

## AnyKernel install

split_boot || abort "split_boot failed";
ui_print "  • Unpacking boot image ......... OK";

if [ "$NOVA_FLAVOR" = "NadekoSU" ] && [ -f "$SPLITIMG/ramdisk.cpio" ]; then
	_mb="";
	[ -x "$BIN/magiskboot" ] && _mb="$BIN/magiskboot";
	[ -z "$_mb" ] && command -v magiskboot >/dev/null 2>&1 && _mb="magiskboot";
	if [ -n "$_mb" ]; then
		"$_mb" cpio "$SPLITIMG/ramdisk.cpio" test >/dev/null 2>&1;
		_mb_rc=$?;
		if [ "$_mb_rc" -eq 1 ]; then
			abort "Magisk detected in boot ramdisk (rc=1)! Flashing Nova Kernel NadekoSU over Magisk causes a dual-root bootloop. Restore stock boot.img first, or flash Nova Kernel Vanilla (Non-KSU).";
		elif [ "$_mb_rc" -ne 0 ]; then
			abort "Unsupported/legacy ramdisk root or non-stock ramdisk detected (magiskboot cpio test rc=${_mb_rc})! Flashing Nova Kernel NadekoSU over a patched ramdisk causes a dual-root bootloop. Restore stock boot.img first, or flash Nova Kernel Vanilla (Non-KSU).";
		fi;
	fi;
fi;

_prev_kver="";
_is_prev_nova=0;
if [ -f "$SPLITIMG/kernel" ]; then
	if command -v strings >/dev/null 2>&1; then
		_prev_kver="$(strings "$SPLITIMG/kernel" 2>/dev/null | grep -m1 -E 'Linux version [0-9]+\.[0-9]+' || true)";
		if [ -z "$_prev_kver" ] && command -v gzip >/dev/null 2>&1; then
			_prev_kver="$(gzip -dc "$SPLITIMG/kernel" 2>/dev/null | strings 2>/dev/null | grep -m1 -E 'Linux version [0-9]+\.[0-9]+' || true)";
		fi;
	elif command -v grep >/dev/null 2>&1; then
		_prev_kver="$(grep -a -m1 -E 'Linux version [0-9]+\.[0-9]+' "$SPLITIMG/kernel" 2>/dev/null || true)";
		if [ -z "$_prev_kver" ] && command -v gzip >/dev/null 2>&1; then
			_prev_kver="$(gzip -dc "$SPLITIMG/kernel" 2>/dev/null | grep -a -m1 -E 'Linux version [0-9]+\.[0-9]+' || true)";
		fi;
	fi;
	case "$_prev_kver" in
		*"-Nova"*|*"-Flow-"*) _is_prev_nova=1 ;;
	esac;
fi;

if [ ! -f "$AKHOME/dtb" ] && [ ! -f "$AKHOME/dtb.img" ] && [ -n "$_prev_kver" ]; then
	case "$_prev_kver" in
		*"-Nova-1."* | *"-Nova-2.0"* | *"-Nova-2.1"* | *"-Nova-2.5-beta"* | *"-Nova-2.5-rc1 "* | *"-Nova-2.5-rc1-"* | *"-Nova-2.5-rc1")
			ui_print " ";
			ui_print "  [!] WARNING: Upgrading from pre-Zero-DTB Nova Kernel!";
			ui_print "      Current boot.img likely holds stale Flow 2.0 DTB";
			ui_print "      instead of your ROM's stock DTB.";
			if [ -s /sdcard/backup_boot_pre_nova.img ]; then
				ui_print "      Recommended: restore stock boot.img (or";
				ui_print "      /sdcard/backup_boot_pre_nova.img), then reflash.";
			else
				ui_print "      Recommended: restore your ROM's stock boot.img";
				ui_print "      first, then reflash Nova Kernel.";
			fi;
			ui_print " ";
			;;
	esac;
fi;

BACKUP_OK=0
BACKUP_PRESERVED=0
BACKUP_SKIPPED_NOVA=0
if mountpoint -q /data; then
	BOOT_DEV="/dev/block/bootdevice/by-name/boot";
	[ -e "$BOOT_DEV" ] || BOOT_DEV="/dev/block/by-name/boot";
	if [ ! -f /sdcard/backup_boot_pre_nova.img ] || [ ! -s /sdcard/backup_boot_pre_nova.img ]; then
		if [ "$_is_prev_nova" = "1" ]; then
			BACKUP_SKIPPED_NOVA=1;
		elif [ -e "$BOOT_DEV" ] && dd if="$BOOT_DEV" of=/sdcard/backup_boot_pre_nova.img.tmp bs=1048576 >/dev/null 2>&1 && [ -s /sdcard/backup_boot_pre_nova.img.tmp ] && mv -f /sdcard/backup_boot_pre_nova.img.tmp /sdcard/backup_boot_pre_nova.img >/dev/null 2>&1; then
			sync;
			BACKUP_OK=1;
		else
			rm -f /sdcard/backup_boot_pre_nova.img.tmp >/dev/null 2>&1;
		fi;
	else
		BACKUP_OK=1;
		BACKUP_PRESERVED=1;
	fi;
	if [ "$BACKUP_OK" = "1" ] && [ -f "$AKHOME/dtbo.img" ] && { [ ! -f /sdcard/backup_dtbo_pre_nova.img ] || [ ! -s /sdcard/backup_dtbo_pre_nova.img ]; }; then
		DTBO_DEV="/dev/block/bootdevice/by-name/dtbo";
		[ -e "$DTBO_DEV" ] || DTBO_DEV="/dev/block/by-name/dtbo";
		if [ -e "$DTBO_DEV" ] && dd if="$DTBO_DEV" of=/sdcard/backup_dtbo_pre_nova.img.tmp bs=1048576 >/dev/null 2>&1 && [ -s /sdcard/backup_dtbo_pre_nova.img.tmp ] && mv -f /sdcard/backup_dtbo_pre_nova.img.tmp /sdcard/backup_dtbo_pre_nova.img >/dev/null 2>&1; then
			sync;
		else
			rm -f /sdcard/backup_dtbo_pre_nova.img.tmp >/dev/null 2>&1;
			BACKUP_OK=0;
		fi;
	fi;
	if [ "$BACKUP_PRESERVED" = "1" ] && [ "$BACKUP_OK" = "1" ]; then
		ui_print "  • Preserving existing pre-Nova backup .. OK";
	elif [ "$BACKUP_OK" = "1" ]; then
		ui_print "  • Backing up pre-Nova image .. OK";
	elif [ "$BACKUP_SKIPPED_NOVA" = "1" ]; then
		ui_print "  • Current boot is already Nova Kernel; skipped pre-Nova backup";
	else
		ui_print "  [!] Pre-Nova backup failed; proceeding...";
	fi;
else
	ui_print "  • /data not mounted; skipped /sdcard backup";
fi;

flash_boot || abort "flash_boot failed";
sync;
ui_print "  • Flashing kernel (Image.gz) ... OK";

if [ -f "$AKHOME/dtbo.img" ]; then
	flash_generic dtbo || abort "flash_dtbo failed";
	sync;
	ui_print "  • Flashing dtbo ................ OK";
else
	ui_print "  • Preserving ROM dtb & dtbo .... OK";
fi;

ui_print " ";
ui_print "  ─────────────────────────────────";
if [ "$BACKUP_OK" = "1" ]; then
	ui_print "  Done. Backup saved in /sdcard.";
else
	ui_print "  Done.";
fi;
ui_print " ";

## end install
