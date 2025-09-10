# Hyperbeam AO CLI Client - Logging Framework

A comprehensive logging framework and error handling system for the Hyperbeam AO CLI Client, built in Lua with performance tracking, debug mode support, and cross-platform compatibility.

## Features

- **Multi-level logging**: DEBUG, INFO, WARN, ERROR
- **Debug mode support** with verbose logging and performance tracking
- **Structured logging** with timestamps, context, and metadata
- **HTTP request/response logging** for debug mode
- **ANS104 message signing details** logging
- **Performance timing** and profiling
- **Memory usage tracking** and optimization
- **Error handling and recovery** mechanisms
- **Cross-platform compatibility**
- **Color-coded output** with terminal detection
- **Memory-efficient buffering**

## Quick Start

```lua
local utils = require('src.utils.init')

-- Initialize the logging framework
utils.init({
    log_level = "INFO",
    debug_mode = false,
    enable_colors = true
})

-- Basic logging
utils.info("Application started", { version = "1.0.0" })
utils.warn("Configuration file not found, using defaults")
utils.error("Failed to connect to node", { url = "https://forward.computer" })

-- Performance timing
local result = utils.time_operation("http_request", function()
    -- Your HTTP request code here
    return make_http_request()
end, { url = "https://forward.computer" })

-- Error handling
local success, result = utils.safe_execute(function()
    return risky_operation()
end, {
    category = utils.ERROR_CATEGORIES.NETWORK,
    type = "connection_failed"
})

-- Cleanup when done
utils.cleanup()
```

## Modules

### 1. Logger (`logger.lua`)

Main logging system with multi-level support and performance tracking.

```lua
local logger = require('src.utils.logger')

-- Initialize
logger.init({
    level = logger.LOG_LEVELS.DEBUG,
    debug_mode = true,
    colors = true,
    timestamps = true
})

-- Logging
logger.debug("Debug message", { context = "value" })
logger.info("Info message")
logger.warn("Warning message")
logger.error("Error message", {}, error_object)

-- Performance tracking
logger.start_operation("operation_name")
-- ... do work ...
logger.end_operation("operation_name")

-- HTTP logging (debug mode only)
logger.log_http_request("POST", "https://api.example.com", headers, body)
logger.log_http_response(200, headers, body, 150)

-- Memory tracking
logger.log_memory_usage("context")
local memory_kb = logger.get_memory_usage()
```

### 2. Error Handler (`error_handler.lua`)

Comprehensive error handling with recovery mechanisms and user-friendly messages.

```lua
local error_handler = require('src.utils.error_handler')

-- Create structured errors
local error_obj = error_handler.create_error(
    error_handler.ERROR_CATEGORIES.NETWORK,
    "connection_failed",
    { url = "https://forward.computer", timeout = 30 }
)

-- Handle errors with recovery
local recovered, result = error_handler.handle_error(error_obj, {
    recovery_function = function() return retry_connection() end,
    alternative_nodes = {"https://backup.computer"}
})

-- Safe execution
local success, result = error_handler.safe_execute(
    function() return dangerous_operation() end,
    { category = "SYSTEM", type = "file_operation" }
)

-- Validation helpers
local valid, result = error_handler.validate_process_id("abc123...")
local valid, result = error_handler.validate_lua_expression("return 2 + 2")
```

### 3. Debug Utils (`debug.lua`)

Debug mode functionality with call tracing, profiling, and system inspection.

```lua
local debug_utils = require('src.utils.debug')

-- Initialize debug mode
debug_utils.init({
    debug_mode = true,
    trace_calls = true,
    profile_performance = true,
    log_memory_usage = true
})

-- Function call tracing
local trace_entry = debug_utils.trace_function_call("my_function", {arg1, arg2})
-- ... function execution ...
debug_utils.trace_function_return(trace_entry, result)

-- Performance profiling
local profile = debug_utils.profile_start("operation", { type = "network" })
-- ... operation ...
debug_utils.profile_end("operation", result, { bytes_transferred = 1024 })

-- Memory snapshots
debug_utils.take_memory_snapshot("before_operation")
-- ... operation ...
debug_utils.take_memory_snapshot("after_operation")
debug_utils.compare_memory_snapshots("before_operation", "after_operation")

-- Generate reports
local report = debug_utils.generate_performance_report()
```

### 4. Formatter (`formatter.lua`)

Log message formatting with color support and structured output.

```lua
local formatter = require('src.utils.formatter')

-- Format log entries
local formatted = formatter.format_log_entry(log_entry, config)

-- Format error messages for users
local error_message = formatter.format_error_message(error_obj)
print(error_message)

-- Format debug information
local debug_output = formatter.format_debug_info("Memory Usage", {
    current_kb = 1024,
    peak_kb = 2048
})

-- Format timing information
local timing_output = formatter.format_timing_info("operation", 150.5, { success = true })

-- Utility formatting
local table_output = formatter.format_table(complex_table)
local progress = formatter.format_progress(75, 100, "Processing...")
```

### 5. Timer (`timer.lua`)

High-precision timing utilities for performance measurement.

```lua
local timer = require('src.utils.timer')

-- Basic timing
timer.start("operation")
-- ... do work ...
local elapsed_ms = timer.stop("operation")

-- Function timing
local elapsed, result = timer.time_function(function()
    return expensive_calculation()
end, "calculation")

-- Benchmarking
local results = timer.benchmark(function()
    return test_function()
end, 100, "test_benchmark")

-- Timer contexts with checkpoints
local context = timer.create_context("complex_operation")
-- ... step 1 ...
context:checkpoint("step_1_complete")
-- ... step 2 ...
context:checkpoint("step_2_complete")
local final_results = context:finish()

-- Profiling
timer.start_profiler()
timer.profile("function_a", function() return func_a() end)
timer.profile("function_b", function() return func_b() end)
local profiles = timer.stop_profiler()
```

## Configuration

### Environment Variables

- `HBOS_DEBUG=1` - Enable debug mode
- `HBOS_LOG_LEVEL=DEBUG|INFO|WARN|ERROR` - Set log level
- `HBOS_NO_COLOR=1` or `NO_COLOR=1` - Disable colors

### Initialization Options

```lua
utils.init({
    log_level = "INFO",              -- Log level threshold
    debug_mode = false,              -- Enable debug features
    enable_colors = true,            -- Enable colored output
    enable_timestamps = true,        -- Include timestamps
    enable_performance_tracking = true, -- Track operation timing
    enable_memory_tracking = false,  -- Track memory usage
    enable_call_tracing = false,     -- Trace function calls
    max_message_length = 1000,       -- Truncate long messages
    buffer_size = 100,               -- Log buffer size
    performance_threshold_ms = 100   -- Slow operation threshold
})
```

## Error Categories

The error handler supports the following categories:

- `NETWORK` - Network and HTTP errors
- `AUTH` - Authentication and wallet errors  
- `VALIDATION` - Input validation errors
- `PROCESS` - AO process related errors
- `WALLET` - Wallet and signing errors
- `SYSTEM` - System and file errors
- `INPUT` - User input errors

## Performance Features

### Timing Operations

```lua
-- Automatic timing with logging
local result = utils.time_operation("database_query", function()
    return execute_query("SELECT * FROM processes")
end, { query_type = "select" })

-- Manual timing
utils.start_timer("manual_operation")
-- ... work ...
local elapsed = utils.stop_timer("manual_operation")
```

### Memory Tracking

```lua
-- Take snapshots
utils.memory_snapshot("start")
-- ... allocate memory ...
utils.memory_snapshot("peak")
-- ... cleanup ...
utils.memory_snapshot("end")

-- Compare usage
local delta = utils.compare_memory("start", "peak")
utils.log_memory() -- Log current usage
```

### Debug Commands

When debug mode is enabled, you can use debug commands:

```lua
utils.debug_command("memory")      -- Show memory usage
utils.debug_command("performance") -- Show performance report
utils.debug_command("stack")       -- Show stack trace
utils.debug_command("gc")          -- Force garbage collection
```

## Integration Examples

### HTTP Client Integration

```lua
local function make_http_request(method, url, headers, body)
    utils.start_timer("http_request")
    utils.log_http_request(method, url, headers, body)
    
    local success, response = utils.safe_execute(function()
        return http.request(method, url, headers, body)
    end, {
        category = utils.ERROR_CATEGORIES.NETWORK,
        type = "http_request_failed",
        context = { method = method, url = url }
    })
    
    if success then
        utils.log_http_response(response.status, response.headers, 
                               response.body, utils.stop_timer("http_request"))
        return response
    else
        utils.stop_timer("http_request")
        return nil, response
    end
end
```

### ANS104 Message Signing Integration

```lua
local function sign_message(process_id, data, wallet)
    utils.start_timer("message_signing")
    
    local success, result = utils.safe_execute(function()
        local message = create_ans104_message(process_id, data)
        local signature = wallet:sign(message)
        
        utils.log_ans104_signing(process_id, "evaluate", {
            algorithm = wallet.algorithm,
            signature = signature,
            wallet_type = "JWK"
        })
        
        return { message = message, signature = signature }
    end, {
        category = utils.ERROR_CATEGORIES.WALLET,
        type = "signing_failed",
        context = { process_id = process_id, wallet_path = wallet.path }
    })
    
    utils.stop_timer("message_signing")
    return success, result
end
```

## Best Practices

1. **Initialize early**: Call `utils.init()` at application startup
2. **Use appropriate log levels**: DEBUG for detailed info, INFO for user actions, WARN for potential issues, ERROR for failures
3. **Include context**: Always provide relevant context data with log messages
4. **Handle errors gracefully**: Use `safe_execute` for risky operations
5. **Time critical operations**: Use timing functions for performance monitoring
6. **Clean up**: Call `utils.cleanup()` before application exit
7. **Use structured data**: Pass objects/tables as context rather than concatenating strings
8. **Validate inputs**: Use validation functions for user inputs
9. **Memory awareness**: Use memory tracking in debug mode to identify leaks
10. **Environment configuration**: Support environment variables for operational flexibility

## Cross-Platform Compatibility

The logging framework is designed to work across different platforms:

- **Color detection**: Automatically detects terminal color support
- **Timing precision**: Uses the best available timing function per platform
- **File paths**: Handles different path separators
- **Sleep function**: Uses platform-appropriate sleep mechanisms
- **Memory measurement**: Works with Lua's built-in garbage collector

## Testing

Run the example usage to test all features:

```lua
local examples = require('src.utils.example_usage')
examples.run_all_examples()
```

This will demonstrate all logging features, error handling, performance tracking, and debug capabilities.