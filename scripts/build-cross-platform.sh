#!/bin/bash

# Cross-platform build script for HBOS
# Builds binaries for Linux, macOS, and Windows

set -e

# Configuration
PROJECT_NAME="hbos"
VERSION=$(node -p "require('./package.json').version")
BUILD_DIR="dist"
RELEASE_DIR="releases"
PLATFORMS=("linux-x64" "linux-arm64" "darwin-x64" "darwin-arm64" "windows-x64")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log() {
    echo -e "${BLUE}[BUILD]${NC} $1"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

# Check dependencies
check_dependencies() {
    log "Checking build dependencies..."
    
    if ! command -v hype &> /dev/null; then
        error "Hype runtime not found. Please install Hype first."
    fi
    
    if ! command -v node &> /dev/null; then
        error "Node.js not found. Please install Node.js first."
    fi
    
    if ! command -v upx &> /dev/null; then
        warning "UPX not found. Binary compression will be skipped."
        COMPRESS_BINARIES=false
    else
        COMPRESS_BINARIES=true
    fi
    
    success "All required dependencies found"
}

# Clean build directories
clean() {
    log "Cleaning build directories..."
    rm -rf "$BUILD_DIR" "$RELEASE_DIR"
    mkdir -p "$BUILD_DIR" "$RELEASE_DIR"
    success "Build directories cleaned"
}

# Build for specific platform
build_platform() {
    local platform=$1
    local os=$(echo $platform | cut -d'-' -f1)
    local arch=$(echo $platform | cut -d'-' -f2)
    local binary_ext=""
    
    if [ "$os" = "windows" ]; then
        binary_ext=".exe"
    fi
    
    log "Building for $platform..."
    
    # Create platform-specific directory
    local platform_dir="$BUILD_DIR/$platform"
    mkdir -p "$platform_dir"
    
    # Set platform-specific environment
    export HYPE_TARGET_OS="$os"
    export HYPE_TARGET_ARCH="$arch"
    
    # Build binary
    hype build \
        --config hype.json \
        --target "$platform" \
        --output "$platform_dir/$PROJECT_NAME$binary_ext" \
        --standalone \
        --embed-runtime \
        --optimize
    
    # Verify binary was created
    if [ ! -f "$platform_dir/$PROJECT_NAME$binary_ext" ]; then
        error "Failed to build binary for $platform"
    fi
    
    # Compress binary if UPX is available
    if [ "$COMPRESS_BINARIES" = true ] && [ "$os" != "darwin" ]; then
        log "Compressing binary for $platform..."
        upx --best "$platform_dir/$PROJECT_NAME$binary_ext" 2>/dev/null || warning "Failed to compress binary for $platform"
    fi
    
    # Generate checksums
    cd "$platform_dir"
    if command -v sha256sum &> /dev/null; then
        sha256sum "$PROJECT_NAME$binary_ext" > "$PROJECT_NAME.sha256"
    elif command -v shasum &> /dev/null; then
        shasum -a 256 "$PROJECT_NAME$binary_ext" > "$PROJECT_NAME.sha256"
    fi
    cd - > /dev/null
    
    success "Built binary for $platform"
}

# Package release archives
package_releases() {
    log "Packaging release archives..."
    
    for platform in "${PLATFORMS[@]}"; do
        local os=$(echo $platform | cut -d'-' -f1)
        local arch=$(echo $platform | cut -d'-' -f2)
        local platform_dir="$BUILD_DIR/$platform"
        local binary_ext=""
        
        if [ "$os" = "windows" ]; then
            binary_ext=".exe"
        fi
        
        if [ ! -d "$platform_dir" ]; then
            warning "Skipping packaging for $platform - build not found"
            continue
        fi
        
        log "Packaging $platform..."
        
        # Create package directory
        local package_name="$PROJECT_NAME-v$VERSION-$platform"
        local package_dir="$RELEASE_DIR/$package_name"
        mkdir -p "$package_dir"
        
        # Copy binary and metadata
        cp "$platform_dir/$PROJECT_NAME$binary_ext" "$package_dir/"
        cp "$platform_dir/$PROJECT_NAME.sha256" "$package_dir/" 2>/dev/null || true
        cp README.md "$package_dir/" 2>/dev/null || true
        cp LICENSE "$package_dir/" 2>/dev/null || true
        
        # Create install script for Unix systems
        if [ "$os" != "windows" ]; then
            cat > "$package_dir/install.sh" << 'EOF'
#!/bin/bash
# HBOS Installation Script

set -e

INSTALL_DIR="/usr/local/bin"
BINARY_NAME="hbos"

echo "Installing HBOS..."

# Check if running as root for system-wide installation
if [ "$EUID" -eq 0 ]; then
    echo "Installing system-wide to $INSTALL_DIR"
else
    INSTALL_DIR="$HOME/.local/bin"
    echo "Installing to user directory $INSTALL_DIR"
    mkdir -p "$INSTALL_DIR"
fi

# Copy binary
cp "$BINARY_NAME" "$INSTALL_DIR/"
chmod +x "$INSTALL_DIR/$BINARY_NAME"

# Verify installation
if command -v hbos &> /dev/null; then
    echo "✓ HBOS installed successfully!"
    echo "Run 'hbos --help' to get started."
else
    echo "⚠ Installation complete, but 'hbos' not found in PATH."
    echo "You may need to add $INSTALL_DIR to your PATH."
    echo "Add this to your shell profile (.bashrc, .zshrc, etc.):"
    echo "export PATH=\"$INSTALL_DIR:\$PATH\""
fi
EOF
            chmod +x "$package_dir/install.sh"
        else
            # Create PowerShell install script for Windows
            cat > "$package_dir/install.ps1" << 'EOF'
# HBOS Installation Script for Windows

$ErrorActionPreference = "Stop"

Write-Host "Installing HBOS..."

$BinaryName = "hbos.exe"
$InstallDir = "$env:LOCALAPPDATA\hbos"
$BinaryPath = "$InstallDir\$BinaryName"

# Create install directory
if (!(Test-Path $InstallDir)) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
}

# Copy binary
Copy-Item $BinaryName $BinaryPath -Force

# Add to PATH if not already there
$CurrentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($CurrentPath -notlike "*$InstallDir*") {
    $NewPath = "$CurrentPath;$InstallDir"
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    Write-Host "Added $InstallDir to PATH"
}

Write-Host "✓ HBOS installed successfully!"
Write-Host "Restart your terminal and run 'hbos --help' to get started."
EOF
        fi
        
        # Create archive
        cd "$RELEASE_DIR"
        if [ "$os" = "windows" ]; then
            zip -r "$package_name.zip" "$package_name/"
        else
            tar -czf "$package_name.tar.gz" "$package_name/"
        fi
        cd - > /dev/null
        
        # Generate package checksum
        cd "$RELEASE_DIR"
        if [ "$os" = "windows" ]; then
            if command -v sha256sum &> /dev/null; then
                sha256sum "$package_name.zip" > "$package_name.zip.sha256"
            elif command -v shasum &> /dev/null; then
                shasum -a 256 "$package_name.zip" > "$package_name.zip.sha256"
            fi
        else
            if command -v sha256sum &> /dev/null; then
                sha256sum "$package_name.tar.gz" > "$package_name.tar.gz.sha256"
            elif command -v shasum &> /dev/null; then
                shasum -a 256 "$package_name.tar.gz" > "$package_name.tar.gz.sha256"
            fi
        fi
        cd - > /dev/null
        
        success "Packaged $platform"
    done
}

# Generate release metadata
generate_metadata() {
    log "Generating release metadata..."
    
    local metadata_file="$RELEASE_DIR/release-metadata.json"
    
    cat > "$metadata_file" << EOF
{
  "version": "$VERSION",
  "build_date": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "git_commit": "$(git rev-parse HEAD 2>/dev/null || echo 'unknown')",
  "git_branch": "$(git branch --show-current 2>/dev/null || echo 'unknown')",
  "platforms": [
EOF

    local first=true
    for platform in "${PLATFORMS[@]}"; do
        local os=$(echo $platform | cut -d'-' -f1)
        local platform_dir="$BUILD_DIR/$platform"
        
        if [ ! -d "$platform_dir" ]; then
            continue
        fi
        
        if [ "$first" = true ]; then
            first=false
        else
            echo "," >> "$metadata_file"
        fi
        
        local binary_ext=""
        if [ "$os" = "windows" ]; then
            binary_ext=".exe"
        fi
        
        local binary_size=$(stat -f%z "$platform_dir/$PROJECT_NAME$binary_ext" 2>/dev/null || stat -c%s "$platform_dir/$PROJECT_NAME$binary_ext" 2>/dev/null || echo 0)
        local checksum=$(cat "$platform_dir/$PROJECT_NAME.sha256" 2>/dev/null | cut -d' ' -f1 || echo "")
        
        cat >> "$metadata_file" << EOF
    {
      "platform": "$platform",
      "os": "$os",
      "arch": "$(echo $platform | cut -d'-' -f2)",
      "binary_size": $binary_size,
      "sha256": "$checksum"
    }
EOF
    done
    
    cat >> "$metadata_file" << EOF
  ]
}
EOF
    
    success "Generated release metadata"
}

# Main build process
main() {
    log "Starting cross-platform build for HBOS v$VERSION"
    
    check_dependencies
    clean
    
    # Build for each platform
    for platform in "${PLATFORMS[@]}"; do
        if build_platform "$platform"; then
            success "✓ $platform"
        else
            error "✗ Failed to build for $platform"
        fi
    done
    
    package_releases
    generate_metadata
    
    success "Cross-platform build completed!"
    log "Release artifacts available in: $RELEASE_DIR"
    
    # Show summary
    echo ""
    echo "Build Summary:"
    echo "=============="
    echo "Version: $VERSION"
    echo "Platforms built: ${#PLATFORMS[@]}"
    echo ""
    ls -la "$RELEASE_DIR"
}

# Handle script arguments
case "${1:-}" in
    clean)
        clean
        ;;
    check)
        check_dependencies
        ;;
    *)
        main
        ;;
esac