#!/usr/bin/env bash
# Post-installation script for grizzarch archinstall

set -euo pipefail

TARGET_USER="${1:-}"
TARGET_MOUNT="${2:-/mnt}"
TARGET_VARIANT="${3:-native}"

if [[ -z "${TARGET_USER}" ]]; then
    echo "Usage: grizzarch-post-install.sh <target-user> [target-mount] [native|virtualbox]" >&2
    exit 1
fi

if [[ ! -d "${TARGET_MOUNT}" ]]; then
    echo "Target mount path does not exist: ${TARGET_MOUNT}" >&2
    exit 1
fi

if [[ "${TARGET_VARIANT}" != "native" && "${TARGET_VARIANT}" != "virtualbox" ]]; then
    echo "Unsupported variant: ${TARGET_VARIANT}" >&2
    exit 1
fi

echo "==> Applying grizzarch post-install configuration (${TARGET_VARIANT})..."

mkdir -p "${TARGET_MOUNT}/home/${TARGET_USER}/.config/sway"
mkdir -p "${TARGET_MOUNT}/home/${TARGET_USER}/.config/foot"
mkdir -p "${TARGET_MOUNT}/home/${TARGET_USER}/.config/i3status"
mkdir -p "${TARGET_MOUNT}/home/${TARGET_USER}/.config/wallpapers"

cp /root/grizzarch-scripts/sway_conf "${TARGET_MOUNT}/home/${TARGET_USER}/.config/sway/config"
cp /root/grizzarch-scripts/foot.ini "${TARGET_MOUNT}/home/${TARGET_USER}/.config/foot/foot.ini"

if [[ "${TARGET_VARIANT}" == "virtualbox" ]]; then
    cp /root/grizzarch-scripts/i3status_conf_vb "${TARGET_MOUNT}/home/${TARGET_USER}/.config/i3status/config"
    cp /root/grizzarch-scripts/.bash_profile_virtualbox "${TARGET_MOUNT}/home/${TARGET_USER}/.bash_profile"
else
    cp /root/grizzarch-scripts/i3status_conf_native "${TARGET_MOUNT}/home/${TARGET_USER}/.config/i3status/config"
    cp /root/grizzarch-scripts/.bash_profile_native "${TARGET_MOUNT}/home/${TARGET_USER}/.bash_profile"
fi

mkdir -p "${TARGET_MOUNT}/etc/skel_grizzarch/.config"
cp -a "${TARGET_MOUNT}/home/${TARGET_USER}/.config" "${TARGET_MOUNT}/etc/skel_grizzarch/"
cp "${TARGET_MOUNT}/home/${TARGET_USER}/.bash_profile" "${TARGET_MOUNT}/etc/skel_grizzarch/"

cp /root/grizzarch-scripts/useradd_conf "${TARGET_MOUNT}/etc/default/useradd"
arch-chroot "${TARGET_MOUNT}" chown -R "${TARGET_USER}:${TARGET_USER}" "/home/${TARGET_USER}"

echo "==> Grizzarch configuration complete."
