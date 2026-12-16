#!/usr/bin/env bash

set -euo pipefail

usage() {
    cat <<'EOF'
Usage: setup-arch-user.sh -u <username> -p <password> [-s <ssh-port>] [-a <true|false>]

Options:
  -u  Username to create
  -p  Initial password for the user
  -s  SSH port (default: 22)
  -a  Allow SSH password authentication (default: false)
EOF
}

SSHPORT="22"
ALLOW_SSH_PASSWORD_AUTH="false"
USERNAME=""
STARTPASS=""

while getopts "u:p:s:a:h" option; do
    case "${option}" in
        u) USERNAME="${OPTARG}" ;;
        p) STARTPASS="${OPTARG}" ;;
        s) SSHPORT="${OPTARG}" ;;
        a) ALLOW_SSH_PASSWORD_AUTH="${OPTARG}" ;;
        h)
            usage
            exit 0
            ;;
        *)
            usage >&2
            exit 1
            ;;
    esac
done

if [[ -z "${USERNAME}" || -z "${STARTPASS}" ]]; then
    usage >&2
    exit 1
fi

if ! [[ "${SSHPORT}" =~ ^[0-9]+$ ]] || ((SSHPORT < 1 || SSHPORT > 65535)); then
    echo "Invalid SSH port: ${SSHPORT}" >&2
    exit 1
fi

case "${ALLOW_SSH_PASSWORD_AUTH}" in
    true|false) ;;
    *)
        echo "ALLOW_SSH_PASSWORD_AUTH must be true or false." >&2
        exit 1
        ;;
esac

if ! id -u "${USERNAME}" >/dev/null 2>&1; then
    useradd -m -G wheel "${USERNAME}"
fi

echo "${USERNAME}:${STARTPASS}" | chpasswd

sudoers_file="/etc/sudoers.d/10-${USERNAME}"
printf '%s ALL=(ALL:ALL) ALL\n' "${USERNAME}" > "${sudoers_file}"
chmod 0440 "${sudoers_file}"
visudo -cf "${sudoers_file}"

mkdir -p /etc/ssh/sshd_config.d
sshd_dropin="/etc/ssh/sshd_config.d/10-grizzarch.conf"
{
    printf 'Port %s\n' "${SSHPORT}"
    printf 'AllowUsers %s\n' "${USERNAME}"
    printf 'PermitRootLogin no\n'
    printf 'AllowAgentForwarding no\n'
    printf 'X11Forwarding no\n'
    if [[ "${ALLOW_SSH_PASSWORD_AUTH}" == "true" ]]; then
        printf 'PasswordAuthentication yes\n'
    else
        printf 'PasswordAuthentication no\n'
    fi
} > "${sshd_dropin}"

systemctl enable sshd
