#!/bin/bash

# HBOS Installation Script for Unix systems (Linux, macOS)
# Automatically detects platform and installs the appropriate binary

set -e

# Configuration
PROJECT_NAME="hbos"
GITHUB_REPO="hyperbeam/hbos"
INSTALL_DIR_SYSTEM="/usr/local/bin"
INSTALL_DIR_USER="$HOME/.local/bin"
CONFIG_DIR_USER="$HOME/.config/hbos"
SHELL_PROFILES=(".bashrc" ".zshrc" ".profile" ".bash_profile")

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[INSTALL]${NC} $1"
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

# Detect platform
detect_platform() {
    local os=""
    local arch=""
    
    # Detect OS
    case "$(uname -s)" in
        Linux*)
            os="linux"
            ;;
        Darwin*)
            os="darwin"
            ;;
        *)
            error "Unsupported operating system: $(uname -s)"
            ;;
    esac
    
    # Detect architecture
    case "$(uname -m)" in
        x86_64)
            arch="x64"
            ;;
        arm64|aarch64)
            arch="arm64"
            ;;
        *)
            error "Unsupported architecture: $(uname -m)"
            ;;
    esac
    
    echo "${os}-${arch}"
}

# Check if running with sudo/root
is_root() {
    [ "$EUID" -eq 0 ]
}

# Check dependencies
check_dependencies() {
    log "Checking system dependencies..."
    
    # Check for curl or wget
    if ! command -v curl >/dev/null && ! command -v wget >/dev/null; then
        error "Neither curl nor wget found. Please install one of them."
    fi
    
    # Check for tar
    if ! command -v tar >/dev/null; then
        error "tar command not found. Please install tar."
    fi
    
    # Check for unzip (for fallback)
    if ! command -v unzip >/dev/null; then
        warning "unzip not found. Some archive formats may not be supported."
    fi
    
    success "System dependencies check passed"
}

# Download file with progress
download_file() {
    local url="$1"
    local output="$2"
    
    log "Downloading from: $url"
    
    if command -v curl >/dev/null; then
        curl -L --progress-bar -o "$output" "$url" || error "Download failed"
    elif command -v wget >/dev/null; then
        wget --progress=bar:force -O "$output" "$url" || error "Download failed"
    else
        error "No download tool available"
    fi
}

# Get latest release info
get_latest_release() {
    local api_url="https://api.github.com/repos/$GITHUB_REPO/releases/latest"
    local temp_file=$(mktemp)
    
    log "Fetching latest release information..."
    
    if command -v curl >/dev/null; then
        curl -s "$api_url" > "$temp_file" || error "Failed to fetch release information"
    elif command -v wget >/dev/null; then
        wget -q -O "$temp_file" "$api_url" || error "Failed to fetch release information"
    fi
    
    # Extract version and download URL (requires jq or manual parsing)
    if command -v jq >/dev/null; then
        local version=$(jq -r '.tag_name' "$temp_file" | sed 's/^v//')
        echo "$version"
    else
        # Fallback: manual parsing
        local version=$(grep '"tag_name":' "$temp_file" | sed 's/.*"tag_name": *"\([^"]*\)".*/\1/' | sed 's/^v//')
        echo "$version"
    fi
    
    rm -f "$temp_file"
}

# Install from local binary (if present)
install_local() {
    local binary_path="$1"
    local install_dir="$2"
    
    if [ ! -f "$binary_path" ]; then
        return 1
    fi
    
    log "Installing local binary..."
    
    # Make sure target directory exists
    mkdir -p "$install_dir"
    
    # Copy and make executable
    cp "$binary_path" "$install_dir/$PROJECT_NAME"
    chmod +x "$install_dir/$PROJECT_NAME"
    
    success "Local binary installed to $install_dir/$PROJECT_NAME"
    return 0
}

# Install from GitHub release
install_from_github() {
    local platform="$1"
    local install_dir="$2"
    local version="${3:-latest}"
    
    log "Installing $PROJECT_NAME for $platform..."
    
    if [ "$version" = "latest" ]; then
        version=$(get_latest_release)
        if [ -z "$version" ]; then
            error "Failed to determine latest version"
        fi
        log "Latest version: $version"
    fi
    
    # Construct download URL
    local package_name="$PROJECT_NAME-v$version-$platform"
    local archive_name="$package_name.tar.gz"
    local download_url="https://github.com/$GITHUB_REPO/releases/download/v$version/$archive_name"
    
    # Create temporary directory
    local temp_dir=$(mktemp -d)
    local archive_path="$temp_dir/$archive_name"
    
    # Download archive
    download_file "$download_url" "$archive_path"
    
    # Extract archive
    log "Extracting archive..."
    tar -xzf "$archive_path" -C "$temp_dir" || error "Failed to extract archive"
    
    # Install binary
    local extracted_dir="$temp_dir/$package_name"
    local binary_path="$extracted_dir/$PROJECT_NAME"
    
    if [ ! -f "$binary_path" ]; then
        error "Binary not found in archive"
    fi
    
    # Make sure target directory exists
    mkdir -p "$install_dir"
    
    # Copy binary and make executable
    cp "$binary_path" "$install_dir/$PROJECT_NAME"
    chmod +x "$install_dir/$PROJECT_NAME"
    
    # Verify installation
    if ! "$install_dir/$PROJECT_NAME" version >/dev/null 2>&1; then
        error "Installation verification failed"
    fi
    
    # Cleanup
    rm -rf "$temp_dir"
    
    success "HBOS installed to $install_dir/$PROJECT_NAME"
}

# Setup configuration directory
setup_config() {
    local config_dir="$CONFIG_DIR_USER"
    
    if [ ! -d "$config_dir" ]; then
        log "Creating configuration directory: $config_dir"
        mkdir -p "$config_dir"
        
        # Create default configuration file
        cat > "$config_dir/config.toml" << EOF
# HBOS Configuration File
# See https://hyperbeam.ar.io/docs/cli for full documentation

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
EOF
        
        success "Default configuration created at $config_dir/config.toml"
    fi
}

# Add to PATH
setup_path() {
    local install_dir="$1"
    local added_to_path=false
    
    # Check if already in PATH
    if echo "$PATH" | grep -q "$install_dir"; then
        success "Install directory already in PATH"
        return 0
    fi
    
    log "Adding $install_dir to PATH..."
    
    # Try to add to shell profiles
    for profile in "${SHELL_PROFILES[@]}"; do
        local profile_path="$HOME/$profile"
        if [ -f "$profile_path" ]; then
            # Check if already added
            if ! grep -q "export PATH.*$install_dir" "$profile_path" 2>/dev/null; then
                echo "" >> "$profile_path"
                echo "# Added by HBOS installer" >> "$profile_path"
                echo "export PATH=\"$install_dir:\$PATH\"" >> "$profile_path"
                log "Added to $profile_path"
                added_to_path=true
            fi
        fi
    done
    
    if [ "$added_to_path" = true ]; then
        success "Added to shell profiles. Restart your terminal or run:"
        echo "  source ~/.bashrc  # or your shell's profile"
    else
        warning "Could not automatically add to PATH."
        echo "Please add the following to your shell profile:"
        echo "  export PATH=\"$install_dir:\$PATH\""
    fi
}

# Setup shell completion (if supported)
setup_completion() {
    local install_dir="$1"
    
    # Check if hbos supports completion
    if "$install_dir/$PROJECT_NAME" completion --help >/dev/null 2>&1; then
        log "Setting up shell completion..."
        
        # Bash completion
        if [ -n "$BASH_VERSION" ] && [ -d "$HOME/.bash_completion.d" ]; then
            "$install_dir/$PROJECT_NAME" completion bash > "$HOME/.bash_completion.d/hbos"
            log "Bash completion installed"
        fi
        
        # Zsh completion (if oh-my-zsh is installed)
        if [ -n "$ZSH" ] && [ -d "$ZSH/custom/plugins" ]; then
            local zsh_dir="$ZSH/custom/plugins/hbos"
            mkdir -p "$zsh_dir"
            "$install_dir/$PROJECT_NAME" completion zsh > "$zsh_dir/_hbos"
            log "Zsh completion installed"
        fi
    fi
}

# Post-installation setup
post_install() {
    local install_dir="$1"
    
    setup_config
    setup_path "$install_dir"
    setup_completion "$install_dir"
    
    # Run initial setup
    if command -v "$install_dir/$PROJECT_NAME" >/dev/null; then
        log "Running initial setup..."
        "$install_dir/$PROJECT_NAME" setup --quiet || true
    fi
}

# Main installation function
main() {
    local force_system=false
    local force_user=false
    local version="latest"
    local platform=""
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --system)
                force_system=true
                shift
                ;;
            --user)
                force_user=true
                shift
                ;;
            --version)
                version="$2"
                shift 2
                ;;
            --platform)
                platform="$2"
                shift 2
                ;;
            --help)
                echo "HBOS Installation Script"
                echo ""
                echo "Usage: $0 [options]"
                echo ""
                echo "Options:"
                echo "  --system      Install system-wide (requires sudo)"
                echo "  --user        Install to user directory"
                echo "  --version     Specific version to install (default: latest)"
                echo "  --platform    Target platform (auto-detected if not specified)"
                echo "  --help        Show this help message"
                echo ""
                exit 0
                ;;
            *)
                warning "Unknown option: $1"
                shift
                ;;
        esac
    done
    
    log "HBOS Installation Script"
    log "========================"
    
    check_dependencies
    
    # Detect platform if not specified
    if [ -z "$platform" ]; then
        platform=$(detect_platform)
        log "Detected platform: $platform"
    fi
    
    # Determine installation directory
    local install_dir=""
    if [ "$force_system" = true ] || ([ "$force_user" != true ] && is_root); then
        install_dir="$INSTALL_DIR_SYSTEM"
        log "Installing system-wide to: $install_dir"
    else
        install_dir="$INSTALL_DIR_USER"
        log "Installing to user directory: $install_dir"
    fi
    
    # Try local installation first (if binary exists)
    if install_local "./$PROJECT_NAME" "$install_dir" || install_local "./dist/$PROJECT_NAME" "$install_dir"; then
        log "Installed from local binary"
    else
        # Download and install from GitHub
        install_from_github "$platform" "$install_dir" "$version"
    fi
    
    # Post-installation setup
    post_install "$install_dir"
    
    success "HBOS installation completed!"
    echo ""
    echo "Next steps:"
    echo "1. Restart your terminal or run: source ~/.bashrc"
    echo "2. Run 'hbos --help' to get started"
    echo "3. Configure your wallet: hbos wallet setup"
    echo ""
    echo "Documentation: https://hyperbeam.ar.io/docs/cli"
}

# Run main function
main "$@"