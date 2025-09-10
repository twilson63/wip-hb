# HBOS Installation Guide

This guide covers all installation methods for the Hyperbeam AO CLI Client (HBOS).

## Quick Installation

### Unix Systems (Linux, macOS)

```bash
# Quick install (recommended)
curl -sSL https://install.hbos.dev | bash

# Or download and run manually
curl -sSL https://github.com/hyperbeam/hbos/releases/latest/download/install-unix.sh | bash
```

### Windows

```powershell
# Quick install (PowerShell as Administrator)
iwr -useb https://install.hbos.dev/windows | iex

# Or download and run manually
iwr -useb https://github.com/hyperbeam/hbos/releases/latest/download/install-windows.ps1 | iex
```

## Installation Methods

### 1. Binary Releases (Recommended)

Download pre-built binaries from [GitHub Releases](https://github.com/hyperbeam/hbos/releases):

#### Linux

```bash
# x64
wget https://github.com/hyperbeam/hbos/releases/latest/download/hbos-v0.1.0-linux-x64.tar.gz
tar -xzf hbos-v0.1.0-linux-x64.tar.gz
cd hbos-v0.1.0-linux-x64
./install.sh

# ARM64
wget https://github.com/hyperbeam/hbos/releases/latest/download/hbos-v0.1.0-linux-arm64.tar.gz
tar -xzf hbos-v0.1.0-linux-arm64.tar.gz
cd hbos-v0.1.0-linux-arm64
./install.sh
```

#### macOS

```bash
# Intel Macs
wget https://github.com/hyperbeam/hbos/releases/latest/download/hbos-v0.1.0-darwin-x64.tar.gz
tar -xzf hbos-v0.1.0-darwin-x64.tar.gz
cd hbos-v0.1.0-darwin-x64
./install.sh

# Apple Silicon Macs
wget https://github.com/hyperbeam/hbos/releases/latest/download/hbos-v0.1.0-darwin-arm64.tar.gz
tar -xzf hbos-v0.1.0-darwin-arm64.tar.gz
cd hbos-v0.1.0-darwin-arm64
./install.sh
```

#### Windows

```powershell
# Download and extract
Invoke-WebRequest -Uri "https://github.com/hyperbeam/hbos/releases/latest/download/hbos-v0.1.0-windows-x64.zip" -OutFile "hbos.zip"
Expand-Archive -Path "hbos.zip" -DestinationPath "hbos"
cd hbos\hbos-v0.1.0-windows-x64
.\install.ps1
```

### 2. Package Managers

#### npm (Cross-platform)

```bash
# Global installation
npm install -g hbos

# Local installation
npm install hbos
npx hbos --help
```

#### Homebrew (macOS/Linux)

```bash
# Add tap (coming soon)
brew tap hyperbeam/hbos
brew install hbos
```

#### Chocolatey (Windows)

```powershell
# Coming soon
choco install hbos
```

#### Snap (Linux)

```bash
# Coming soon
snap install hbos
```

### 3. Docker

```bash
# Run directly
docker run --rm hyperbeam/hbos --help

# Interactive shell
docker run -it --rm hyperbeam/hbos

# With volume mounting
docker run -v ~/.config/hbos:/home/hbos/.config/hbos hyperbeam/hbos
```

### 4. Build from Source

#### Prerequisites

- Node.js 16+ and npm 7+
- Hype runtime
- Lua 5.3+
- Git

#### Build Steps

```bash
# Clone repository
git clone https://github.com/hyperbeam/hbos.git
cd hbos

# Set up development environment
npm run setup:dev

# Build
npm run build

# Install locally
npm run install
```

## Installation Options

### System-wide vs User Installation

#### System-wide (requires admin/sudo)
- **Location**: `/usr/local/bin` (Unix), `C:\Program Files\hbos` (Windows)
- **Available to**: All users
- **Command**: `./install.sh --system` or `./install.ps1 -System`

#### User installation (default)
- **Location**: `~/.local/bin` (Unix), `%LOCALAPPDATA%\hbos` (Windows)
- **Available to**: Current user only
- **Command**: `./install.sh --user` or `./install.ps1 -User`

### Installation Verification

After installation, verify HBOS is working:

```bash
# Check version
hbos version

# Show help
hbos --help

# Check installation path
which hbos  # Unix
where hbos  # Windows
```

## Configuration

### Initial Setup

```bash
# Create configuration directory
hbos setup

# Configure wallet (optional)
hbos wallet setup

# Test connection
hbos ping
```

### Configuration Files

#### Default Locations
- **Unix**: `~/.config/hbos/config.toml`
- **Windows**: `%APPDATA%\hbos\config.toml`

#### Environment Variables
- `HBOS_CONFIG_PATH`: Custom config file path
- `HBOS_LOG_LEVEL`: Logging level (debug, info, warn, error)
- `HBOS_CACHE_DIR`: Cache directory path

### Sample Configuration

```toml
# ~/.config/hbos/config.toml

[general]
log_level = "info"
auto_update = true

[hyperbeam]
default_node = "https://hyperbeam.ar.io"
timeout = 30
retry_attempts = 3

[ao]
default_process_timeout = 60
max_message_size = 1048576

[wallet]
auto_discovery = true
# wallet_path = "~/.arweave/keyfile.json"

[ui]
colors = true
interactive = true
show_progress = true
```

## Troubleshooting

### Common Issues

#### Installation Permission Errors

```bash
# Unix: Use --user flag
./install.sh --user

# Windows: Run as Administrator
Right-click PowerShell -> "Run as Administrator"
```

#### Command Not Found

```bash
# Check if directory is in PATH
echo $PATH | grep -o '[^:]*hbos[^:]*'

# Add to PATH manually (Unix)
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc

# Add to PATH manually (Windows)
$env:PATH += ";$env:LOCALAPPDATA\hbos"
```

#### Missing Dependencies

```bash
# Install Node.js
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs

# Install Hype runtime
npm install -g @hypeprotocol/hype

# Install Lua (Ubuntu/Debian)
sudo apt-get install lua5.3
```

#### Version Conflicts

```bash
# Check installed versions
hbos version
hype --version
lua -v

# Clean installation
hbos uninstall
# Then reinstall
```

### Platform-Specific Issues

#### macOS

```bash
# Gatekeeper issues
sudo spctl --master-disable  # Temporarily disable
# Or right-click binary -> Open

# Permission issues
sudo chown -R $(whoami) /usr/local/bin/hbos
```

#### Linux

```bash
# Missing libraries
sudo apt-get install libc6-dev

# AppArmor/SELinux issues
sudo aa-disable /usr/local/bin/hbos  # AppArmor
sudo setsebool -P allow_execmem 1    # SELinux
```

#### Windows

```powershell
# Execution policy
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Windows Defender
Add-MpPreference -ExclusionPath "$env:LOCALAPPDATA\hbos"

# PowerShell version
$PSVersionTable.PSVersion  # Should be 5.1+
```

## Updating

### Automatic Updates

```bash
# Check for updates
hbos update check

# Install updates
hbos update install

# Enable auto-updates
hbos config set general.auto_update true
```

### Manual Updates

```bash
# Download latest version
curl -sSL https://install.hbos.dev | bash

# Or using npm
npm update -g hbos
```

## Uninstallation

### Automatic Uninstall

```bash
# Unix
hbos uninstall
# Or
./scripts/uninstall.sh

# Windows
hbos uninstall
# Or
.\uninstall.ps1
```

### Manual Uninstall

#### Unix
```bash
# Remove binary
sudo rm -f /usr/local/bin/hbos
rm -f ~/.local/bin/hbos

# Remove configuration
rm -rf ~/.config/hbos

# Remove from PATH (edit shell profile)
# Remove lines containing hbos from ~/.bashrc, ~/.zshrc, etc.
```

#### Windows
```powershell
# Remove binary
Remove-Item "$env:LOCALAPPDATA\hbos" -Recurse -Force

# Remove configuration
Remove-Item "$env:APPDATA\hbos" -Recurse -Force

# Remove from PATH
$path = [Environment]::GetEnvironmentVariable("Path", "User")
$newPath = $path -replace [regex]::Escape("$env:LOCALAPPDATA\hbos"), ""
[Environment]::SetEnvironmentVariable("Path", $newPath, "User")
```

## Development Installation

For developers who want to contribute:

```bash
# Clone and set up development environment
git clone https://github.com/hyperbeam/hbos.git
cd hbos
npm run setup:dev

# Install in development mode
npm run dev
```

## Support

### Getting Help

- **Documentation**: https://hyperbeam.ar.io/docs/cli
- **GitHub Issues**: https://github.com/hyperbeam/hbos/issues
- **Discord**: https://discord.gg/hyperbeam
- **Email**: support@hyperbeam.ar.io

### Reporting Issues

When reporting installation issues, please include:

1. Operating system and version
2. Installation method used
3. Complete error messages
4. Output of diagnostic commands:

```bash
# Diagnostic information
hbos version
hbos config show
echo $PATH  # Unix
echo $env:PATH  # Windows

# System information
uname -a    # Unix
systeminfo  # Windows
```

## Security

### Verifying Downloads

All releases are signed and include checksums:

```bash
# Verify checksum (Unix)
sha256sum -c hbos-v0.1.0-linux-x64.tar.gz.sha256

# Verify checksum (Windows)
Get-FileHash hbos-v0.1.0-windows-x64.zip -Algorithm SHA256
```

### Secure Installation

- Download only from official sources
- Verify checksums before installation
- Use HTTPS for all downloads
- Keep HBOS updated to latest version

---

For the most up-to-date installation instructions, visit: https://hyperbeam.ar.io/docs/installation