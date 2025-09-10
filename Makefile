# Enhanced Makefile for HBOS - Hyperbeam AO CLI Client (Hype Runtime)

# Project configuration
PROJECT_NAME := hbos
VERSION := $(shell grep '"version"' hype.json | cut -d'"' -f4 || echo "0.1.0")
BUILD_DIR := dist
RELEASE_DIR := releases
PLATFORMS := linux-x64 linux-arm64 darwin-x64 darwin-arm64 windows-x64

# Build tools and configuration
HYPE := hype
BUILD_SCRIPT := ./hype-build.sh
BUILD_PROFILE := $(or $(HYPE_BUILD_PROFILE),release)
PARALLEL_JOBS := $(shell nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)

# Colors for output
BLUE := \033[34m
GREEN := \033[32m
YELLOW := \033[33m
RED := \033[31m
CYAN := \033[36m
MAGENTA := \033[35m
NC := \033[0m

# Default target
.PHONY: all
all: build

# Enhanced help target
.PHONY: help
help:
	@echo "$(BLUE)Enhanced HBOS Build System$(NC)"
	@echo "=============================="
	@echo ""
	@echo "$(CYAN)Build Commands:$(NC)"
	@echo "  $(GREEN)build$(NC)           - Build for current platform (profile: $(BUILD_PROFILE))"
	@echo "  $(GREEN)build-dev$(NC)       - Build development version"
	@echo "  $(GREEN)build-release$(NC)   - Build release version"  
	@echo "  $(GREEN)build-minimal$(NC)   - Build minimal version"
	@echo "  $(GREEN)build-all$(NC)       - Build for all platforms"
	@echo "  $(GREEN)clean$(NC)           - Clean build artifacts"
	@echo ""
	@echo "$(CYAN)Development:$(NC)"
	@echo "  $(GREEN)dev$(NC)             - Start development with hot reload"
	@echo "  $(GREEN)test$(NC)            - Run tests using Hype runtime"
	@echo "  $(GREEN)check$(NC)           - Check dependencies and plugins"
	@echo "  $(GREEN)validate$(NC)        - Validate project configuration"
	@echo ""
	@echo "$(CYAN)Release Management:$(NC)"
	@echo "  $(GREEN)release$(NC)         - Create full release (v$(VERSION))"
	@echo "  $(GREEN)release-ver$(NC)     - Create release with custom version"
	@echo "  $(GREEN)package$(NC)         - Package existing builds"
	@echo "  $(GREEN)verify$(NC)          - Verify build checksums"
	@echo ""
	@echo "$(CYAN)Installation:$(NC)"
	@echo "  $(GREEN)install$(NC)         - Install locally to system"
	@echo "  $(GREEN)uninstall$(NC)       - Remove from system"
	@echo ""
	@echo "$(CYAN)Utilities:$(NC)"
	@echo "  $(GREEN)info$(NC)            - Show build configuration"
	@echo "  $(GREEN)version$(NC)         - Show version information" 
	@echo "  $(GREEN)platforms$(NC)       - List supported platforms"
	@echo "  $(GREEN)docker$(NC)          - Build Docker image"
	@echo "  $(GREEN)size$(NC)            - Analyze binary sizes"
	@echo ""
	@echo "$(CYAN)Environment Variables:$(NC)"
	@echo "  DEBUG=1              Enable debug output"
	@echo "  UPX_ENABLED=0        Disable UPX compression"
	@echo "  HYPE_BUILD_PROFILE   Set build profile (dev/release/minimal)"
	@echo ""

# Dependency check
.PHONY: check
check:
	@echo "$(BLUE)Checking dependencies...$(NC)"
	@$(BUILD_SCRIPT) check

# Enhanced build targets
.PHONY: build build-dev build-release build-minimal build-all
build:
	@echo "$(BLUE)Building for current platform ($(BUILD_PROFILE))...$(NC)"
	@$(BUILD_SCRIPT) build $(BUILD_PROFILE)

build-dev:
	@echo "$(BLUE)Building development version...$(NC)"
	@$(BUILD_SCRIPT) build dev

build-release:
	@echo "$(BLUE)Building release version...$(NC)" 
	@$(BUILD_SCRIPT) build release

build-minimal:
	@echo "$(BLUE)Building minimal version...$(NC)"
	@$(BUILD_SCRIPT) build minimal

build-all:
	@echo "$(BLUE)Building for all platforms ($(BUILD_PROFILE))...$(NC)"
	@$(BUILD_SCRIPT) build-all $(BUILD_PROFILE)

# Clean build artifacts
.PHONY: clean
clean:
	@echo "$(BLUE)Cleaning build artifacts...$(NC)"
	@$(BUILD_SCRIPT) clean
	@echo "$(GREEN)✓ Clean completed$(NC)"

# Enhanced dependency checking
.PHONY: check deps
check:
	@$(BUILD_SCRIPT) check

deps: check
	@echo "$(BLUE)Installing/checking Hype plugins...$(NC)"
	@if ! $(HYPE) plugin list 2>/dev/null | grep -q "ans104"; then \
		echo "$(YELLOW)Installing ANS-104 plugin...$(NC)"; \
		$(HYPE) plugin install hype-plugin-ans104 || echo "$(RED)Failed to install ANS-104 plugin$(NC)"; \
	fi
	@echo "$(GREEN)✓ Dependencies check completed$(NC)"

# Release management targets
.PHONY: release release-ver package verify
release:
	@echo "$(BLUE)Creating release v$(VERSION)...$(NC)"
	@$(BUILD_SCRIPT) release $(VERSION)
	@echo "$(GREEN)✓ Release v$(VERSION) created$(NC)"

release-ver:
	@read -p "Enter release version: " version && \
	echo "$(BLUE)Creating release v$$version...$(NC)" && \
	$(BUILD_SCRIPT) release $$version && \
	echo "$(GREEN)✓ Release v$$version created$(NC)"

package:
	@echo "$(BLUE)Packaging existing builds...$(NC)"
	@$(BUILD_SCRIPT) package
	@echo "$(GREEN)✓ Package created$(NC)"

verify:
	@echo "$(BLUE)Verifying checksums...$(NC)"
	@$(BUILD_SCRIPT) verify
	@echo "$(GREEN)✓ Verification completed$(NC)"

# Installation targets
.PHONY: install uninstall
install:
	@echo "$(BLUE)Installing HBOS locally...$(NC)"
	@$(BUILD_SCRIPT) install
	@echo "$(GREEN)✓ Installation completed$(NC)"

uninstall:
	@echo "$(BLUE)Uninstalling HBOS...$(NC)"
	@$(BUILD_SCRIPT) uninstall
	@echo "$(GREEN)✓ Uninstallation completed$(NC)"

# Development and testing
.PHONY: test dev validate
test:
	@echo "$(BLUE)Running tests...$(NC)"
	@$(BUILD_SCRIPT) test
	@echo "$(GREEN)✓ Tests completed$(NC)"

dev:
	@echo "$(BLUE)Starting development mode...$(NC)"
	@$(BUILD_SCRIPT) dev

validate:
	@echo "$(BLUE)Validating project...$(NC)"
	@$(BUILD_SCRIPT) validate
	@echo "$(GREEN)✓ Validation completed$(NC)"

# Hype-based linting and formatting (no npm dependencies)
.PHONY: lint format
lint:
	@echo "$(BLUE)Running Lua linting...$(NC)"
	@if command -v luacheck >/dev/null 2>&1; then \
		luacheck src/ hbos.lua --config .luacheckrc; \
	else \
		echo "$(YELLOW)luacheck not found, running syntax check instead$(NC)"; \
		$(HYPE) check hbos.lua --plugins ans104; \
	fi
	@echo "$(GREEN)✓ Linting completed$(NC)"

format:
	@echo "$(BLUE)Formatting Lua code...$(NC)"
	@if command -v stylua >/dev/null 2>&1; then \
		stylua src/ hbos.lua --config-path .stylua.toml; \
		echo "$(GREEN)✓ Code formatting completed$(NC)"; \
	else \
		echo "$(YELLOW)stylua not found - install with: cargo install stylua$(NC)"; \
	fi

# Validate build
.PHONY: validate
validate: build
	@echo "$(BLUE)Validating build...$(NC)"
	@$(BUILD_DIR)/$(PROJECT_NAME) version >/dev/null && echo "$(GREEN)✓ Build validation passed$(NC)" || (echo "$(RED)✗ Build validation failed$(NC)" && exit 1)

# Information and utility targets
.PHONY: info version platforms size
info:
	@$(BUILD_SCRIPT) info

version:
	@$(BUILD_SCRIPT) version

platforms:
	@$(BUILD_SCRIPT) platforms

size: build
	@echo "$(BLUE)Analyzing binary sizes...$(NC)"
	@if [[ -d "$(BUILD_DIR)" ]]; then \
		for binary in $(BUILD_DIR)/*; do \
			if [[ -f "$$binary" && ! "$$binary" =~ "checksums" ]]; then \
				size=$$(stat -f%z "$$binary" 2>/dev/null || stat -c%s "$$binary" 2>/dev/null || echo "0"); \
				printf "%-30s %10s\n" "$$(basename "$$binary")" "$$(numfmt --to=iec $$size 2>/dev/null || echo $$size)"; \
				command -v file >/dev/null && file "$$binary" | sed 's/.*: /  Type: /' || true; \
			fi; \
		done; \
	else \
		echo "$(RED)No builds found. Run 'make build' or 'make build-all' first.$(NC)"; \
	fi
	@echo "$(GREEN)✓ Size analysis completed$(NC)"

# Security and quality checks
.PHONY: audit security
audit security:
	@echo "$(BLUE)Running security checks...$(NC)"
	@echo "$(CYAN)Checking for hardcoded secrets...$(NC)"
	@if command -v grep >/dev/null 2>&1; then \
		grep -r -i "password\|secret\|key\|token" src/ --exclude-dir=.git 2>/dev/null | grep -v "example" || true; \
	fi
	@echo "$(CYAN)Checking file permissions...$(NC)"
	@find src/ -type f -perm +111 -exec echo "Executable file found: {}" \; 2>/dev/null || true
	@echo "$(GREEN)✓ Security checks completed$(NC)"

# Performance benchmark
.PHONY: bench
bench: build
	@echo "$(BLUE)Running performance benchmark...$(NC)"
	@./scripts/benchmark.sh
	@echo "$(GREEN)✓ Benchmark completed$(NC)"

# Build Docker image
.PHONY: docker
docker:
	@echo "$(BLUE)Building Docker image...$(NC)"
	@docker build -t $(PROJECT_NAME):$(VERSION) .
	@docker tag $(PROJECT_NAME):$(VERSION) $(PROJECT_NAME):latest
	@echo "$(GREEN)✓ Docker image built: $(PROJECT_NAME):$(VERSION)$(NC)"

# Size analysis
.PHONY: size
size: build
	@echo "$(BLUE)Analyzing binary size...$(NC)"
	@ls -lh $(BUILD_DIR)/$(PROJECT_NAME) | awk '{print "Binary size: " $$5}'
	@command -v file >/dev/null && file $(BUILD_DIR)/$(PROJECT_NAME) || true
	@echo "$(GREEN)✓ Size analysis completed$(NC)"

# Watch for changes (development)
.PHONY: watch
watch:
	@echo "$(BLUE)Watching for changes...$(NC)"
	@./scripts/watch.sh

# CI/CD targets
.PHONY: ci cd
ci: check lint test build validate
	@echo "$(GREEN)✓ CI pipeline completed successfully$(NC)"

cd: ci build-all package
	@echo "$(GREEN)✓ CD pipeline completed successfully$(NC)"

# Performance and benchmarking
.PHONY: bench perf
bench perf: build
	@echo "$(BLUE)Running performance benchmark...$(NC)"
	@if [[ -f "$(BUILD_DIR)/$(PROJECT_NAME)" ]]; then \
		echo "$(CYAN)Binary startup time:$(NC)"; \
		time $(BUILD_DIR)/$(PROJECT_NAME) --help >/dev/null; \
		echo "$(CYAN)Memory usage:$(NC)"; \
		if command -v valgrind >/dev/null 2>&1; then \
			valgrind --tool=massif --pages-as-heap=yes --massif-out-file=/tmp/massif.out $(BUILD_DIR)/$(PROJECT_NAME) --help >/dev/null 2>&1; \
			echo "Peak memory: $$(grep mem_heap_B /tmp/massif.out | sed 's/mem_heap_B=\([0-9]*\)/\1/' | sort -n | tail -1 | numfmt --to=iec)"; \
		else \
			echo "$(YELLOW)Install valgrind for detailed memory analysis$(NC)"; \
		fi; \
	else \
		echo "$(RED)No build found. Run 'make build' first.$(NC)"; \
	fi
	@echo "$(GREEN)✓ Performance benchmark completed$(NC)"

# Complete build pipeline
.PHONY: all-dev all-release
all-dev: clean check build-dev test
	@echo "$(GREEN)✓ Development pipeline completed$(NC)"

all-release: clean check lint build-all test package
	@echo "$(GREEN)✓ Release pipeline completed$(NC)"

# Advanced development workflow
.PHONY: watch
watch:
	@echo "$(BLUE)Starting file watcher (requires fswatch or inotifywait)...$(NC)"
	@$(BUILD_SCRIPT) dev