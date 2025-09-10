# Developer Guide

Complete guide for developers contributing to HBOS (Hyperbeam AO CLI Client), covering development setup, code organization, testing, and contribution guidelines.

## 📋 Table of Contents

- [Development Setup](#development-setup)
- [Code Organization](#code-organization)
- [Development Workflow](#development-workflow)
- [Testing Guide](#testing-guide)
- [Code Style Guide](#code-style-guide)
- [Architecture Guidelines](#architecture-guidelines)
- [Debugging Guide](#debugging-guide)
- [Performance Guidelines](#performance-guidelines)
- [Security Guidelines](#security-guidelines)
- [Contributing](#contributing)
- [Release Process](#release-process)

## 🚀 Development Setup

### Prerequisites

Before starting development, ensure you have:

- **Hype Runtime 0.1.0+** - Modern application runtime with built-in modules
- **Git** - Version control
- **Text Editor** - VS Code, Vim, or preferred editor with Lua support
- **ANS-104 Plugin** - Native message signing plugin for Hype
- **Development Tools** - luacheck, stylua for code quality (optional)

### Development Environment Setup

#### 1. Clone Repository

```bash
# Clone the repository
git clone https://github.com/hyperbeam/hbos.git
cd hbos

# Create development branch
git checkout -b feature/your-feature-name
```

#### 2. Install Hype Runtime and Dependencies

```bash
# Install Hype runtime and ANS-104 plugin
./install-hype.sh

# Or install manually:
# Install Hype runtime
curl -fsSL https://get.hype.ar | sh

# Install ANS-104 plugin
hype plugin install hype-plugin-ans104

# Install development tools (optional)
# For Ubuntu/Debian:
sudo apt install luacheck lua-luacheck
# For macOS:
brew install luacheck stylua
```

#### 3. Setup Development Configuration

```bash
# Create development configuration
mkdir -p ~/.config/hbos
cp sample_config.lua ~/.config/hbos/dev.toml

# Create test wallet using Hype crypto
hype run -e "
local crypto = require('crypto')
local json = require('json')
local jwk = crypto.generate_jwk('RS256', 4096)
print(json.encode(jwk, {pretty = true}))
" > test-wallet.json

chmod 600 test-wallet.json

# Verify Hype environment
hype run -e "
local runtime = require('src.utils.runtime')
local valid, info = runtime.validate_hype_environment()
print('Hype environment valid:', valid)
if valid then
    print('Available modules:', require('json').encode(info.modules))
end
"
```

#### 4. Verify Development Setup

```bash
# Run basic tests with Hype runtime
make test

# Check code quality
make lint

# Verify HBOS runs in development mode
hype run hbos.lua --plugins ans104 --help

# Test ANS-104 plugin integration
hype run --plugins ans104 -e "print('ANS-104 plugin version:', require('ans104').VERSION)"

# Verify build system
make check
```

### Development Tools Setup

#### VS Code Configuration

Create `.vscode/settings.json`:

```json
{
    "lua.diagnostics.globals": ["hype", "require", "module"],
    "lua.workspace.library": {
        "${workspaceFolder}/src": true,
        "${workspaceFolder}/tests": true
    },
    "lua.diagnostics.disable": ["lowercase-global"],
    "files.associations": {
        "*.lua": "lua"
    },
    "editor.tabSize": 4,
    "editor.insertSpaces": true,
    "editor.detectIndentation": false
}
```

Create `.vscode/launch.json`:

```json
{
    "version": "0.2.0",
    "configurations": [
        {
            "name": "Debug HBOS",
            "type": "lua-local",
            "request": "launch",
            "program": "${workspaceFolder}/src/main.lua",
            "args": ["--debug", "test-process"]
        }
    ]
}
```

#### Vim Configuration

Add to `.vimrc`:

```vim
" Lua development settings
autocmd FileType lua setlocal expandtab shiftwidth=4 softtabstop=4
autocmd FileType lua setlocal commentstring=--\ %s

" HBOS project settings
autocmd BufRead,BufNewFile */hbos/src/*.lua setlocal path+=src/**
```

## 📁 Code Organization

### Directory Structure

```
hbos/
├── src/                     # Source code
│   ├── main.lua            # Main entry point
│   ├── cli/                # CLI interface modules
│   ├── config/             # Configuration system
│   ├── crypto/             # Cryptographic operations
│   ├── hyperbeam/          # Hyperbeam client
│   ├── ao/                 # AO process management  
│   ├── ans104/             # ANS-104 message handling
│   └── utils/              # Utility modules
├── tests/                  # Test suites
│   ├── unit/               # Unit tests
│   ├── integration/        # Integration tests
│   └── fixtures/           # Test data and fixtures
├── docs/                   # Documentation
├── scripts/                # Build and utility scripts
├── .luacheckrc            # Lua linting configuration
├── .stylua.toml           # Code formatting configuration
└── package.json           # Project metadata and scripts
```

### Module Structure

Each module should follow this structure:

```lua
-- src/example/module.lua

--[[
Module: example.module
Purpose: Brief description of module functionality
Dependencies: List of key dependencies
]]

local module = {}

-- Module-level constants
local DEFAULT_TIMEOUT = 30
local MAX_RETRIES = 3

-- Private functions (local scope)
local function validate_input(input)
    -- Implementation
end

local function internal_helper()
    -- Implementation  
end

-- Public interface
function module.new(config)
    local instance = {
        config = config or {},
        state = {}
    }
    
    function instance:public_method()
        -- Implementation
    end
    
    return instance
end

function module.utility_function(param)
    -- Implementation
end

-- Module initialization
function module.init()
    -- Initialization logic if needed
end

return module
```

### Configuration Management

All modules use consistent configuration patterns:

```lua
local defaults = require("config.defaults")

local function create_config(user_config)
    local config = {}
    
    -- Apply defaults
    for key, value in pairs(defaults.module_name) do
        config[key] = value
    end
    
    -- Apply user configuration
    for key, value in pairs(user_config or {}) do
        config[key] = value
    end
    
    -- Validate configuration
    local valid, errors = validate_config(config)
    if not valid then
        error("Invalid configuration: " .. table.concat(errors, ", "))
    end
    
    return config
end
```

### Error Handling Patterns

Use consistent error handling throughout:

```lua
-- Return success/error pattern
local function operation()
    local success, result = pcall(risky_operation)
    if not success then
        return false, {
            type = "operation_error",
            message = "Operation failed",
            details = result
        }
    end
    return true, result
end

-- Usage pattern
local success, result = operation()
if not success then
    logger:error("Operation failed", result)
    return handle_error(result)
end
```

## 🔄 Development Workflow

### 1. Feature Development

#### Create Feature Branch

```bash
# Start new feature
git checkout main
git pull origin main
git checkout -b feature/add-process-filtering

# Work on feature
# ... make changes ...

# Commit changes
git add .
git commit -m "feat: add process filtering functionality

- Add filter by process type
- Add search by process name
- Update help documentation
- Add unit tests"
```

#### Development Commands

```bash
# Run in development mode with file watching
make dev

# Run with debug output and ANS-104 plugin
hype run hbos.lua --plugins ans104 --debug

# Run specific tests with Hype runtime
hype run tests/unit/runner.lua --plugins ans104
hype run tests/integration/runner.lua --plugins ans104

# Watch for changes and auto-reload (built into hype run)
hype run hbos.lua --plugins ans104 --watch --reload

# Build standalone binary
make build

# Lint and format code
make lint
make format

# Performance testing
make benchmark
```

### 2. Testing Workflow

#### Test-Driven Development with Hype Runtime

```lua
-- tests/unit/test_process_filter.lua
local runtime = require("src.utils.runtime")
local process_filter = require("src.ao.process_filter")

-- Test using Hype runtime test framework
local test_suite = {}

function test_suite.test_filter_by_type()
    local processes = {
        {id = "1", type = "hyper-aos"},
        {id = "2", type = "hyper"},
        {id = "3", type = "hyper-aos"}
    }
    
    local filter = process_filter.new()
    local start_time = runtime.get_time().now_ns()
    local filtered = filter:by_type(processes, "hyper-aos")
    local duration = runtime.get_time().now_ns() - start_time
    
    -- Assertions
    assert(#filtered == 2, "Expected 2 filtered processes, got " .. #filtered)
    assert(filtered[1].type == "hyper-aos", "First process should be hyper-aos")
    assert(filtered[2].type == "hyper-aos", "Second process should be hyper-aos")
    
    print("✓ Process filter test passed in " .. (duration / 1000000) .. "ms")
    return true
end

function test_suite.run_all()
    print("Running process filter tests...")
    local tests = {
        test_suite.test_filter_by_type,
        -- Add more tests here
    }
    
    local passed = 0
    local failed = 0
    
    for _, test_func in ipairs(tests) do
        local ok, err = pcall(test_func)
        if ok then
            passed = passed + 1
        else
            failed = failed + 1
            print("✗ Test failed:", err)
        end
    end
    
    print(string.format("Tests: %d passed, %d failed", passed, failed))
    return failed == 0
end

-- Run tests if executed directly
if not pcall(debug.getlocal, 4, 1) then
    test_suite.run_all()
end

return test_suite
```

#### Test Categories

**Unit Tests**: Test individual modules with Hype runtime
```bash
# Run specific module tests with Hype runtime
hype run tests/unit/test_wallet.lua --plugins ans104
hype run tests/unit/test_config.lua --plugins ans104

# Run all unit tests
make test:unit
# or
hype run tests/unit/runner.lua --plugins ans104
```

**Integration Tests**: Test module interactions with full Hype capabilities
```bash
# Test full workflows with ANS-104 plugin
hype run tests/integration/test_wallet_integration.lua --plugins ans104
hype run tests/integration/test_process_connection.lua --plugins ans104

# Run all integration tests
make test:integration
# or
hype run tests/integration/runner.lua --plugins ans104
```

**End-to-End Tests**: Test complete user scenarios with production-like setup
```bash
# Test CLI workflows with standalone binary
./tests/e2e/test_interactive_mode.sh
./tests/e2e/test_direct_connection.sh

# Test with Hype runtime in development mode
hype run tests/e2e/test_full_workflow.lua --plugins ans104

# Run all E2E tests
make test:e2e
```

### 3. Code Review Process

#### Pre-Review Checklist

```bash
# Before requesting review
make lint             # Fix any linting issues (luacheck + stylua)
make format           # Format code consistently
make test             # Ensure all tests pass with Hype runtime
make build            # Verify builds successfully
make check            # Validate Hype environment and dependencies
```

#### Self-Review Checklist

- [ ] Code follows Lua and Hype runtime best practices
- [ ] All new functionality tested with Hype runtime and ANS-104 plugin
- [ ] Documentation updated for API changes and Hype integration
- [ ] No debug output left in code
- [ ] Proper error handling with Hype-specific error types
- [ ] Security considerations addressed (uses hype.crypto for sensitive operations)
- [ ] Performance impact considered (leverages Hype built-ins when possible)
- [ ] ANS-104 plugin compatibility verified
- [ ] Cross-platform compatibility tested (if applicable)

### 4. Debugging Workflow

#### Debug Mode Usage

```bash
# Enable debug mode with Hype runtime
export HBOS_DEBUG=1
hype run hbos.lua --plugins ans104 --debug

# Debug specific modules
export HBOS_DEBUG_MODULES="wallet,http,config"
hype run hbos.lua --plugins ans104 --debug

# Debug ANS-104 plugin specifically
export ANS104_DEBUG=1
hype run hbos.lua --plugins ans104 --debug

# Hype runtime debugging
export HYPE_DEBUG=1
hype run hbos.lua --plugins ans104 --debug
```

#### Debug Output

```lua
-- Add debug logging
local logger = require("utils.logger")

function module:debug_operation()
    logger:debug("Starting operation", {
        module = "example",
        operation = "debug_operation",
        timestamp = os.time()
    })
    
    -- Operation code
    
    logger:debug("Operation completed", {
        duration = duration,
        result = result
    })
end
```

#### Interactive Debugging

```lua
-- Use built-in debugging
local function debug_repl()
    print("Debug REPL - type 'exit' to continue")
    while true do
        io.write("debug> ")
        local input = io.read()
        if input == "exit" then break end
        
        local func = load("return " .. input)
        if func then
            print(func())
        else
            print("Invalid expression")
        end
    end
end
```

## 🧪 Testing Guide

### Test Organization

```
tests/
├── unit/                   # Unit tests
│   ├── config/            # Configuration tests
│   ├── crypto/            # Cryptographic tests
│   ├── utils/             # Utility tests
│   └── runner.lua         # Unit test runner
├── integration/           # Integration tests
│   ├── wallet_system/     # Wallet integration tests
│   ├── http_client/       # HTTP client tests
│   └── runner.lua         # Integration test runner
├── e2e/                   # End-to-end tests
│   ├── cli_workflows/     # CLI workflow tests
│   └── run_e2e.sh         # E2E test runner
├── fixtures/              # Test data
│   ├── wallets/           # Test wallets
│   ├── configs/           # Test configurations
│   └── responses/         # Mock HTTP responses
└── runner.lua             # Main test runner
```

### Writing Unit Tests

```lua
-- tests/unit/config/test_validator.lua

local validator = require("config.validator")

describe("Config Validator", function()
    local test_validator
    
    before_each(function()
        test_validator = validator.new()
    end)
    
    it("should validate required fields", function()
        local config = {url = "https://example.com"}
        test_validator:validate(config)
        
        assert.is_true(test_validator:is_valid())
    end)
    
    it("should reject invalid URLs", function()
        local config = {url = "invalid-url"}
        test_validator:validate(config)
        
        assert.is_false(test_validator:is_valid())
        assert.matches("Invalid URL format", test_validator:get_messages())
    end)
    
    it("should handle missing required fields", function()
        local config = {}
        test_validator:validate(config)
        
        assert.is_false(test_validator:is_valid())
        assert.matches("Missing required field", test_validator:get_messages())
    end)
end)
```

### Writing Integration Tests

```lua
-- tests/integration/test_wallet_http.lua

local wallet = require("crypto.wallet")
local http_client = require("hyperbeam.http.http_client")
local ans104 = require("ans104.signer")

describe("Wallet-HTTP Integration", function()
    local test_wallet_path = "tests/fixtures/wallets/test-wallet.jwk"
    
    before_each(function()
        -- Load test wallet
        local success, err = wallet.load_wallet(test_wallet_path)
        assert.is_true(success, "Failed to load test wallet: " .. (err or ""))
    end)
    
    after_each(function()
        wallet.clear_wallet()
    end)
    
    it("should sign and send message", function()
        -- Create message
        local message = {
            action = "eval",
            data = "return 'test'",
            target = "test-process"
        }
        
        -- Sign message
        local jwk = wallet.get_jwk()
        local signer = ans104.new(jwk)
        local signed, err = signer:sign_message(message)
        
        assert.is_not_nil(signed, "Message signing failed: " .. (err or ""))
        
        -- Mock HTTP client response
        local client = http_client.new({
            mock_responses = {
                ["POST:/send"] = {status = 200, body = '{"success": true}'}
            }
        })
        
        -- Send message
        local response, send_err = client:request("POST", "/send", {
            body = signed
        })
        
        assert.is_not_nil(response, "HTTP request failed: " .. (send_err or ""))
        assert.equals(200, response.status)
    end)
end)
```

### Test Fixtures

Create reusable test data:

```lua
-- tests/fixtures/test_data.lua

local test_data = {}

test_data.wallets = {
    rsa_4096 = {
        path = "tests/fixtures/wallets/rsa-4096.jwk",
        type = "RSA",
        size = 4096
    },
    
    ecdsa_p256 = {
        path = "tests/fixtures/wallets/ecdsa-p256.jwk", 
        type = "EC",
        curve = "P-256"
    }
}

test_data.processes = {
    hyper_aos = {
        id = "test-hyper-aos-process",
        type = "hyper-aos",
        version = "1.0.0"
    },
    
    hyper = {
        id = "test-hyper-process", 
        type = "hyper",
        version = "0.9.0"
    }
}

test_data.messages = {
    simple_eval = {
        action = "eval",
        data = "return 2 + 2"
    },
    
    complex_eval = {
        action = "eval",
        data = [[
            local result = {}
            for i = 1, 5 do
                result[i] = i * i
            end
            return result
        ]]
    }
}

return test_data
```

### Test Runner

```lua
-- tests/runner.lua

local runner = {}

function runner.run_all_tests()
    local results = {
        total = 0,
        passed = 0,
        failed = 0,
        errors = {}
    }
    
    -- Run unit tests
    print("Running unit tests...")
    local unit_results = runner.run_unit_tests()
    runner.merge_results(results, unit_results)
    
    -- Run integration tests  
    print("Running integration tests...")
    local integration_results = runner.run_integration_tests()
    runner.merge_results(results, integration_results)
    
    -- Print summary
    runner.print_summary(results)
    
    return results.failed == 0
end

function runner.run_unit_tests()
    -- Implementation
end

if not pcall(debug.getlocal, 4, 1) then
    local success = runner.run_all_tests()
    os.exit(success and 0 or 1)
end

return runner
```

## 🎨 Code Style Guide

### General Style Guidelines

#### Indentation and Formatting

```lua
-- Use 4 spaces for indentation (no tabs)
local function example_function(param1, param2)
    if param1 then
        local result = process_param1(param1)
        return result
    end
    
    return process_param2(param2)
end

-- Line length: 80 characters preferred, 100 maximum
local very_long_variable_name = "This string should be broken " ..
                               "across multiple lines when too long"
```

#### Naming Conventions

```lua
-- Variables and functions: snake_case
local user_input = ""
local process_manager = {}

local function parse_user_input(input)
    -- Implementation
end

-- Constants: UPPER_SNAKE_CASE
local MAX_RETRY_COUNT = 5
local DEFAULT_TIMEOUT = 30

-- Modules: snake_case
local config_manager = require("config.manager")

-- Classes/Constructors: PascalCase
local HttpClient = require("http.client")
local client = HttpClient.new()
```

#### Comments and Documentation

```lua
--[[
Module: crypto.wallet
Purpose: JWK wallet management with security features
Author: HBOS Development Team
License: MIT

Dependencies:
  - crypto.jwk_parser: JWK parsing and validation
  - utils.file_security: Secure file operations
  - utils.logger: Logging system
]]

--- Load a JWK wallet from file with security validation
-- @param path string Optional wallet file path (defaults to ~/hbos.json)
-- @return boolean success True if wallet loaded successfully
-- @return string|nil error Error message if loading failed
local function load_wallet(path)
    -- Resolve wallet path with defaults
    path = path or resolve_default_wallet_path()
    
    -- Validate file security (permissions, size, etc.)
    local security_valid, security_error = validate_file_security(path)
    if not security_valid then
        return false, security_error
    end
    
    -- Load and parse JWK
    local jwk_data, parse_error = load_and_parse_jwk(path)
    if not jwk_data then
        return false, "Failed to parse JWK: " .. (parse_error or "unknown error")
    end
    
    return true
end
```

#### Error Handling Style

```lua
-- Preferred: Return success/error pattern
local function risky_operation()
    local success, result = pcall(dangerous_function)
    if not success then
        return false, {
            type = "operation_error",
            message = "Operation failed",
            details = result
        }
    end
    return true, result
end

-- Usage
local success, result = risky_operation()
if not success then
    logger:error("Risky operation failed", result)
    return handle_error(result)
end

-- For simple cases, return nil + error message
local function simple_operation()
    if not condition then
        return nil, "Condition not met"
    end
    return result
end
```

### Module Structure Template

```lua
-- src/example/new_module.lua

--[[
Module: example.new_module
Purpose: Brief description of what this module does
]]

-- Dependencies
local logger = require("utils.logger")
local validator = require("utils.validator")

-- Module definition
local new_module = {}

-- Constants (module-level)
local DEFAULT_CONFIG = {
    timeout = 30,
    max_retries = 3
}

-- Private functions (local to module)
local function validate_config(config)
    -- Validation logic
    return true, nil
end

local function internal_helper(data)
    -- Helper logic
    return processed_data
end

-- Public API functions
function new_module.create(config)
    -- Validate configuration
    local valid, error = validate_config(config)
    if not valid then
        return nil, error
    end
    
    -- Create instance
    local instance = {
        config = config,
        state = {}
    }
    
    -- Instance methods
    function instance:method_name(param)
        logger:debug("Calling method_name", {param = param})
        -- Method implementation
        return result
    end
    
    return instance
end

function new_module.utility_function(param)
    -- Static utility function
    return result
end

-- Module initialization (if needed)
local function init()
    -- Initialization logic
end

-- Initialize on load
init()

return new_module
```

### Lua-Specific Guidelines

#### Table Usage

```lua
-- Prefer explicit table creation
local config = {
    url = "https://example.com",
    timeout = 30,
    debug = false
}

-- Use meaningful keys
local user_data = {
    name = "Alice",
    email = "alice@example.com",
    age = 30
}

-- For arrays, use numeric indices
local process_list = {
    "process-1",
    "process-2", 
    "process-3"
}
```

#### String Handling

```lua
-- Use string.format for complex formatting
local message = string.format("User %s connected at %s", 
    user.name, os.date("%Y-%m-%d %H:%M:%S"))

-- Prefer table.concat for multiple concatenations
local parts = {"Hello", " ", "World", "!"}
local result = table.concat(parts)

-- Use multi-line strings for readability
local lua_code = [[
    local function hello(name)
        print("Hello, " .. name)
    end
    return hello
]]
```

## 📊 Performance Guidelines

### Memory Management

```lua
-- Clear large data structures when done
local function process_large_data(data)
    local processed = expensive_operation(data)
    
    -- Clear original data if no longer needed
    for k in pairs(data) do
        data[k] = nil
    end
    
    -- Force garbage collection for large operations
    collectgarbage("collect")
    
    return processed
end
```

### Efficient Patterns

```lua
-- Use local variables for frequently accessed values
local function hot_path()
    local math_floor = math.floor  -- Cache global
    local result = {}
    
    for i = 1, 10000 do
        result[i] = math_floor(i / 3)  -- Faster than math.floor
    end
    
    return result
end

-- Avoid string concatenation in loops
local function build_string(parts)
    local buffer = {}
    for i, part in ipairs(parts) do
        buffer[i] = tostring(part)
    end
    return table.concat(buffer, "")
end
```

### Async Patterns

```lua
-- Use coroutines for async operations
local function async_operation(callback)
    local co = coroutine.create(function()
        local result = long_running_operation()
        callback(result)
    end)
    
    coroutine.resume(co)
    return co
end
```

## 🔒 Security Guidelines

### Input Validation

```lua
-- Validate all external input
local function validate_process_id(id)
    if type(id) ~= "string" then
        return false, "Process ID must be a string"
    end
    
    if #id < 10 or #id > 100 then
        return false, "Process ID length invalid"
    end
    
    if not id:match("^[a-zA-Z0-9_-]+$") then
        return false, "Process ID contains invalid characters"
    end
    
    return true
end
```

### Secure Coding Practices

```lua
-- Never log sensitive data
local function secure_operation(password, token)
    logger:debug("Starting secure operation", {
        -- Log non-sensitive parameters only
        operation_id = generate_operation_id(),
        timestamp = os.time()
        -- Never log: password, token, private keys, etc.
    })
    
    -- Clear sensitive data after use
    local result = process_with_credentials(password, token)
    
    -- Explicit clearing
    password = nil
    token = nil
    collectgarbage("collect")
    
    return result
end
```

### File Security

```lua
-- Validate file paths to prevent path traversal
local function secure_file_access(path)
    -- Resolve to absolute path
    local abs_path = resolve_absolute_path(path)
    
    -- Check if path is within allowed directories
    if not is_path_allowed(abs_path) then
        return false, "Path not allowed"
    end
    
    -- Check file permissions
    if not has_secure_permissions(abs_path) then
        return false, "Insecure file permissions"
    end
    
    return true
end
```

## 🤝 Contributing

### Pull Request Process

1. **Fork and Branch**
   ```bash
   git fork https://github.com/hyperbeam/hbos.git
   git checkout -b feature/your-feature
   ```

2. **Develop and Test**
   ```bash
   # Make changes
   # Write tests
   npm test
   npm run lint
   ```

3. **Submit Pull Request**
   - Clear title and description
   - Link related issues
   - Include test evidence
   - Request appropriate reviewers

### Commit Message Format

```
type(scope): brief description

Longer description explaining the change, its motivation,
and any breaking changes.

Fixes #issue-number
```

**Types:**
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Test-related changes
- `chore`: Build process or auxiliary tool changes

### Code Review Guidelines

#### As a Contributor

- Write clear, self-documenting code
- Include comprehensive tests
- Update documentation for API changes
- Respond to review feedback promptly

#### As a Reviewer

- Focus on code correctness and maintainability
- Check for security implications
- Ensure tests cover new functionality
- Provide constructive feedback

## 🚀 Release Process

### Version Management

HBOS follows semantic versioning (SemVer):

- **MAJOR**: Breaking changes
- **MINOR**: New features (backward compatible)
- **PATCH**: Bug fixes (backward compatible)

### Release Steps

1. **Prepare Release**
   ```bash
   # Update version
   npm version minor  # or major/patch
   
   # Update CHANGELOG.md
   # Update documentation
   ```

2. **Create Release**
   ```bash
   git tag v0.2.0
   git push origin main --tags
   ```

3. **Build Distribution**
   ```bash
   npm run build
   npm run package
   ```

4. **Publish**
   ```bash
   npm publish
   # Create GitHub release
   # Update documentation site
   ```

This developer guide provides a comprehensive foundation for contributing to HBOS. For specific implementation details, refer to the [API Documentation](api.md) and existing code examples in the repository.

---

**Questions?** Open an issue on [GitHub](https://github.com/hyperbeam/hbos/issues) or join our [Discord community](https://discord.gg/hyperbeam).