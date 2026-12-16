#!/usr/bin/env bash

set -euo pipefail

usage() {
	cat <<'EOF'
Usage: configure-arch.sh -c <country> -r <region> -h <hostname> -g <vg-name> -m <mkinitcpio-conf> [-d <target-device>] [-k <true|false>]

Options:
  -d  Target device path (default: /dev/sda)
  -k  Enable /boot keyfile auto-unlock (default: false)
EOF
}

COUNTRY=""
REGION=""
HOSTNAME=""
VOLGRPNAME=""
MKINITCPIOCONFNAME=""
TARGETDEVICE="/dev/sda"
ENABLE_LUKS_KEYFILE="false"

while getopts "c:r:h:g:m:d:k:" option; do
	case "${option}" in
	c) COUNTRY="${OPTARG}" ;;
	r) REGION="${OPTARG}" ;;
	h) HOSTNAME="${OPTARG}" ;;
	g) VOLGRPNAME="${OPTARG}" ;;
	m) MKINITCPIOCONFNAME="${OPTARG}" ;;
	d) TARGETDEVICE="${OPTARG}" ;;
	k) ENABLE_LUKS_KEYFILE="${OPTARG}" ;;
	*)
		usage >&2
		exit 1
		;;
	esac
done

if [[ -z "${COUNTRY}" || -z "${REGION}" || -z "${HOSTNAME}" || -z "${VOLGRPNAME}" || -z "${MKINITCPIOCONFNAME}" ]]; then
	usage >&2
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

LUKS_PARTITION="${TARGETDEVICE}${part_suffix}2"

pacman -Syu --noconfirm

ln -sf "/usr/share/zoneinfo/${COUNTRY}/${REGION}" /etc/localtime
hwclock --systohc

if ! grep -Eq '^en_US\.UTF-8 UTF-8$' /etc/locale.gen; then
	echo "en_US.UTF-8 UTF-8" >>/etc/locale.gen
fi
printf 'LANG="en_US.UTF-8"\n' >/etc/locale.conf
locale-gen

printf '%s\n' "${HOSTNAME}" >/etc/hostname
cat >/etc/hosts <<EOF
127.0.0.1 localhost
::1 localhost
127.0.0.1 ${HOSTNAME}.localdomain ${HOSTNAME}
EOF

NETDEVNAME=""
for interface in /sys/class/net/*; do
	if [[ "${interface##*/}" != "lo" ]]; then
		NETDEVNAME="${interface##*/}"
		break
	fi
done
if [[ -z "${NETDEVNAME}" ]]; then
	echo "Unable to detect network interface." >&2
	exit 1
fi

systemctl enable systemd-networkd
systemctl enable systemd-resolved

cat >/etc/systemd/network/default-wired.network <<EOF
[Match]
Name=${NETDEVNAME}

[Network]
DHCP=yes
EOF

LUKS_UUID="$(blkid -s UUID -o value "${LUKS_PARTITION}")"
if [[ -z "${LUKS_UUID}" ]]; then
	echo "Unable to determine LUKS UUID from ${LUKS_PARTITION}" >&2
	exit 1
fi

LUKSNAME="rd.luks.name=${LUKS_UUID}=cryptlvm"
LUKSOPTIONS="rd.luks.options=${LUKS_UUID}=options"
LUKSROOTFS="root=/dev/${VOLGRPNAME}/root"
GRUB_LINUX_CMDLINE="${LUKSNAME} ${LUKSOPTIONS} ${LUKSROOTFS}"

if [[ "${ENABLE_LUKS_KEYFILE}" == "true" ]]; then
	if [[ ! -f /keyfile ]]; then
		echo "Missing /keyfile for keyfile-enabled install path." >&2
		exit 1
	fi
	mv /keyfile /boot/keyfile
	chmod 0400 /boot/keyfile
	GRUB_LINUX_CMDLINE="${GRUB_LINUX_CMDLINE} rd.luks.key=${LUKS_UUID}=/boot/keyfile"
fi

grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB --removable
if grep -q '^GRUB_CMDLINE_LINUX_DEFAULT=' /etc/default/grub; then
	sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"${GRUB_LINUX_CMDLINE}\"|" /etc/default/grub
else
	echo "GRUB_CMDLINE_LINUX_DEFAULT=\"${GRUB_LINUX_CMDLINE}\"" >>/etc/default/grub
fi
grub-mkconfig -o /boot/grub/grub.cfg

touch /etc/vconsole.conf
KERNELVER="$(uname -r)"
if [[ "${ENABLE_LUKS_KEYFILE}" == "true" ]]; then
	if grep -q '^FILES=' "/etc/${MKINITCPIOCONFNAME}"; then
		sed -i 's|^FILES=.*|FILES=(/boot/keyfile)|' "/etc/${MKINITCPIOCONFNAME}"
	else
		echo 'FILES=(/boot/keyfile)' >>"/etc/${MKINITCPIOCONFNAME}"
	fi
else
	if grep -q '^FILES=' "/etc/${MKINITCPIOCONFNAME}"; then
		sed -i 's|^FILES=.*|FILES=()|' "/etc/${MKINITCPIOCONFNAME}"
	else
		echo 'FILES=()' >>"/etc/${MKINITCPIOCONFNAME}"
	fi
fi
mkinitcpio -c "/etc/${MKINITCPIOCONFNAME}" -k "${KERNELVER}" -g /boot/initramfs-linux.img
