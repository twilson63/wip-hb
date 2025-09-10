#!/bin/bash

# Install script for HBOS
# Installs the CLI application system-wide

set -e

# Configuration
INSTALL_DIR="/usr/local/bin"
BINARY_NAME="hbos"

echo "Installing HBOS..."

# Check if running as root for system-wide install
if [[ $EUID -eq 0 ]]; then
    INSTALL_DIR="/usr/local/bin"
    echo "Installing system-wide to $INSTALL_DIR"
else
    # User install
    INSTALL_DIR="$HOME/.local/bin"
    mkdir -p "$INSTALL_DIR"
    echo "Installing to user directory: $INSTALL_DIR"
fi

# Check if build exists
if [[ ! -f "dist/hbos" ]]; then
    echo "Build not found. Running build first..."
    ./scripts/build.sh
fi

# Copy binary
echo "Copying binary to $INSTALL_DIR/$BINARY_NAME"
cp dist/hbos "$INSTALL_DIR/$BINARY_NAME"

# Make sure it's executable
chmod +x "$INSTALL_DIR/$BINARY_NAME"

# Create config directory
CONFIG_DIR="$HOME/.hbos"
if [[ ! -d "$CONFIG_DIR" ]]; then
    echo "Creating config directory: $CONFIG_DIR"
    mkdir -p "$CONFIG_DIR"
    
    # Create default config file
    cat > "$CONFIG_DIR/config.json" << EOF
{
  "hyperbeam": {
    "default_node": "https://hyperbeam.ar.io",
    "timeout": 30000
  },
  "ao": {
    "default_scheduler": "TZ69Q3pAWPG39jB3LY8mO-jIDVV9L3clHMD88TGP-4s"
  },
  "wallet": {
    "default_path": "$CONFIG_DIR/wallet.json"
  },
  "logging": {
    "level": "INFO"
  }
}
EOF
    echo "Created default configuration: $CONFIG_DIR/config.json"
fi

echo ""
echo "Installation completed successfully!"
echo ""
echo "Usage:"
echo "  hbos                 # Start interactive mode"
echo "  hbos connect <id>    # Connect to AO process"
echo "  hbos help            # Show help"
echo ""

# Check PATH
if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
    echo "Warning: $INSTALL_DIR is not in your PATH"
    echo "Add this to your shell profile:"
    echo "  export PATH=\"$INSTALL_DIR:\$PATH\""
    echo ""
fi

# Test installation
if command -v hbos &> /dev/null; then
    echo "✓ Installation verified: $(which hbos)"
    echo "Version: $(hbos version 2>/dev/null || echo 'unable to determine')"
else
    echo "✗ Installation verification failed"
    exit 1
fi