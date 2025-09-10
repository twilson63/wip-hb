#!/usr/bin/env bash

#
# HBOS Development Server
# Provides hot reload, live testing, and development utilities
#

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
PROJECT_NAME="hbos"
BUILD_DIR="dist"
DEV_PORT=${DEV_PORT:-3000}
WATCH_PATTERNS=("src/**/*.lua" "hbos.lua" "hype.json")

log() {
    echo -e "${BLUE}[DEV]${NC} $*"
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

info() {
    echo -e "${CYAN}[INFO]${NC} $*"
}

# Check if running inside development environment
check_dev_env() {
    log "Checking development environment..."
    
    if ! command -v hype >/dev/null 2>&1; then
        error "Hype runtime not found. Please install first."
    fi
    
    if ! hype plugin list 2>/dev/null | grep -q "ans104"; then
        error "ANS-104 plugin not found. Please install with: hype plugin install hype-plugin-ans104"
    fi
    
    success "Development environment ready"
}

# Build development version
build_dev() {
    log "Building development version..."
    mkdir -p "$BUILD_DIR"
    
    if hype build hbos.lua \
        --config hype.json \
        --output "$BUILD_DIR/$PROJECT_NAME" \
        --plugins ans104 \
        --debug \
        --no-compress; then
        success "Development build completed"
        return 0
    else
        error "Development build failed"
        return 1
    fi
}

# Run syntax check
syntax_check() {
    log "Checking syntax..."
    
    if hype check hbos.lua --plugins ans104; then
        success "✓ Syntax check passed"
        return 0
    else
        warn "✗ Syntax check failed"
        return 1
    fi
}

# Run quick tests
quick_test() {
    log "Running quick tests..."
    
    local test_files=(
        "tests/test_*.lua"
        "tests/*_test.lua"
    )
    
    local tests_found=false
    for pattern in "${test_files[@]}"; do
        if ls $pattern >/dev/null 2>&1; then
            tests_found=true
            break
        fi
    done
    
    if [[ "$tests_found" == "false" ]]; then
        info "No test files found"
        return 0
    fi
    
    if timeout 30s hype run tests/runner.lua --plugins ans104 >/dev/null 2>&1; then
        success "✓ Quick tests passed"
        return 0
    else
        warn "✗ Quick tests failed or timed out"
        return 1
    fi
}

# File watcher using native tools
start_file_watcher() {
    log "Starting file watcher..."
    
    local watch_command=""
    local watch_args=()
    
    if command -v inotifywait >/dev/null 2>&1; then
        watch_command="inotifywait"
        watch_args=("-r" "-e" "modify,create,delete")
    elif command -v fswatch >/dev/null 2>&1; then
        watch_command="fswatch"
        watch_args=("-o")
    else
        warn "No file watcher available (inotifywait/fswatch)"
        return 1
    fi
    
    info "Using $watch_command for file watching"
    info "Watching: ${WATCH_PATTERNS[*]}"
    
    # Initial build
    build_dev
    
    # Start watching
    while true; do
        if [[ "$watch_command" == "inotifywait" ]]; then
            inotifywait "${watch_args[@]}" src/ hbos.lua hype.json >/dev/null 2>&1
        else
            fswatch "${watch_args[@]}" src/ hbos.lua hype.json | read
        fi
        
        echo
        log "Files changed, rebuilding..."
        
        if syntax_check; then
            if build_dev; then
                quick_test
                success "✓ Hot reload completed"
                info "Binary updated: $BUILD_DIR/$PROJECT_NAME"
            fi
        fi
        
        echo "---"
    done
}

# HTTP server for development (if needed)
start_dev_server() {
    local port="${1:-$DEV_PORT}"
    
    if ! command -v python3 >/dev/null 2>&1; then
        warn "Python3 not available for dev server"
        return 1
    fi
    
    log "Starting development server on port $port..."
    
    cat > /tmp/dev-server.py << 'EOF'
#!/usr/bin/env python3
import http.server
import socketserver
import os
import sys

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 3000

class DevHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path == '/':
            self.path = '/index.html'
        elif self.path == '/health':
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.end_headers()
            self.wfile.write(b'{"status": "ok", "service": "hbos-dev-server"}')
            return
        return http.server.SimpleHTTPRequestHandler.do_GET(self)

os.chdir('.')
with socketserver.TCPServer(("", PORT), DevHandler) as httpd:
    print(f"Development server running at http://localhost:{PORT}")
    httpd.serve_forever()
EOF

    python3 /tmp/dev-server.py "$port" &
    local server_pid=$!
    
    # Cleanup server on exit
    trap "kill $server_pid 2>/dev/null || true; rm -f /tmp/dev-server.py" EXIT
    
    success "Development server started (PID: $server_pid)"
    info "Health check: http://localhost:$port/health"
}

# Live REPL mode
start_repl() {
    log "Starting HBOS REPL mode..."
    
    if [[ ! -f "$BUILD_DIR/$PROJECT_NAME" ]]; then
        log "Development build not found, building..."
        build_dev
    fi
    
    info "Entering interactive mode. Type .exit to quit."
    exec "$BUILD_DIR/$PROJECT_NAME" --interactive --debug
}

# Development dashboard
show_dev_info() {
    echo -e "${CYAN}=================================${NC}"
    echo -e "${CYAN}  HBOS Development Environment${NC}"
    echo -e "${CYAN}=================================${NC}"
    echo
    
    echo -e "${GREEN}Project Info:${NC}"
    echo "  Name: $PROJECT_NAME"
    echo "  Version: $(grep '"version"' hype.json | cut -d'"' -f4 || echo 'unknown')"
    echo "  Build Dir: $BUILD_DIR"
    echo
    
    echo -e "${GREEN}Environment:${NC}"
    echo "  Hype: $(hype --version 2>/dev/null | head -n1 || echo 'not found')"
    echo "  ANS-104: $(hype plugin list 2>/dev/null | grep ans104 || echo 'not installed')"
    echo "  Platform: $(uname -s)-$(uname -m)"
    echo
    
    echo -e "${GREEN}Development Build:${NC}"
    if [[ -f "$BUILD_DIR/$PROJECT_NAME" ]]; then
        local build_time
        build_time=$(stat -c %Y "$BUILD_DIR/$PROJECT_NAME" 2>/dev/null || stat -f %m "$BUILD_DIR/$PROJECT_NAME" 2>/dev/null || echo "0")
        local current_time
        current_time=$(date +%s)
        local age_seconds=$((current_time - build_time))
        local age_minutes=$((age_seconds / 60))
        
        echo "  Status: Available"
        echo "  Size: $(ls -lh "$BUILD_DIR/$PROJECT_NAME" | awk '{print $5}')"
        echo "  Last built: ${age_minutes}m ago"
    else
        echo "  Status: Not built"
    fi
    echo
    
    echo -e "${GREEN}Available Commands:${NC}"
    echo "  watch     - Start file watcher with hot reload"
    echo "  build     - Build development version"
    echo "  test      - Run quick tests"
    echo "  repl      - Start interactive REPL"
    echo "  server    - Start development server"
    echo "  info      - Show this information"
    echo
}

# Main command handler
main() {
    local command="${1:-info}"
    
    case "$command" in
        watch)
            check_dev_env
            start_file_watcher
            ;;
        build)
            check_dev_env
            build_dev
            ;;
        test)
            check_dev_env
            syntax_check
            quick_test
            ;;
        repl)
            check_dev_env
            start_repl
            ;;
        server)
            local port="${2:-$DEV_PORT}"
            start_dev_server "$port"
            ;;
        info|status)
            show_dev_info
            ;;
        help|--help|-h)
            echo "Usage: $0 <command> [options]"
            echo ""
            echo "Commands:"
            echo "  watch     Start file watcher with hot reload"
            echo "  build     Build development version"
            echo "  test      Run quick tests"
            echo "  repl      Start interactive REPL"
            echo "  server    Start development HTTP server"
            echo "  info      Show development environment info"
            echo "  help      Show this help"
            echo ""
            echo "Environment Variables:"
            echo "  DEV_PORT  Development server port (default: 3000)"
            ;;
        *)
            error "Unknown command: $command"
            echo "Run '$0 help' for available commands"
            exit 1
            ;;
    esac
}

main "$@"