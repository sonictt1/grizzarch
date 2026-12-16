#!/usr/bin/env bash

set -euo pipefail

usage() {
	cat <<'EOF'
Usage: set_up_drives_LVM_on_LUKS.sh -p <sfdisk-config> (-P <encryption-pass> | -B <base64-pass>) -g <vg-name> -d <target-device> -r <root-size> [-k <true|false>]

Options:
  -B  Base64-encoded encryption passphrase
  -k  Enable /boot keyfile auto-unlock prep (default: false)
EOF
}

SFD_FP=""
ENPASS=""
ENPASS_B64=""
VOLGROUPNAME=""
TARGETDEVICE=""
ROOTSIZE=""
ENABLE_LUKS_KEYFILE="false"

while getopts "p:P:B:g:d:r:k:" option; do
	case "${option}" in
	p) SFD_FP="${OPTARG}" ;;
	P) ENPASS="${OPTARG}" ;;
	B) ENPASS_B64="${OPTARG}" ;;
	g) VOLGROUPNAME="${OPTARG}" ;;
	d) TARGETDEVICE="${OPTARG}" ;;
	r) ROOTSIZE="${OPTARG}" ;;
	k) ENABLE_LUKS_KEYFILE="${OPTARG}" ;;
	*)
		usage >&2
		exit 1
		;;
	esac
done

if [[ -z "${SFD_FP}" || -z "${VOLGROUPNAME}" || -z "${TARGETDEVICE}" || -z "${ROOTSIZE}" ]]; then
	usage >&2
	exit 1
fi

if [[ -n "${ENPASS_B64}" ]]; then
	if ! ENPASS="$(printf '%s' "${ENPASS_B64}" | base64 --decode)"; then
		echo "Failed to decode base64 encryption passphrase." >&2
		exit 1
	fi
fi

if [[ -z "${ENPASS}" ]]; then
	echo "An encryption passphrase must be provided with -P or -B." >&2
	usage >&2
	exit 1
fi

if [[ ! -f "${SFD_FP}" ]]; then
	echo "Missing partition definition file: ${SFD_FP}" >&2
	exit 1
fi

if [[ ! -b "${TARGETDEVICE}" ]]; then
	echo "Target device does not exist: ${TARGETDEVICE}" >&2
	exit 1
fi

case "${ENABLE_LUKS_KEYFILE}" in
true | false) ;;
*)
	echo "ENABLE_LUKS_KEYFILE must be true or false." >&2
	exit 1
	;;
esac

part_suffix=""
if [[ "${TARGETDEVICE}" =~ (nvme|mmcblk|loop) ]]; then
	part_suffix="p"
fi

BOOT_PARTITION="${TARGETDEVICE}${part_suffix}1"
LUKS_PARTITION="${TARGETDEVICE}${part_suffix}2"

sfdisk "${TARGETDEVICE}" <"${SFD_FP}"

if [[ "${ENABLE_LUKS_KEYFILE}" == "true" ]]; then
	printf '%s' "${ENPASS}" >/root/keyfile
	chown root:root /root/keyfile
	chmod 0400 /root/keyfile
	cryptsetup -q --key-file /root/keyfile luksFormat "${LUKS_PARTITION}"
	cryptsetup -q --key-file /root/keyfile open "${LUKS_PARTITION}" cryptlvm
else
	printf '%s' "${ENPASS}" | cryptsetup -q luksFormat "${LUKS_PARTITION}" -
	printf '%s' "${ENPASS}" | cryptsetup -q open "${LUKS_PARTITION}" cryptlvm -
fi

pvcreate /dev/mapper/cryptlvm
vgcreate "${VOLGROUPNAME}" /dev/mapper/cryptlvm
lvcreate -L "${ROOTSIZE}" "${VOLGROUPNAME}" -n root
lvcreate -l 100%FREE "${VOLGROUPNAME}" -n home

mkfs.ext4 "/dev/${VOLGROUPNAME}/root"
mkfs.ext4 "/dev/${VOLGROUPNAME}/home"

mount "/dev/${VOLGROUPNAME}/root" /mnt
mkdir -p /mnt/home
mount "/dev/${VOLGROUPNAME}/home" /mnt/home

mkdir -p /mnt/boot
mkfs.fat -F32 "${BOOT_PARTITION}"
mount "${BOOT_PARTITION}" /mnt/boot

if [[ "${ENABLE_LUKS_KEYFILE}" == "true" ]]; then
	cp /root/keyfile /mnt/keyfile
fi

if [[ -d /mnt/lost+found ]]; then
	rm -rf /mnt/lost+found
fi
