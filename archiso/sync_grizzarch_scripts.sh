#!/usr/bin/env bash
# Synchronize installer/provisioning scripts into the archiso profile.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET_DIR="$SCRIPT_DIR/profile/airootfs/root/grizzarch-scripts"

mkdir -p "$TARGET_DIR"

copy_file() {
    local src="$1"
    local dst="$2"
    cp "$src" "$dst"
}

# Source of truth: http/ and ssh/
copy_file "$REPO_ROOT/http/set_up_drives_LVM_on_LUKS.sh" "$TARGET_DIR/set_up_drives_LVM_on_LUKS.sh"
copy_file "$REPO_ROOT/http/arch-install.sh" "$TARGET_DIR/arch-install.sh"
copy_file "$REPO_ROOT/http/configure-arch.sh" "$TARGET_DIR/configure-arch.sh"
copy_file "$REPO_ROOT/http/setup-arch-user.sh" "$TARGET_DIR/setup-arch-user.sh"
copy_file "$REPO_ROOT/http/swap-file-setup.sh" "$TARGET_DIR/swap-file-setup.sh"
copy_file "$REPO_ROOT/http/move_files_to_new_install.sh" "$TARGET_DIR/move_files_to_new_install.sh"
copy_file "$REPO_ROOT/http/mkinitcpio-custom.conf" "$TARGET_DIR/mkinitcpio-custom.conf"
copy_file "$REPO_ROOT/http/linux.preset" "$TARGET_DIR/linux.preset"
copy_file "$REPO_ROOT/http/sfdisk_input.conf" "$TARGET_DIR/sfdisk_input.conf"

copy_file "$REPO_ROOT/ssh/other_packages.sh" "$TARGET_DIR/other_packages.sh"
copy_file "$REPO_ROOT/ssh/create_directories_user.sh" "$TARGET_DIR/create_directories_user.sh"
copy_file "$REPO_ROOT/ssh/create_directories_root.sh" "$TARGET_DIR/create_directories_root.sh"
copy_file "$REPO_ROOT/ssh/download_wallpaper.sh" "$TARGET_DIR/download_wallpaper.sh"
copy_file "$REPO_ROOT/ssh/install_yay.sh" "$TARGET_DIR/install_yay.sh"
copy_file "$REPO_ROOT/ssh/sway_conf" "$TARGET_DIR/sway_conf"
copy_file "$REPO_ROOT/ssh/foot.ini" "$TARGET_DIR/foot.ini"
copy_file "$REPO_ROOT/ssh/i3status_conf_vb" "$TARGET_DIR/i3status_conf_vb"
copy_file "$REPO_ROOT/ssh/i3status_conf_native" "$TARGET_DIR/i3status_conf_native"
copy_file "$REPO_ROOT/ssh/.bash_profile" "$TARGET_DIR/.bash_profile"
copy_file "$REPO_ROOT/ssh/.bash_profile_native" "$TARGET_DIR/.bash_profile_native"
copy_file "$REPO_ROOT/ssh/.bash_profile_virtualbox" "$TARGET_DIR/.bash_profile_virtualbox"
copy_file "$REPO_ROOT/ssh/useradd_conf" "$TARGET_DIR/useradd_conf"

chmod 0755 "$TARGET_DIR"/*.sh
chmod 0644 "$TARGET_DIR"/.bash_profile "$TARGET_DIR"/.bash_profile_native "$TARGET_DIR"/.bash_profile_virtualbox

echo "Synchronized grizzarch scripts into archiso profile."
