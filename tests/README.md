# HBOS Test Suite

Comprehensive testing framework for the Hyperbeam AO CLI Client (HBOS).

## Overview

The HBOS test suite provides comprehensive testing across multiple dimensions:

- **Unit Tests** - Individual module and function testing
- **Integration Tests** - Component interaction and workflow testing  
- **Performance Tests** - Benchmarking and performance validation
- **Security Tests** - Security validation and vulnerability testing

## Quick Start

### Run All Tests
```bash
# Run all required tests
lua tests/runner_comprehensive.lua

# Run all tests including optional ones
lua tests/runner_comprehensive.lua --include-optional
```

### Run Specific Test Types
```bash
# Unit tests only
lua tests/runner_comprehensive.lua --type unit

# Integration tests with verbose output
lua tests/runner_comprehensive.lua --type integration --verbose

# Performance benchmarks
lua tests/runner_comprehensive.lua --type performance

# Security validation
lua tests/runner_comprehensive.lua --type security
```

### Generate Reports
```bash
# Generate JUnit XML for CI/CD
lua tests/runner_comprehensive.lua --junit-output reports/junit.xml

# Generate HTML report
lua tests/runner_comprehensive.lua --html-output reports/test-results.html

# Generate coverage report
lua tests/runner_comprehensive.lua --coverage-output reports/coverage.html
```

## Test Framework Architecture

### Core Components

```
tests/
├── framework/           # Test framework implementation
│   ├── init.lua        # Framework initialization
│   ├── runner.lua      # Test execution engine
│   ├── mocks.lua       # Mock systems for external dependencies
│   ├── utils.lua       # Test utilities and helpers
│   └── assertions.lua  # Comprehensive assertion library
├── unit/               # Unit tests by module
├── integration/        # Integration and workflow tests
├── performance/        # Performance benchmarks
├── security/           # Security validation tests
├── fixtures/           # Test data and fixtures
└── runner_comprehensive.lua  # Advanced test runner
```

### Framework Features

- **Modular Architecture** - Clean separation of concerns
- **Mock System** - Comprehensive mocking for external dependencies
- **Assertion Library** - Rich set of assertion functions
- **Performance Benchmarking** - Built-in timing and memory profiling
- **Parallel Execution** - Concurrent test execution where appropriate
- **Multiple Report Formats** - Console, JUnit XML, HTML, coverage
- **CI/CD Integration** - Ready for automated testing pipelines

## Test Types

### Unit Tests (`tests/unit/`)

Test individual modules and functions in isolation.

**Coverage:**
- Configuration system (`config/`)
- Logging framework (`utils/logger_test.lua`)
- Error handling (`utils/error_handler_test.lua`)
- HTTP client (`hyperbeam/http_client_test.lua`)
- Wallet management (`wallet/manager_test.lua`)
- ANS104 operations (`ans104/`)
- AO process management (`ao/`)
- CLI components (`cli/`)

**Example:**
```lua
describe("Configuration Loading", function()
    it("should load default configuration", function()
        local cfg, validation = config.load({})
        
        assert.is_not_nil(cfg)
        assert.is_true(validation:is_valid())
        assert.equal(cfg.url, defaults.url)
    end)
end)
```

### Integration Tests (`tests/integration/`)

Test component interactions and end-to-end workflows.

**Coverage:**
- CLI workflow integration
- Hyperbeam node communication
- AO process interaction
- Wallet + ANS104 signing integration
- Error handling and recovery
- Configuration file integration

**Example:**
```lua
describe("CLI Application Initialization", function()
    it("should initialize CLI application with valid config", function()
        local main = require('src.main')
        
        local exit_code = main.run(
            "--config", "/test/config.lua",
            "--debug"
        )
        
        assert.equal(exit_code, 0)
    end)
end)
```

### Performance Tests (`tests/performance/`)

Benchmark performance and validate against thresholds.

**Coverage:**
- HTTP client performance
- Memory usage validation
- REPL response times
- Connection pooling efficiency
- Concurrent operation handling

**Thresholds:**
- HTTP requests: < 5ms average, < 50ms maximum
- Memory increase: < 10MB during operation
- Startup time: < 2s
- REPL response: < 100ms for simple expressions

**Example:**
```lua
it("should handle single requests efficiently", function()
    local benchmark_result = test.benchmark("Single HTTP GET", function()
        client:get("https://example.com/test")
    end, 100)
    
    assert.less_than(benchmark_result.avg_time, 0.001)  -- < 1ms average
    assert.less_than(benchmark_result.max_time, 0.005)  -- < 5ms max
end)
```

### Security Tests (`tests/security/`)

Validate security measures and identify vulnerabilities.

**Coverage:**
- Wallet security validation
- Input sanitization testing
- Error message security (no credential exposure)
- File permission validation
- Cryptographic operation security
- Memory security (sensitive data clearing)

**Example:**
```lua
describe("Wallet File Security", function()
    it("should set secure file permissions on wallet creation", function()
        local success = wallet_manager:save(wallet, "/secure/new-wallet.json")
        
        assert.is_true(success)
        
        local file_info = fs_mock.files["/secure/new-wallet.json"]
        assert.equal(file_info.permissions, "600")  -- Owner read/write only
    end)
end)
```

## Mock System

The test framework includes comprehensive mocking for external dependencies:

### Available Mocks

- **File System** (`mock.mock_filesystem()`)
- **HTTP Client** (`mock.mock_http_client()`)
- **Crypto Operations** (`mock.mock_crypto()`)
- **AO Processes** (`mock.mock_ao_process()`)
- **Hyperbeam Nodes** (`mock.mock_hyperbeam_node()`)

### Mock Usage

```lua
setup(function()
    fs_mock = mock.mock_filesystem()
    http_mock = mock.mock_http_client()
    
    -- Create test files
    fs_mock.create_file("/test/wallet.json", wallet_data)
    
    -- Set HTTP responses
    http_mock.set_response("/process/.*", {
        status = 200,
        body = '{"success": true}'
    })
end)

teardown(function()
    mock.restore_all()
end)
```

## Assertion Library

Comprehensive assertion functions for various test scenarios:

### Basic Assertions
- `assert.equal(actual, expected)`
- `assert.not_equal(actual, expected)`
- `assert.deep_equal(actual, expected)`
- `assert.is_true(value)`
- `assert.is_false(value)`

### Type Assertions
- `assert.is_string(value)`
- `assert.is_number(value)`
- `assert.is_table(value)`
- `assert.is_function(value)`

### Numeric Assertions
- `assert.greater_than(actual, expected)`
- `assert.less_than(actual, expected)`
- `assert.near(actual, expected, tolerance)`

### String Assertions
- `assert.contains(haystack, needle)`
- `assert.starts_with(str, prefix)`
- `assert.ends_with(str, suffix)`
- `assert.matches(str, pattern)`

### Error Assertions
- `assert.throws(func, expected_pattern)`
- `assert.not_throws(func)`

### Performance Assertions
- `assert.completes_within(func, max_duration)`

### Mock Assertions
- `assert.was_called(mock_func)`
- `assert.was_called_times(mock_func, count)`
- `assert.was_called_with(mock_func, args)`

## Test Data and Fixtures

Comprehensive test data is available in `tests/fixtures/test_data.lua`:

### Available Fixtures
- **Wallets** - Valid/invalid JWK wallets for various scenarios
- **Configurations** - Different configuration combinations
- **HTTP Responses** - Mock server responses
- **AO Processes** - Sample process data
- **Messages** - Test messages and evaluation data
- **Performance Data** - Benchmark targets and stress test data
- **Security Data** - Malicious inputs and vulnerability patterns

### Usage
```lua
local test_data = require('tests.fixtures.test_data')

local wallet = test_data.wallets.valid_rsa_2048
local config = test_data.configs.valid_full
local response = test_data.http_responses.successful_process_connection
```

## Performance Benchmarking

Built-in performance measurement utilities:

### Benchmark Functions
```lua
-- Measure function execution time
local result, duration = test.measure_time(function()
    return expensive_operation()
end)

-- Run benchmark with multiple iterations
local benchmark = test.benchmark("Operation Name", function()
    perform_operation()
end, 1000)  -- 1000 iterations

print("Average:", benchmark.avg_time)
print("Min:", benchmark.min_time)
print("Max:", benchmark.max_time)
print("Median:", benchmark.median_time)
```

### Memory Monitoring
```lua
local initial = test.memory_usage()
perform_memory_intensive_operation()
local final = test.memory_usage()
local increase = final - initial

assert.less_than(increase, 1000)  -- < 1MB increase
```

## Continuous Integration

The test suite is designed for CI/CD integration:

### GitHub Actions Example
```yaml
name: Test Suite

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v2
      - name: Setup Lua
        uses: leafo/gh-actions-lua@v8
      - name: Run Tests
        run: |
          lua tests/runner_comprehensive.lua \
            --junit-output reports/junit.xml \
            --include-optional
      - name: Publish Test Results
        uses: dorny/test-reporter@v1
        if: success() || failure()
        with:
          name: Test Results
          path: reports/junit.xml
          reporter: java-junit
```

### Test Thresholds

Performance and quality gates are enforced:

```lua
-- Performance thresholds
performance = {
    http_request_avg = 5.0,    -- 5ms average
    http_request_max = 50.0,   -- 50ms maximum  
    memory_increase = 10000,   -- 10MB max increase
    startup_time = 2000        -- 2s max startup
}

-- Coverage thresholds
coverage = {
    line_coverage = 80,        -- 80% line coverage
    branch_coverage = 70       -- 70% branch coverage
}
```

## Development Guidelines

### Writing Tests

1. **Arrange-Act-Assert Pattern**
```lua
it("should perform operation correctly", function()
    -- Arrange
    local input = "test_input"
    local expected = "expected_output"
    
    -- Act
    local result = module.operation(input)
    
    -- Assert
    assert.equal(result, expected)
end)
```

2. **Use Descriptive Test Names**
```lua
-- Good
it("should return error when wallet file is missing")

-- Bad  
it("should handle error case")
```

3. **Test Edge Cases**
```lua
describe("Input Validation", function()
    it("should handle empty input")
    it("should handle null input")
    it("should handle extremely large input")
    it("should handle malformed input")
end)
```

4. **Clean Up Resources**
```lua
setup(function()
    -- Initialize mocks and test data
end)

teardown(function()
    -- Clean up mocks and temporary files
    mock.restore_all()
end)
```

### Best Practices

- **Isolation** - Each test should be independent
- **Repeatability** - Tests should produce consistent results
- **Fast Execution** - Unit tests should complete quickly
- **Clear Failures** - Failed tests should clearly indicate the problem
- **Mock External Dependencies** - Avoid real network/file system calls
- **Test Error Conditions** - Don't just test the happy path

## Troubleshooting

### Common Issues

1. **Mock Not Restored**
```lua
-- Always restore mocks in teardown
teardown(function()
    mock.restore_all()
end)
```

2. **Timing-Dependent Tests**
```lua
-- Use controlled timing instead of real delays
test.sleep(0.001)  -- Controlled sleep
-- Avoid: os.execute("sleep 1")
```

3. **Memory Leaks in Tests**
```lua
-- Force garbage collection in performance tests
collectgarbage("collect")
local memory = test.memory_usage()
```

4. **File Permission Issues**
```lua
-- Use mock filesystem for file operations
local fs_mock = mock.mock_filesystem()
fs_mock.create_file("/test/file.txt", "content")
```

### Debug Mode

Enable verbose output for debugging:

```bash
lua tests/runner_comprehensive.lua --type unit --verbose
```

This will show:
- Individual test execution
- Mock call history
- Performance timing details
- Memory usage information
- Detailed error messages

## Contributing

When adding new tests:

1. Follow the existing test structure
2. Add appropriate mocks for external dependencies
3. Include both positive and negative test cases
4. Document any new test utilities
5. Ensure tests pass in CI environment
6. Update this README if adding new test categories

## Support

For test-related issues:
- Check the mock system setup
- Verify test data fixtures
- Enable verbose output for debugging
- Review assertion library documentation
- Check CI configuration for environment differences