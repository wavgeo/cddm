#!/bin/bash
set -e

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$DIR"

echo "=========================================================="
echo "          CDDM Live - Automated Linux Installer           "
echo "=========================================================="

# 1. Detect or Configure Institutional Proxy
PROXY_URL=""
if [ -n "$http_proxy" ] || [ -n "$HTTP_PROXY" ]; then
    DETECTED_PROXY="${http_proxy:-$HTTP_PROXY}"
    echo "Detected system proxy: $DETECTED_PROXY"
    read -p "Use this proxy for CDDM? [Y/n]: " USE_SYS_PROXY
    if [[ ! "$USE_SYS_PROXY" =~ ^[Nn] ]]; then
        echo "$DETECTED_PROXY" > proxy.conf
        PROXY_URL="$DETECTED_PROXY"
        echo "✓ Saved proxy configuration."
    fi
elif [ -f "proxy.conf" ]; then
    RAW_PROXY="$(head -n 1 proxy.conf | tr -d '[:space:]')"
    if [ -n "$RAW_PROXY" ] && [ "$RAW_PROXY" != "DIRECT" ]; then
        PROXY_URL="$RAW_PROXY"
        echo "Using proxy from proxy.conf: $PROXY_URL"
    fi
else
    echo "No proxy configuration detected."
    read -p "Are you behind an institutional proxy (e.g., corporate or university network)? [y/N]: " IS_INST
    if [[ "$IS_INST" =~ ^[Yy] ]]; then
        read -p "Enter proxy URL (e.g., http://proxy.example.com:3128): " USER_PROXY
        if [ -n "$USER_PROXY" ]; then
            echo "$USER_PROXY" > proxy.conf
            PROXY_URL="$USER_PROXY"
            echo "✓ Saved proxy configuration."
        fi
    else
        echo "DIRECT" > proxy.conf
    fi
fi

# Build pip proxy flag if needed
PIP_ARGS=()
if [ -n "$PROXY_URL" ]; then
    PIP_ARGS+=(--proxy "$PROXY_URL")
    export HTTP_PROXY="$PROXY_URL"
    export HTTPS_PROXY="$PROXY_URL"
    export http_proxy="$PROXY_URL"
    export https_proxy="$PROXY_URL"
fi

# 2. Setup Virtual Environment
if [ ! -x "venv/bin/python" ]; then
    echo "Creating virtual environment..."
    if ! python3 -m venv venv; then
        echo ""
        echo "[ERROR] Failed to create virtual environment."
        echo "On Ubuntu/Debian, install python3-venv first:"
        echo "  sudo apt update && sudo apt install -y python3-venv python3-pip"
        exit 1
    fi
fi

echo "Installing/verifying dependencies (PySide6, requests, certifi)..."
venv/bin/pip install "${PIP_ARGS[@]}" --upgrade pip || echo "[WARN] Could not upgrade pip; continuing with existing version..."
venv/bin/pip install "${PIP_ARGS[@]}" -r requirements.txt
echo "✓ Python environment ready."

# 3. Create Desktop Launcher with exact dynamic paths
DESKTOP_DIR="$HOME/.local/share/applications"
mkdir -p "$DESKTOP_DIR"

cat << DESKTOP_EOF > "$DESKTOP_DIR/cddm.desktop"
[Desktop Entry]
Version=1.1
Type=Application
Name=CDDM Live v1.1
GenericName=GNSS CDDIS Monitor
Comment=NASA CDDIS GNSS Station Upload Availability Monitor
Exec=$DIR/run_cddm.sh
Path=$DIR
Icon=$DIR/program/cddis_icon.png
Terminal=false
Categories=Science;Geology;Engineering;
StartupNotify=true
StartupWMClass=cddm
DESKTOP_EOF

chmod +x "$DESKTOP_DIR/cddm.desktop"
chmod +x run_cddm.sh
update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true
echo "✓ Application shortcut added to App Menu."

echo "=========================================================="
echo " [SUCCESS] CDDM Live installation completed!"
echo " Launch it from your App Menu or by running ./run_cddm.sh"
echo "=========================================================="
