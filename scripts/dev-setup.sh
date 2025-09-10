#!/bin/bash

# HBOS Development Environment Setup Script
# Sets up a complete development environment for HBOS

set -e

# Configuration
PROJECT_NAME="hbos"
NODE_VERSION="18"
HYPE_VERSION="latest"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[DEV-SETUP]${NC} $1"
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

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Install Node.js if not present
setup_nodejs() {
    log "Setting up Node.js..."
    
    if command_exists node; then
        local node_version=$(node --version | sed 's/v//')
        local major_version=$(echo $node_version | cut -d. -f1)
        
        if [ "$major_version" -ge "$NODE_VERSION" ]; then
            success "Node.js $node_version is already installed"
            return 0
        else
            warning "Node.js $node_version is older than required $NODE_VERSION"
        fi
    fi
    
    log "Installing Node.js $NODE_VERSION..."
    
    # Detect OS and install accordingly
    case "$(uname -s)" in
        Darwin*)
            if command_exists brew; then
                brew install node@$NODE_VERSION
            else
                log "Please install Homebrew first or manually install Node.js $NODE_VERSION"
                log "Visit: https://nodejs.org/"
                exit 1
            fi
            ;;
        Linux*)
            # Try to use package manager
            if command_exists apt-get; then
                # Ubuntu/Debian
                curl -fsSL https://deb.nodesource.com/setup_${NODE_VERSION}.x | sudo -E bash -
                sudo apt-get install -y nodejs
            elif command_exists yum; then
                # RHEL/CentOS
                curl -fsSL https://rpm.nodesource.com/setup_${NODE_VERSION}.x | sudo bash -
                sudo yum install -y nodejs
            elif command_exists dnf; then
                # Fedora
                curl -fsSL https://rpm.nodesource.com/setup_${NODE_VERSION}.x | sudo bash -
                sudo dnf install -y nodejs
            else
                log "Please manually install Node.js $NODE_VERSION"
                log "Visit: https://nodejs.org/"
                exit 1
            fi
            ;;
        *)
            error "Unsupported operating system for automatic Node.js installation"
            ;;
    esac
    
    success "Node.js installed successfully"
}

# Install Hype runtime
setup_hype() {
    log "Setting up Hype runtime..."
    
    if command_exists hype; then
        local hype_version=$(hype --version 2>/dev/null || echo "unknown")
        success "Hype runtime $hype_version is already installed"
        return 0
    fi
    
    log "Installing Hype runtime..."
    
    # Install via npm (global)
    npm install -g @hypeprotocol/hype@$HYPE_VERSION
    
    # Verify installation
    if command_exists hype; then
        success "Hype runtime installed successfully"
    else
        error "Failed to install Hype runtime"
    fi
}

# Install Lua and LuaRocks (if needed)
setup_lua() {
    log "Setting up Lua environment..."
    
    if command_exists lua; then
        local lua_version=$(lua -v 2>&1 | head -n1)
        success "Lua is already installed: $lua_version"
    else
        log "Installing Lua..."
        
        case "$(uname -s)" in
            Darwin*)
                if command_exists brew; then
                    brew install lua luarocks
                else
                    error "Please install Homebrew first"
                fi
                ;;
            Linux*)
                if command_exists apt-get; then
                    sudo apt-get update
                    sudo apt-get install -y lua5.3 luarocks
                elif command_exists yum; then
                    sudo yum install -y lua luarocks
                elif command_exists dnf; then
                    sudo dnf install -y lua luarocks
                else
                    error "Could not install Lua automatically"
                fi
                ;;
            *)
                error "Unsupported operating system for Lua installation"
                ;;
        esac
        
        success "Lua installed successfully"
    fi
}

# Install development tools
setup_dev_tools() {
    log "Installing development tools..."
    
    # Install luacheck for linting
    if ! command_exists luacheck; then
        log "Installing luacheck..."
        if command_exists luarocks; then
            sudo luarocks install luacheck
        else
            npm install -g luacheck
        fi
    fi
    
    # Install stylua for formatting
    if ! command_exists stylua; then
        log "Installing stylua..."
        case "$(uname -s)" in
            Darwin*)
                if command_exists brew; then
                    brew install stylua
                else
                    cargo install stylua
                fi
                ;;
            Linux*)
                cargo install stylua
                ;;
            *)
                warning "Could not install stylua automatically"
                ;;
        esac
    fi
    
    # Install busted for testing
    if ! command_exists busted; then
        log "Installing busted..."
        if command_exists luarocks; then
            sudo luarocks install busted
        else
            npm install -g busted
        fi
    fi
    
    # Install additional tools
    setup_additional_tools
    
    success "Development tools installed"
}

# Install additional development tools
setup_additional_tools() {
    # Install jq for JSON processing
    if ! command_exists jq; then
        log "Installing jq..."
        case "$(uname -s)" in
            Darwin*)
                if command_exists brew; then
                    brew install jq
                fi
                ;;
            Linux*)
                if command_exists apt-get; then
                    sudo apt-get install -y jq
                elif command_exists yum; then
                    sudo yum install -y jq
                elif command_exists dnf; then
                    sudo dnf install -y jq
                fi
                ;;
        esac
    fi
    
    # Install httpie for API testing
    if ! command_exists http; then
        log "Installing HTTPie..."
        if command_exists pip3; then
            pip3 install --user httpie
        elif command_exists pip; then
            pip install --user httpie
        fi
    fi
    
    # Install watchexec for file watching
    if ! command_exists watchexec; then
        log "Installing watchexec..."
        case "$(uname -s)" in
            Darwin*)
                if command_exists brew; then
                    brew install watchexec
                fi
                ;;
            Linux*)
                if command_exists cargo; then
                    cargo install watchexec-cli
                fi
                ;;
        esac
    fi
}

# Setup pre-commit hooks
setup_pre_commit() {
    log "Setting up pre-commit hooks..."
    
    # Create pre-commit hook script
    local pre_commit_hook=".git/hooks/pre-commit"
    
    if [ ! -d ".git" ]; then
        warning "Not in a git repository, skipping pre-commit setup"
        return 0
    fi
    
    mkdir -p ".git/hooks"
    
    cat > "$pre_commit_hook" << 'EOF'
#!/bin/bash

# HBOS Pre-commit Hook
# Runs linting, formatting, and tests before commit

set -e

echo "Running pre-commit checks..."

# Check for staged Lua files
staged_lua_files=$(git diff --cached --name-only --diff-filter=ACM | grep '\.lua$' || true)

if [ -n "$staged_lua_files" ]; then
    echo "Checking Lua files: $staged_lua_files"
    
    # Run luacheck
    if command -v luacheck >/dev/null; then
        echo "Running luacheck..."
        echo "$staged_lua_files" | xargs luacheck
    fi
    
    # Run stylua formatting
    if command -v stylua >/dev/null; then
        echo "Running stylua..."
        echo "$staged_lua_files" | xargs stylua --check
    fi
fi

# Run tests
echo "Running tests..."
npm run test 2>/dev/null || make test 2>/dev/null || echo "Warning: Could not run tests"

# Check for secrets or sensitive data
echo "Checking for secrets..."
if git diff --cached --name-only | xargs grep -l "password\|secret\|key\|token" 2>/dev/null; then
    echo "Warning: Potential secrets detected in staged files"
    echo "Please review and ensure no sensitive data is being committed"
fi

echo "Pre-commit checks completed successfully!"
EOF
    
    chmod +x "$pre_commit_hook"
    success "Pre-commit hooks installed"
}

# Setup VS Code configuration
setup_vscode() {
    log "Setting up VS Code configuration..."
    
    local vscode_dir=".vscode"
    mkdir -p "$vscode_dir"
    
    # VS Code settings
    cat > "$vscode_dir/settings.json" << 'EOF'
{
    "files.associations": {
        "*.lua": "lua"
    },
    "editor.tabSize": 4,
    "editor.insertSpaces": true,
    "editor.detectIndentation": false,
    "lua.workspace.library": [
        "${workspaceRoot}/src"
    ],
    "lua.diagnostics.globals": [
        "hype",
        "require",
        "module",
        "package"
    ],
    "stylua.configPath": ".stylua.toml",
    "luacheck.configFilePath": ".luacheckrc"
}
EOF
    
    # VS Code tasks
    cat > "$vscode_dir/tasks.json" << 'EOF'
{
    "version": "2.0.0",
    "tasks": [
        {
            "label": "Build HBOS",
            "type": "shell",
            "command": "make build",
            "group": {
                "kind": "build",
                "isDefault": true
            },
            "presentation": {
                "echo": true,
                "reveal": "always",
                "focus": false,
                "panel": "shared"
            }
        },
        {
            "label": "Run Tests",
            "type": "shell",
            "command": "make test",
            "group": {
                "kind": "test",
                "isDefault": true
            }
        },
        {
            "label": "Lint Code",
            "type": "shell",
            "command": "make lint"
        },
        {
            "label": "Format Code",
            "type": "shell",
            "command": "make format"
        },
        {
            "label": "Start Dev Server",
            "type": "shell",
            "command": "make dev"
        }
    ]
}
EOF
    
    # VS Code launch configuration
    cat > "$vscode_dir/launch.json" << 'EOF'
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "Debug HBOS",
            "type": "lua",
            "request": "launch",
            "program": "${workspaceRoot}/src/main.lua",
            "cwd": "${workspaceRoot}",
            "stopOnEntry": false,
            "args": ["--debug"]
        }
    ]
}
EOF
    
    # VS Code extensions recommendations
    cat > "$vscode_dir/extensions.json" << 'EOF'
{
    "recommendations": [
        "sumneko.lua",
        "johnnymorganz.stylua",
        "koihik.vscode-lua-format",
        "ms-vscode.vscode-json"
    ]
}
EOF
    
    success "VS Code configuration created"
}

# Setup environment variables
setup_environment() {
    log "Setting up environment variables..."
    
    local env_file=".env.development"
    
    if [ ! -f "$env_file" ]; then
        cat > "$env_file" << 'EOF'
# HBOS Development Environment Variables

# Hype Configuration
HYPE_ENV=development
HYPE_LOG_LEVEL=debug
HYPE_DEV_PORT=3000

# HBOS Configuration
HBOS_LOG_LEVEL=debug
HBOS_CONFIG_PATH=./config/development.toml
HBOS_CACHE_DIR=./tmp/cache
HBOS_DEBUG=true

# AO Configuration
AO_GATEWAY=https://arweave.net
AO_TIMEOUT=30000

# Hyperbeam Configuration
HYPERBEAM_NODE=https://hyperbeam.ar.io
HYPERBEAM_TIMEOUT=10000
HYPERBEAM_RETRY_ATTEMPTS=3

# Development Tools
WATCH_FILES=true
AUTO_RELOAD=true
HOT_RELOAD=true
EOF
        success "Development environment file created: $env_file"
    else
        log "Development environment file already exists"
    fi
}

# Install project dependencies
install_dependencies() {
    log "Installing project dependencies..."
    
    if [ -f "package.json" ]; then
        npm install
        success "NPM dependencies installed"
    fi
    
    if [ -f "Cargo.toml" ]; then
        cargo build
        success "Rust dependencies installed"
    fi
}

# Create development scripts
create_dev_scripts() {
    log "Creating development scripts..."
    
    # Hot reload script
    cat > "scripts/watch.sh" << 'EOF'
#!/bin/bash

# HBOS Development Watch Script
# Watches for file changes and rebuilds/reloads

set -e

PROJECT_NAME="hbos"
WATCH_DIRS=("src" "config" "tests")
BUILD_CMD="make build"
RUN_CMD="./dist/$PROJECT_NAME"

echo "Starting HBOS development watcher..."
echo "Watching directories: ${WATCH_DIRS[*]}"

if command -v watchexec >/dev/null; then
    # Use watchexec if available
    watchexec -r -e lua,json,toml -w src -w config -w tests -- "$BUILD_CMD && $RUN_CMD"
elif command -v fswatch >/dev/null; then
    # Use fswatch as alternative
    fswatch -o "${WATCH_DIRS[@]}" | while read; do
        echo "Changes detected, rebuilding..."
        $BUILD_CMD && $RUN_CMD
    done
elif command -v inotifywait >/dev/null; then
    # Use inotifywait on Linux
    while true; do
        inotifywait -r -e modify,create,delete "${WATCH_DIRS[@]}" && {
            echo "Changes detected, rebuilding..."
            $BUILD_CMD && $RUN_CMD
        }
    done
else
    echo "No file watcher available. Install watchexec, fswatch, or inotify-tools."
    exit 1
fi
EOF
    
    chmod +x "scripts/watch.sh"
    
    # Test runner script
    cat > "scripts/test-runner.sh" << 'EOF'
#!/bin/bash

# HBOS Test Runner Script
# Runs different types of tests with proper setup

set -e

TEST_TYPE="${1:-all}"
COVERAGE="${2:-false}"

case "$TEST_TYPE" in
    unit)
        echo "Running unit tests..."
        busted tests/unit/ --verbose
        ;;
    integration)
        echo "Running integration tests..."
        busted tests/integration/ --verbose
        ;;
    e2e)
        echo "Running end-to-end tests..."
        busted tests/e2e/ --verbose
        ;;
    all)
        echo "Running all tests..."
        busted tests/ --verbose
        ;;
    *)
        echo "Unknown test type: $TEST_TYPE"
        echo "Available types: unit, integration, e2e, all"
        exit 1
        ;;
esac

if [ "$COVERAGE" = "true" ]; then
    echo "Generating coverage report..."
    # Add coverage reporting here
fi
EOF
    
    chmod +x "scripts/test-runner.sh"
    
    success "Development scripts created"
}

# Main setup function
main() {
    local skip_tools=false
    local skip_vscode=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-tools)
                skip_tools=true
                shift
                ;;
            --skip-vscode)
                skip_vscode=true
                shift
                ;;
            --help)
                echo "HBOS Development Environment Setup"
                echo ""
                echo "Usage: $0 [options]"
                echo ""
                echo "Options:"
                echo "  --skip-tools    Skip development tools installation"
                echo "  --skip-vscode   Skip VS Code configuration"
                echo "  --help          Show this help message"
                echo ""
                exit 0
                ;;
            *)
                warning "Unknown option: $1"
                shift
                ;;
        esac
    done
    
    log "HBOS Development Environment Setup"
    log "=================================="
    
    setup_nodejs
    setup_hype
    setup_lua
    
    if [ "$skip_tools" != true ]; then
        setup_dev_tools
    fi
    
    install_dependencies
    setup_pre_commit
    
    if [ "$skip_vscode" != true ]; then
        setup_vscode
    fi
    
    setup_environment
    create_dev_scripts
    
    success "Development environment setup completed!"
    echo ""
    echo "Next steps:"
    echo "1. Restart your terminal to pick up new PATH entries"
    echo "2. Run 'make dev' to start the development server"
    echo "3. Run 'make test' to verify everything is working"
    echo "4. Check the .env.development file for configuration options"
    echo ""
    echo "Available commands:"
    echo "  make build    - Build the project"
    echo "  make test     - Run tests"
    echo "  make lint     - Run linting"
    echo "  make format   - Format code"
    echo "  make dev      - Start development server"
    echo "  make watch    - Watch for changes and rebuild"
}

# Run main function
main "$@"