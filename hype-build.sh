#!/usr/bin/env bash

#
# Enhanced Hype-based build system for HBOS
# Complete cross-platform build with ANS-104 plugin bundling
# Production-ready release management
#

set -eo pipefail

# Configuration
PROJECT_NAME="hbos"
BUILD_DIR="dist"
RELEASE_DIR="releases"
VERSION=$(grep '"version"' hype.json | head -n1 | cut -d'"' -f4 || echo "0.1.0")
CHECKSUM_FILE="checksums.sha256"

# Build configuration
HYPE_BUILD_FLAGS=(
    "--optimize" "size"
    "--embed-runtime"
    "--standalone"
    "--compress"
    "--plugins" "ans104"
)

# UPX compression settings
UPX_ENABLED=true
UPX_LEVEL="9"
UPX_ARGS=("--best" "--lzma" "--strip-relocs=0")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m' 
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# Platform mappings with complete cross-platform support
get_platform_mapping() {
    case "$1" in
        "linux-x64") echo "linux amd64" ;;
        "linux-arm64") echo "linux arm64" ;;
        "darwin-x64") echo "darwin amd64" ;;
        "darwin-arm64") echo "darwin arm64" ;;
        "windows-x64") echo "windows amd64" ;;
        *) echo "unknown unknown" ;;
    esac
}

# Supported platforms
PLATFORMS=(
    "linux-x64"
    "linux-arm64"
    "darwin-x64"
    "darwin-arm64" 
    "windows-x64"
)

# Build profile flags
get_build_profile() {
    case "$1" in
        "dev") echo "--debug --no-compress --no-upx" ;;
        "release") echo "--optimize size --compress --upx" ;;
        "minimal") echo "--optimize size --strip-debug --compress --upx" ;;
        *) echo "--optimize size --compress --upx" ;;
    esac
}

# Enhanced utility functions
log() {
    echo -e "${BLUE}[BUILD]${NC} $*"
}

info() {
    echo -e "${CYAN}[INFO]${NC} $*"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $*"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $*"
}

error() {
    echo -e "${RED}[ERROR]${NC} $*" >&2
    exit 1
}

debug() {
    if [[ "${DEBUG:-}" == "1" ]]; then
        echo -e "${MAGENTA}[DEBUG]${NC} $*"
    fi
}

# Progress indicator
show_progress() {
    local message="$1"
    local current="$2"
    local total="$3"
    printf "\r${CYAN}[%d/%d]${NC} %s" "$current" "$total" "$message"
    if [[ "$current" == "$total" ]]; then
        echo
    fi
}

# Timer functions
timer_start() {
    echo "$SECONDS"
}

timer_end() {
    local start_time="$1"
    local elapsed=$((SECONDS - start_time))
    printf "%d:%02d" $((elapsed / 60)) $((elapsed % 60))
}

# File size formatting
format_size() {
    local size="$1"
    if [[ "$size" -gt 1073741824 ]]; then
        printf "%.1fGB" "$(bc -l <<< "scale=1; $size/1073741824")"
    elif [[ "$size" -gt 1048576 ]]; then
        printf "%.1fMB" "$(bc -l <<< "scale=1; $size/1048576")"
    elif [[ "$size" -gt 1024 ]]; then
        printf "%.1fKB" "$(bc -l <<< "scale=1; $size/1024")"
    else
        printf "%dB" "$size"
    fi
}

# Enhanced dependency checking
check_dependencies() {
    log "Checking build dependencies..."
    local missing_deps=()
    local optional_deps=()
    
    # Required dependencies
    if ! command -v hype >/dev/null 2>&1; then
        missing_deps+=("hype")
    else
        local hype_version=$(hype --version 2>/dev/null | head -n1 || echo "unknown")
        info "Hype runtime: $hype_version"
    fi
    
    # Optional but recommended
    if ! command -v upx >/dev/null 2>&1; then
        optional_deps+=("upx")
        UPX_ENABLED=false
    fi
    
    if ! command -v file >/dev/null 2>&1; then
        optional_deps+=("file")
    fi
    
    if ! command -v shasum >/dev/null 2>&1 && ! command -v sha256sum >/dev/null 2>&1; then
        optional_deps+=("shasum or sha256sum")
    fi
    
    # Report missing dependencies
    if [[ ${#missing_deps[@]} -gt 0 ]]; then
        error "Missing required dependencies: ${missing_deps[*]}"
    fi
    
    if [[ ${#optional_deps[@]} -gt 0 ]]; then
        warn "Missing optional dependencies: ${optional_deps[*]}"
    fi
    
    # Check plugin availability
    check_plugins
    
    success "Dependencies check passed"
}

# Check Hype plugins
check_plugins() {
    log "Checking Hype plugins..."
    
    if ! hype plugin list 2>/dev/null | grep -q "ans104"; then
        warn "ANS-104 plugin not installed. Some features may not work."
        info "Install with: hype plugin install hype-plugin-ans104"
    else
        success "✓ ANS-104 plugin available"
    fi
    
    # Verify plugin functionality
    if hype run -e "local ans104 = require('ans104'); print('Plugin OK')" >/dev/null 2>&1; then
        debug "ANS-104 plugin functional test passed"
    else
        warn "ANS-104 plugin failed functionality test"
    fi
}

# Validate Hype project
validate_project() {
    log "Validating Hype project configuration..."
    
    if [[ ! -f "hype.json" ]]; then
        error "hype.json not found"
    fi
    
    if [[ ! -f "hbos.lua" ]]; then
        error "Entry point hbos.lua not found"
    fi
    
    # Test syntax of main entry point
    if ! hype check hbos.lua >/dev/null 2>&1; then
        error "Syntax errors in hbos.lua"
    fi
    
    success "Project validation passed"
}

# Run tests using Hype
run_tests() {
    log "Running tests with Hype runtime..."
    
    if [[ -d "tests" ]]; then
        # Run Lua tests with Hype runtime for better compatibility
        if ! hype run tests/runner.lua --plugins ans104 2>/dev/null; then
            warn "Tests failed or test runner not found"
        else
            success "Tests passed"
        fi
    else
        warn "No tests directory found"
    fi
}

# Enhanced build for single platform
build_single() {
    local platform="$1"
    local output_name="$2"
    local profile="${3:-release}"
    local build_start_time
    
    build_start_time=$(timer_start)
    log "Building for $platform (profile: $profile)..."
    
    # Extract GOOS and GOARCH from platform mapping
    local goos_goarch=$(get_platform_mapping "$platform")
    local goos=$(echo "$goos_goarch" | cut -d' ' -f1)
    local goarch=$(echo "$goos_goarch" | cut -d' ' -f2)
    
    # Add .exe extension for Windows
    if [[ "$goos" == "windows" ]]; then
        output_name="${output_name}.exe"
    fi
    
    # Set environment variables for cross-compilation
    export HYPE_TARGET_OS="$goos"
    export HYPE_TARGET_ARCH="$goarch"
    
    debug "Building with environment: HYPE_TARGET_OS=$goos, HYPE_TARGET_ARCH=$goarch"
    
    # Prepare build flags based on profile
    local build_flags=("${HYPE_BUILD_FLAGS[@]}")
    local profile_flags=$(get_build_profile "$profile")
    if [[ "$profile" == "dev" ]]; then
        build_flags=("--debug" "--no-compress" "--plugins" "ans104")
    elif [[ "$profile" == "minimal" ]]; then
        build_flags+=("--strip-debug")
    fi
    
    # Build with Hype
    local hype_cmd=(
        "hype" "build" "hbos.lua"
        "--config" "hype.json"
        "--output" "$output_name"
        "${build_flags[@]}"
    )
    
    debug "Executing: ${hype_cmd[*]}"
    
    if "${hype_cmd[@]}"; then
        local build_time
        build_time=$(timer_end "$build_start_time")
        
        # Get file size
        local file_size
        file_size=$(stat -f%z "$output_name" 2>/dev/null || stat -c%s "$output_name" 2>/dev/null || echo "0")
        local formatted_size
        formatted_size=$(format_size "$file_size")
        
        # Compress with UPX if enabled and not macOS
        if [[ "$UPX_ENABLED" == "true" ]] && [[ "$goos" != "darwin" ]] && [[ "$profile" != "dev" ]]; then
            local upx_start_time
            upx_start_time=$(timer_start)
            log "Compressing $output_name with UPX (level $UPX_LEVEL)..."
            
            local original_size="$file_size"
            if upx "${UPX_ARGS[@]}" "$output_name" >/dev/null 2>&1; then
                local compressed_size
                compressed_size=$(stat -f%z "$output_name" 2>/dev/null || stat -c%s "$output_name" 2>/dev/null || echo "0")
                local compression_ratio
                compression_ratio=$(bc -l <<< "scale=1; (1 - $compressed_size/$original_size)*100" 2>/dev/null || echo "0")
                local upx_time
                upx_time=$(timer_end "$upx_start_time")
                
                info "UPX compressed: $(format_size "$original_size") → $(format_size "$compressed_size") (${compression_ratio}% reduction) in ${upx_time}"
                formatted_size=$(format_size "$compressed_size")
            else
                warn "UPX compression failed for $platform"
            fi
        fi
        
        success "Built $output_name for $platform ($formatted_size) in $build_time"
        
        # Display detailed file info
        if command -v file >/dev/null 2>&1; then
            local file_type
            file_type=$(file "$output_name" 2>/dev/null | sed 's/.*: //' || echo "unknown")
            info "Type: $file_type"
        fi
        
        # Generate checksum
        generate_checksum "$output_name"
        
    else
        local build_time
        build_time=$(timer_end "$build_start_time")
        error "Build failed for $platform after $build_time"
    fi
    
    unset HYPE_TARGET_OS HYPE_TARGET_ARCH
}

# Build for current platform
build_current() {
    log "Building for current platform..."
    mkdir -p "$BUILD_DIR"
    
    build_single "$(get_current_platform)" "$BUILD_DIR/$PROJECT_NAME"
    
    success "Current platform build completed"
}

# Build for all platforms
build_all() {
    local profile="${1:-release}"
    local build_all_start_time
    
    build_all_start_time=$(timer_start)
    log "Building for all platforms (profile: $profile)..."
    mkdir -p "$BUILD_DIR"
    
    # Clean previous builds
    rm -f "$BUILD_DIR"/* 2>/dev/null || true
    
    local total_platforms=${#PLATFORMS[@]}
    local current_platform=1
    local build_summary=()
    
    for platform in "${PLATFORMS[@]}"; do
        show_progress "Building $platform..." "$current_platform" "$total_platforms"
        
        local output_name="$BUILD_DIR/${PROJECT_NAME}-${platform}"
        local platform_start_time
        platform_start_time=$(timer_start)
        
        if build_single "$platform" "$output_name" "$profile"; then
            local platform_time
            platform_time=$(timer_end "$platform_start_time")
            local file_size
            file_size=$(stat -f%z "$output_name" 2>/dev/null || stat -c%s "$output_name" 2>/dev/null || echo "0")
            build_summary+=("$platform: $(format_size "$file_size") ($platform_time)")
        else
            build_summary+=("$platform: FAILED")
        fi
        
        current_platform=$((current_platform + 1))
    done
    
    local build_all_time
    build_all_time=$(timer_end "$build_all_start_time")
    
    echo
    success "Cross-platform build completed in $build_all_time"
    
    # Show build summary
    info "Build Summary:"
    for summary in "${build_summary[@]}"; do
        echo "  $summary"
    done
    
    # Generate combined checksums
    if ls "$BUILD_DIR"/* >/dev/null 2>&1; then
        rm -f "$BUILD_DIR/$CHECKSUM_FILE"
        for binary in "$BUILD_DIR"/*; do
            if [[ -f "$binary" && ! "$binary" =~ $CHECKSUM_FILE ]]; then
                generate_checksum "$binary"
            fi
        done
        info "Checksums saved to $BUILD_DIR/$CHECKSUM_FILE"
    fi
}

# Get current platform
get_current_platform() {
    local os=$(uname -s | tr '[:upper:]' '[:lower:]')
    local arch=$(uname -m)
    
    case "$arch" in
        x86_64) arch="x64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) arch="x64" ;;
    esac
    
    echo "${os}-${arch}"
}

# Install locally
install_local() {
    log "Installing HBOS locally..."
    
    if [[ ! -f "$BUILD_DIR/$PROJECT_NAME" ]]; then
        error "Binary not found. Run build first."
    fi
    
    # Determine install path
    local install_dir
    if [[ "$OSTYPE" == "darwin"* ]]; then
        install_dir="/usr/local/bin"
    elif [[ -d "/usr/local/bin" ]]; then
        install_dir="/usr/local/bin"
    else
        install_dir="$HOME/.local/bin"
        mkdir -p "$install_dir"
    fi
    
    # Copy binary
    if cp "$BUILD_DIR/$PROJECT_NAME" "$install_dir/"; then
        chmod +x "$install_dir/$PROJECT_NAME"
        success "Installed to $install_dir/$PROJECT_NAME"
        
        # Check if it's in PATH
        if command -v "$PROJECT_NAME" >/dev/null 2>&1; then
            success "HBOS is now available in your PATH"
        else
            warn "Add $install_dir to your PATH to use 'hbos' command globally"
        fi
    else
        error "Failed to install binary (permission denied?)"
    fi
}

# Clean build artifacts
clean() {
    log "Cleaning build artifacts..."
    rm -rf "$BUILD_DIR" "$RELEASE_DIR"
    success "Cleaned build artifacts"
}

# Checksum generation
generate_checksum() {
    local file="$1"
    local checksum_cmd
    
    if command -v shasum >/dev/null 2>&1; then
        checksum_cmd="shasum -a 256"
    elif command -v sha256sum >/dev/null 2>&1; then
        checksum_cmd="sha256sum"
    else
        warn "No checksum tool available (shasum/sha256sum)"
        return 1
    fi
    
    local checksum
    checksum=$($checksum_cmd "$file" | awk '{print $1}')
    local filename
    filename=$(basename "$file")
    
    # Create or append to checksum file in same directory
    local checksum_file
    checksum_file="$(dirname "$file")/$CHECKSUM_FILE"
    echo "$checksum  $filename" >> "$checksum_file"
    
    debug "Generated checksum for $filename: $checksum"
}

# Verify checksums
verify_checksums() {
    local directory="$1"
    local checksum_file="$directory/$CHECKSUM_FILE"
    
    if [[ ! -f "$checksum_file" ]]; then
        warn "No checksum file found in $directory"
        return 1
    fi
    
    log "Verifying checksums in $directory..."
    
    local checksum_cmd
    if command -v shasum >/dev/null 2>&1; then
        checksum_cmd="shasum -a 256 -c"
    elif command -v sha256sum >/dev/null 2>&1; then
        checksum_cmd="sha256sum -c"
    else
        error "No checksum verification tool available"
    fi
    
    if (cd "$directory" && $checksum_cmd "$CHECKSUM_FILE" >/dev/null 2>&1); then
        success "All checksums verified"
    else
        error "Checksum verification failed"
    fi
}

# Development mode with hot reload
dev() {
    log "Starting development mode with hot reload..."
    
    # Create a dev build first
    mkdir -p "$BUILD_DIR"
    build_single "$(get_current_platform)" "$BUILD_DIR/$PROJECT_NAME" "dev"
    
    # File watcher with hot reload
    local watch_files=("src/" "hbos.lua" "hype.json")
    local reload_command="$BUILD_DIR/$PROJECT_NAME --debug"
    
    if command -v inotifywait >/dev/null 2>&1; then
        log "Using inotifywait for file watching..."
        while inotifywait -r -e modify,create,delete "${watch_files[@]}" >/dev/null 2>&1; do
            log "Files changed, rebuilding..."
            if build_single "$(get_current_platform)" "$BUILD_DIR/$PROJECT_NAME" "dev" >/dev/null 2>&1; then
                success "Hot reload: build successful"
                info "Run with: $reload_command"
            else
                warn "Hot reload: build failed"
            fi
        done
    elif command -v fswatch >/dev/null 2>&1; then
        log "Using fswatch for file watching..."
        fswatch -o "${watch_files[@]}" | while read; do
            log "Files changed, rebuilding..."
            if build_single "$(get_current_platform)" "$BUILD_DIR/$PROJECT_NAME" "dev" >/dev/null 2>&1; then
                success "Hot reload: build successful"
                info "Run with: $reload_command"
            else
                warn "Hot reload: build failed"
            fi
        done
    else
        warn "File watcher not available. Install inotifywait (Linux) or fswatch (macOS)."
        log "Running single syntax check..."
        if hype check hbos.lua --plugins ans104; then
            success "Syntax check passed"
            info "Development build available at: $BUILD_DIR/$PROJECT_NAME"
        else
            error "Syntax errors detected"
        fi
    fi
}

# Release management
create_release() {
    local release_version="$1"
    local release_tag="v$release_version"
    
    log "Creating release $release_tag..."
    
    # Create release directory structure
    local release_base="$RELEASE_DIR/$release_tag"
    mkdir -p "$release_base"
    
    # Build all platforms
    local total_platforms=${#PLATFORMS[@]}
    local current_platform=1
    
    for platform in "${PLATFORMS[@]}"; do
        show_progress "Building $platform..." "$current_platform" "$total_platforms"
        
        local platform_dir="$release_base/$PROJECT_NAME-$release_tag-$platform"
        mkdir -p "$platform_dir"
        
        # Build for platform
        build_single "$platform" "$platform_dir/$PROJECT_NAME" "release"
        
        # Copy documentation and metadata
        copy_release_files "$platform_dir" "$platform"
        
        # Create platform-specific archive
        create_platform_archive "$platform_dir" "$platform" "$release_tag"
        
        current_platform=$((current_platform + 1))
    done
    
    # Generate release manifest
    generate_release_manifest "$release_base" "$release_tag"
    
    success "Release $release_tag created in $RELEASE_DIR/"
    info "Archives: $(ls -1 "$release_base"/*.{tar.gz,zip} 2>/dev/null | wc -l | tr -d ' ') files"
    info "Total size: $(du -sh "$release_base" | cut -f1)"
}

# Copy files for release
copy_release_files() {
    local target_dir="$1"
    local platform="$2"
    
    # Essential files
    cp README.md "$target_dir/" 2>/dev/null || warn "README.md not found"
    cp LICENSE "$target_dir/" 2>/dev/null || warn "LICENSE not found"
    cp CHANGELOG.md "$target_dir/" 2>/dev/null || warn "CHANGELOG.md not found"
    
    # Configuration templates
    if [[ -f "hbos.json" ]]; then
        cp hbos.json "$target_dir/hbos.json.example"
    fi
    
    # Platform-specific installation instructions
    create_install_instructions "$target_dir" "$platform"
}

# Create installation instructions
create_install_instructions() {
    local target_dir="$1"
    local platform="$2"
    
    local goos_goarch=$(get_platform_mapping "$platform")
    local goos=$(echo "$goos_goarch" | cut -d' ' -f1)
    
    local install_file="$target_dir/INSTALL.txt"
    
    cat > "$install_file" << EOF
HBOS Installation Instructions
=============================

Platform: $platform
Version: $VERSION

Quick Install:
1. Extract this archive to a directory of your choice
2. Add the directory to your PATH environment variable
3. Run 'hbos --help' to verify installation

Manual Install:
EOF
    
    if [[ "$goos" == "windows" ]]; then
        cat >> "$install_file" << 'EOF'
1. Copy hbos.exe to C:\Program Files\HBOS\ (or preferred location)
2. Add C:\Program Files\HBOS to your PATH environment variable
3. Open a new Command Prompt and run 'hbos --help'

Alternatively, you can run hbos.exe directly from this directory.
EOF
    else
        cat >> "$install_file" << 'EOF'
1. Copy hbos to /usr/local/bin (or another directory in your PATH):
   sudo cp hbos /usr/local/bin/
   sudo chmod +x /usr/local/bin/hbos

2. Or install to user directory:
   mkdir -p ~/.local/bin
   cp hbos ~/.local/bin/
   chmod +x ~/.local/bin/hbos
   
   Ensure ~/.local/bin is in your PATH:
   export PATH="$HOME/.local/bin:$PATH"

3. Verify installation:
   hbos --help
EOF
    fi
    
    cat >> "$install_file" << EOF

Configuration:
- Default wallet location: ~/hbos.json
- Set WALLET environment variable for custom wallet path
- Set URL environment variable for custom Hyperbeam endpoint

For more information, see README.md
EOF
}

# Create platform-specific archives
create_platform_archive() {
    local platform_dir="$1"
    local platform="$2"
    local release_tag="$3"
    
    local goos_goarch=$(get_platform_mapping "$platform")
    local goos=$(echo "$goos_goarch" | cut -d' ' -f1)
    local archive_name="$PROJECT_NAME-$release_tag-$platform"
    
    (cd "$(dirname "$platform_dir")" || exit 1
        if [[ "$goos" == "windows" ]]; then
            zip -q -r "${archive_name}.zip" "$(basename "$platform_dir")"
        else
            tar -czf "${archive_name}.tar.gz" "$(basename "$platform_dir")"
        fi
    )
    
    # Generate checksum for archive
    if [[ "$goos" == "windows" ]]; then
        generate_checksum "$(dirname "$platform_dir")/${archive_name}.zip"
    else
        generate_checksum "$(dirname "$platform_dir")/${archive_name}.tar.gz"
    fi
    
    # Remove directory after archiving
    rm -rf "$platform_dir"
}

# Generate release manifest
generate_release_manifest() {
    local release_base="$1"
    local release_tag="$2"
    
    local manifest_file="$release_base/manifest.json"
    
    cat > "$manifest_file" << EOF
{
  "release": "$release_tag",
  "version": "$VERSION",
  "project": "$PROJECT_NAME",
  "created": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "platforms": [
EOF
    
    local first=true
    for platform in "${PLATFORMS[@]}"; do
        if [[ "$first" == "false" ]]; then
            echo "    ," >> "$manifest_file"
        fi
        first=false
        
        local goos_goarch=$(get_platform_mapping "$platform")
        local goos=$(echo "$goos_goarch" | cut -d' ' -f1)
        local extension=""
        if [[ "$goos" == "windows" ]]; then
            extension=".zip"
        else
            extension=".tar.gz"
        fi
        
        local archive_file="$PROJECT_NAME-$release_tag-$platform$extension"
        local file_size="0"
        if [[ -f "$release_base/$archive_file" ]]; then
            file_size=$(stat -f%z "$release_base/$archive_file" 2>/dev/null || stat -c%s "$release_base/$archive_file" 2>/dev/null || echo "0")
        fi
        
        cat >> "$manifest_file" << EOF
    {
      "platform": "$platform",
      "os": "$goos",
      "arch": "$(echo "$goos_goarch" | cut -d' ' -f2)",
      "filename": "$archive_file",
      "size": $file_size
    }
EOF
    done
    
    cat >> "$manifest_file" << EOF
  ]
}
EOF
    
    info "Release manifest created: $manifest_file"
}

# Show usage
usage() {
    cat << EOF
Usage: $0 <command> [options]

Build Commands:
  build [profile]    Build for current platform (profiles: dev, release, minimal)
  build-all [profile] Build for all platforms  
  clean             Clean build artifacts
  
Development Commands:
  dev               Start development mode with hot reload
  test              Run tests using Hype runtime
  check             Check dependencies and plugins
  validate          Validate project configuration

Release Commands:
  release [version] Create full release with all platforms
  package           Package existing builds into archives
  verify            Verify build checksums

Installation:
  install           Install locally to system PATH
  uninstall         Remove from system PATH

Information:
  info              Show build configuration
  version           Show version information
  platforms         List supported platforms
  help              Show this help

Environment Variables:
  DEBUG=1           Enable debug output
  UPX_ENABLED=0     Disable UPX compression
  HYPE_BUILD_PROFILE Set build profile (dev, release, minimal)

Examples:
  $0 build dev              # Development build
  $0 build-all release      # Release builds for all platforms
  $0 dev                    # Start development with hot reload
  $0 release 1.0.0          # Create full release
  $0 check                  # Check dependencies

EOF
}

# Additional utility commands
show_version() {
    echo "HBOS Build System v$VERSION"
    echo "Hype Runtime: $(hype --version 2>/dev/null | head -n1 || echo 'not found')"
    echo "Project: $PROJECT_NAME"
    echo "Build profiles: ${!BUILD_PROFILES[*]}"
}

show_platforms() {
    echo "Supported platforms:"
    for platform in "${PLATFORMS[@]}"; do
        local goos_goarch=$(get_platform_mapping "$platform")
        printf "  %-15s %s\n" "$platform" "$goos_goarch"
    done
}

show_info() {
    echo "=== HBOS Build Configuration ==="
    echo "Project: $PROJECT_NAME"
    echo "Version: $VERSION"
    echo "Build directory: $BUILD_DIR"
    echo "Release directory: $RELEASE_DIR"
    echo ""
    echo "Build flags: ${HYPE_BUILD_FLAGS[*]}"
    echo "UPX enabled: $UPX_ENABLED"
    if [[ "$UPX_ENABLED" == "true" ]]; then
        echo "UPX level: $UPX_LEVEL"
        echo "UPX args: ${UPX_ARGS[*]}"
    fi
    echo ""
    show_platforms
    echo ""
    echo "Dependencies:"
    hype --version 2>/dev/null | head -n1 | sed 's/^/  Hype: /' || echo "  Hype: not found"
    upx --version 2>/dev/null | head -n1 | sed 's/^/  UPX: /' || echo "  UPX: not found"
    file --version 2>/dev/null | head -n1 | sed 's/^/  file: /' || echo "  file: not found"
}

# Uninstall function
uninstall_local() {
    log "Uninstalling HBOS..."
    
    local install_paths=(
        "/usr/local/bin/$PROJECT_NAME"
        "$HOME/.local/bin/$PROJECT_NAME"
        "/opt/local/bin/$PROJECT_NAME"
    )
    
    local removed=false
    for path in "${install_paths[@]}"; do
        if [[ -f "$path" ]]; then
            if rm "$path" 2>/dev/null; then
                success "Removed $path"
                removed=true
            else
                warn "Failed to remove $path (permission denied?)"
            fi
        fi
    done
    
    if [[ "$removed" == "false" ]]; then
        warn "HBOS not found in common install locations"
    else
        success "HBOS uninstalled successfully"
    fi
}

# Package existing builds
package_builds() {
    log "Packaging existing builds..."
    
    if [[ ! -d "$BUILD_DIR" ]] || [[ -z "$(ls -A "$BUILD_DIR" 2>/dev/null)" ]]; then
        error "No builds found. Run 'build-all' first."
    fi
    
    mkdir -p "$RELEASE_DIR"
    
    # Package current builds
    local timestamp
    timestamp=$(date +"%Y%m%d-%H%M%S")
    local package_dir="$RELEASE_DIR/package-$timestamp"
    
    cp -r "$BUILD_DIR" "$package_dir"
    
    # Create archive
    (cd "$RELEASE_DIR" && tar -czf "hbos-package-$timestamp.tar.gz" "package-$timestamp")
    generate_checksum "$RELEASE_DIR/hbos-package-$timestamp.tar.gz"
    
    rm -rf "$package_dir"
    
    success "Package created: hbos-package-$timestamp.tar.gz"
}

# Main command handling with enhanced options
main() {
    local command="${1:-help}"
    local option="${2:-}"
    
    # Handle environment variables
    if [[ "${DEBUG:-}" == "1" ]]; then
        set -x
    fi
    
    if [[ "${UPX_ENABLED:-}" == "0" ]]; then
        UPX_ENABLED=false
    fi
    
    case "$command" in
        build)
            local profile="${option:-${HYPE_BUILD_PROFILE:-release}}"
            check_dependencies
            validate_project
            mkdir -p "$BUILD_DIR"
            build_single "$(get_current_platform)" "$BUILD_DIR/$PROJECT_NAME" "$profile"
            ;;
        build-all)
            local profile="${option:-${HYPE_BUILD_PROFILE:-release}}"
            check_dependencies
            validate_project
            build_all "$profile"
            ;;
        test)
            check_dependencies
            run_tests
            ;;
        clean)
            clean
            ;;
        install)
            install_local
            ;;
        uninstall)
            uninstall_local
            ;;
        dev)
            check_dependencies
            dev
            ;;
        check)
            check_dependencies
            ;;
        validate)
            validate_project
            ;;
        release)
            local release_version="${option:-$VERSION}"
            check_dependencies
            validate_project
            create_release "$release_version"
            ;;
        package)
            package_builds
            ;;
        verify)
            local directory="${option:-$RELEASE_DIR}"
            verify_checksums "$directory"
            ;;
        version|-v|--version)
            show_version
            ;;
        platforms)
            show_platforms
            ;;
        info)
            show_info
            ;;
        help|--help|-h)
            usage
            ;;
        *)
            error "Unknown command: $command"
            usage
            exit 1
            ;;
    esac
}

main "$@"