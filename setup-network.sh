#!/usr/bin/env bash
# Palworld server network setup for WSL2
# Run with: sudo bash setup-network.sh

set -e

GAME_PORT=8211
RCON_PORT=25576        # host-side port (container's internal RCON port 25575 is remapped
                        # to avoid a Windows/Hyper-V reserved port range under WSL2)

echo "=== Palworld Network Setup (WSL2) ==="

# --- 1. UFW (if present) ---
if command -v ufw &>/dev/null; then
  echo "[UFW] Opening ports..."
  ufw allow ${GAME_PORT}/udp comment "Palworld game"
  ufw allow ${RCON_PORT}/tcp comment "Palworld RCON"
  ufw reload
  echo "[UFW] Done."
else
  echo "[UFW] Not installed — skipping."
fi

# --- 2. iptables fallback ---
# Docker manages its own iptables rules for published ports, so this is
# usually not needed. Uncomment if connections are still blocked.
# iptables -I INPUT -p udp --dport ${GAME_PORT} -j ACCEPT
# iptables -I INPUT -p tcp --dport ${RCON_PORT} -j ACCEPT

# --- 3. Print WSL2 IP for the Windows portproxy step ---
WSL_IP=$(hostname -I | awk '{print $1}')
echo ""
echo "=== WSL2 IP: ${WSL_IP} ==="
echo ""
echo "To allow external players, run these commands in an ADMIN PowerShell on Windows:"
echo ""
echo "  # Forward Windows ports to WSL2"
echo "  netsh interface portproxy add v4tov4 listenport=${GAME_PORT} listenaddress=0.0.0.0 connectport=${GAME_PORT} connectaddress=${WSL_IP} protocol=udp"
echo "  netsh interface portproxy add v4tov4 listenport=${RCON_PORT} listenaddress=0.0.0.0 connectport=${RCON_PORT} connectaddress=${WSL_IP}"
echo ""
echo "  # Windows Firewall inbound rules"
echo "  New-NetFirewallRule -DisplayName 'Palworld Game' -Direction Inbound -Protocol UDP -LocalPort ${GAME_PORT} -Action Allow"
echo "  New-NetFirewallRule -DisplayName 'Palworld RCON' -Direction Inbound -Protocol TCP -LocalPort ${RCON_PORT} -Action Allow"
echo ""
echo "NOTE: WSL2 gets a new IP on each boot. Re-run this script after rebooting Windows"
echo "      to refresh the portproxy entry, or use the static-ip workaround in the README."
echo ""
echo "After forwarding is set up, share your Windows machine's PUBLIC IP with players."
echo "They connect to: <your-public-ip>:${GAME_PORT}"
