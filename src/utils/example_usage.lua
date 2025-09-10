-- example_usage.lua - Example usage of the logging framework and error handling system
-- Demonstrates how to integrate and use all the logging utilities in the Hyperbeam AO CLI Client

local logger = require('src.utils.logger')
local error_handler = require('src.utils.error_handler')
local debug_utils = require('src.utils.debug')
local timer = require('src.utils.timer')

-- Example: Setting up the logging system
local function setup_logging_example()
    print("=== Setting up Logging Framework ===")
    
    -- Initialize logger with debug mode
    logger.init({
        debug = true,
        level = logger.LOG_LEVELS.DEBUG,
        colors = true,
        timestamps = true
    })
    
    -- Initialize debug utilities
    debug_utils.init({
        debug_mode = true,
        trace_calls = true,
        profile_performance = true,
        log_memory_usage = true
    })
    
    logger.info("Logging framework initialized successfully")
end

-- Example: HTTP request logging
local function http_request_example()
    print("\n=== HTTP Request Logging Example ===")
    
    logger.start_operation("http_request")
    
    -- Simulate HTTP request
    local url = "https://forward.computer/api/v1/process"
    local request_data = {
        method = "POST",
        url = url,
        headers = {
            ["Content-Type"] = "application/json",
            ["Authorization"] = "Bearer token123"
        },
        body = '{"process_id": "abc123", "data": "Hello World"}'
    }
    
    -- Log request details
    logger.log_http_request(
        request_data.method,
        request_data.url,
        request_data.headers,
        request_data.body
    )
    
    -- Simulate network delay
    timer.sleep(150)
    
    -- Simulate response
    local response_data = {
        status_code = 200,
        headers = {
            ["Content-Type"] = "application/json"
        },
        body = '{"success": true, "data": "Response received"}',
        elapsed_ms = 145
    }
    
    -- Log response details
    logger.log_http_response(
        response_data.status_code,
        response_data.headers,
        response_data.body,
        response_data.elapsed_ms
    )
    
    logger.end_operation("http_request")
end

-- Example: Message signing logging
local function message_signing_example()
    print("\n=== Message Signing Logging Example ===")
    
    local process_id = "abc123def456ghi789"
    
    logger.start_operation("message_signing")
    
    -- Log message signing details
    logger.log_message_signing(process_id, "evaluate", {
        algorithm = "RSA-PSS",
        signature = "signature_data_here",
        wallet_type = "JWK"
    })
    
    -- Simulate ANS104 message creation
    debug_utils.log_ans104_details("creation", {
        process_id = process_id,
        tags = {
            Action = "Eval",
            Data = "return 'Hello World'"
        },
        data = "return 'Hello World'"
    })
    
    debug_utils.log_ans104_details("signing", {
        process_id = process_id,
        message_type = "evaluate",
        data = "return 'Hello World'",
        wallet_algorithm = "RSA-PSS",
        signature = "abcd1234..."
    })
    
    logger.end_operation("message_signing")
end

-- Example: Error handling
local function error_handling_example()
    print("\n=== Error Handling Example ===")
    
    -- Example 1: Network error
    local network_error = error_handler.create_error(
        error_handler.ERROR_CATEGORIES.NETWORK,
        "connection_failed",
        {
            url = "https://invalid-node.example.com",
            timeout = 30
        }
    )
    
    print("Network Error Created:")
    print(network_error.message)
    
    -- Example 2: Validation error
    local validation_error = error_handler.create_error(
        error_handler.ERROR_CATEGORIES.VALIDATION,
        "invalid_process_id",
        {
            process_id = "invalid-id-format"
        }
    )
    
    error_handler.handle_error(validation_error)
    
    -- Example 3: Safe execution with error handling
    local function risky_function()
        error("Something went wrong!")
    end
    
    local success, result = error_handler.safe_execute(
        risky_function,
        {
            category = error_handler.ERROR_CATEGORIES.SYSTEM,
            type = "function_execution",
            context = { function_name = "risky_function" }
        }
    )
    
    if not success then
        logger.error("Safe execution failed", { error = result.message })
    end
end

-- Example: Performance timing
local function performance_timing_example()
    print("\n=== Performance Timing Example ===")
    
    -- Example 1: Simple timing
    timer.start("simple_operation")
    timer.sleep(100) -- Simulate work
    local elapsed = timer.stop("simple_operation")
    
    logger.info("Simple operation completed", { elapsed_ms = elapsed })
    
    -- Example 2: Function benchmarking
    local function test_function()
        local sum = 0
        for i = 1, 10000 do
            sum = sum + i
        end
        return sum
    end
    
    local benchmark_results = timer.benchmark(test_function, 5, "sum_calculation")
    logger.info("Benchmark completed", {
        iterations = benchmark_results.iterations,
        avg_time_ms = benchmark_results.avg_time,
        min_time_ms = benchmark_results.min_time,
        max_time_ms = benchmark_results.max_time
    })
    
    -- Example 3: Timer context
    local context = timer.create_context("complex_operation")
    
    timer.sleep(50)
    context:checkpoint("step_1")
    
    timer.sleep(75)
    context:checkpoint("step_2")
    
    timer.sleep(25)
    local final_results = context:finish()
    
    logger.info("Complex operation with checkpoints", final_results)
end

-- Example: Memory usage tracking
local function memory_tracking_example()
    print("\n=== Memory Usage Tracking Example ===")
    
    debug_utils.take_memory_snapshot("start")
    
    -- Create some data to use memory
    local large_table = {}
    for i = 1, 10000 do
        large_table[i] = string.rep("x", 100)
    end
    
    debug_utils.take_memory_snapshot("after_allocation")
    
    -- Clear the data
    large_table = nil
    collectgarbage("collect")
    
    debug_utils.take_memory_snapshot("after_gc")
    
    -- Compare snapshots
    debug_utils.compare_memory_snapshots("start", "after_allocation")
    debug_utils.compare_memory_snapshots("after_allocation", "after_gc")
end

-- Example: Debug mode features
local function debug_mode_example()
    print("\n=== Debug Mode Features Example ===")
    
    -- Function call tracing
    local function traced_function(arg1, arg2)
        local trace_entry = debug_utils.trace_function_call("traced_function", {arg1, arg2})
        
        -- Simulate some work
        timer.sleep(50)
        local result = arg1 + arg2
        
        debug_utils.trace_function_return(trace_entry, result)
        return result
    end
    
    local result = traced_function(10, 20)
    logger.info("Traced function result", { result = result })
    
    -- Performance profiling
    local profile_entry = debug_utils.profile_start("calculation", { type = "math" })
    
    local sum = 0
    for i = 1, 1000 do
        sum = sum + math.sqrt(i)
    end
    
    debug_utils.profile_end("calculation", sum, { iterations = 1000 })
    
    -- Generate performance report
    local report = debug_utils.generate_performance_report()
    if report then
        logger.info("Performance report generated", {
            total_operations = report.total_operations,
            avg_time_ms = report.avg_time_ms
        })
    end
end

-- Example: Validation with error handling
local function validation_example()
    print("\n=== Validation Example ===")
    
    -- Valid process ID
    local valid_id = "abcdefghijklmnopqrstuvwxyz1234567890-_ABC"
    local success, result = error_handler.validate_process_id(valid_id)
    
    if success then
        logger.info("Process ID validation passed", { process_id = result })
    else
        logger.error("Process ID validation failed", { error = result.message })
    end
    
    -- Invalid process ID
    local invalid_id = "too-short"
    success, result = error_handler.validate_process_id(invalid_id)
    
    if not success then
        error_handler.handle_error(result)
    end
    
    -- Valid Lua expression
    local valid_expr = "return 2 + 2"
    success, result = error_handler.validate_lua_expression(valid_expr)
    
    if success then
        logger.info("Lua expression validation passed", { expression = result })
    end
    
    -- Invalid Lua expression
    local invalid_expr = "return 2 +"
    success, result = error_handler.validate_lua_expression(invalid_expr)
    
    if not success then
        error_handler.handle_error(result)
    end
end

-- Main example runner
local function run_all_examples()
    setup_logging_example()
    http_request_example()
    message_signing_example()
    error_handling_example()
    performance_timing_example()
    memory_tracking_example()
    debug_mode_example()
    validation_example()
    
    print("\n=== Final Statistics ===")
    
    -- Get timing statistics
    local timing_stats = timer.get_statistics()
    logger.info("Timing statistics", timing_stats)
    
    -- Get recent logs
    local recent_logs = logger.get_recent_logs(5)
    logger.info("Recent log entries", { count = #recent_logs })
    
    -- Memory usage
    logger.log_memory_usage("final")
    
    print("\n=== Cleanup ===")
    
    -- Cleanup all systems
    debug_utils.cleanup()
    timer.cleanup()
    logger.cleanup()
    error_handler.cleanup()
    
    print("All examples completed successfully!")
end

-- Export the example runner
return {
    run_all_examples = run_all_examples,
    setup_logging_example = setup_logging_example,
    http_request_example = http_request_example,
    message_signing_example = message_signing_example,
    error_handling_example = error_handling_example,
    performance_timing_example = performance_timing_example,
    memory_tracking_example = memory_tracking_example,
    debug_mode_example = debug_mode_example,
    validation_example = validation_example
}