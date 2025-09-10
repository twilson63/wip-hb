#!/usr/bin/env hype

--[[
HBOS - Hyperbeam AO CLI Client
Main entry point optimized for Hype runtime
Usage: hype run hbos.lua --plugins ans104 [args...]
Build: hype build hbos.lua -o hbos
]]

-- Try to initialize Hype runtime environment
local hype_available = false
local hype = nil

local hype_success, hype_module = pcall(require, 'hype')
if hype_success then
    hype = hype_module
    hype_available = true
end

-- Add src directory to package path for module loading
local function setup_module_paths()
    local script_dir = debug.getinfo(1, "S").source:match("@(.*/)")
    if script_dir then
        package.path = script_dir .. "src/?.lua;" .. 
                      script_dir .. "src/?/init.lua;" .. 
                      package.path
    end
end

setup_module_paths()

-- Import application modules
local config = require("config.config")
local help = require('cli.help')
local version = require('cli.version')
local interactive = require('cli.interactive')

-- Application metadata
local APP_INFO = {
    name = "hbos",
    version = "0.1.0",
    description = "Hyperbeam AO CLI Client",
    author = "Hyperbeam Team"
}

-- Signal handling setup using Hype's signal capabilities
local function setup_signal_handlers()
    -- Use Hype's built-in signal handling if available
    if hype_available and hype.signal then
        hype.signal.on('SIGINT', function()
            print("\n\nShutting down gracefully...")
            os.exit(0)
        end)
        
        hype.signal.on('SIGTERM', function()
            print("\nReceived termination signal, shutting down...")
            os.exit(0)
        end)
    end
end

-- Environment validation for Hype runtime
local function validate_hype_environment()
    local validation_results = {
        hype_runtime = hype_available,
        http_module = pcall(require, 'http'),
        crypto_module = pcall(require, 'crypto'),
        json_module = pcall(require, 'json'),
        kv_module = pcall(require, 'kv'),
        ans104_plugin = false
    }
    
    -- Check for ANS-104 plugin availability
    local ok, ans104 = pcall(require, 'ans104')
    validation_results.ans104_plugin = ok and ans104 ~= nil
    
    return validation_results
end

-- Display environment status
local function display_environment_info(validation, debug_mode)
    if not debug_mode then return end
    
    print("[DEBUG] Hype Runtime Environment Status:")
    print("  • Hype Runtime: " .. (validation.hype_runtime and "✓" or "✗"))
    print("  • HTTP Module: " .. (validation.http_module and "✓" or "✗"))
    print("  • Crypto Module: " .. (validation.crypto_module and "✓" or "✗"))
    print("  • JSON Module: " .. (validation.json_module and "✓" or "✗"))
    print("  • KV Store: " .. (validation.kv_module and "✓" or "✗"))
    print("  • ANS-104 Plugin: " .. (validation.ans104_plugin and "✓" or "✗"))
    print()
end

-- Convert config module's format to CLI format
local function convert_config(cfg)
    return {
        url = cfg.url,
        wallet = cfg.wallet,
        debug = cfg.debug,
        timeout = cfg.timeout,
        max_retries = cfg.max_retries,
        retry_delay = cfg.retry_delay,
        process = cfg.positional and cfg.positional[1] or nil,
        help = cfg.help_requested,
        version = cfg.version_requested
    }
end

-- Main application logic
local function main(args)
    local start_time = (hype_available and hype.time and hype.time.now()) or os.clock()
    
    -- Set up signal handlers
    setup_signal_handlers()
    
    -- Validate Hype environment
    local env_validation = validate_hype_environment()
    
    -- Load configuration
    local cfg, validation = config.load(args)
    
    -- Handle special commands
    if cfg.help_requested then
        help.show_help()
        return 0
    end
    
    if cfg.version_requested then
        version.show_version()
        return 0
    end
    
    -- Check for validation errors
    if not validation:is_valid() then
        print("Configuration Error:")
        print(validation:get_messages())
        print("\nUse --help for usage information.")
        return 1
    end
    
    -- Display environment info in debug mode
    display_environment_info(env_validation, cfg.debug)
    
    -- Check critical Hype runtime dependencies
    if not env_validation.http_module then
        print("✗ Error: Hype HTTP module not available")
        print("  Make sure you're running with: hype run hbos.lua")
        return 1
    end
    
    if not env_validation.ans104_plugin then
        print("✗ Warning: ANS-104 plugin not detected")
        print("  Run with: hype run hbos.lua --plugins ans104")
        print("  Some features may not be available.")
    end
    
    -- Display warnings
    if #validation.warnings > 0 then
        print("Configuration Warnings:")
        for _, warning in ipairs(validation.warnings) do
            print("  • " .. warning)
        end
        print()
    end
    
    -- Convert configuration
    local converted_config = convert_config(cfg)
    
    -- Initialize logging if in debug mode
    if converted_config.debug then
        print("[DEBUG] Debug mode enabled")
        print("[DEBUG] Hype runtime available: " .. (hype_available and "yes" or "no"))
        if hype_available then
            print("[DEBUG] Hype runtime version: " .. (hype.version or "unknown"))
        end
        print()
        print(config.summary(cfg))
        print()
        
        local init_time = ((hype_available and hype.time and hype.time.now()) or os.clock()) - start_time
        print(string.format("[DEBUG] Initialization completed in %.3f seconds", init_time))
    end
    
    -- Display startup banner
    print(string.format("=== %s v%s ===", APP_INFO.name, APP_INFO.version))
    print(string.format("Hyperbeam Endpoint: %s", cfg.url))
    print(string.format("Wallet: %s", cfg.wallet))
    
    if converted_config.process then
        print(string.format("Target Process: %s", converted_config.process))
    else
        print("Mode: Interactive process selection")
    end
    print()
    
    -- Load AO process management (with Hype runtime integration)
    local ao_process = require('ao.ao_process')
    
    -- Main application flow
    if converted_config.process then
        -- Direct process connection mode
        print(string.format("Connecting to process: %s", converted_config.process))
        
        local process_manager = ao_process.new(converted_config)
        
        -- Set up event handlers
        process_manager:on('status_changed', function(data)
            if converted_config.debug or not data.status:match('discovering') then
                print(data.message)
            end
        end)
        
        process_manager:on('type_detected', function(data)
            print(string.format("✓ Detected %s v%s", 
                data.process.type or "unknown", 
                data.process.version or "unknown"))
        end)
        
        process_manager:on('connected', function(data)
            print(string.format("✓ Connected to %s", data.process.display_name or data.process.id))
            print("Type Lua expressions or .help for commands")
        end)
        
        process_manager:on('error', function(data)
            print("✗ " .. data.error)
        end)
        
        -- Attempt connection
        local success, result = process_manager:connect(converted_config.process)
        if not success then
            print("✗ Connection failed: " .. (result or "unknown error"))
            return 1
        end
        
        -- Direct REPL mode
        print("\n" .. string.rep("=", 50))
        print("Direct Connection Mode - Ready!")
        print("Use .exit to quit or .help for commands")
        print(string.rep("=", 50))
        
        -- REPL loop
        local prompt = string.format("aos[%s]> ", string.sub(converted_config.process, 1, 8))
        
        while true do
            io.write(prompt)
            io.flush()
            local input = io.read("*line")
            
            if not input then break end -- EOF
            if input == "" then goto continue end
            
            -- Handle special commands
            if input == ".exit" or input == ".quit" then
                break
            elseif input == ".help" then
                print("Available commands:")
                print("  .help    - Show this help")
                print("  .status  - Show connection status") 
                print("  .exit    - Exit the REPL")
                print("\nOr enter Lua expressions to evaluate on the process.")
            elseif input == ".status" then
                local status = process_manager:get_status()
                if status.connected then
                    print("Status: Connected to " .. status.process.id)
                    if status.process.type then
                        print("Type: " .. status.process.type .. " v" .. (status.process.version or "unknown"))
                    end
                else
                    print("Status: Not connected")
                end
            else
                -- Evaluate Lua expression
                local eval_result, eval_err = process_manager:send_message({
                    action = "eval",
                    data = input
                })
                
                if eval_result then
                    if type(eval_result) == "table" then
                        -- Use JSON for table formatting if available
                        local json_success, json_module = pcall(require, 'json')
                        if json_success then
                            local ok, json_str = pcall(json_module.encode, eval_result)
                            print(ok and json_str or tostring(eval_result))
                        else
                            print(tostring(eval_result))
                        end
                    else
                        print(tostring(eval_result))
                    end
                else
                    print("✗ Error: " .. (eval_err or "unknown error"))
                end
            end
            
            ::continue::
        end
        
        -- Cleanup
        print("\nDisconnecting...")
        process_manager:disconnect()
        print("Goodbye!")
        
        if converted_config.debug then
            local total_time = ((hype_available and hype.time and hype.time.now()) or os.clock()) - start_time
            print(string.format("[DEBUG] Total execution time: %.3f seconds", total_time))
        end
        
        return 0
    else
        -- Interactive mode
        print("Starting interactive mode...")
        local result = interactive.start(converted_config)
        
        if converted_config.debug then
            local total_time = ((hype_available and hype.time and hype.time.now()) or os.clock()) - start_time
            print(string.format("[DEBUG] Total execution time: %.3f seconds", total_time))
        end
        
        return result
    end
end

-- Error handler
local function handle_error(err)
    print("Fatal error occurred:")
    print(tostring(err))
    print()
    print("Please check your configuration and try again.")
    print("Use --debug for more detailed error information.")
    return 2
end

-- Entry point with error handling
local function run(...)
    local args = {...}
    
    local ok, result = pcall(main, args)
    if not ok then
        return handle_error(result)
    end
    
    return result or 0
end

-- Execute if this is the main module
if not pcall(debug.getlocal, 4, 1) then
    local exit_code = run(table.unpack(arg or {...}))
    os.exit(exit_code)
end

-- Export for module usage
return {
    main = main,
    run = run,
    app_info = APP_INFO
}