# HBOS Project Structure

Complete directory structure for the Hyperbeam AO CLI Client (HBOS) using monolithic architecture.

## Directory Tree

```
hbos/
├── .github/
│   └── workflows/
│       └── ci.yml                      # GitHub Actions CI/CD pipeline
├── docs/
│   ├── README.md                       # Documentation index
│   └── guides/
│       └── installation.md             # Installation guide
├── scripts/
│   ├── build.sh                        # Build script for production
│   ├── dev.sh                          # Development mode script
│   └── install.sh                      # System installation script
├── src/
│   ├── main.lua                        # Main entry point
│   ├── cli/
│   │   ├── app.lua                     # CLI application core
│   │   ├── repl.lua                    # Interactive REPL interface
│   │   ├── commands.lua                # Command registry and handlers
│   │   └── parser.lua                  # Command-line argument parser
│   ├── hyperbeam/
│   │   └── client.lua                  # Hyperbeam HTTP client
│   ├── ao/
│   │   ├── client.lua                  # AO process client
│   │   └── ans104.lua                  # ANS-104 integration
│   ├── wallet/
│   │   └── manager.lua                 # JWK wallet management
│   ├── config/
│   │   └── manager.lua                 # Configuration management
│   └── utils/
│       ├── logger.lua                  # Logging system
│       └── readline.lua                # Input utilities
├── tests/
│   ├── runner.lua                      # Main test runner
│   ├── unit/
│   │   ├── runner.lua                  # Unit test runner
│   │   ├── cli/                        # CLI component tests
│   │   ├── hyperbeam/                  # Hyperbeam client tests
│   │   ├── ao/                         # AO client tests
│   │   ├── wallet/                     # Wallet manager tests
│   │   ├── config/                     # Config manager tests
│   │   └── utils/                      # Utility tests
│   ├── integration/                    # Integration tests
│   └── fixtures/                       # Test fixtures and data
├── .gitignore                          # Git ignore rules
├── .luacheckrc                         # Lua linting configuration
├── .stylua.toml                        # Code formatting configuration
# Pure Hype runtime project (no package.json needed)
├── hype.json                           # Hype runtime configuration
├── LICENSE                             # MIT License
├── README.md                           # Project README
└── CHANGELOG.md                        # Version history
```

## Key Components

### Core Application (`src/`)

- **`main.lua`** - Entry point with error handling and argument processing
- **`cli/`** - Complete CLI interface with REPL, commands, and parsing
- **`hyperbeam/`** - HTTP client for Hyperbeam node communication
- **`ao/`** - AO process management and ANS-104 message handling
- **`wallet/`** - JWK wallet loading, creation, and signing
- **`config/`** - Configuration file management and environment variables
- **`utils/`** - Shared utilities for logging and input handling

### Configuration Files

- **Pure Hype Runtime** - No package.json needed, uses native Hype build system
- **`hype.json`** - Hype runtime configuration with plugins and build settings
- **`.luacheckrc`** - Lua static analysis configuration
- **`.stylua.toml`** - Code formatting rules

### Build and Deployment

- **`scripts/build.sh`** - Production build with Hype runtime
- **`scripts/install.sh`** - System-wide installation script
- **`scripts/dev.sh`** - Development mode with hot reloading

### Testing Infrastructure

- **`tests/runner.lua`** - Main test orchestrator
- **`tests/unit/`** - Comprehensive unit test coverage
- **`tests/integration/`** - Integration test suite
- **`.github/workflows/ci.yml`** - Automated CI/CD pipeline

## Architecture Highlights

### Monolithic Design
- Single executable built with Hype runtime
- Embedded ANS-104 plugin integration
- Built-in wallet management and crypto operations
- Self-contained HTTP client for Hyperbeam communication

### Cross-Platform Support
- Pure Lua implementation for maximum compatibility
- Platform-specific build scripts (Unix/Windows)
- Configurable installation paths
- Environment variable support

### Developer Experience
- Hot reloading in development mode
- Comprehensive logging with debug levels
- Extensive test coverage
- Code formatting and linting tools
- Documentation and examples

### Security
- Secure wallet handling with proper permissions
- Input validation and sanitization
- Safe ANS-104 message signing
- No sensitive data in logs or debug output

## Usage

```bash
# Development
make dev

# Build
make build

# Install
make install

# Test
make test

# Lint
make lint
```

This structure provides a complete, production-ready foundation for the HBOS CLI application with all necessary tooling, documentation, and deployment infrastructure.