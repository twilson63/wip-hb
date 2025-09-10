# HBOS Architecture Document

## Project Overview

HBOS is a high-performance CLI application built to interact with Hyperbeam nodes for managing AO (Actor Oriented) processes through ANS-104 message passing. The application is architected around the Hype runtime, delivering native performance with minimal dependencies.

## Core Technologies

### Runtime & Language Stack
- **Runtime**: [Hype](https://github.com/twilson63/hype) - Modern runtime for distributed applications with built-in modules
- **Language**: Lua - Lightweight, high-performance scripting language with LuaJIT compilation
- **Plugin System**: [hype-plugin-ans104](https://github.com/twilson63/hype-plugin-ans104) - Native ANS-104 message signing and verification
- **Build System**: Native Hype compilation to standalone binaries

### Built-in Module Integration
- **HTTP Client**: `hype.http` - Native HTTP/2 client with connection pooling
- **JSON Processing**: `hype.json` - High-performance JSON encoding/decoding
- **Cryptographic Operations**: `hype.crypto` - JWK wallet management and signing
- **File System**: `hype.fs` - Secure file operations with permission validation
- **Time Management**: `hype.time` - High-precision timing (nanosecond accuracy)
- **Signal Handling**: `hype.signal` - Graceful shutdown and signal management

### Target Infrastructure
- **Hyperbeam Nodes**: Distributed nodes for AO process management
- **AO Processes**: Actor-oriented processes for decentralized computation  
- **ANS-104 Protocol**: Arweave Native Storage format for message authentication
- **Message Passing**: High-throughput communication with native signing performance

## Engineering Practices

### Code Organization
```
├── hbos.lua                    # Hype runtime entry point
├── hype.json                   # Hype runtime configuration  
├── hype-build.sh               # Native build system
├── install-hype.sh             # One-command setup
├── src/
│   ├── utils/
│   │   └── runtime.lua         # Hype integration layer
│   ├── cli/                    # CLI command handlers (pure Lua)
│   ├── hyperbeam/              # Hyperbeam communication (hype.http)
│   ├── ao/                     # AO process management
│   ├── wallet/                 # Wallet management (hype.crypto)
│   ├── ans104/                 # ANS-104 plugin integration
│   └── config/                 # Configuration management
├── tests/                      # Test suites (run with Hype runtime)
│   └── hype_runner.lua         # Native test runner
├── docs/                       # Documentation
├── Makefile                    # Build orchestration
└── dist/                       # Compiled binaries
```

### Development Standards
- **Hype-First Architecture**: Prioritize built-in modules over custom implementations
- **Code Style**: Lua community standards with Hype runtime conventions
- **Documentation**: Comprehensive API documentation with Hype integration examples
- **Testing**: Unit and integration tests running on Hype runtime with ANS-104 plugin
- **Error Handling**: Structured error handling with Hype-specific error types
- **Logging**: High-performance logging with nanosecond timestamps via hype.time
- **Security**: Hype crypto module for all cryptographic operations

### Architecture Principles

#### 1. Native Performance First  
- Leverage Hype built-in modules for maximum performance
- Minimize external dependencies through runtime integration
- Use LuaJIT compilation for hot code paths
- Native binary distribution with embedded runtime

#### 2. Plugin-Driven Extensibility
- ANS-104 plugin for native message signing performance
- Modular plugin architecture for future extensions
- Runtime plugin detection and graceful degradation
- Hot-swappable plugin configuration

#### 3. Security by Design
- All cryptographic operations via hype.crypto module  
- Secure memory management for sensitive data
- File permission validation with hype.fs
- Input sanitization and validation at runtime boundaries

#### 4. High Reliability
- Built-in connection pooling via hype.http
- Exponential backoff retry mechanisms
- Graceful shutdown with hype.signal handling
- Comprehensive error recovery with structured error types

#### 5. Developer Experience
- Hot reloading in development mode
- Comprehensive debugging with nanosecond timing
- Single binary distribution for production
- Zero-configuration setup with intelligent defaults

## System Architecture

### Runtime Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    Hype Runtime Environment                     │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────────┐   │
│  │ hype.http   │ │ hype.crypto │ │  hype-plugin-ans104     │   │
│  │ (HTTP/2)    │ │ (JWK/Sign)  │ │  (Native ANS-104)       │   │
│  └─────────────┘ └─────────────┘ └─────────────────────────┘   │
├─────────────────────────────────────────────────────────────────┤
│                 Runtime Integration Layer                       │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              src.utils.runtime                          │   │
│  │  • Module detection and fallback handling               │   │
│  │  • Performance monitoring and metrics                   │   │
│  │  • Environment validation and capabilities              │   │
│  └─────────────────────────────────────────────────────────┘   │
├─────────────────────────────────────────────────────────────────┤
│                    Application Layer                            │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌───────────┐ │
│  │    CLI      │ │   Config    │ │   Wallet    │ │    AO     │ │
│  │  Commands   │ │  Manager    │ │  Manager    │ │ Process   │ │
│  │             │ │             │ │(hype.crypto)│ │ Manager   │ │
│  └─────────────┘ └─────────────┘ └─────────────┘ └───────────┘ │
├─────────────────────────────────────────────────────────────────┤
│                Communication Layer                              │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────────┐   │
│  │ Hyperbeam   │ │  ANS-104    │ │     Message             │   │
│  │Client(HTTP/2│ │Plugin(C++)  │ │   Transmission          │   │
│  │Connection   │ │Native Speed │ │                         │   │
│  │Pool)        │ │             │ │                         │   │
│  └─────────────┘ └─────────────┘ └─────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### Core Components

#### Hype Runtime Layer
- **Built-in Modules**: Native HTTP, JSON, crypto, filesystem, and timing
- **Plugin System**: Dynamic loading of ANS-104 and future plugins
- **Performance Optimization**: JIT compilation and memory management
- **Signal Handling**: Graceful shutdown and signal propagation

#### Runtime Integration Layer (`src.utils.runtime`)
- **Module Abstraction**: Unified interface to Hype built-ins with fallbacks
- **Capability Detection**: Runtime feature detection and validation  
- **Performance Monitoring**: Built-in metrics and timing with nanosecond precision
- **Environment Validation**: Startup checks and runtime requirements

#### Application Layer
- **CLI Interface**: Pure Lua command parsing and interactive REPL
- **Configuration**: Multi-source config with environment/file/CLI precedence
- **Wallet Management**: JWK operations using hype.crypto with secure memory handling
- **AO Process Management**: Process lifecycle, discovery, and communication coordination

#### Communication Layer  
- **HTTP Client**: Native hype.http with HTTP/2, connection pooling, and compression
- **ANS-104 Integration**: hype-plugin-ans104 for C-speed message signing and verification
- **Message Transmission**: High-throughput message processing with retry logic
- **Protocol Handling**: Hyperbeam node communication with load balancing

### Data Flow Architecture

1. **User Input** → CLI Parser (Pure Lua)
2. **Command Validation** → Configuration Manager (Multi-source)
3. **Runtime Initialization** → Hype Module Detection & Plugin Loading
4. **Wallet Loading** → hype.crypto JWK Validation & ANS-104 Compatibility
5. **Hyperbeam Connection** → hype.http Client with Connection Pool
6. **AO Process Discovery** → Process Targeting with Smart Caching
7. **Message Construction** → ANS-104 Plugin Native Processing
8. **Message Signing** → hype.crypto + Plugin Hardware Acceleration
9. **Message Transmission** → HTTP/2 Multiplexed Transport
10. **Response Processing** → JSON Parsing with hype.json + User Output

## Configuration Management

### Hype Runtime Configuration (`hype.json`)
```json
{
  "name": "hbos",
  "entry": "hbos.lua",
  "runtime": {
    "features": ["http", "json", "crypto", "fs", "time", "signal"],
    "optimization": "performance",
    "jit": true
  },
  "plugins": [
    {
      "name": "hype-plugin-ans104",
      "required": true,
      "config": {
        "enable_hardware_acceleration": true,
        "signature_cache_size": 1000
      }
    }
  ],
  "build": {
    "target": "standalone",
    "embed_runtime": true,
    "compression": "upx",
    "platforms": ["linux-x64", "darwin-x64", "darwin-arm64", "windows-x64"]
  }
}
```

### Application Configuration
- **Environment Variables**: Hype-aware environment detection
- **Configuration Files**: TOML/JSON with hype.fs secure loading
- **CLI Arguments**: Runtime-parsed with validation
- **Plugin Configuration**: Dynamic plugin parameter management
- **Performance Tuning**: Connection pooling, cache sizes, timing precision

### Runtime Environment
- **Module Detection**: Automatic fallback for missing Hype modules
- **Plugin Discovery**: Runtime plugin availability and version checking
- **Performance Profiling**: Built-in timing and memory usage monitoring  
- **Security Validation**: Crypto module verification and key validation

## Testing Strategy

### Hype-Native Testing
- **Test Runner**: `tests/hype_runner.lua` with native runtime execution
- **Plugin Testing**: ANS-104 plugin integration testing with real signing
- **Performance Benchmarking**: Startup time, memory usage, and throughput testing
- **Cross-Platform Testing**: Multi-platform binary testing and validation

### Testing Categories

#### Unit Testing with Hype Runtime
```bash
# Run with Hype runtime and ANS-104 plugin
hype run tests/unit/runner.lua --plugins ans104

# Test specific modules
hype run tests/unit/wallet_test.lua --plugins ans104
hype run tests/unit/http_client_test.lua --plugins ans104
```

#### Integration Testing
- **End-to-End Workflows**: Complete CLI command execution with real Hyperbeam nodes
- **Plugin Integration**: ANS-104 plugin compatibility and performance testing
- **Runtime Module Testing**: Hype built-in module integration and fallback testing
- **Multi-Platform Testing**: Cross-platform binary and runtime compatibility

#### Performance Testing  
- **Startup Benchmarks**: Binary startup time vs development mode performance
- **Memory Profiling**: Runtime memory usage with plugin loading and operation
- **Network Performance**: HTTP/2 connection pooling and concurrent request handling
- **Signing Performance**: ANS-104 plugin vs fallback signing speed comparison

## Deployment & Distribution

### Hype-Native Build Process
```bash
# Development build with file watching
make dev                    # Uses `hype run` with hot reload

# Production build for current platform  
make build                  # Single binary with embedded runtime

# Cross-platform builds
make build-all             # All supported platforms
make build-linux          # Linux x64
make build-darwin          # macOS x64 and ARM64  
make build-windows         # Windows x64
```

### Build Architecture
- **Hype Compilation**: Native compilation using `hype build` with optimization
- **Runtime Embedding**: Embedded Hype runtime for zero-dependency distribution
- **Plugin Integration**: ANS-104 plugin embedded or dynamically loaded
- **Binary Optimization**: UPX compression for minimal binary size
- **Cross-Platform**: Single build environment for all target platforms

### Distribution Methods

#### Binary Distribution
```bash
# Standalone binaries (5-10MB each)
releases/
├── hbos-linux-x64         # Linux x64 (Ubuntu 18.04+)
├── hbos-darwin-x64        # macOS x64 (10.15+)  
├── hbos-darwin-arm64      # macOS ARM64 (M1/M2)
└── hbos-windows-x64.exe   # Windows x64 (10+)
```

#### Package Manager Integration
- **Homebrew**: `brew install hyperbeam/tap/hbos`
- **APT**: `apt install hbos` (includes Hype runtime)
- **Chocolatey**: `choco install hbos`
- **AUR**: `yay -S hbos-bin`

#### Container Distribution
```dockerfile
FROM scratch
COPY hbos-linux-x64 /usr/local/bin/hbos
ENTRYPOINT ["/usr/local/bin/hbos"]
```

### Installation Methods
1. **One-Command Install**: `curl -fsSL https://get.hbos.hyperbeam.ar.io | bash`
2. **Manual Binary**: Download and run standalone binary
3. **Package Managers**: Platform-specific package installation  
4. **Source Build**: `./install-hype.sh && make build`

## Performance Characteristics

### Runtime Performance Metrics

#### Startup Performance  
- **Development Mode**: 50-100ms (hype run hbos.lua --plugins ans104)
- **Binary Mode**: 20-50ms (./hbos) - No runtime initialization overhead  
- **Plugin Loading**: +10-20ms for ANS-104 plugin initialization
- **Memory Footprint**: ~5-10MB resident memory vs ~50MB+ with Node.js

#### Operational Performance
- **HTTP Requests**: Native HTTP/2 multiplexing with connection pooling
- **Message Signing**: Hardware-accelerated ANS-104 signing (100-1000x faster)
- **JSON Processing**: Native hype.json parsing (10-50x faster than custom Lua)
- **File Operations**: Secure hype.fs with built-in permission validation
- **Crypto Operations**: Native hype.crypto vs OpenSSL bindings

#### Binary Size Comparison
- **HBOS Binary**: 5-10MB standalone (with embedded Hype runtime)
- **Node.js Equivalent**: 50-100MB+ (including Node.js runtime and modules)
- **Plugin Overhead**: +1-2MB for ANS-104 plugin (when embedded)

## Future Considerations

### Extensibility Architecture
- **Plugin Ecosystem**: Native Hype plugin development with C/Rust integration
- **Custom Commands**: Hot-loadable command modules with runtime injection
- **Third-Party Integration**: API-driven integrations with other AO tools
- **Runtime Extensions**: Custom Hype modules for specialized functionality

### Scalability Enhancements
- **Multi-Node Support**: Built-in load balancing and failover via hype.http
- **Horizontal Process Management**: Concurrent AO process handling
- **Message Queue Integration**: Batch processing and async message handling  
- **Performance Optimization**: JIT profiling and runtime optimization tuning

### Monitoring & Observability
- **Built-in Metrics**: Performance metrics via hype.time nanosecond precision
- **Health Monitoring**: Runtime health checks and plugin status reporting
- **Telemetry Integration**: Optional telemetry with privacy-first design
- **Debugging Tools**: Advanced debugging with runtime introspection

### Runtime Evolution  
- **Hype Runtime Updates**: Automatic compatibility with new Hype versions
- **Plugin Versioning**: Semantic versioning for plugin compatibility
- **Migration Tools**: Automated migration between HBOS versions
- **Backward Compatibility**: Graceful degradation for older runtime versions

---

This architecture provides a solid foundation for a high-performance, native CLI tool that leverages the full power of the Hype runtime ecosystem while maintaining simplicity and ease of use. The design prioritizes performance, security, and developer experience while enabling future extensibility through the plugin system.