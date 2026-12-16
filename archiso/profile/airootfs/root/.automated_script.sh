#!/usr/bin/env bash
# Automated startup script for Grizzarch live environment

set -euo pipefail

echo "╔══════════════════════════════════════════════════════════════╗"
echo "║                    Welcome to Grizzarch                     ║"
echo "║        Secure-by-default Arch Linux install media          ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo ""
echo "Recommended installation commands:"
echo ""
echo "  1. grizzarch-install --variant native"
echo "  2. grizzarch-install --variant virtualbox"
echo ""
echo "Alternative (manual archinstall invocation):"
echo "  archinstall --config /root/grizzarch-native.json --creds /root/grizzarch-creds.json"
echo ""
echo "Important:"
echo "  - No default passwords are shipped."
echo "  - Fill /root/grizzarch-creds.json (or use grizzarch-install prompts) before automated install."
echo "  - The default secure profile does not use /boot keyfile auto-unlock."
echo ""
