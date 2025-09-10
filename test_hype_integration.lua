#!/usr/bin/env hype

--[[
Test script to validate Hype integration in updated modules
Usage: hype run test_hype_integration.lua --plugins ans104
]]

-- Test Hype module availability
local function test_hype_modules()
    print("=== Testing Hype Module Integration ===")
    
    -- Test core Hype modules
    local modules = {
        "http", "json", "crypto", "fs", "time", "kv"
    }
    
    local results = {}
    
    for _, module_name in ipairs(modules) do
        local success, module = pcall(require, module_name)
        results[module_name] = {
            available = success,
            module = success and module or nil,
            error = not success and module or nil
        }
        
        local status = success and "✓" or "✗"
        print(string.format("  %s %-8s: %s", status, module_name, 
              success and "Available" or "Not available"))
    end
    
    -- Test ANS-104 plugin
    local ans104_success, ans104 = pcall(require, 'ans104')
    results.ans104_plugin = {
        available = ans104_success,
        module = ans104_success and ans104 or nil,
        error = not ans104_success and ans104 or nil
    }
    
    local ans104_status = ans104_success and "✓" or "✗"
    print(string.format("  %s %-8s: %s", ans104_status, "ans104", 
          ans104_success and "Plugin loaded" or "Plugin not available"))
    
    print()
    return results
end

-- Test configuration manager with Hype
local function test_config_manager()
    print("=== Testing Configuration Manager ===")
    
    local success, config_manager = pcall(require, "src.config.manager")
    if not success then
        print("✗ Failed to load config manager:", config_manager)
        return false
    end
    
    -- Test basic configuration loading
    local config = config_manager.load()
    if config then
        print("✓ Configuration loaded successfully")
        print("  - Hyperbeam endpoint:", config.hyperbeam and config.hyperbeam.default_node)
        print("  - Wallet path:", config.wallet and config.wallet.default_path)
        return true
    else
        print("✗ Failed to load configuration")
        return false
    end
end

-- Test wallet manager with Hype crypto
local function test_wallet_manager()
    print("=== Testing Wallet Manager ===")
    
    local success, wallet_manager_class = pcall(require, "src.wallet.manager")
    if not success then
        print("✗ Failed to load wallet manager:", wallet_manager_class)
        return false
    end
    
    local wallet_manager = wallet_manager_class.new({
        default_path = "/tmp/test_wallet.json"
    })
    
    -- Test wallet info (without loading)
    local info = wallet_manager:get_info()
    print("✓ Wallet manager initialized")
    print("  - Default path:", wallet_manager.default_path)
    
    return true
end

-- Test Hyperbeam client with Hype HTTP
local function test_hyperbeam_client()
    print("=== Testing Hyperbeam Client ===")
    
    local success, client_class = pcall(require, "src.hyperbeam.client")
    if not success then
        print("✗ Failed to load Hyperbeam client:", client_class)
        return false
    end
    
    local client = client_class.new({
        base_url = "https://hyperbeam.ar.io",
        timeout = 5000,
        debug = true
    })
    
    print("✓ Hyperbeam client initialized")
    print("  - Base URL:", client.base_url)
    print("  - Timeout:", client.config.timeout)
    
    return true
end

-- Test ANS-104 integration
local function test_ans104_integration()
    print("=== Testing ANS-104 Integration ===")
    
    local success, ans104_class = pcall(require, "src.ans104.ans104")
    if not success then
        print("✗ Failed to load ANS-104 module:", ans104_class)
        return false
    end
    
    local ans104 = ans104_class.new({
        debug = true
    })
    
    print("✓ ANS-104 module initialized")
    
    local plugin_info = ans104:get_plugin_info()
    print("  - Plugin status:", plugin_info.status)
    print("  - Plugin available:", ans104.plugin_available)
    
    return true
end

-- Test logger with Hype capabilities
local function test_logger()
    print("=== Testing Logger ===")
    
    local success, logger = pcall(require, "src.utils.logger")
    if not success then
        print("✗ Failed to load logger:", logger)
        return false
    end
    
    -- Initialize logger
    logger.init({
        level = logger.LOG_LEVELS.DEBUG,
        debug = true
    })
    
    print("✓ Logger initialized")
    
    -- Test logging functions
    logger.info("Test info message", {test_key = "test_value"})
    logger.debug("Test debug message")
    logger.warn("Test warning message")
    
    print("  - Log messages sent successfully")
    
    return true
end

-- Main test runner
local function main()
    print("Hype Integration Test Suite")
    print("Running on:", _VERSION)
    print()
    
    local tests = {
        {"Hype Modules", test_hype_modules},
        {"Configuration Manager", test_config_manager},
        {"Wallet Manager", test_wallet_manager},
        {"Hyperbeam Client", test_hyperbeam_client},
        {"ANS-104 Integration", test_ans104_integration},
        {"Logger", test_logger}
    }
    
    local passed = 0
    local total = #tests
    
    for _, test in ipairs(tests) do
        local name, test_func = test[1], test[2]
        local success, result = pcall(test_func)
        
        if success and result ~= false then
            passed = passed + 1
            print("✓ " .. name .. " - PASSED")
        else
            print("✗ " .. name .. " - FAILED")
            if not success then
                print("  Error: " .. tostring(result))
            end
        end
        print()
    end
    
    print(string.format("Test Results: %d/%d passed", passed, total))
    
    if passed == total then
        print("🎉 All tests passed! Hype integration is working correctly.")
        return 0
    else
        print("❌ Some tests failed. Check the output above for details.")
        return 1
    end
end

-- Run if this is the main script
if not pcall(debug.getlocal, 4, 1) then
    local exit_code = main()
    os.exit(exit_code)
end

return {
    main = main,
    test_hype_modules = test_hype_modules,
    test_config_manager = test_config_manager,
    test_wallet_manager = test_wallet_manager,
    test_hyperbeam_client = test_hyperbeam_client,
    test_ans104_integration = test_ans104_integration,
    test_logger = test_logger
}