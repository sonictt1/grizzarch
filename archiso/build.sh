#!/usr/bin/env bash
# Build script for grizzarch archiso variants.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROFILE_DIR="$SCRIPT_DIR/profile"
WORK_ROOT="$SCRIPT_DIR/work"
OUT_ROOT="$SCRIPT_DIR/out"
RELENG_PROFILE_DIR="/usr/share/archiso/configs/releng"

variants=()

usage() {
	cat <<'EOF'
Usage: build.sh [--variant native|virtualbox] [--all]

Options:
  --variant <name>  Build a single variant (native or virtualbox). Can be used multiple times.
  --all             Build both native and virtualbox variants.
EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
	--variant)
		if [[ $# -lt 2 ]]; then
			echo "Missing value for --variant" >&2
			exit 1
		fi
		case "$2" in
		native | virtualbox) variants+=("$2") ;;
		*)
			echo "Unsupported variant: $2" >&2
			exit 1
			;;
		esac
		shift 2
		;;
	--all)
		variants=("native" "virtualbox")
		shift
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		echo "Unknown argument: $1" >&2
		usage >&2
		exit 1
		;;
	esac
done

if [[ ${#variants[@]} -eq 0 ]]; then
	variants=("native")
fi

if [ ! -f /etc/arch-release ]; then
	echo "Error: this script must run on Arch Linux" >&2
	exit 1
fi

if ! command -v mkarchiso >/dev/null 2>&1; then
	echo "Error: archiso is not installed. Run: sudo pacman -S --needed archiso" >&2
	exit 1
fi

if ! command -v grub-install >/dev/null 2>&1; then
	echo "Error: grub is not installed. Run: sudo pacman -S --needed grub" >&2
	exit 1
fi

if ! pacman -Q syslinux >/dev/null 2>&1; then
	echo "Error: syslinux is not installed. Run: sudo pacman -S --needed syslinux" >&2
	exit 1
fi

if [ "$EUID" -ne 0 ]; then
	echo "Error: this script must run as root (use sudo)." >&2
	exit 1
fi

"$SCRIPT_DIR/sync_grizzarch_scripts.sh"

for boot_asset in syslinux grub efiboot; do
	if [ ! -d "$RELENG_PROFILE_DIR/$boot_asset" ]; then
		echo "Error: missing archiso releng asset: $RELENG_PROFILE_DIR/$boot_asset" >&2
		exit 1
	fi

	rm -rf "${PROFILE_DIR:?}/${boot_asset}"
	cp -a "$RELENG_PROFILE_DIR/$boot_asset" "$PROFILE_DIR/$boot_asset"
done

for variant in "${variants[@]}"; do
	work_dir="$WORK_ROOT/$variant"
	out_dir="$OUT_ROOT/$variant"

	rm -rf "$work_dir"
	rm -rf "$out_dir"
	mkdir -p "$work_dir"
	mkdir -p "$out_dir"

	echo "==> Building ${variant} ISO..."
	GRIZZARCH_VARIANT="$variant" mkarchiso -v -w "$work_dir" -o "$out_dir" "$PROFILE_DIR"

	shopt -s nullglob
	iso_candidates=("$out_dir"/grizzarch-"$variant"-*.iso)
	shopt -u nullglob
	if [[ ${#iso_candidates[@]} -eq 0 ]]; then
		echo "Build finished but no ISO was found for variant: ${variant}" >&2
		exit 1
	fi
	iso_path="${iso_candidates[0]}"

	sha_file="${iso_path}.sha256"
	(
		cd "$out_dir"
		sha256sum "$(basename "$iso_path")" >"$(basename "$sha_file")"
	)
	echo "Built: $iso_path"
	echo "SHA256: $sha_file"
done

echo "All requested variants built successfully."
