#!/usr/bin/env lua

-- main_simple.lua
-- Simplified main entry point for testing the configuration system

-- Add current directory to Lua path for module loading
package.path = "./?.lua;" .. package.path

local config = require("config.config")

-- Main application function
function main(argv)
    -- Load configuration
    local cfg, validation = config.load(argv)
    
    -- Handle special cases first
    if cfg.help_requested then
        print(cfg.help_text)
        return 0
    end
    
    if cfg.version_requested then
        print(cfg.version_text)
        return 0
    end
    
    -- Check for validation errors
    if not validation:is_valid() then
        io.stderr:write("Configuration Error:\n")
        io.stderr:write(validation:get_messages())
        io.stderr:write("\n\nUse --help for usage information.\n")
        return 1
    end
    
    -- Print warnings if any
    if #validation.warnings > 0 then
        io.stderr:write("Configuration Warnings:\n")
        for _, warning in ipairs(validation.warnings) do
            io.stderr:write("  • " .. warning .. "\n")
        end
        io.stderr:write("\n")
    end
    
    -- Display configuration in debug mode
    if cfg.debug then
        print("Debug mode enabled")
        print()
        print(config.summary(cfg))
        print()
    end
    
    -- Main application logic
    print("Hyperbeam AO CLI Client v" .. cfg.version)
    print("Connecting to: " .. cfg.url)
    print("Using wallet: " .. cfg.wallet)
    
    if #cfg.positional > 0 then
        print("Command: " .. table.concat(cfg.positional, " "))
        -- TODO: Execute specific command
    else
        print("Entering interactive mode...")
        print("Type 'help' for available commands or 'exit' to quit.")
        
        -- Simple REPL placeholder
        while true do
            io.write("hbos> ")
            local input = io.read("*line")
            
            if not input or input == "exit" or input == "quit" then
                print("Goodbye!")
                break
            elseif input == "help" then
                print("Available commands:")
                print("  help    - Show this help")
                print("  config  - Show current configuration")  
                print("  exit    - Exit the CLI")
            elseif input == "config" then
                print()
                print(config.summary())
                print()
            elseif input ~= "" then
                print("Unknown command: " .. input)
                print("Type 'help' for available commands.")
            end
        end
    end
    
    return 0
end

-- Entry point
if arg then
    local exit_code = main(arg)
    os.exit(exit_code)
end

return main