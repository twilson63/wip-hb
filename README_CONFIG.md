# Hyperbeam AO CLI Client - Configuration Management System

This document describes the comprehensive configuration management system implemented for the Hyperbeam AO CLI Client.

## Overview

The configuration system provides a flexible, hierarchical approach to managing CLI settings with support for:

- Command-line flags and options
- Environment variables
- Configuration files
- Built-in defaults
- Comprehensive validation
- Cross-platform path handling
- Clear error messages and help text

## Configuration Priority

Configuration values are resolved in the following priority order (highest to lowest):

1. **Command-line flags** (`--url`, `--wallet`, `--debug`)
2. **Environment variables** (`HBOS_URL`, `HBOS_WALLET`, `HBOS_DEBUG`)
3. **Configuration file** (Lua files)
4. **Built-in defaults**

## Command-Line Interface

### Basic Usage

```bash
# Show help
hbos --help

# Show version
hbos --version

# Basic usage with defaults
hbos

# Custom endpoint and wallet
hbos --url https://my-node.com --wallet ./my-wallet.json

# Enable debug mode
hbos --debug

# Connect to specific process
hbos --url https://my-node.com process-id-123
```

### Supported Flags

| Flag | Short | Description | Default |
|------|-------|-------------|---------|
| `--url` | `-u` | Hyperbeam node endpoint URL | `https://forward.computer` |
| `--wallet` | `-w` | Path to wallet file (JWK format) | `~/hbos.json` |
| `--debug` | `-d` | Enable debug mode | `false` |
| `--timeout` | `-t` | Connection timeout in seconds | `30` |
| `--config` | `-c` | Path to configuration file | (auto-detected) |
| `--max-retries` | | Maximum retry attempts | `3` |
| `--retry-delay` | | Delay between retries (seconds) | `1` |
| `--buffer-size` | | Message buffer size (bytes) | `4096` |
| `--help` | `-h` | Show help message | |
| `--version` | `-v` | Show version information | |

## Environment Variables

All configuration options can be set via environment variables with the `HBOS_` prefix:

```bash
export HBOS_URL="https://my-node.example.com"
export HBOS_WALLET="/path/to/wallet.json"
export HBOS_DEBUG="true"
export HBOS_TIMEOUT="60"

# Run with environment configuration
hbos
```

### Environment Variable Reference

| Variable | Equivalent Flag | Type | Example |
|----------|----------------|------|---------|
| `HBOS_URL` | `--url` | String | `https://node.example.com` |
| `HBOS_WALLET` | `--wallet` | String | `/path/to/wallet.json` |
| `HBOS_DEBUG` | `--debug` | Boolean | `true`, `false`, `1`, `0` |
| `HBOS_TIMEOUT` | `--timeout` | Integer | `30` |
| `HBOS_CONFIG` | `--config` | String | `/path/to/config.lua` |

## Configuration Files

Configuration files are written in Lua and should return a table with configuration values:

### Sample Configuration File

```lua
-- hbos.config.lua
return {
    url = "https://my-hyperbeam-node.com",
    wallet = "~/production-wallet.json",
    debug = false,
    timeout = 45,
    max_retries = 5,
    retry_delay = 2.0,
    buffer_size = 8192
}
```

### Configuration File Locations

The system automatically searches for configuration files in the following locations:

1. `~/.hbos/config.lua`
2. `~/.config/hbos/config.lua`
3. `./hbos.config.lua`
4. `./config.lua`

You can also specify a custom configuration file with `--config`:

```bash
hbos --config /path/to/my-config.lua
```

## Validation

The configuration system provides comprehensive validation for all settings:

### URL Validation
- Must be valid HTTP/HTTPS URL format
- Warns about insecure HTTP connections
- Validates hostname and port ranges

### Wallet File Validation
- Checks file existence and readability
- Validates file extension (`.json`, `.jwk`)
- Basic JSON structure validation
- Checks for required JWK fields

### Numeric Value Validation
- Timeout: Must be ≥ 1 second, warns if > 300 seconds
- Max retries: Must be ≥ 0, warns if > 10
- Retry delay: Must be ≥ 0, warns if > 60 seconds
- Buffer size: Must be ≥ 1024 bytes, warns if > 1MB

## Module Architecture

The configuration system is built with the following modular architecture:

```
src/config/
├── config.lua      # Main configuration orchestrator
├── args.lua        # CLI argument parsing
├── env.lua         # Environment variable handling
├── defaults.lua    # Default configuration values
└── validator.lua   # Configuration validation
```

### Module Descriptions

- **config.lua**: Main module that orchestrates loading from all sources
- **args.lua**: Parses command-line arguments (both short and long form)
- **env.lua**: Handles environment variable reading and type conversion
- **defaults.lua**: Defines all default values and help text
- **validator.lua**: Comprehensive validation with detailed error messages

## Usage Examples

### Example 1: Development Setup

```bash
# Set up development environment
export HBOS_URL="http://localhost:8080"
export HBOS_WALLET="./dev-wallet.json"
export HBOS_DEBUG="true"

# Run in development mode
hbos
```

### Example 2: Production with Config File

```bash
# Create production config
cat > ~/.hbos/config.lua << 'EOF'
return {
    url = "https://prod-hyperbeam.example.com",
    wallet = "/secure/path/prod-wallet.json",
    timeout = 60,
    max_retries = 5,
    debug = false
}
EOF

# Run in production
hbos
```

### Example 3: Temporary Override

```bash
# Use production config but temporarily enable debug
hbos --debug

# Or use different wallet temporarily
hbos --wallet ./temp-wallet.json
```

### Example 4: Complete Custom Configuration

```bash
hbos \
  --url https://custom-node.example.com:8080 \
  --wallet ./special-wallet.json \
  --timeout 120 \
  --max-retries 10 \
  --retry-delay 5 \
  --debug \
  target-process-id
```

## Error Handling

The configuration system provides detailed error messages and suggestions:

```bash
$ hbos --url invalid-url --wallet missing.json
Configuration Error:
Errors:
  • URL: invalid URL format (expected http:// or https://)
  • Wallet: file does not exist or is not readable: missing.json

Use --help for usage information.
```

Warnings are displayed for potentially problematic configurations:

```bash
$ hbos --url http://insecure.com --timeout 500
Configuration Warnings:
  • URL: using insecure HTTP connection (consider HTTPS)
  • Timeout: very long timeout (500s), consider reducing
```

## Testing the Configuration System

Run the configuration system tests:

```bash
# Run comprehensive test suite
lua test_config.lua

# Create sample configuration files
lua test_config.lua create-sample

# Test the main application
cd src && lua main_simple.lua --help
```

## Cross-Platform Support

The configuration system handles cross-platform differences:

- **Path Expansion**: Properly expands `~` on Unix and Windows
- **Environment Variables**: Handles both Unix and Windows conventions
- **File System**: Uses appropriate path separators and handles case sensitivity

## Security Considerations

- **Wallet Files**: Validates file permissions and warns about overly permissive access
- **Environment Variables**: Supports secure configuration without exposing secrets in command history
- **Configuration Files**: Lua configuration files are executed in a controlled environment
- **Input Validation**: All configuration values are validated before use

## Integration with Main Application

The configuration system integrates seamlessly with the main application:

```lua
local config = require("config.config")

-- Load configuration from all sources
local cfg, validation = config.load(arg)

-- Handle special cases
if cfg.help_requested then
    print(cfg.help_text)
    return 0
end

-- Validate configuration
if not validation:is_valid() then
    print("Configuration Error:")
    print(validation:get_messages())
    return 1
end

-- Use configuration
print("Connecting to: " .. cfg.url)
print("Using wallet: " .. cfg.wallet)
```

This configuration management system provides a robust, user-friendly foundation for the Hyperbeam AO CLI Client, ensuring reliable operation across different environments and use cases.