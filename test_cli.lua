#!/usr/bin/env lua

-- test_cli.lua
-- Simple test script to demonstrate the CLI functionality
-- This can be used to test the CLI modules without the full Hype runtime

-- Add src directory to package path for module loading
local function add_src_to_path()
    local script_path = debug.getinfo(1, "S").source:match("@(.*/)")
    if script_path then
        package.path = script_path .. "src/?.lua;" .. script_path .. "src/?/init.lua;" .. package.path
    else
        -- Fallback to current directory
        package.path = "./src/?.lua;./src/?/init.lua;" .. package.path
    end
end

add_src_to_path()

-- Test different CLI scenarios
local function test_cli_modules()
    print("=== Testing CLI Modules ===\n")
    
    -- Test args parser
    print("1. Testing argument parser:")
    local args_parser = require('cli.args_parser')
    
    -- Test various argument combinations
    local test_cases = {
        {"--help"},
        {"--version"},
        {"--url", "https://custom.node", "--debug", "my-process"},
        {"--wallet", "/custom/path", "--timeout", "60"},
        {"invalid-process"},
        {}  -- No arguments
    }
    
    for i, test_args in ipairs(test_cases) do
        print(string.format("  Test case %d: %s", i, table.concat(test_args, " ")))
        local parsed, error_msg = args_parser.parse(test_args)
        
        if error_msg then
            print("    Error: " .. error_msg)
        else
            print("    Parsed successfully:")
            for key, value in pairs(parsed) do
                print(string.format("      %s: %s", key, tostring(value)))
            end
        end
        print()
    end
    
    -- Test help system
    print("2. Testing help system:")
    local help = require('cli.help')
    
    print("  Usage help:")
    help.show_usage()
    print()
    
    print("  Quick reference:")
    help.show_quick_reference()
    print()
    
    -- Test version system
    print("3. Testing version system:")
    local version = require('cli.version')
    
    print("  Basic version:")
    version.show_version()
    print()
    
    print("  Detailed version:")
    version.show_detailed_version()
    print()
    
    -- Test interactive commands (without actually starting interactive mode)
    print("4. Testing interactive module:")
    local interactive = require('cli.interactive')
    
    print("  Available REPL commands:")
    local commands = interactive.get_repl_commands()
    for _, cmd in ipairs(commands) do
        print(string.format("    %s - %s", cmd.command, cmd.description))
    end
    print()
end

-- Test configuration integration
local function test_config_integration()
    print("=== Testing Configuration Integration ===\n")
    
    -- Test with existing config system
    local config = require("config.config")
    
    print("1. Testing configuration loading:")
    
    -- Test with different argument sets
    local test_configs = {
        {},  -- Default config
        {"--debug"},  -- Debug mode
        {"--url", "https://test.node", "--wallet", "~/test-wallet.json"},  -- Custom values
        {"--help"},  -- Help request
        {"--version"}  -- Version request
    }
    
    for i, test_args in ipairs(test_configs) do
        print(string.format("  Config test %d: %s", i, table.concat(test_args, " ")))
        
        local cfg, validation = config.load(test_args)
        
        if cfg.help_requested then
            print("    Help requested")
        elseif cfg.version_requested then
            print("    Version requested") 
        else
            if validation:is_valid() then
                print("    Configuration valid:")
                print("      URL: " .. (cfg.url or "not set"))
                print("      Wallet: " .. (cfg.wallet or "not set"))
                print("      Debug: " .. tostring(cfg.debug or false))
            else
                print("    Configuration errors:")
                print("      " .. validation:get_messages())
            end
        end
        print()
    end
end

-- Main test function
local function main()
    print("Hyperbeam AO CLI Test Suite")
    print("===========================\n")
    
    -- Test CLI modules
    local ok1, err1 = pcall(test_cli_modules)
    if not ok1 then
        print("CLI modules test failed: " .. tostring(err1))
    end
    
    -- Test configuration integration
    local ok2, err2 = pcall(test_config_integration)
    if not ok2 then
        print("Configuration integration test failed: " .. tostring(err2))
    end
    
    print("=== Test Complete ===")
    
    if ok1 and ok2 then
        print("All tests passed!")
        return 0
    else
        print("Some tests failed!")
        return 1
    end
end

-- Run tests if this script is executed directly
if arg and arg[0] and arg[0]:match("test_cli%.lua$") then
    local exit_code = main()
    os.exit(exit_code)
end

return {
    test_cli_modules = test_cli_modules,
    test_config_integration = test_config_integration,
    main = main
}