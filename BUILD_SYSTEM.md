# HBOS Build System Documentation

This document describes the complete Hype-based build system for the Hyperbeam AO CLI Client (HBOS).

## Overview

HBOS uses a modern, production-ready build system based entirely on the Hype runtime, eliminating Node.js dependencies and providing native cross-platform compilation capabilities.

### Key Features

- **Pure Hype Runtime**: No Node.js dependencies
- **Cross-Platform Builds**: Linux, macOS, Windows (x64, ARM64)  
- **Advanced Optimization**: Size optimization, UPX compression
- **Development Tools**: Hot reload, file watching, REPL mode
- **Release Management**: Automated versioning, changelog generation
- **Container Support**: Multi-stage Docker builds
- **CI/CD Integration**: GitHub Actions workflows

## Architecture

```
├── hype-build.sh           # Main build script
├── install-hype.sh         # Installation script  
├── scripts/
│   ├── dev-server.sh       # Development server
│   └── release.sh          # Release management
├── Makefile               # Build targets
├── Dockerfile             # Multi-stage container builds
├── docker-compose.yml     # Development containers
└── .github/workflows/     # CI/CD pipelines
```

## Quick Start

### 1. Installation

```bash
# Install Hype runtime and dependencies
./install-hype.sh

# Or with automatic build
./install-hype.sh --build
```

### 2. Development

```bash
# Start development with hot reload
make dev

# Or using the development server directly  
./scripts/dev-server.sh watch
```

### 3. Building

```bash
# Build for current platform
make build

# Build all platforms
make build-all

# Build specific profile
make build-release
make build-minimal
```

### 4. Release

```bash
# Create release (interactive)
./scripts/release.sh create

# Create specific version
./scripts/release.sh create 1.2.3
```

## Build System Components

### 1. Cross-Platform Build Scripts

#### `scripts/build-cross-platform.sh`
Main build script that creates binaries for all supported platforms:
- Linux (x64, ARM64)
- macOS (x64, ARM64) 
- Windows (x64)

Features:
- Automatic platform detection
- Binary compression with UPX
- Checksum generation
- Release packaging

Usage:
```bash
# Build for all platforms
./scripts/build-cross-platform.sh

# Clean build artifacts
./scripts/build-cross-platform.sh clean

# Check dependencies only
./scripts/build-cross-platform.sh check
```

#### `scripts/build-windows.ps1`
Windows-specific PowerShell build script with equivalent functionality.

### 2. Installation Scripts

#### Unix Installation (`scripts/install-unix.sh`)
Automated installer for Linux and macOS:
- Platform detection
- Dependency checking
- System-wide or user installation
- PATH configuration
- Shell completion setup

```bash
# Quick install
curl -sSL https://install.hbos.dev | bash

# Install to user directory
./scripts/install-unix.sh --user

# Install specific version
./scripts/install-unix.sh --version 1.2.3
```

#### Windows Installation (`scripts/install-windows.ps1`)
PowerShell installer for Windows systems:
- Admin privilege handling
- Registry PATH updates
- PowerShell profile integration

```powershell
# Quick install
iwr -useb https://install.hbos.dev/windows | iex

# Install system-wide
.\scripts\install-windows.ps1 -System
```

### 3. Development Tools

#### Development Setup (`scripts/dev-setup.sh`)
Comprehensive development environment setup:
- Runtime installation (Hype, Lua)
- Development tool installation
- Pre-commit hooks
- VS Code configuration
- Environment variables

#### File Watching (`scripts/watch.sh`)
Hot reload during development:
- File change detection
- Automatic rebuilding
- Process restarting

### 4. Testing Infrastructure

#### Test Types
- **Unit tests**: Individual component testing
- **Integration tests**: Cross-component functionality
- **End-to-end tests**: Full CLI workflow testing
- **Performance benchmarks**: Speed and memory testing

#### Test Execution
```bash
# All tests
make test

# Specific test types
make test-unit
make test-integration
make test-e2e

# Performance benchmarks
make benchmark
```

### 5. Release Management

#### Version Management (`scripts/release.sh`)
Automated release process:
- Version bumping (major/minor/patch)
- Changelog generation
- Git tagging
- Binary building
- GitHub release creation

```bash
# Create patch release
make release-patch

# Create minor release
make release-minor

# Create major release  
make release-major

# Custom version
./scripts/release.sh --version 2.0.0-beta.1
```

#### Release Artifacts
Each release includes:
- Cross-platform binaries
- Installation scripts
- Checksums (SHA256)
- Release notes
- Docker images

### 6. CI/CD Pipeline

#### GitHub Actions Workflow (`.github/workflows/ci-cd.yml`)

**Quality Checks**:
- Code linting (luacheck, stylua)
- Security scanning (Trivy, Grype)
- Secret detection (TruffleHog)

**Testing**:
- Unit tests with coverage
- Integration tests with mock services
- End-to-end tests with real binaries

**Building**:
- Cross-platform matrix builds
- Binary compression and optimization
- Artifact collection

**Security**:
- Vulnerability scanning
- Dependency auditing
- Supply chain security

**Deployment**:
- GitHub Releases
- npm package publishing
- Docker image builds
- Installation script updates

#### Pipeline Triggers
- **Push to main/develop**: Full CI pipeline
- **Pull requests**: Quality checks and testing
- **Tagged releases**: Full CD pipeline with publishing

### 7. Docker Support

#### Multi-stage Dockerfile
- **Builder stage**: Full development environment
- **Runtime stage**: Minimal production image
- **Development stage**: Development tools included
- **Testing stage**: Test execution environment

#### Docker Compose
- Development environment with hot reload
- Testing environment with mock services
- Production deployment configuration

```bash
# Development
npm run docker:dev

# Testing
npm run docker:test

# Production build
npm run docker:build
```

### 8. Package Management

#### npm Package
- Optimized for distribution
- Platform-specific binaries
- Installation scripts included
- Semantic versioning

#### Native Installers
- Platform-specific packages (.tar.gz, .zip)
- Installation verification
- Uninstallation support
- Shell integration

### 9. Performance Optimization

#### Build Optimizations
- Code minification
- Binary compression (UPX)
- Dead code elimination
- Runtime embedding

#### Performance Monitoring
- Startup time benchmarks
- Memory usage tracking
- Command execution speed
- Binary size analysis

### 10. Security Features

#### Build Security
- Dependency vulnerability scanning
- Secret detection in commits
- Supply chain security checks
- Signed releases (planned)

#### Runtime Security
- Secure wallet handling
- HTTPS enforcement
- Input validation
- Sandbox execution

## Configuration

### Environment Variables
The build system respects these environment variables:

```bash
# Build configuration
HYPE_TARGET_OS=linux
HYPE_TARGET_ARCH=x64
BUILD_COMPRESSION=true

# Release configuration
GITHUB_TOKEN=<token>
NPM_TOKEN=<token>

# Security
ENABLE_SIGNING=true
SIGN_KEY_PATH=<path>
```

### Build Profiles
- **Development**: Fast builds, debug symbols
- **Testing**: Optimized for test execution
- **Production**: Full optimization, compression
- **Release**: Production + signing + packaging

## Troubleshooting

### Common Issues

#### Build Failures
```bash
# Check dependencies
make check

# Clean and rebuild
make clean && make build

# View detailed logs
HBOS_DEBUG=true make build
```

#### Installation Issues
```bash
# Manual installation
./dist/hbos version

# Check permissions
ls -la ./dist/hbos

# Verify PATH
echo $PATH | grep hbos
```

#### Development Issues
```bash
# Reset development environment
npm run setup:dev

# Clear cache
rm -rf node_modules .cache tmp
npm install
```

### Support

For build system issues:
1. Check the [troubleshooting guide](./docs/troubleshooting.md)
2. Search [existing issues](https://github.com/hyperbeam/hbos/issues)
3. Create a [new issue](https://github.com/hyperbeam/hbos/issues/new)

## Contributing

### Development Workflow
1. Set up development environment: `npm run setup:dev`
2. Make changes
3. Test changes: `npm run test`
4. Submit pull request

### Build System Changes
1. Test changes locally
2. Verify CI pipeline passes
3. Update documentation
4. Get review from maintainers

## Architecture

The build system follows these principles:

- **Reproducible builds**: Same inputs produce identical outputs
- **Cross-platform support**: Works on all target platforms
- **Security by default**: All security features enabled
- **Performance optimization**: Fast builds and efficient binaries
- **Developer experience**: Easy setup and debugging
- **Automation**: Minimal manual intervention required

## Future Enhancements

### Planned Features
- Code signing for all platforms
- Automatic security updates
- Build caching for faster CI
- Multi-architecture Docker images
- WebAssembly target support
- Homebrew formula
- Chocolatey package
- Snap package
- AppImage support

### Performance Improvements
- Incremental builds
- Parallel compilation
- Build artifact caching
- Optimized Docker layers
- CDN distribution

---

This build system is designed to be robust, secure, and maintainable while providing an excellent developer experience. For questions or suggestions, please open an issue or discussion on GitHub.