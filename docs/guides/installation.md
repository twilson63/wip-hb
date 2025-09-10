# Installation Guide

This guide covers installing HBOS (Hyperbeam AO CLI Client) on different platforms.

## Prerequisites

Before installing HBOS, ensure you have:

- **Lua 5.3+** - The Lua runtime
- **Hype Runtime** - The Hype application runtime
- **Node.js** (optional) - For package management and development tools

## Installation Methods

### Method 1: NPM (Recommended)

```bash
npm install -g hbos
```

### Method 2: From Source

```bash
# Clone repository
git clone https://github.com/hyperbeam/hbos.git
cd hbos

# Install dependencies
npm install

# Build and install
npm run build
npm run install
```

### Method 3: Manual Installation

```bash
# Download latest release
curl -L https://github.com/hyperbeam/hbos/releases/latest/download/hbos -o hbos

# Make executable
chmod +x hbos

# Move to PATH
sudo mv hbos /usr/local/bin/
```

## Platform-Specific Instructions

### macOS

```bash
# Using Homebrew (when available)
brew install hbos

# Or using NPM
npm install -g hbos
```

### Linux

```bash
# Ubuntu/Debian
sudo apt-get update
sudo apt-get install lua5.3
npm install -g hbos

# CentOS/RHEL
sudo yum install lua
npm install -g hbos

# Arch Linux
sudo pacman -S lua
npm install -g hbos
```

### Windows

```powershell
# Using NPM (requires Node.js)
npm install -g hbos

# Or download binary from releases
# Extract and add to PATH
```

## Verification

After installation, verify HBOS is working:

```bash
# Check version
hbos version

# Test basic functionality
hbos help
```

## Configuration

HBOS will create a default configuration file at `~/.hbos/config.json` on first run.

You can customize it by editing the file or using environment variables:

```bash
export HBOS_HYPERBEAM_NODE="https://your-node.example.com"
export HBOS_LOG_LEVEL="DEBUG"
```

## Next Steps

- [Quick Start Guide](quickstart.md)
- [Configuration Guide](configuration.md)
- [CLI Reference](../api/cli.md)

## Troubleshooting

### Common Issues

**Error: Command not found**
- Make sure the installation directory is in your PATH
- Try reinstalling with `npm install -g hbos`

**Error: Hype runtime not found**
- Install Hype runtime: `npm install -g hype`
- Or follow Hype installation instructions

**Permission errors**
- Use `sudo` for system-wide installation
- Or install to user directory: `npm install -g --prefix ~/.local hbos`