#!/usr/bin/env lua

-- Test script for the Hyperbeam AO CLI configuration system
-- This demonstrates the configuration loading and validation functionality

-- Add src directory to Lua path
package.path = "./src/?.lua;" .. package.path

-- Load configuration modules
local config = require("config.config")
local validator = require("config.validator")

-- Test function to demonstrate configuration loading
function test_configuration()
    print("Hyperbeam AO CLI - Configuration System Test")
    print("=" .. string.rep("=", 48))
    print()
    
    -- Test 1: Load configuration with defaults
    print("Test 1: Loading default configuration")
    print("-" .. string.rep("-", 37))
    
    local cfg, validation = config.load({})
    
    if validation:is_valid() then
        print("✓ Configuration loaded successfully")
        print()
        print(config.summary(cfg))
    else
        print("✗ Configuration validation failed:")
        print(validation:get_messages())
    end
    
    print()
    print()
    
    -- Test 2: Load configuration with CLI arguments
    print("Test 2: Loading configuration with CLI arguments")
    print("-" .. string.rep("-", 48))
    
    local test_args = {
        "--url", "https://test.hyperbeam.com:8080",
        "--wallet", "./test-wallet.json", 
        "--debug",
        "--timeout", "60"
    }
    
    cfg, validation = config.load(test_args)
    
    if validation:is_valid() then
        print("✓ Configuration loaded with CLI arguments")
        print()
        print(config.summary(cfg))
    else
        print("✗ Configuration validation failed:")
        print(validation:get_messages())
    end
    
    print()
    print()
    
    -- Test 3: Test help request
    print("Test 3: Help request handling")
    print("-" .. string.rep("-", 30))
    
    cfg, validation = config.load({"--help"})
    
    if cfg.help_requested then
        print("✓ Help request detected")
        print()
        print(cfg.help_text)
    else
        print("✗ Help request not detected")
    end
    
    print()
    print()
    
    -- Test 4: Test validation errors
    print("Test 4: Configuration validation")
    print("-" .. string.rep("-", 33))
    
    local test_config = {
        url = "invalid-url",
        wallet = "/nonexistent/wallet.json",
        timeout = -5,
        max_retries = "not-a-number"
    }
    
    local result = validator.validate_config(test_config, {})
    
    if result:is_valid() then
        print("✗ Expected validation to fail")
    else
        print("✓ Validation correctly identified errors:")
        print()
        print(result:get_messages())
    end
    
    print()
    print()
    
    -- Test 5: Test individual validators
    print("Test 5: Individual validator tests")
    print("-" .. string.rep("-", 34))
    
    -- Test URL validation
    local url_tests = {
        "https://example.com",           -- valid
        "http://localhost:8080",         -- valid but warning
        "invalid-url",                   -- invalid
        "ftp://example.com",            -- invalid scheme
        ""                              -- empty
    }
    
    print("URL validation tests:")
    for _, url in ipairs(url_tests) do
        local result = validator.validate_url(url)
        local status = result:is_valid() and "✓" or "✗"
        print("  " .. status .. " " .. url .. " " .. (#result.errors > 0 and ("(" .. result.errors[1] .. ")") or ""))
    end
    
    print()
    
    -- Test timeout validation
    local timeout_tests = { 30, -5, "invalid", 500 }
    
    print("Timeout validation tests:")
    for _, timeout in ipairs(timeout_tests) do
        local result = validator.validate_timeout(timeout)
        local status = result:is_valid() and "✓" or "✗"
        print("  " .. status .. " " .. tostring(timeout) .. " " .. (#result.errors > 0 and ("(" .. result.errors[1] .. ")") or ""))
    end
    
    print()
    print("Configuration system test completed!")
end

-- Create a sample configuration file for testing
function create_sample_config()
    local sample_config = [[-- Sample Hyperbeam AO CLI Configuration
return {
    url = "https://sample.hyperbeam.com",
    wallet = "~/sample-wallet.json",
    debug = false,
    timeout = 45,
    max_retries = 5,
    retry_delay = 2.0,
    buffer_size = 8192
}]]
    
    local file = io.open("sample_config.lua", "w")
    if file then
        file:write(sample_config)
        file:close()
        print("Sample configuration file created: sample_config.lua")
    end
end

-- Run the tests
if arg and arg[1] == "create-sample" then
    create_sample_config()
else
    test_configuration()
end