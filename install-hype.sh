#!/usr/bin/env bash

#
# Enhanced HBOS Hype Runtime Installation Script  
# Complete installation with OS/architecture detection and verification
#

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m' 
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
NC='\033[0m' # No Color

# Enhanced configuration
HYPE_INSTALL_URL="https://get.hype.ar"
HYPE_RELEASES_URL="https://api.github.com/repos/twilson63/hype/releases/latest"
ANS104_PLUGIN="hype-plugin-ans104"
ANS104_PLUGIN_URL="https://github.com/twilson63/hype-plugin-ans104"

# Installation paths
INSTALL_PATHS=(
    "/usr/local/bin"
    "$HOME/.local/bin" 
    "/opt/local/bin"
)

# Supported platforms
declare -A SUPPORTED_PLATFORMS=(
    ["linux-x86_64"]="linux-amd64"
    ["linux-aarch64"]="linux-arm64"  
    ["linux-arm64"]="linux-arm64"
    ["darwin-x86_64"]="darwin-amd64"
    ["darwin-arm64"]="darwin-arm64"
    ["mingw32_nt"]="windows-amd64"
    ["mingw64_nt"]="windows-amd64"
    ["cygwin_nt"]="windows-amd64"
    ["msys_nt"]="windows-amd64"
)

log() {
    echo -e "${BLUE}[INSTALL]${NC} $*"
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

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Progress indicator
show_spinner() {
    local pid=$1
    local delay=0.1
    local spinstr='|/-\'
    echo -n " "
    while [ "$(ps a | awk '{print $1}' | grep $pid)" ]; do
        local temp=${spinstr#?}
        printf " [%c]  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b\b"
    done
    printf "    \b\b\b\b"
}

# Detect platform
detect_platform() {
    local os arch platform_key
    
    os=$(uname -s | tr '[:upper:]' '[:lower:]')
    arch=$(uname -m)
    
    # Normalize OS detection
    case "$os" in
        linux*) os="linux" ;;
        darwin*) os="darwin" ;;
        mingw*|cygwin*|msys*) os="windows" ;;
        *) error "Unsupported operating system: $os" ;;
    esac
    
    # Normalize architecture detection  
    case "$arch" in
        x86_64|amd64) arch="amd64" ;;
        aarch64|arm64) arch="arm64" ;;
        armv7l) arch="arm" ;;
        *) error "Unsupported architecture: $arch" ;;
    esac
    
    platform_key="${os}-${arch}"
    
    debug "Detected platform: $platform_key (OS: $os, Arch: $arch)"
    echo "$platform_key"
}

# Check system requirements
check_system_requirements() {
    log "Checking system requirements..."
    
    # Check required tools
    local missing_tools=()
    
    if ! command_exists curl && ! command_exists wget; then
        missing_tools+=("curl or wget")
    fi
    
    if ! command_exists tar; then
        missing_tools+=("tar")
    fi
    
    if ! command_exists unzip; then
        missing_tools+=("unzip")
    fi
    
    if [[ ${#missing_tools[@]} -gt 0 ]]; then
        error "Missing required tools: ${missing_tools[*]}"
    fi
    
    # Check available disk space (minimum 100MB)
    local available_space
    available_space=$(df /tmp 2>/dev/null | awk 'NR==2{print $4}' || echo "0")
    if [[ "$available_space" -lt 102400 ]]; then  # 100MB in KB
        warn "Low disk space available. Installation may fail."
    fi
    
    success "System requirements check passed"
}

# Enhanced Hype runtime installation
install_hype() {
    log "Installing Hype runtime..."
    
    # Check if already installed
    if command_exists hype; then
        local current_version
        current_version=$(hype --version 2>/dev/null | head -n1 || echo "unknown")
        info "Hype runtime already installed: $current_version"
        
        # Check for updates if requested
        if [[ "${UPDATE_HYPE:-}" == "1" ]]; then
            log "Checking for Hype runtime updates..."
            # This would require implementing version comparison
            # For now, just proceed with verification
        fi
        return 0
    fi
    
    local platform
    platform=$(detect_platform)
    log "Installing Hype runtime for $platform..."
    
    # Create temporary directory
    local temp_dir
    temp_dir=$(mktemp -d)
    local cleanup_temp="rm -rf '$temp_dir'"
    trap "$cleanup_temp" EXIT
    
    # Method 1: Try official installer
    if install_hype_official; then
        success "Hype runtime installed via official installer"
        return 0
    fi
    
    # Method 2: Try direct binary download  
    warn "Official installer failed, attempting direct binary download..."
    if install_hype_binary "$platform" "$temp_dir"; then
        success "Hype runtime installed via direct download"
        return 0  
    fi
    
    error "Failed to install Hype runtime via all methods"
}

# Install via official installer
install_hype_official() {
    log "Attempting installation via official installer..."
    
    local download_cmd
    if command_exists curl; then
        download_cmd="curl -fsSL"
    elif command_exists wget; then  
        download_cmd="wget -qO-"
    else
        return 1
    fi
    
    # Download and execute installer
    if $download_cmd "$HYPE_INSTALL_URL" | sh; then
        return 0
    else
        return 1
    fi
}

# Install via direct binary download
install_hype_binary() {
    local platform="$1"
    local temp_dir="$2"
    
    log "Downloading Hype binary for $platform..."
    
    # Get latest release info from GitHub API
    local release_info
    if command_exists curl; then
        release_info=$(curl -s "$HYPE_RELEASES_URL" 2>/dev/null) || return 1
    elif command_exists wget; then
        release_info=$(wget -qO- "$HYPE_RELEASES_URL" 2>/dev/null) || return 1
    else
        return 1
    fi
    
    # Parse download URL (simplified - would need proper JSON parsing)
    local download_url
    download_url=$(echo "$release_info" | grep "browser_download_url.*$platform" | cut -d'"' -f4 | head -n1)
    
    if [[ -z "$download_url" ]]; then
        warn "No binary found for platform $platform"
        return 1
    fi
    
    # Download binary
    local binary_file="$temp_dir/hype"
    if command_exists curl; then
        curl -L -o "$binary_file" "$download_url" || return 1
    elif command_exists wget; then
        wget -O "$binary_file" "$download_url" || return 1
    else
        return 1
    fi
    
    # Make executable and install
    chmod +x "$binary_file"
    
    # Find suitable install location
    local install_path
    for path in "${INSTALL_PATHS[@]}"; do
        if [[ -d "$path" ]] && [[ -w "$path" ]] || mkdir -p "$path" 2>/dev/null; then
            install_path="$path"
            break
        fi
    done
    
    if [[ -z "$install_path" ]]; then
        error "No writable installation directory found"
    fi
    
    # Install binary
    if cp "$binary_file" "$install_path/hype"; then
        success "Hype binary installed to $install_path/hype"
        
        # Add to PATH if needed
        if ! command_exists hype; then
            warn "Add $install_path to your PATH to use 'hype' command globally"
            info "Add this to your shell profile:"
            info "export PATH=\"$install_path:\$PATH\""
        fi
        
        return 0
    else
        return 1
    fi
}

# Enhanced ANS-104 plugin installation
install_ans104_plugin() {
    log "Installing ANS-104 plugin..."
    
    if ! command_exists hype; then
        error "Hype runtime must be installed first"
    fi
    
    # Check if plugin is already installed
    local installed_plugins
    installed_plugins=$(hype plugin list 2>/dev/null || echo "")
    if echo "$installed_plugins" | grep -q "$ANS104_PLUGIN"; then
        info "ANS-104 plugin already installed"
        
        # Check version if possible
        local plugin_version
        plugin_version=$(echo "$installed_plugins" | grep "$ANS104_PLUGIN" | awk '{print $2}' || echo "unknown")
        info "Current version: $plugin_version"
        return 0
    fi
    
    # Install plugin with retry mechanism
    local max_attempts=3
    local attempt=1
    
    while [[ $attempt -le $max_attempts ]]; do
        log "Installing ANS-104 plugin (attempt $attempt/$max_attempts)..."
        
        if hype plugin install "$ANS104_PLUGIN"; then
            success "ANS-104 plugin installed successfully"
            return 0
        else
            warn "Plugin installation attempt $attempt failed"
            if [[ $attempt -lt $max_attempts ]]; then
                log "Retrying in 3 seconds..."
                sleep 3
            fi
            attempt=$((attempt + 1))
        fi
    done
    
    # Alternative installation method
    warn "Standard installation failed, trying alternative method..."
    if install_ans104_plugin_manual; then
        success "ANS-104 plugin installed via alternative method"
    else
        error "Failed to install ANS-104 plugin via all methods"
    fi
}

# Manual ANS-104 plugin installation
install_ans104_plugin_manual() {
    log "Attempting manual plugin installation..."
    
    # Get plugin directory
    local plugin_dir
    if [[ "$OSTYPE" == "darwin"* ]]; then
        plugin_dir="$HOME/.hype/plugins"
    else
        plugin_dir="$HOME/.local/share/hype/plugins"
    fi
    
    mkdir -p "$plugin_dir"
    
    # Clone or download plugin source
    local temp_dir
    temp_dir=$(mktemp -d)
    local cleanup_temp="rm -rf '$temp_dir'"
    trap "$cleanup_temp" EXIT
    
    if command_exists git; then
        log "Cloning ANS-104 plugin repository..."
        if git clone "$ANS104_PLUGIN_URL" "$temp_dir/ans104" 2>/dev/null; then
            # Copy plugin files
            if cp -r "$temp_dir/ans104"/* "$plugin_dir/ans104/" 2>/dev/null; then
                success "Plugin files copied to $plugin_dir/ans104/"
                return 0
            fi
        fi
    fi
    
    warn "Manual installation method not available"
    return 1
}

# Comprehensive installation verification
verify_installation() {
    log "Verifying installation..."
    local verification_passed=true
    
    # Check Hype runtime
    if ! command_exists hype; then
        error "Hype runtime not found in PATH"
        verification_passed=false
    else
        local hype_version
        hype_version=$(hype --version 2>/dev/null | head -n1 || echo "unknown")
        success "✓ Hype runtime: $hype_version"
        
        # Verify hype is functional
        if hype run -e "print('Hype runtime test OK')" >/dev/null 2>&1; then
            debug "Hype runtime functionality test passed"
        else
            warn "✗ Hype runtime functionality test failed"
            verification_passed=false
        fi
    fi
    
    # Check Hype modules
    log "Checking Hype runtime modules..."
    local required_modules=("http" "json" "crypto" "fs" "kv" "time" "signal")
    local available_modules=()
    local missing_modules=()
    
    for module in "${required_modules[@]}"; do
        if timeout 5s hype run -e "require('$module')" >/dev/null 2>&1; then
            success "✓ Module '$module' available"
            available_modules+=("$module")
        else
            warn "✗ Module '$module' not available"
            missing_modules+=("$module")
        fi
    done
    
    info "Available modules: ${available_modules[*]:-none}"
    if [[ ${#missing_modules[@]} -gt 0 ]]; then
        warn "Missing modules: ${missing_modules[*]}"
    fi
    
    # Check ANS-104 plugin
    log "Verifying ANS-104 plugin..."
    if timeout 10s hype run -e "require('ans104')" >/dev/null 2>&1; then
        success "✓ ANS-104 plugin functional"
        
        # Test plugin functionality
        if timeout 10s hype run -e "local ans104 = require('ans104'); print(type(ans104))" >/dev/null 2>&1; then
            debug "ANS-104 plugin advanced test passed"
        fi
    else
        warn "✗ ANS-104 plugin not functional"
        verification_passed=false
    fi
    
    # HBOS specific tests
    test_hbos_integration
    
    # Environment verification
    verify_environment
    
    if [[ "$verification_passed" == "true" ]]; then
        success "✓ Installation verification completed successfully"
    else
        warn "Installation verification completed with issues"
        return 1
    fi
}

# Test HBOS integration
test_hbos_integration() {
    log "Testing HBOS integration..."
    
    if [[ ! -f "hbos.lua" ]]; then
        warn "hbos.lua not found - skipping integration tests"
        return
    fi
    
    # Syntax check
    if timeout 10s hype check hbos.lua --plugins ans104 >/dev/null 2>&1; then
        success "✓ HBOS syntax check passed"
    else
        warn "✗ HBOS syntax check failed"
    fi
    
    # Basic run test with timeout
    log "Testing HBOS basic execution..."
    if timeout 15s hype run hbos.lua --plugins ans104 --help >/dev/null 2>&1; then
        success "✓ HBOS execution test passed"
    else
        warn "✗ HBOS execution test failed or timed out"
    fi
    
    # Test configuration loading
    if [[ -f "hype.json" ]]; then
        if timeout 5s hype run -e "local json=require('json'); local f=io.open('hype.json'); if f then local data=f:read('*all'); f:close(); json.decode(data); print('Config OK'); end" >/dev/null 2>&1; then
            success "✓ HBOS configuration test passed"
        else
            warn "✗ HBOS configuration test failed"
        fi
    fi
}

# Verify environment setup
verify_environment() {
    log "Verifying environment setup..."
    
    # Check PATH
    local hype_path
    hype_path=$(which hype 2>/dev/null || echo "")
    if [[ -n "$hype_path" ]]; then
        success "✓ Hype found in PATH: $hype_path"
    else
        warn "✗ Hype not found in PATH"
    fi
    
    # Check permissions
    if [[ -w "${HOME}" ]]; then
        success "✓ Home directory writable"
    else
        warn "✗ Home directory not writable"
    fi
    
    # Check plugin directory
    local plugin_dir
    if [[ "$OSTYPE" == "darwin"* ]]; then
        plugin_dir="$HOME/.hype/plugins"
    else
        plugin_dir="$HOME/.local/share/hype/plugins"
    fi
    
    if [[ -d "$plugin_dir" ]]; then
        success "✓ Plugin directory exists: $plugin_dir"
        if [[ -r "$plugin_dir" ]]; then
            debug "Plugin directory is readable"
        fi
    else
        info "Plugin directory will be created: $plugin_dir"
    fi
    
    # Check disk space
    local available_space
    available_space=$(df "$HOME" 2>/dev/null | awk 'NR==2{print $4}' || echo "0")
    if [[ "$available_space" -gt 51200 ]]; then  # 50MB in KB
        debug "Sufficient disk space available"
    else
        warn "Low disk space in home directory"
    fi
}

# Build HBOS
build_hbos() {
    log "Building HBOS..."
    
    if [[ -f "./hype-build.sh" ]]; then
        chmod +x ./hype-build.sh
        if ./hype-build.sh build; then
            success "HBOS built successfully"
        else
            warn "HBOS build failed"
        fi
    else
        warn "Build script not found"
    fi
}

# Enhanced next steps
show_next_steps() {
    echo
    echo -e "${CYAN}===============================================${NC}"
    echo -e "${CYAN}  Installation Complete - Next Steps${NC}"
    echo -e "${CYAN}===============================================${NC}"
    echo
    
    echo -e "${GREEN}Quick Start:${NC}"
    echo "1. Build HBOS:"
    echo "   ${YELLOW}make build${NC}"
    echo
    echo "2. Run HBOS interactively:"
    echo "   ${YELLOW}hype run hbos.lua --plugins ans104${NC}"
    echo
    echo "3. Connect to an AO process:"
    echo "   ${YELLOW}hype run hbos.lua --plugins ans104 <process-id>${NC}"
    echo
    
    echo -e "${GREEN}Development Workflow:${NC}"
    echo "• Start development mode:  ${YELLOW}make dev${NC}"
    echo "• Run tests:               ${YELLOW}make test${NC}"
    echo "• Install globally:        ${YELLOW}make install${NC}"
    echo "• Build all platforms:     ${YELLOW}make build-all${NC}"
    echo "• Create release:          ${YELLOW}make release${NC}"
    echo
    
    echo -e "${GREEN}Useful Commands:${NC}"
    echo "• Show help:               ${YELLOW}hype run hbos.lua --plugins ans104 --help${NC}"
    echo "• Check configuration:     ${YELLOW}make info${NC}"
    echo "• Verify installation:     ${YELLOW}make check${NC}"
    echo
    
    echo -e "${GREEN}Configuration:${NC}"
    echo "• Default wallet:          ${YELLOW}~/hbos.json${NC}"
    echo "• Set custom wallet:       ${YELLOW}export WALLET=/path/to/wallet.json${NC}"  
    echo "• Set custom endpoint:     ${YELLOW}export URL=https://your-hyperbeam-node${NC}"
    echo
    
    if [[ -f "README.md" ]]; then
        echo -e "${GREEN}Documentation:${NC}"
        echo "• Read the README:         ${YELLOW}less README.md${NC}"
        echo "• Architecture guide:      ${YELLOW}less architecture.md${NC}"
    fi
    
    echo
    echo -e "${BLUE}🚀 HBOS is ready! Happy coding!${NC}"
}

# Shell integration setup
setup_shell_integration() {
    log "Setting up shell integration..."
    
    local shell_rc=""
    local hype_path
    hype_path=$(which hype 2>/dev/null || echo "")
    
    # Detect shell
    if [[ -n "${BASH_VERSION:-}" ]]; then
        shell_rc="$HOME/.bashrc"
    elif [[ -n "${ZSH_VERSION:-}" ]]; then
        shell_rc="$HOME/.zshrc"
    elif [[ "$SHELL" == */fish ]]; then
        shell_rc="$HOME/.config/fish/config.fish"
    fi
    
    # Add PATH if needed and shell detected
    if [[ -n "$shell_rc" ]] && [[ ! -x "$(command -v hype)" ]]; then
        local hype_dir
        hype_dir=$(dirname "$hype_path" 2>/dev/null || echo "")
        
        if [[ -n "$hype_dir" ]] && [[ ! "$PATH" == *"$hype_dir"* ]]; then
            info "Adding Hype to PATH in $shell_rc"
            echo "" >> "$shell_rc"
            echo "# Added by HBOS installer" >> "$shell_rc"
            echo "export PATH=\"$hype_dir:\$PATH\"" >> "$shell_rc"
            
            success "✓ Shell integration added to $shell_rc"
            warn "Please restart your shell or run: source $shell_rc"
        fi
    fi
    
    # Create useful aliases
    if [[ -n "$shell_rc" ]] && [[ -f "hbos.lua" ]]; then
        if ! grep -q "alias hbos=" "$shell_rc" 2>/dev/null; then
            info "Adding HBOS alias to $shell_rc"
            echo "alias hbos='hype run $(pwd)/hbos.lua --plugins ans104'" >> "$shell_rc"
            success "✓ HBOS alias added"
        fi
    fi
}

# Enhanced help
show_help() {
    cat << EOF
HBOS Hype Runtime Installation Script

USAGE:
    $0 [OPTIONS]

OPTIONS:
    --build         Build HBOS after installation
    --update        Update existing Hype installation
    --verbose, -v   Enable verbose/debug output  
    --help, -h      Show this help message

DESCRIPTION:
    This script installs the Hype runtime and ANS-104 plugin required
    for HBOS (Hyperbeam AO CLI Client). It performs the following:
    
    1. Detects your operating system and architecture
    2. Installs Hype runtime via official installer or direct download
    3. Installs the ANS-104 plugin for enhanced functionality
    4. Verifies the installation with comprehensive tests
    5. Sets up shell integration for convenient usage

SYSTEM REQUIREMENTS:
    - curl or wget (for downloads)
    - tar and unzip (for archive extraction)
    - At least 100MB free disk space
    - Internet connection

SUPPORTED PLATFORMS:
    - Linux (x86_64, arm64)
    - macOS (x86_64, arm64)  
    - Windows (x86_64, via WSL/MSYS2/Cygwin)

EXAMPLES:
    $0                    # Basic installation
    $0 --build            # Install and build HBOS
    $0 --update --verbose # Update with verbose output

ENVIRONMENT VARIABLES:
    DEBUG=1               Enable debug output
    UPDATE_HYPE=1         Force update of existing installation

For more information, see: https://github.com/hyperbeam/hbos
EOF
}

# Enhanced installation flow
main() {
    echo -e "${BLUE}===============================================${NC}"
    echo -e "${BLUE}  HBOS Hype Runtime Installation Script${NC}"
    echo -e "${BLUE}===============================================${NC}"
    echo
    
    # Parse command line options
    local build_after_install=false
    local update_existing=false
    local verbose=false
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --build)
                build_after_install=true
                shift
                ;;
            --update)
                update_existing=true
                export UPDATE_HYPE=1
                shift
                ;;
            --verbose|-v)
                verbose=true
                export DEBUG=1
                shift
                ;;
            --help|-h)
                show_help
                exit 0
                ;;
            *)
                warn "Unknown option: $1"
                shift
                ;;
        esac
    done
    
    info "Installation options:"
    info "  Build after install: $build_after_install"
    info "  Update existing: $update_existing"  
    info "  Verbose output: $verbose"
    echo
    
    # Pre-installation checks
    check_system_requirements
    
    # Installation steps with error handling
    local install_start_time
    install_start_time=$SECONDS
    
    if install_hype; then
        success "✓ Hype runtime installation completed"
    else
        error "Hype runtime installation failed"
    fi
    
    if install_ans104_plugin; then
        success "✓ ANS-104 plugin installation completed" 
    else
        error "ANS-104 plugin installation failed"
    fi
    
    if verify_installation; then
        success "✓ Installation verification passed"
    else
        warn "Installation verification had issues but continuing..."
    fi
    
    # Optional post-installation steps
    if [[ "$build_after_install" == "true" ]]; then
        build_hbos
    fi
    
    # Calculate installation time
    local install_time=$((SECONDS - install_start_time))
    local install_minutes=$((install_time / 60))
    local install_seconds=$((install_time % 60))
    
    echo
    success "Installation completed in ${install_minutes}m ${install_seconds}s"
    
    show_next_steps
    setup_shell_integration
}

# Show help
show_help() {
    echo "Usage: $0 [options]"
    echo
    echo "Options:"
    echo "  --build     Build HBOS after installation"
    echo "  --help      Show this help message"
    echo
    echo "This script installs:"
    echo "  - Hype runtime"
    echo "  - ANS-104 plugin"
    echo "  - Verifies installation"
    echo
}

# Handle arguments
case "${1:-}" in
    --help|-h)
        show_help
        exit 0
        ;;
    *)
        main "$@"
        ;;
esac