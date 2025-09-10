# Hype Runtime Testing Framework

Comprehensive testing framework specifically designed for Hype runtime compatibility with the Hyperbeam AO CLI Client (HBOS).

## Overview

This testing framework provides:

- **Native Hype Runtime Testing** - Tests run using Hype's built-in modules
- **Plugin Integration Testing** - Validates ANS-104 plugin functionality
- **Performance Benchmarking** - Measures performance with Hype vs fallback implementations
- **Cross-Platform Support** - Tests on Linux, macOS, and Windows
- **CI/CD Integration** - Automated testing with GitHub Actions

## Quick Start

### Prerequisites

1. **Install Hype Runtime**:
   ```bash
   curl -sSL https://install.hype.rs | sh
   export PATH="$HOME/.cargo/bin:$PATH"
   ```

2. **Install ANS-104 Plugin**:
   ```bash
   hype plugin install hype-plugin-ans104
   ```

3. **Verify Installation**:
   ```bash
   hype --version
   hype plugin list
   ```

### Running Tests

**Run all tests with Hype runtime:**
```bash
hype run tests/hype_runner.lua --plugins ans104
```

**Run specific test types:**
```bash
# Unit tests only
hype run tests/hype_runner.lua --plugins ans104 --type unit

# Integration tests only
hype run tests/hype_runner.lua --plugins ans104 --type integration

# Performance benchmarks
hype run tests/hype_runner.lua --plugins ans104 --type performance --benchmark

# Verbose output
hype run tests/hype_runner.lua --plugins ans104 --verbose
```

**Run in fallback mode (without Hype):**
```bash
lua tests/hype_runner.lua --type unit
```

## Test Structure

```
tests/
├── hype_runner.lua              # Main test runner with Hype integration
├── setup.lua                    # Test environment setup
├── config.lua                   # Test configuration
├── 
├── hype/                        # Hype runtime-specific tests
│   ├── test_runtime.lua         # Runtime capability tests
│   ├── test_http.lua           # HTTP module tests
│   ├── test_crypto.lua         # Crypto module tests
│   └── test_ans104.lua         # ANS-104 plugin tests
│
├── integration/                 # End-to-end integration tests
│   ├── test_cli.lua            # CLI integration tests
│   └── test_hyperbeam.lua      # Hyperbeam node communication tests
│
├── performance/                 # Performance and benchmarking tests
│   ├── test_startup.lua        # Startup performance tests
│   └── test_http_performance.lua # HTTP performance tests
│
├── mocks/                       # Mock implementations
│   └── hype_http_mock.lua      # HTTP client mock
│
└── fixtures/                    # Test data and fixtures
```

## Test Categories

### 1. Hype Runtime Tests (`tests/hype/`)

**Runtime Detection & Capabilities:**
- Hype runtime version detection
- Module availability checks
- Plugin validation
- Environment compatibility

**HTTP Module Testing:**
- Native Hype HTTP client vs fallback
- Request/response handling
- Connection pooling
- Performance comparison

**Crypto Module Testing:**
- SHA-256/SHA-1 hashing
- Random byte generation
- HMAC operations
- Base64 encoding/decoding

**ANS-104 Plugin Testing:**
- Data item creation and signing
- Binary format handling
- Bundle operations
- Plugin configuration

### 2. Integration Tests (`tests/integration/`)

**CLI Integration:**
- Command line argument parsing
- Configuration system
- Wallet management
- REPL functionality

**Hyperbeam Communication:**
- Node connectivity
- Process discovery
- Message sending
- State querying

### 3. Performance Tests (`tests/performance/`)

**Startup Performance:**
- Runtime detection time
- Module loading time
- Memory usage
- Cold start time

**HTTP Performance:**
- Request latency
- Throughput measurement
- Connection establishment
- Memory efficiency

## Configuration

Test behavior is controlled via `tests/config.lua` and environment variables:

### Environment Variables

```bash
# Test execution
export VERBOSE=true              # Enable verbose output
export BENCHMARK=true            # Run performance benchmarks
export FAIL_FAST=true           # Stop on first failure

# Runtime requirements
export REQUIRE_HYPE=true         # Require Hype runtime
export REQUIRE_ANS104=true       # Require ANS-104 plugin
export HYPE_FALLBACK_MODE=true   # Force fallback mode

# Network testing
export REQUEST_TIMEOUT=10000     # HTTP request timeout (ms)
export RETRY_ATTEMPTS=3          # Network retry attempts

# CI/CD
export CI=true                   # Running in CI environment
export HYPE_TEST_MODE=ci         # CI-specific settings
```

### Test Configuration

Key configuration options in `tests/config.lua`:

```lua
local config = {
    execution = {
        timeout = 30000,         -- Default test timeout
        verbose = false,         # Verbose output
        parallel = false         # Parallel execution
    },
    
    performance = {
        targets = {
            startup_time = 500,      -- Max startup time (ms)
            json_encode_time = 0.5,  # Max JSON encode time (ms)
            memory_baseline = 2048   -- Max memory usage (KB)
        }
    },
    
    network = {
        timeouts = {
            connection = 5000,       # Connection timeout
            request = 10000         # Request timeout
        }
    }
}
```

## CI/CD Integration

The testing framework includes comprehensive GitHub Actions workflows:

### Workflow: `.github/workflows/hype-tests.yml`

**Jobs:**
1. **Setup Hype** - Installs Hype runtime and ANS-104 plugin
2. **Test Hype Runtime** - Runs tests with native Hype runtime
3. **Test Fallback Mode** - Tests without Hype runtime
4. **Performance Benchmarks** - Measures and compares performance
5. **Security Tests** - Validates security compliance
6. **Binary Builds** - Tests standalone binary creation

**Multi-Platform Testing:**
- Ubuntu Latest
- macOS Latest
- Windows Latest

**Automated Reporting:**
- Test result summaries
- Performance benchmarks
- PR comments with results
- Artifact collection

## Performance Benchmarking

### Benchmarking Features

**Startup Performance:**
- Runtime detection time
- Module loading performance  
- Memory usage tracking
- Cold start measurement

**HTTP Performance:**
- Request latency measurement
- Throughput testing
- Connection pooling validation
- Memory efficiency analysis

**Crypto Performance:**
- Hashing operation speed
- Random generation performance
- Memory usage optimization

### Running Benchmarks

```bash
# Run performance tests with benchmarking
hype run tests/hype_runner.lua --plugins ans104 --type performance --benchmark

# Generate performance report
hype run scripts/generate_perf_report.lua
```

### Performance Targets

| Metric | Target | Description |
|--------|--------|-------------|
| Startup Time | < 500ms | Complete CLI initialization |
| Module Loading | < 100ms | Total module loading time |
| JSON Operations | < 0.5ms | Encode/decode operations |
| HTTP Requests | < 2s | Basic HTTP request time |
| Memory Usage | < 2MB | Baseline memory usage |

## Mock Systems

### HTTP Mocking

The framework includes a sophisticated HTTP mock system (`tests/mocks/hype_http_mock.lua`):

**Features:**
- Realistic network delay simulation
- Configurable failure rates
- Connection pooling simulation  
- Request/response recording
- Statistics tracking

**Usage:**
```lua
local http_mock = require("tests.mocks.hype_http_mock")

-- Configure mock behavior
http_mock.configure({
    simulate_network_delay = true,
    base_delay = 50,
    failure_rate = 0.02
})

-- Add custom mock response
http_mock.add_mock("GET", "https://example.com/api", {
    status = 200,
    body = '{"success": true}'
})
```

## Writing Tests

### Basic Test Structure

```lua
-- Add src directory to path
package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

describe("My Test Suite", function()
    local http = nil
    
    before(function()
        -- Setup before all tests
        http = runtime.get_http()
    end)
    
    after(function()
        -- Cleanup after all tests
    end)
    
    it("should test something", function(assert)
        -- Test implementation
        assert:not_nil(http)
        assert:equals(200, response.status)
        assert:contains("expected text", response.body)
    end)
    
    it("should skip if no Hype", skip_if_no_hype(function(assert)
        -- This test only runs with Hype runtime
        assert:is_true(runtime.is_hype())
    end))
end)
```

### Assertion Methods

The framework provides comprehensive assertion methods:

```lua
-- Basic assertions
assert:equals(expected, actual)
assert:not_equals(expected, actual)
assert:is_true(value)
assert:is_false(value)
assert:is_nil(value)
assert:not_nil(value)

-- String assertions
assert:contains(haystack, needle)
assert:matches(pattern, text)

-- Error assertions
assert:throws(function() error("test") end, "expected error text")
```

### Conditional Test Execution

```lua
-- Skip tests based on runtime availability
it("should test Hype feature", skip_if_no_hype(function(assert)
    -- Only runs with Hype runtime
end))

it("should test ANS-104", skip_if_no_ans104(function(assert) 
    -- Only runs with ANS-104 plugin
end))

it("should test network", skip_if_no_network(function(assert)
    -- Only runs with network connectivity
end))

-- Performance measurement
it("should measure performance", measure_test_performance("my_test", function(assert)
    -- Performance data automatically collected
end))
```

## Troubleshooting

### Common Issues

**1. Hype Runtime Not Found**
```bash
# Verify installation
hype --version
which hype

# Add to PATH
export PATH="$HOME/.cargo/bin:$PATH"

# Reinstall if needed
curl -sSL https://install.hype.rs | sh
```

**2. ANS-104 Plugin Missing**
```bash
# Install plugin
hype plugin install hype-plugin-ans104

# Verify installation
hype plugin list
```

**3. Network Tests Failing**
```bash
# Test with verbose output
hype run tests/hype_runner.lua --plugins ans104 --verbose

# Skip network tests
export SKIP_NETWORK_TESTS=true
```

**4. Performance Tests Slow in CI**
```bash
# Use CI-specific timeouts
export CI=true
export HYPE_TEST_MODE=ci
```

### Debug Mode

Enable debug output for troubleshooting:

```bash
export DEBUG=true
export HYPE_LOG_LEVEL=debug
export VERBOSE=true

hype run tests/hype_runner.lua --plugins ans104 --verbose
```

## Contributing

### Adding New Tests

1. **Create test file** in appropriate directory (`tests/hype/`, `tests/integration/`, etc.)
2. **Follow naming convention**: `test_*.lua` or `*_test.lua`
3. **Use describe/it structure** for organization
4. **Add appropriate assertions** and error handling
5. **Include performance measurements** where relevant
6. **Update documentation** if adding new test categories

### Test Guidelines

- **Isolation**: Tests should not depend on each other
- **Cleanup**: Clean up any resources created during testing
- **Mocking**: Use mocks for external dependencies when appropriate
- **Performance**: Include performance assertions for critical paths
- **Documentation**: Comment complex test logic clearly
- **Error Handling**: Test both success and failure cases

For more information, see the [Architecture](architecture.md) and [PRD](prd.md) documents.