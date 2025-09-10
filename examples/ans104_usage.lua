-- ans104_usage.lua
-- Comprehensive examples for ANS104 plugin integration
--
-- This file demonstrates how to use the ANS104 plugin integration
-- for various scenarios in the Hyperbeam AO CLI Client.

local ans104_integration = require('ans104.init')
local ans104_config = require('config.ans104')

-- Example configurations
local config = {
    debug = true,
    process_id = "example-process-id-12345",
    wallet_path = "~/hbos.json",
    endpoint = "https://forward.computer"
}

-- Example 1: Basic Lua expression evaluation
local function example_basic_eval()
    print("=== Example 1: Basic Lua Expression Evaluation ===")
    
    local expression = "return math.sqrt(64)"
    
    local result, err = ans104_integration.send_lua_expression(
        expression,
        config.process_id,
        config.wallet_path,
        config.endpoint,
        { config = config }
    )
    
    if result then
        print("Expression result:", result)
    else
        print("Error:", err)
    end
    
    print()
end

-- Example 2: Complex Lua code execution
local function example_complex_code()
    print("=== Example 2: Complex Lua Code Execution ===")
    
    local lua_code = [[
        local function fibonacci(n)
            if n <= 1 then return n end
            return fibonacci(n-1) + fibonacci(n-2)
        end
        
        local results = {}
        for i = 1, 10 do
            table.insert(results, fibonacci(i))
        end
        
        return table.concat(results, ", ")
    ]]
    
    local result, err = ans104_integration.send_lua_expression(
        lua_code,
        config.process_id,
        config.wallet_path,
        config.endpoint,
        { config = config }
    )
    
    if result then
        print("Fibonacci sequence:", result)
    else
        print("Error:", err)
    end
    
    print()
end

-- Example 3: Process version detection
local function example_version_detection()
    print("=== Example 3: Process Version Detection ===")
    
    local result, err = ans104_integration.detect_process_version(
        config.process_id,
        config
    )
    
    if result then
        print("Process version:", result)
    else
        print("Version detection failed:", err)
    end
    
    print()
end

-- Example 4: Loading and executing a Lua file
local function example_file_execution()
    print("=== Example 4: Lua File Execution ===")
    
    -- Create a temporary Lua file
    local temp_file = "/tmp/test_script.lua"
    local file = io.open(temp_file, "w")
    if file then
        file:write([[
            local message = "Hello from loaded file!"
            local timestamp = os.time()
            return string.format("%s (executed at %d)", message, timestamp)
        ]])
        file:close()
        
        local result, err = ans104_integration.load_file(temp_file, config)
        
        if result then
            print("File execution result:", result)
        else
            print("File execution error:", err)
        end
        
        -- Clean up
        os.remove(temp_file)
    else
        print("Failed to create temporary file")
    end
    
    print()
end

-- Example 5: Batch operations
local function example_batch_operations()
    print("=== Example 5: Batch Operations ===")
    
    local expressions = {
        "return 1 + 1",
        "return 'Hello, World!'",
        "return os.time()",
        "return math.pi",
        "return 'batch operation complete'"
    }
    
    local results = ans104_integration.batch_expressions(expressions, config)
    
    print("Batch operation results:")
    print("  Success count:", results.success_count)
    print("  Error count:", results.error_count)
    
    for i, result in pairs(results.results) do
        print("  Result", i .. ":", result)
    end
    
    for i, error in pairs(results.errors) do
        print("  Error", i .. ":", error)
    end
    
    print()
end

-- Example 6: Health check
local function example_health_check()
    print("=== Example 6: System Health Check ===")
    
    local health = ans104_integration.health_check({
        wallet_path = config.wallet_path,
        endpoint = config.endpoint,
        debug = true
    })
    
    print("Health check results:")
    print("  ANS104 plugin:", health.ans104_plugin)
    print("  Wallet access:", health.wallet_access)
    print("  Endpoint connectivity:", health.endpoint_connectivity)
    
    if health.plugin_info then
        print("  Plugin status:", health.plugin_info.status)
        if health.plugin_info.capabilities then
            print("  Plugin capabilities:")
            for capability, enabled in pairs(health.plugin_info.capabilities) do
                print("    " .. capability .. ":", enabled)
            end
        end
    end
    
    if health.wallet_error then
        print("  Wallet error:", health.wallet_error)
    end
    
    if health.endpoint_status then
        print("  Endpoint status code:", health.endpoint_status)
    end
    
    print()
end

-- Example 7: Performance benchmarking
local function example_performance_benchmark()
    print("=== Example 7: Performance Benchmarking ===")
    
    local benchmark_config = {}
    for key, value in pairs(config) do
        benchmark_config[key] = value
    end
    benchmark_config.benchmark_iterations = 5
    
    local benchmark_results = ans104_integration.benchmark_operations(benchmark_config)
    
    print("Benchmark results (" .. benchmark_results.iterations .. " iterations):")
    print("Average timings:")
    for operation, avg_time in pairs(benchmark_results.averages) do
        print(string.format("  %s: %.3f ms", operation, avg_time * 1000))
    end
    
    print()
end

-- Example 8: Custom message with specific tags
local function example_custom_message()
    print("=== Example 8: Custom Message with Tags ===")
    
    local expression = "return 'Custom tagged message'"
    
    local custom_options = {
        config = config,
        tags = {
            { name = "Custom-Tag", value = "example-value" },
            { name = "Version", value = "1.0.0" },
            { name = "Client", value = "HBOS-CLI" }
        }
    }
    
    local result, err = ans104_integration.send_lua_expression(
        expression,
        config.process_id,
        config.wallet_path,
        config.endpoint,
        custom_options
    )
    
    if result then
        print("Custom message result:", result)
    else
        print("Custom message error:", err)
    end
    
    print()
end

-- Example 9: Error handling and retry demonstration
local function example_error_handling()
    print("=== Example 9: Error Handling and Retry ===")
    
    -- Use an invalid endpoint to demonstrate retry logic
    local invalid_config = {}
    for key, value in pairs(config) do
        invalid_config[key] = value
    end
    invalid_config.endpoint = "https://invalid-endpoint-example.com"
    
    local expression = "return 'This should fail'"
    
    print("Attempting to send to invalid endpoint (will retry)...")
    local result, err = ans104_integration.send_lua_expression(
        expression,
        invalid_config.process_id,
        invalid_config.wallet_path,
        invalid_config.endpoint,
        { config = invalid_config }
    )
    
    if result then
        print("Unexpected success:", result)
    else
        print("Expected error (after retries):", err)
    end
    
    print()
end

-- Example 10: Configuration variants
local function example_configuration_variants()
    print("=== Example 10: Configuration Variants ===")
    
    -- Development configuration
    local dev_config = ans104_config.load("development", {
        debug_logging = true,
        cache_size = 50
    })
    
    print("Development config:")
    print("  Debug logging:", dev_config.debug_logging)
    print("  Cache size:", dev_config.cache_size)
    print("  Strict mode:", dev_config.strict_mode)
    
    -- Production configuration
    local prod_config = ans104_config.load("production", {
        performance_monitoring = true
    })
    
    print("Production config:")
    print("  Debug logging:", prod_config.debug_logging)
    print("  Cache size:", prod_config.cache_size)
    print("  Strict mode:", prod_config.strict_mode)
    
    -- Message-specific configuration
    local eval_config = ans104_config.for_message_type("eval", dev_config)
    print("Eval message config:")
    print("  Message type:", eval_config.message_type)
    print("  Default action:", eval_config.default_action)
    print("  Default content type:", eval_config.default_content_type)
    
    print()
end

-- Main function to run all examples
local function run_examples()
    print("ANS104 Plugin Integration Examples")
    print("==================================")
    print()
    
    -- Note: These examples require actual wallet and process configuration
    print("Note: Update the configuration at the top of this file with your actual:")
    print("  - Process ID")
    print("  - Wallet path") 
    print("  - Endpoint URL")
    print()
    
    -- Run configuration example (safe to run without wallet)
    example_configuration_variants()
    
    -- Uncomment the following lines after setting up proper configuration:
    
    -- example_basic_eval()
    -- example_complex_code()
    -- example_version_detection()
    -- example_file_execution()
    -- example_batch_operations()
    -- example_health_check()
    -- example_performance_benchmark()
    -- example_custom_message()
    -- example_error_handling()
    
    print("Examples completed!")
end

-- CLI integration example
local function cli_integration_example()
    print("=== CLI Integration Example ===")
    
    -- Simulate CLI arguments and environment variables
    local cli_args = {
        debug = true,
        timeout = 30,
        retries = 3
    }
    
    local env_vars = {
        HBOS_ENV = "development",
        HBOS_DEBUG = "true",
        HBOS_STRICT = "false"
    }
    
    local cli_config = ans104_config.from_cli(cli_args, env_vars)
    
    print("CLI-derived configuration:")
    print("  Debug logging:", cli_config.debug_logging)
    print("  Timeout:", cli_config.timeout)
    print("  Max retries:", cli_config.retry_settings.max_attempts)
    print("  Strict mode:", cli_config.strict_mode)
    
    print()
end

-- Export examples for use in other modules
return {
    run_all = run_examples,
    basic_eval = example_basic_eval,
    complex_code = example_complex_code,
    version_detection = example_version_detection,
    file_execution = example_file_execution,
    batch_operations = example_batch_operations,
    health_check = example_health_check,
    performance_benchmark = example_performance_benchmark,
    custom_message = example_custom_message,
    error_handling = example_error_handling,
    configuration_variants = example_configuration_variants,
    cli_integration = cli_integration_example
}

-- Run examples if this file is executed directly
if arg and arg[0] and arg[0]:match("ans104_usage%.lua$") then
    run_examples()
    cli_integration_example()
end