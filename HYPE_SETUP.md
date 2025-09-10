# HBOS Hype Runtime Setup Guide

This guide explains how to build and run HBOS using the Hype runtime instead of Node.js/npm.

## Prerequisites

### 1. Install Hype Runtime

First, install the Hype runtime on your system:

```bash
# Linux/macOS
curl -fsSL https://get.hype.ar | sh

# Or download from releases
# https://github.com/twilson63/hype/releases
```

### 2. Install ANS-104 Plugin

Install the required ANS-104 plugin:

```bash
# Install ANS-104 plugin globally
hype plugin install hype-plugin-ans104

# Or install locally for this project
hype plugin install hype-plugin-ans104 --local
```

## Build System

### Hype-Native Build Commands

The project now uses a Hype-native build system with these commands:

```bash
# Build for current platform
./hype-build.sh build
# or
make build

# Build for all platforms  
./hype-build.sh build-all
# or
make build-all

# Install locally
./hype-build.sh install
# or
make install

# Development mode with file watching
./hype-build.sh dev
# or
make dev

# Run tests
./hype-build.sh test
# or  
make test

# Clean build artifacts
./hype-build.sh clean
# or
make clean

# Check dependencies
./hype-build.sh check
# or
make check
```

## Running HBOS

### Development Mode

Run directly with Hype runtime:

```bash
# Run with ANS-104 plugin
hype run hbos.lua --plugins ans104 [args...]

# Run in debug mode
hype run hbos.lua --plugins ans104 --debug

# Connect to specific AO process
hype run hbos.lua --plugins ans104 <process-id>

# Show help
hype run hbos.lua --plugins ans104 --help
```

### Production Mode

After building, run the standalone binary:

```bash
# Build first
make build

# Run standalone binary
./dist/hbos [args...]
```

## Project Structure

```
hos/
├── hbos.lua                 # Main entry point (Hype-optimized)
├── hype.json               # Hype configuration
├── hype-build.sh           # Hype build script
├── src/                    # Source modules
│   ├── utils/
│   │   └── runtime.lua     # Hype runtime integration
│   ├── hyperbeam/
│   │   └── client.lua      # HTTP client using Hype
│   ├── ans104/             # ANS-104 integration
│   ├── ao/                 # AO process management
│   └── cli/                # CLI components
└── dist/                   # Built binaries
```

## Key Changes from Node.js Version

### 1. Entry Point
- **Old**: `src/main.lua` (required Node.js wrapper)
- **New**: `hbos.lua` (native Hype runtime)

### 2. HTTP Client
- **Old**: Custom HTTP implementation or Node.js libraries
- **New**: Hype's built-in `http` module

### 3. JSON Handling
- **Old**: Custom JSON parser or Node.js libraries
- **New**: Hype's built-in `json` module

### 4. Crypto Operations
- **Old**: External crypto libraries
- **New**: Hype's built-in `crypto` module

### 5. Build System
- **Old**: npm scripts and Node.js toolchain
- **New**: `hype build` with native compilation

### 6. Plugin System
- **Old**: Manual ANS-104 implementation
- **New**: `hype-plugin-ans104` plugin

## Configuration

### Hype Configuration (`hype.json`)

```json
{
  "name": "hbos",
  "entry": "hbos.lua",
  "runtime": {
    "features": ["http", "json", "crypto", "fs", "kv", "time", "signal"]
  },
  "plugins": [
    {
      "name": "hype-plugin-ans104",
      "required": true,
      "config": {
        "enable_signing": true,
        "default_gateway": "https://arweave.net"
      }
    }
  ],
  "build": {
    "target": "standalone",
    "embed_runtime": true,
    "optimization": "size",
    "platforms": ["linux-x64", "darwin-x64", "windows-x64"]
  }
}
```

## Cross-Platform Building

Build for multiple platforms:

```bash
# Build all platforms
make build-all

# Built files will be in releases/
releases/
├── hbos-v0.1.0-linux-x64.tar.gz
├── hbos-v0.1.0-darwin-x64.tar.gz
└── hbos-v0.1.0-windows-x64.zip
```

## Environment Variables

```bash
# Enable debug mode
export HBOS_DEBUG=1

# Set log level
export HBOS_LOG_LEVEL=debug

# Disable colors
export NO_COLOR=1
```

## Troubleshooting

### Common Issues

1. **"Hype runtime not found"**
   ```bash
   # Make sure Hype is installed and in PATH
   hype --version
   ```

2. **"ANS-104 plugin not available"**
   ```bash
   # Install ANS-104 plugin
   hype plugin install hype-plugin-ans104
   
   # Or run with explicit plugin loading
   hype run hbos.lua --plugins ans104
   ```

3. **"Module not found" errors**
   ```bash
   # Check Hype modules are available
   hype run -e "print(require('http').VERSION)"
   hype run -e "print(require('json').encode({test=true}))"
   ```

4. **Build failures**
   ```bash
   # Check project validation
   ./hype-build.sh validate
   
   # Clean and rebuild
   ./hype-build.sh clean
   ./hype-build.sh build
   ```

### Debug Mode

Run with debug information:

```bash
# Development debugging
hype run hbos.lua --plugins ans104 --debug

# Check runtime capabilities
hype run -e "
local runtime = require('src.utils.runtime')
print(runtime.get_json().encode(runtime.get_capabilities()))
"
```

## Performance

### Binary Size Comparison

- **Node.js version**: ~50MB (with Node.js runtime)
- **Hype version**: ~5-10MB (standalone binary)

### Startup Time

- **Node.js version**: 200-500ms
- **Hype version**: 50-100ms

## Migration Notes

### For Existing Users

If you were using the Node.js version:

1. Install Hype runtime and ANS-104 plugin
2. Use `hype run hbos.lua --plugins ans104` instead of `npm start`
3. Configuration and wallet files remain the same
4. Build with `make build` instead of `npm run build`

### For Developers

1. Replace `require('http')` with `runtime.get_http()`
2. Replace `require('json')` with `runtime.get_json()`  
3. Use `hype run` for testing instead of `lua` directly
4. Test with ANS-104 plugin: `hype run tests/runner.lua --plugins ans104`