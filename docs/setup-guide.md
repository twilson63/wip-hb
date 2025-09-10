# Setup Guide

Complete installation and configuration guide for HBOS (Hyperbeam AO CLI Client) using Hype runtime.

## 📋 Prerequisites

### System Requirements

**Operating Systems:**
- Linux (Ubuntu 18.04+, RHEL 8+, any modern distribution)
- macOS (10.15 Catalina or later)
- Windows (10 or later)

**Required Software:**
- **Hype Runtime 0.1.0+** - Modern application runtime for distributed systems
- **Git** - For source installation (optional)

**Hardware Requirements:**
- **RAM:** 256MB minimum, 512MB recommended
- **Storage:** 20MB for Hype runtime, 10MB for HBOS
- **Network:** Internet connection for Hyperbeam node communication

## 🚀 Installation Methods

### Method 1: One-Command Installation (Recommended)

```bash
# Download and run installation script
curl -fsSL https://raw.githubusercontent.com/hyperbeam/hbos/main/install-hype.sh | bash

# Verify installation
hbos --version
```

### Method 2: Manual Hype Runtime Setup

```bash
# Install Hype runtime
curl -fsSL https://get.hype.ar | sh

# Install ANS-104 plugin
hype plugin install hype-plugin-ans104

# Download HBOS
curl -L https://github.com/hyperbeam/hbos/releases/latest/download/hbos-linux-x64 -o hbos
chmod +x hbos
sudo mv hbos /usr/local/bin/
```

### Method 3: Pre-built Binaries

```bash
# Linux x64
curl -L https://github.com/hyperbeam/hbos/releases/latest/download/hbos-linux-x64 -o hbos
chmod +x hbos && sudo mv hbos /usr/local/bin/

# macOS x64
curl -L https://github.com/hyperbeam/hbos/releases/latest/download/hbos-darwin-x64 -o hbos
chmod +x hbos && sudo mv hbos /usr/local/bin/

# macOS ARM64
curl -L https://github.com/hyperbeam/hbos/releases/latest/download/hbos-darwin-arm64 -o hbos
chmod +x hbos && sudo mv hbos /usr/local/bin/

# Windows x64
curl -L https://github.com/hyperbeam/hbos/releases/latest/download/hbos-windows-x64.exe -o hbos.exe

# Verify installation
hbos --version
```

### Method 4: Source Installation

```bash
# Clone repository
git clone https://github.com/hyperbeam/hbos.git
cd hbos

# Install Hype runtime and dependencies
./install-hype.sh

# Build the application using Hype
make build

# Install locally
make install

# Or copy manually
sudo cp dist/hbos /usr/local/bin/
```

### Method 5: Platform Package Managers

#### macOS (Homebrew)
```bash
# Add tap
brew tap hyperbeam/hbos

# Install (includes Hype runtime)
brew install hbos
```

#### Ubuntu/Debian (APT)
```bash
# Add repository
curl -fsSL https://pkg.hyperbeam.ar.io/ubuntu/gpg | sudo apt-key add -
echo "deb https://pkg.hyperbeam.ar.io/ubuntu stable main" | sudo tee /etc/apt/sources.list.d/hbos.list

# Install (includes Hype runtime)
sudo apt update
sudo apt install hbos
```

#### Windows (Chocolatey)
```powershell
# Install via Chocolatey (includes Hype runtime)
choco install hbos
```

#### Arch Linux (AUR)
```bash
# Install from AUR
yay -S hbos-bin
# or build from source
yay -S hbos
```

## 🔑 Wallet Setup

HBOS requires a JWK (JSON Web Key) wallet for message signing. Follow these steps to create and configure your wallet.

### Creating a Wallet

#### Method 1: Using Hype Crypto (Recommended)

```bash
# Generate RSA 4096-bit key using Hype's built-in crypto
hype run -e "
local crypto = require('crypto')
local json = require('json')
local jwk = crypto.generate_jwk('RS256', 4096)
print(json.encode(jwk))
" > ~/hbos.json

# Secure the wallet file
chmod 600 ~/hbos.json
```

#### Method 2: Using Hype ANS-104 Plugin

```bash
# Generate wallet optimized for ANS-104 signing
hype run --plugins ans104 -e "
local ans104 = require('ans104')
local jwk = ans104.generate_wallet('RS256')
print(require('json').encode(jwk))
" > ~/hbos.json

# Secure the wallet file
chmod 600 ~/hbos.json
```

#### Method 3: Using OpenSSL (Alternative)

```bash
# Generate RSA private key
openssl genrsa -out temp_key.pem 4096

# Convert to JWK using Hype
hype run -e "
local crypto = require('crypto')
local json = require('json')
local fs = require('fs')
local pem = fs.read_file('temp_key.pem')
local jwk = crypto.pem_to_jwk(pem)
print(json.encode(jwk))
" > ~/hbos.json

# Clean up temporary file
rm temp_key.pem
chmod 600 ~/hbos.json
```

#### Method 4: Using Node.js (Legacy Support)

```bash
# Generate using Node.js crypto (if Node.js is available)
node -e "
const crypto = require('crypto');
const { privateKey } = crypto.generateKeyPairSync('rsa', {
  modulusLength: 4096,
  publicKeyEncoding: { type: 'jwk', format: 'jwk' },
  privateKeyEncoding: { type: 'jwk', format: 'jwk' }
});
console.log(JSON.stringify(privateKey, null, 2));
" > ~/hbos.json

chmod 600 ~/hbos.json
```

**⚠️ Note:** Method 1 (Hype crypto) is preferred for better security and performance.

### Wallet Configuration

#### Default Location
```bash
~/hbos.json  # Default wallet location
```

#### Custom Location via Environment Variable
```bash
export HBOS_WALLET=/path/to/your/wallet.jwk
```

#### Custom Location via CLI Flag
```bash
hbos --wallet /path/to/your/wallet.jwk
```

### Wallet Validation

Verify your wallet is correctly formatted:

```bash
# Test wallet loading with debug output
hbos --debug
# Should show: "✓ Wallet loaded successfully"

# Validate using Hype crypto
hype run -e "
local crypto = require('crypto')
local json = require('json')
local fs = require('fs')

local wallet_path = os.getenv('HOME') .. '/hbos.json'
local wallet_data = fs.read_file(wallet_path)
local wallet = json.decode(wallet_data)

print('Key type:', wallet.kty)
print('Algorithm:', wallet.alg or 'RS256 (default)')
print('Key size:', crypto.get_key_size(wallet), 'bits')
print('Curve:', wallet.crv or 'N/A (RSA key)')
print('Valid for ANS-104:', crypto.validate_jwk(wallet) and 'YES' or 'NO')
"

# Test ANS-104 compatibility
hype run --plugins ans104 -e "
local ans104 = require('ans104')
local success, err = ans104.load_wallet('~/hbos.json')
print('ANS-104 compatible:', success and 'YES' or 'NO')
if not success then print('Error:', err) end
"
```

### Wallet Security Best Practices

1. **File Permissions**:
   ```bash
   chmod 600 ~/hbos.json  # Owner read/write only
   ```

2. **Backup Strategy**:
   ```bash
   # Create secure backup
   cp ~/hbos.json ~/hbos-backup-$(date +%Y%m%d).json
   chmod 600 ~/hbos-backup-*.json
   
   # Store backup securely (encrypted storage, hardware key, etc.)
   ```

3. **Key Rotation**:
   ```bash
   # Generate new wallet periodically
   # Update all services using the old key
   # Securely delete old wallet files
   ```

## ⚙️ Configuration

### Configuration Files

HBOS supports multiple configuration methods with the following precedence:

1. **Command line flags** (highest priority)
2. **Environment variables**
3. **Configuration files**  
4. **Default values** (lowest priority)

#### Configuration File Locations

```bash
# User-specific (recommended)
~/.config/hbos/config.toml
~/.hbos/config.toml

# System-wide
/etc/hbos/config.toml

# Project-specific
./hbos.toml
./.hbos.toml
```

#### Sample Configuration File

Create `~/.config/hbos/config.toml`:

```toml
# Hyperbeam node configuration
[hyperbeam]
url = "https://forward.computer"
timeout = 30
max_retries = 6
retry_delay = 2

# Wallet configuration  
[wallet]
path = "~/hbos.json"
auto_create = false

# Debug and logging
[debug]
enabled = false
log_level = "info"
log_file = "~/.hbos/logs/hbos.log"

# AO process defaults
[ao]
default_scheduler = "TZ69Q3pAWPG39jB3LY8mO-jIDVV9L3clHMD88TGP-4s"
message_timeout = 30

# REPL configuration
[repl]
history_size = 1000
history_file = "~/.hbos/history"
auto_complete = true
prompt_format = "aos[{process_short}]> "
```

### Environment Variables

Complete list of supported environment variables:

```bash
# Core configuration
export HBOS_URL="https://forward.computer"
export HBOS_WALLET="~/hbos.json"
export HBOS_TIMEOUT="30"
export HBOS_MAX_RETRIES="6"
export HBOS_DEBUG="1"

# Advanced configuration
export HBOS_CONFIG_PATH="~/.config/hbos/config.toml"
export HBOS_LOG_LEVEL="info"
export HBOS_LOG_FILE="~/.hbos/logs/hbos.log"

# AO-specific
export HBOS_DEFAULT_SCHEDULER="TZ69Q3pAWPG39jB3LY8mO-jIDVV9L3clHMD88TGP-4s"
export HBOS_MESSAGE_TIMEOUT="30"

# REPL settings
export HBOS_HISTORY_SIZE="1000"
export HBOS_HISTORY_FILE="~/.hbos/history"
```

### Command Line Options

Complete command line reference:

```bash
Usage: hbos [OPTIONS] [PROCESS_ID]

Arguments:
  PROCESS_ID              Process ID or name to connect to

Options:
  -u, --url <URL>         Hyperbeam node endpoint
  -w, --wallet <PATH>     JWK wallet file path
  -t, --timeout <SECS>    Connection timeout (default: 30)
  -r, --max-retries <NUM> Maximum retry attempts (default: 6)
  -d, --debug             Enable debug mode
  -c, --config <PATH>     Configuration file path
  -h, --help              Show help information
  -V, --version           Show version information

Environment Variables:
  HBOS_URL               Default endpoint URL
  HBOS_WALLET           Default wallet path
  HBOS_TIMEOUT          Default timeout
  HBOS_DEBUG            Enable debug (1/true)

Examples:
  hbos                               # Interactive mode
  hbos my-process                    # Connect to process
  hbos -u https://node.com process   # Custom endpoint
  hbos --wallet /path/to/wallet.jwk  # Custom wallet
  hbos --debug --timeout 60          # Debug with timeout
```

## 🧪 Verification

### Test Installation

```bash
# Check version and Hype runtime
hbos --version

# Verify Hype runtime capabilities
hype --version
hype run -e "print('Hype modules available:', require('json'), require('http'), require('crypto'))"

# Test ANS-104 plugin availability
hype plugin list | grep ans104

# Verify wallet loading with debug
hbos --debug
# Should display: "✓ Wallet loaded successfully"

# Test connection (interactive mode)
hbos
# Should start interactive prompt
```

### Test Wallet System

```bash
# Create comprehensive test script
cat > test_wallet.lua << 'EOF'
local runtime = require("src.utils.runtime")
local wallet = require("src.wallet.manager")

print("Testing Hype-based wallet system...")

-- Test Hype environment
print("✓ Hype environment:", runtime.validate_hype_environment())
print("✓ Crypto module:", runtime.get_crypto() and "available" or "missing")

-- Test wallet loading
local success, err = wallet.load_wallet()
if success then
    print("✓ Wallet loaded successfully")
    
    local info = wallet.get_wallet_info()
    print("  Key type:", info.key_type)
    print("  Key size:", info.key_size)
    print("  Algorithm:", info.algorithm)
    print("  ANS-104 ready:", info.ans104_compatible and "YES" or "NO")
    
    wallet.clear_wallet()
    print("✓ Wallet cleared securely")
else
    print("✗ Wallet loading failed:", err)
end
EOF

# Run test with Hype runtime
hype run test_wallet.lua
rm test_wallet.lua
```

### Test ANS-104 Integration

```bash
# Test ANS-104 message signing
hype run --plugins ans104 -e "
local ans104 = require('ans104')

print('Testing ANS-104 plugin...')

-- Test plugin availability
print('✓ ANS-104 plugin loaded')

-- Test wallet loading
local wallet_success = ans104.load_wallet('~/hbos.json')
if wallet_success then
    print('✓ Wallet compatible with ANS-104')
    
    -- Test message creation
    local message = {
        action = 'test',
        data = 'Hello, AO!',
        target = 'test-process'
    }
    
    local signed, err = ans104.sign_message(message)
    if signed then
        print('✓ Message signing successful')
        print('  Message ID:', signed.id:sub(1, 16) .. '...')
    else
        print('✗ Message signing failed:', err)
    end
else
    print('✗ Wallet not compatible with ANS-104')
end
"
```

### Network Connectivity Test

```bash
# Test Hyperbeam endpoint connectivity
curl -s -I https://forward.computer
# Should return HTTP 200 OK

# Test with custom endpoint
curl -s -I https://your-custom-endpoint.com
```

## 🔧 Troubleshooting

### Common Installation Issues

#### Permission Denied
```bash
# Fix with proper permissions
sudo chown -R $USER:$USER ~/.config/hbos
chmod 755 ~/.config/hbos
chmod 600 ~/.config/hbos/config.toml
```

#### Hype Runtime Not Found
```bash
# Install Hype runtime via official installer
curl -fsSL https://get.hype.ar | sh

# Or download from releases
wget https://github.com/twilson63/hype/releases/latest/download/hype-linux-x64
chmod +x hype-linux-x64 && sudo mv hype-linux-x64 /usr/local/bin/hype

# Verify installation
hype --version
```

#### ANS-104 Plugin Issues
```bash
# Install ANS-104 plugin
hype plugin install hype-plugin-ans104

# Verify plugin installation
hype plugin list

# Test plugin functionality
hype run --plugins ans104 -e "print(require('ans104').VERSION)"
```

#### Module Loading Errors
```bash
# Check Hype module availability
hype run -e "
local modules = {'http', 'json', 'crypto', 'fs', 'time'}
for _, mod in ipairs(modules) do
    local ok, result = pcall(require, mod)
    print(mod .. ':', ok and 'OK' or 'MISSING')
end
"

# Check runtime integration
hype run -e "
local runtime = require('src.utils.runtime')
print('Runtime integration:', runtime.validate_hype_environment())
"
```

### Wallet Issues

#### Invalid JWK Format
```bash
# Validate JSON structure using Hype
hype run -e "
local json = require('json')
local fs = require('fs')

local wallet_path = os.getenv('HOME') .. '/hbos.json'
local data = fs.read_file(wallet_path)
local jwk = json.decode(data)

print('JSON structure: OK')
print('Formatted JWK:')
print(json.encode(jwk, {pretty = true}))
"

# Check required fields using Hype crypto
hype run -e "
local json = require('json')
local fs = require('fs')
local crypto = require('crypto')

local wallet_path = os.getenv('HOME') .. '/hbos.json'
local data = fs.read_file(wallet_path)
local jwk = json.decode(data)

-- Check required fields for RSA keys
local required_fields = {'kty', 'n', 'e', 'd'}
for _, field in ipairs(required_fields) do
    print(field .. ':', jwk[field] and '✓' or '✗ Missing')
end

-- Validate with crypto module
local valid, err = crypto.validate_jwk(jwk)
print('Crypto validation:', valid and '✓ Valid' or '✗ Invalid: ' .. err)
"
```

#### File Permission Issues
```bash
# Check current permissions
ls -la ~/hbos.json
# Should show -rw------- (600)

# Fix permissions
chmod 600 ~/hbos.json
```

#### Wallet Not Found
```bash
# Check default location
ls -la ~/hbos.json

# Check environment variable
echo $HBOS_WALLET

# Create wallet if missing (see wallet setup section)
```

### Network Issues

#### Connection Timeout
```bash
# Test with increased timeout
hbos --timeout 60

# Check network connectivity
curl -v https://forward.computer

# Use debug mode for details
hbos --debug
```

#### SSL Certificate Issues
```bash
# Test SSL connection
openssl s_client -connect forward.computer:443

# Check certificate validity
curl -I https://forward.computer
```

## 🔄 Updates

### Automatic Updates

HBOS can check for updates automatically:

```bash
# Check for updates (standalone binary)
hbos --check-updates

# Update to latest version
hbos --update
```

### Manual Updates

```bash
# Update Hype runtime
curl -fsSL https://get.hype.ar | sh

# Update ANS-104 plugin
hype plugin update hype-plugin-ans104

# Update HBOS from source
cd hbos
git pull origin main
make clean && make build

# Update pre-built binary
curl -L https://github.com/hyperbeam/hbos/releases/latest/download/hbos-$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m) -o hbos-new
chmod +x hbos-new && mv hbos-new /usr/local/bin/hbos
```

### Update Verification

```bash
# Check versions after update
hype --version
hype plugin list | grep ans104
hbos --version

# Test functionality
hbos --debug
```

### Version Management

```bash
# Check current version
hbos --version

# Install specific version
npm install -g hbos@1.2.3

# Revert to previous version
npm install -g hbos@1.1.0
```

## 🎯 Next Steps

After successful installation:

1. **Read the [User Guide](user-guide.md)** - Learn REPL commands and usage
2. **Explore [API Documentation](api.md)** - Understand the programming interface
3. **Check [Security Guide](security.md)** - Review security best practices
4. **Join the Community** - Connect with other users and developers

---

**Need help?** Open an issue on [GitHub](https://github.com/hyperbeam/hbos/issues) or visit our [documentation](https://hyperbeam.ar.io/docs/hbos).