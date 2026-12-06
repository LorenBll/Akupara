#!/bin/bash

# Set up Akupara on macOS or Linux.

set -euo pipefail

cd "$(dirname "$0")/.." || exit 1

# Check Python 3.10+.
if ! command -v python3 &>/dev/null; then
  echo "ERROR: Python 3 not found."
  echo "Install Python 3.10+:"
  echo "  macOS: brew install python3"
  echo "  Debian/Ubuntu: sudo apt install python3 python3-venv python3-pip"
  echo "  Fedora: sudo dnf install python3"
  exit 1
fi

PYTHON_VERSION=$(python3 --version 2>&1 | awk '{print $2}')
MAJOR=$(echo "$PYTHON_VERSION" | cut -d. -f1)
MINOR=$(echo "$PYTHON_VERSION" | cut -d. -f2)

if [ "$MAJOR" -lt 3 ] || { [ "$MAJOR" -eq 3 ] && [ "$MINOR" -lt 10 ]; }; then
  echo "ERROR: Python 3.10+ required; found $PYTHON_VERSION"
  exit 1
fi

echo "Python $PYTHON_VERSION detected."

# Virtual environment.
if [ -d ".venv" ]; then
  read -p "Virtual environment exists. Recreate? (y/N): " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf .venv
  fi
fi

if [ ! -d ".venv" ]; then
  python3 -m venv .venv || { echo "ERROR: Failed to create virtual environment."; exit 1; }
fi

source .venv/bin/activate

# Install dependencies.
python -m pip install --quiet --upgrade pip
python -m pip install --quiet -r requirements.txt || { echo "ERROR: Failed to install dependencies."; exit 1; }
echo "Dependencies installed."

# Create .env from template if missing.
if [ ! -f ".env" ]; then
  if [ -f ".env.example" ]; then
    cp ".env.example" ".env"
    echo "Created .env from .env.example."
  else
    echo "WARNING: .env.example not found; .env was not created."
  fi
else
  echo ".env already exists."
fi

# Check configuration.
if [ ! -f "resources/configuration.json" ]; then
  echo "WARNING: Create resources/configuration.json before running Akupara."
fi

# Each setup run starts a new installation: forget the previous one so the next
# start mints its own password pepper. Every USERS entry from the previous
# installation must then be regenerated with scripts/generate-password-hash.js.
if [ -f "resources/installation.json" ]; then
  rm -f resources/installation.json
  echo "Previous installation marker removed; this installation will have a new password pepper."
fi

echo ""
echo "Setup complete."
echo ""
echo "Next: chmod +x scripts/run.sh && ./scripts/run.sh"
echo ""
echo "For auto-start:"
if [[ "$OSTYPE" == "darwin"* ]]; then
  echo "  macOS: Edit deployment/com.service.plist, copy to ~/Library/LaunchAgents/."
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
  echo "  Linux: Edit deployment/service.service, copy to /etc/systemd/system/."
fi
