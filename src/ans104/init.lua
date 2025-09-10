-- init.lua
-- ANS104 Plugin Integration Module
--
-- This module provides the main entry point for ANS104 functionality
-- and integration examples for the Hyperbeam AO CLI Client.

local ans104 = require('ans104.ans104')
local defaults = require('config.defaults')

local integration = {}

-- Initialize ANS104 with default configuration
-- @param custom_config Optional custom configuration
-- @return Configured ANS104 instance
function integration.init(custom_config)
    local config = {
        debug = defaults.debug,
        timeout = defaults.timeout * 1000, -- Convert to milliseconds
        max_retries = defaults.max_retries,
        retry_intervals = { 2, 4, 8, 16, 32, 64 }, -- From PRD requirements
        plugin_config = {
            enable_signing = true,
            default_gateway = "https://arweave.net"
        }
    }
    
    -- Merge custom configuration
    if custom_config then
        for key, value in pairs(custom_config) do
            config[key] = value
        end
    end
    
    return ans104.new(config)
end

-- Create and send a Lua expression to an AO process
-- @param lua_expression Lua code to execute
-- @param process_id Target AO process ID
-- @param wallet_path Path to JWK wallet file
-- @param endpoint Hyperbeam node endpoint
-- @param options Optional parameters
-- @return Response data or nil, error
function integration.send_lua_expression(lua_expression, process_id, wallet_path, endpoint, options)
    -- Load configuration
    local config = options and options.config or {}
    local debug = config.debug or false
    
    if debug then
        print("[DEBUG] Sending Lua expression to process:", process_id)
        print("[DEBUG] Expression length:", #lua_expression)
    end
    
    -- Initialize ANS104
    local ans104_client = integration.init(config)
    
    -- Load wallet
    local wallet_data, wallet_err = integration.load_wallet(wallet_path)
    if not wallet_data then
        return nil, "Failed to load wallet: " .. tostring(wallet_err)
    end
    
    -- Prepare message options
    local message_options = {
        process_id = process_id,
        action = "Eval",
        format = "lua_expression",
        tags = {
            { name = "Action", value = "Eval" },
            { name = "Process", value = process_id }
        }
    }
    
    -- Merge additional options
    if options and options.tags then
        for _, tag in ipairs(options.tags) do
            table.insert(message_options.tags, tag)
        end
    end
    
    -- Send the message
    local response, err = ans104_client:send_message(
        lua_expression, 
        wallet_data, 
        endpoint, 
        message_options
    )
    
    if not response then
        return nil, err
    end
    
    -- Extract AO response data
    local result_data = response.extracted_data or response.data
    
    if debug then
        print("[DEBUG] Expression sent successfully")
        print("[DEBUG] Performance metrics:")
        local metrics = ans104_client:get_performance_metrics()
        for key, value in pairs(metrics) do
            print("  -", key .. ":", string.format("%.3f", value * 1000), "ms")
        end
    end
    
    return result_data, nil
end

-- Load and validate JWK wallet from file
-- @param wallet_path Path to wallet file
-- @return Wallet data or nil, error
function integration.load_wallet(wallet_path)
    -- Expand home directory
    local expanded_path = wallet_path
    if wallet_path:sub(1, 2) == "~/" then
        local home = os.getenv("HOME") or os.getenv("USERPROFILE")
        expanded_path = home .. "/" .. wallet_path:sub(3)
    end
    
    -- Read wallet file
    local file = io.open(expanded_path, "r")
    if not file then
        return nil, "Cannot open wallet file: " .. expanded_path
    end
    
    local content = file:read("*all")
    file:close()
    
    if not content or #content == 0 then
        return nil, "Wallet file is empty"
    end
    
    -- Parse JSON
    local json = require('json')
    local success, wallet_data = pcall(json.decode, content)
    if not success then
        return nil, "Invalid JSON in wallet file: " .. tostring(wallet_data)
    end
    
    -- Basic validation
    if not wallet_data.kty then
        return nil, "Wallet missing key type (kty)"
    end
    
    return wallet_data, nil
end

-- Create example usage functions for CLI integration

-- Example: Interactive REPL expression evaluation
function integration.repl_eval(expression, config)
    local process_id = config.process_id or error("Process ID required")
    local wallet_path = config.wallet_path or defaults.wallet
    local endpoint = config.endpoint or defaults.url
    
    return integration.send_lua_expression(
        expression, 
        process_id, 
        wallet_path, 
        endpoint, 
        { config = config }
    )
end

-- Example: Load and execute Lua file
function integration.load_file(file_path, config)
    -- Read file content
    local file = io.open(file_path, "r")
    if not file then
        return nil, "Cannot open file: " .. file_path
    end
    
    local content = file:read("*all")
    file:close()
    
    if not content or #content == 0 then
        return nil, "File is empty: " .. file_path
    end
    
    -- Send as Lua expression
    return integration.repl_eval(content, config)
end

-- Example: Process version detection
function integration.detect_process_version(process_id, config)
    local version_expression = "require('process')._version()"
    
    local result, err = integration.repl_eval(version_expression, config)
    if not result then
        return nil, "Version detection failed: " .. tostring(err)
    end
    
    -- Parse version from result
    return result, nil
end

-- Example: Health check for ANS104 functionality
function integration.health_check(config)
    config = config or {}
    
    local health_status = {
        ans104_plugin = false,
        wallet_access = false,
        endpoint_connectivity = false,
        performance = {}
    }
    
    -- Test ANS104 plugin initialization
    local success, ans104_client = pcall(integration.init, config)
    if success then
        health_status.ans104_plugin = true
        
        -- Get plugin info
        local plugin_info = ans104_client:get_plugin_info()
        health_status.plugin_info = plugin_info
    end
    
    -- Test wallet access
    if config.wallet_path then
        local wallet_data, wallet_err = integration.load_wallet(config.wallet_path)
        if wallet_data then
            health_status.wallet_access = true
        else
            health_status.wallet_error = wallet_err
        end
    end
    
    -- Test endpoint connectivity using Hype HTTP module
    if config.endpoint then
        local runtime = require('utils.runtime')
        local http = runtime.get_http()
        
        local test_success, response = pcall(function()
            return http.request({
                url = config.endpoint,
                method = "HEAD",
                timeout = 5000
            })
        end)
        
        if test_success and response and response.status then
            health_status.endpoint_connectivity = true
            health_status.endpoint_status = response.status
        end
    end
    
    return health_status
end

-- Example: Batch operations
function integration.batch_expressions(expressions, config)
    local results = {}
    local errors = {}
    
    for i, expression in ipairs(expressions) do
        local result, err = integration.repl_eval(expression, config)
        if result then
            results[i] = result
        else
            errors[i] = err
        end
    end
    
    return {
        results = results,
        errors = errors,
        success_count = #results,
        error_count = #errors
    }
end

-- Example: Message verification utility
function integration.verify_message(message_data, config)
    local ans104_client = integration.init(config)
    return ans104_client:verify_message(message_data)
end

-- Example: Performance benchmarking
function integration.benchmark_operations(config)
    local benchmark_results = {
        message_creation = {},
        signing = {},
        transmission = {},
        validation = {}
    }
    
    local test_expression = "return 'benchmark test'"
    local iterations = config.benchmark_iterations or 10
    
    for i = 1, iterations do
        local result, err = integration.repl_eval(test_expression, config)
        if result then
            -- Get last operation metrics
            local ans104_client = integration.init(config)
            local metrics = ans104_client:get_performance_metrics()
            
            table.insert(benchmark_results.message_creation, metrics.message_creation_time)
            table.insert(benchmark_results.signing, metrics.signing_time)
            table.insert(benchmark_results.transmission, metrics.transmission_time)
            table.insert(benchmark_results.validation, metrics.validation_time)
        end
    end
    
    -- Calculate averages
    local function calculate_average(values)
        local sum = 0
        for _, value in ipairs(values) do
            sum = sum + value
        end
        return sum / #values
    end
    
    return {
        iterations = iterations,
        averages = {
            message_creation = calculate_average(benchmark_results.message_creation),
            signing = calculate_average(benchmark_results.signing),
            transmission = calculate_average(benchmark_results.transmission),
            validation = calculate_average(benchmark_results.validation)
        },
        raw_data = benchmark_results
    }
end

-- Export module
return integration