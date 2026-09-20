#!/bin/bash
set -euo pipefail

COSMOS_ENDPOINT="$1"
APP_DIR="/opt/logistics-web"
LOG_FILE="/tmp/vm-setup.log"

exec > >(tee -a "$LOG_FILE") 2>&1
echo "=== Logistics Web setup start: $(date -u --iso-8601=seconds) ==="
echo "COSMOS_ENDPOINT=$COSMOS_ENDPOINT"

if ! command -v dotnet >/dev/null 2>&1 || ! dotnet --list-runtimes 2>/dev/null | grep -q "Microsoft.AspNetCore.App 10\."; then
  echo "Installing .NET 10 ASP.NET Core runtime..."
  curl -fsSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh
  chmod +x /tmp/dotnet-install.sh
  sudo /tmp/dotnet-install.sh --channel 10.0 --runtime aspnetcore --install-dir /usr/share/dotnet
  sudo ln -sf /usr/share/dotnet/dotnet /usr/local/bin/dotnet
fi
dotnet --list-runtimes | grep -E "Microsoft\.(AspNetCore|NETCore)\.App"

sudo mkdir -p "$APP_DIR"
sudo tar -xzf /tmp/logistics-web.tar.gz -C "$APP_DIR"
sudo chown -R azureuser:azureuser "$APP_DIR"

sudo tee /etc/systemd/system/logistics-web.service >/dev/null <<UNIT
[Unit]
Description=Logistics Web (LinuxVmCosmosdb.Web) on .NET 10
After=network-online.target
Wants=network-online.target

[Service]
WorkingDirectory=${APP_DIR}
ExecStart=/usr/local/bin/dotnet ${APP_DIR}/LinuxVmCosmosdb.Web.dll --urls=http://0.0.0.0:8080
Restart=always
RestartSec=5
User=azureuser
Environment=DOTNET_PRINT_TELEMETRY_MESSAGE=false
Environment=ASPNETCORE_ENVIRONMENT=Production
Environment=COSMOS_ENDPOINT=${COSMOS_ENDPOINT}

[Install]
WantedBy=multi-user.target
UNIT

sudo systemctl daemon-reload
sudo systemctl enable logistics-web.service
sudo systemctl restart logistics-web.service
sleep 6
sudo systemctl status logistics-web.service --no-pager | head -25 || true
echo "=== Logistics Web setup end: $(date -u --iso-8601=seconds) ==="
