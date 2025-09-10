#!/bin/bash

# HBOS Uninstallation Script for Unix systems
# Removes HBOS installation and optionally configuration

set -e

# Configuration
PROJECT_NAME="hbos"
INSTALL_DIRS=("/usr/local/bin" "$HOME/.local/bin" "/opt/hbos/bin")
CONFIG_DIRS=("$HOME/.config/hbos" "$HOME/.hbos")
SHELL_PROFILES=(".bashrc" ".zshrc" ".profile" ".bash_profile")

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[UNINSTALL]${NC} $1"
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

# Find HBOS installations
find_installations() {
    local found_installations=()
    
    log "Searching for HBOS installations..."
    
    for install_dir in "${INSTALL_DIRS[@]}"; do
        local binary_path="$install_dir/$PROJECT_NAME"
        if [ -f "$binary_path" ]; then
            found_installations+=("$binary_path")
            log "Found installation: $binary_path"
        fi
    done
    
    # Also check if hbos is in PATH but not in standard locations
    if command -v $PROJECT_NAME >/dev/null 2>&1; then
        local which_path=$(which $PROJECT_NAME)
        local already_found=false
        
        for installation in "${found_installations[@]}"; do
            if [ "$installation" = "$which_path" ]; then
                already_found=true
                break
            fi
        done
        
        if [ "$already_found" = false ]; then
            found_installations+=("$which_path")
            log "Found installation in PATH: $which_path"
        fi
    fi
    
    echo "${found_installations[@]}"
}

# Remove binary
remove_binary() {
    local binary_path="$1"
    local install_dir=$(dirname "$binary_path")
    
    log "Removing binary: $binary_path"
    
    # Check if we need sudo
    if [ ! -w "$install_dir" ]; then
        if command -v sudo >/dev/null; then
            sudo rm -f "$binary_path"
        else
            error "Cannot remove $binary_path - no write permission and sudo not available"
        fi
    else
        rm -f "$binary_path"
    fi
    
    success "Removed binary: $binary_path"
}

# Remove from PATH in shell profiles
remove_from_path() {
    local install_dir="$1"
    
    log "Removing $install_dir from PATH in shell profiles..."
    
    for profile in "${SHELL_PROFILES[@]}"; do
        local profile_path="$HOME/$profile"
        if [ -f "$profile_path" ]; then
            # Create backup
            cp "$profile_path" "$profile_path.bak.$(date +%s)"
            
            # Remove HBOS PATH entries
            sed -i.tmp "/# Added by HBOS installer/d" "$profile_path" 2>/dev/null || true
            sed -i.tmp "\|export PATH.*$install_dir|d" "$profile_path" 2>/dev/null || true
            rm -f "$profile_path.tmp" 2>/dev/null || true
            
            log "Cleaned $profile_path"
        fi
    done
    
    success "Removed from shell profiles"
}

# Remove configuration
remove_config() {
    local remove_config="$1"
    
    if [ "$remove_config" != "y" ] && [ "$remove_config" != "Y" ]; then
        log "Keeping configuration files"
        return 0
    fi
    
    log "Removing configuration directories..."
    
    for config_dir in "${CONFIG_DIRS[@]}"; do
        if [ -d "$config_dir" ]; then
            log "Removing: $config_dir"
            rm -rf "$config_dir"
            success "Removed: $config_dir"
        fi
    done
}

# Remove shell completion
remove_completion() {
    log "Removing shell completion files..."
    
    # Bash completion
    local bash_completion="$HOME/.bash_completion.d/hbos"
    if [ -f "$bash_completion" ]; then
        rm -f "$bash_completion"
        log "Removed bash completion"
    fi
    
    # Zsh completion
    if [ -n "$ZSH" ] && [ -d "$ZSH/custom/plugins/hbos" ]; then
        rm -rf "$ZSH/custom/plugins/hbos"
        log "Removed zsh completion"
    fi
    
    # System-wide completion (if we have permission)
    local system_bash_completion="/etc/bash_completion.d/hbos"
    if [ -f "$system_bash_completion" ] && [ -w "/etc/bash_completion.d" ]; then
        rm -f "$system_bash_completion"
        log "Removed system bash completion"
    elif [ -f "$system_bash_completion" ] && command -v sudo >/dev/null; then
        sudo rm -f "$system_bash_completion" 2>/dev/null || true
        log "Removed system bash completion"
    fi
}

# Remove cache and temporary files
remove_cache() {
    log "Removing cache and temporary files..."
    
    local cache_dirs=(
        "$HOME/.cache/hbos"
        "/tmp/hbos-*"
        "/var/tmp/hbos-*"
    )
    
    for cache_pattern in "${cache_dirs[@]}"; do
        if ls $cache_pattern >/dev/null 2>&1; then
            rm -rf $cache_pattern
            log "Removed cache: $cache_pattern"
        fi
    done
}

# Check for running processes
check_running_processes() {
    log "Checking for running HBOS processes..."
    
    local pids=$(pgrep -f "$PROJECT_NAME" 2>/dev/null || true)
    if [ -n "$pids" ]; then
        warning "Found running HBOS processes: $pids"
        echo -n "Do you want to terminate them? (y/N): "
        read -r terminate_processes
        
        if [ "$terminate_processes" = "y" ] || [ "$terminate_processes" = "Y" ]; then
            echo "$pids" | xargs kill 2>/dev/null || true
            sleep 2
            
            # Force kill if still running
            local remaining_pids=$(pgrep -f "$PROJECT_NAME" 2>/dev/null || true)
            if [ -n "$remaining_pids" ]; then
                warning "Force terminating remaining processes: $remaining_pids"
                echo "$remaining_pids" | xargs kill -9 2>/dev/null || true
            fi
            
            success "Terminated HBOS processes"
        else
            warning "Some HBOS processes are still running. Uninstallation may be incomplete."
        fi
    fi
}

# Show uninstall summary
show_summary() {
    local installations=("$@")
    
    echo ""
    echo "Uninstall Summary:"
    echo "=================="
    echo "Removed installations: ${#installations[@]}"
    for installation in "${installations[@]}"; do
        echo "  - $installation"
    done
    echo ""
    echo "Note: You may need to restart your terminal for PATH changes to take effect."
}

# Main uninstall function
main() {
    local force=false
    local remove_config=""
    local quiet=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --force)
                force=true
                shift
                ;;
            --remove-config)
                remove_config="y"
                shift
                ;;
            --keep-config)
                remove_config="n"
                shift
                ;;
            --quiet)
                quiet=true
                shift
                ;;
            --help)
                echo "HBOS Uninstallation Script"
                echo ""
                echo "Usage: $0 [options]"
                echo ""
                echo "Options:"
                echo "  --force           Force uninstallation without prompts"
                echo "  --remove-config   Remove configuration files"
                echo "  --keep-config     Keep configuration files"
                echo "  --quiet          Minimize output"
                echo "  --help           Show this help message"
                echo ""
                exit 0
                ;;
            *)
                warning "Unknown option: $1"
                shift
                ;;
        esac
    done
    
    if [ "$quiet" != true ]; then
        log "HBOS Uninstallation Script"
        log "=========================="
    fi
    
    # Find installations
    local installations=($(find_installations))
    
    if [ ${#installations[@]} -eq 0 ]; then
        if [ "$quiet" != true ]; then
            warning "No HBOS installations found"
        fi
        exit 0
    fi
    
    # Confirm uninstallation
    if [ "$force" != true ] && [ "$quiet" != true ]; then
        echo ""
        echo "Found ${#installations[@]} installation(s):"
        for installation in "${installations[@]}"; do
            echo "  - $installation"
        done
        echo ""
        echo -n "Do you want to uninstall HBOS? (y/N): "
        read -r confirm_uninstall
        
        if [ "$confirm_uninstall" != "y" ] && [ "$confirm_uninstall" != "Y" ]; then
            log "Uninstallation cancelled"
            exit 0
        fi
    fi
    
    # Ask about configuration removal if not specified
    if [ -z "$remove_config" ] && [ "$force" != true ] && [ "$quiet" != true ]; then
        echo -n "Remove configuration files? (y/N): "
        read -r remove_config
    fi
    
    # Check for running processes
    if [ "$force" != true ]; then
        check_running_processes
    fi
    
    # Remove installations
    for installation in "${installations[@]}"; do
        local install_dir=$(dirname "$installation")
        remove_binary "$installation"
        remove_from_path "$install_dir"
    done
    
    # Remove additional components
    remove_completion
    remove_cache
    remove_config "$remove_config"
    
    if [ "$quiet" != true ]; then
        success "HBOS uninstallation completed!"
        show_summary "${installations[@]}"
    fi
}

# Run main function
main "$@"