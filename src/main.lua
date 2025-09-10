#!/usr/bin/env hype

--[[
HBOS - Hyperbeam AO CLI Client
Main entry point for the CLI application
]]

-- Add src directory to package path for module loading
local function add_src_to_path()
    local src_path = debug.getinfo(1, "S").source:match("@(.*/)")
    if src_path then
        package.path = src_path .. "?.lua;" .. src_path .. "?/init.lua;" .. package.path
    end
end

add_src_to_path()

-- Import required modules
local config = require("config.config")
-- local cli = require('cli.cli') -- TODO: implement
local help = require('cli.help')
local version = require('cli.version')
local interactive = require('cli.interactive')

-- Signal handling setup (for graceful shutdown)
local function setup_signal_handlers()
    -- This is a placeholder - actual signal handling would depend on the Hype environment
    -- In a real implementation, you might use Hype's signal handling capabilities
    
    -- For now, just ensure we can handle Ctrl+C gracefully in the REPL
    -- The actual signal handling will be implemented in the interactive module
end

-- Convert config module's format to our CLI module's expected format
local function convert_config(cfg)
    -- Convert the configuration structure to match our CLI expectations
    local converted = {
        url = cfg.url,
        wallet = cfg.wallet,
        debug = cfg.debug,
        timeout = cfg.timeout,
        max_retries = cfg.max_retries,
        retry_delay = cfg.retry_delay,
        process = cfg.positional and cfg.positional[1] or nil
    }
    
    -- Add help/version flags if they exist
    if cfg.help_requested then
        converted.help = true
    end
    
    if cfg.version_requested then
        converted.version = true
    end
    
    return converted
end

-- Main application entry point
local function main(args)
    local start_time = os.clock()
    
    -- Set up signal handlers for graceful shutdown
    setup_signal_handlers()
    
    -- Load configuration from all sources using existing config system
    local cfg, validation = config.load(args)
    
    -- Handle special cases first (help/version)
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
        print()
        print("Use --help for usage information.")
        return 1
    end
    
    -- Print warnings if any
    if #validation.warnings > 0 then
        print("Configuration Warnings:")
        for _, warning in ipairs(validation.warnings) do
            print("  • " .. warning)
        end
        print()
    end
    
    -- Convert to our CLI format
    local converted_config = convert_config(cfg)
    
    -- Initialize logging based on debug mode
    if converted_config.debug then
        print("[DEBUG] Debug logging enabled")
        print("[DEBUG] Timing information will be displayed for all operations")
        print()
        print(config.summary(cfg))
        print()
        local init_time = os.clock() - start_time
        print(string.format("[DEBUG] Initialization completed in %.3f seconds", init_time))
    end
    
    -- Display startup banner
    print(string.format("=== Hyperbeam AO CLI Client v%s ===", cfg.version))
    print(string.format("Hyperbeam Endpoint: %s", cfg.url))
    print(string.format("Wallet: %s", cfg.wallet))
    
    if converted_config.process then
        print(string.format("Target Process: %s", converted_config.process))
    else
        print("Mode: Interactive process selection")
    end
    print()
    
    -- Initialize subsystems
    if converted_config.debug then
        print("[DEBUG] Loading HTTP client...")
        print("[DEBUG] Loading wallet system...")
        print("[DEBUG] Loading ANS104 plugin...")
        print("[DEBUG] Loading AO process manager...")
    end
    
    -- Load AO process management modules
    local ao_process = require('ao.ao_process')
    
    -- Main application flow
    if converted_config.process then
        -- Direct process connection mode
        print(string.format("Connecting to process: %s", converted_config.process))
        
        -- Initialize process manager
        local process_manager = ao_process.new(converted_config)
        
        -- Set up event handlers for user feedback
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
        
        -- Attempt to connect
        local success, result = process_manager:connect(converted_config.process)
        if not success then
            print("✗ Connection failed: " .. (result or "unknown error"))
            return 1
        end
        
        -- Enter direct REPL mode
        print("\n" .. string.rep("=", 50))
        print("Direct Connection Mode - Ready!")
        print("Use .exit to quit or .help for commands")
        print(string.rep("=", 50))
        
        -- Simple REPL loop for direct mode
        local prompt = string.format("aos[%s]> ", string.sub(converted_config.process, 1, 8))
        
        while true do
            io.write(prompt)
            io.flush()
            local input = io.read("*line")
            
            if not input then
                break -- EOF (Ctrl+D)
            end
            
            if input == "" then
                goto continue
            end
            
            -- Handle exit commands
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
                -- Evaluate as Lua expression
                local eval_result, eval_err = process_manager:send_message({
                    action = "eval",
                    data = input
                })
                
                if eval_result then
                    if type(eval_result) == "table" then
                        -- Basic table formatting
                        local runtime = require('utils.runtime')
                        local json = runtime.get_json()
                        local ok, json_str = pcall(json.encode, eval_result)
                        if ok then
                            print(json_str)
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
            local total_time = os.clock() - start_time
            print(string.format("[DEBUG] Total execution time: %.3f seconds", total_time))
        end
        
        return 0
    else
        -- Interactive process selection mode
        print("Starting interactive mode...")
        local result = interactive.start(converted_config)
        
        if converted_config.debug then
            local total_time = os.clock() - start_time
            print(string.format("[DEBUG] Total execution time: %.3f seconds", total_time))
        end
        
        return result
    end
end

-- Global error handler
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
    
    -- Handle error cases gracefully
    local ok, result = pcall(main, args)
    if not ok then
        return handle_error(result)
    end
    
    return result or 0
end

-- Execute if this is the main module
if not pcall(debug.getlocal, 4, 1) then
    local exit_code = run()
    os.exit(exit_code)
end

return {
    main = main,
    run = run
}