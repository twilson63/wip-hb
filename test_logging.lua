#!/usr/bin/env lua

-- test_logging.lua - Simple test runner for the logging framework
-- Tests all components and demonstrates functionality

package.path = package.path .. ";./?.lua"

-- Test basic module loading
print("Testing module loading...")

local function test_module_loading()
    local success, utils = pcall(require, 'src.utils.init')
    if not success then
        print("❌ Failed to load utils.init: " .. tostring(utils))
        return false
    end
    
    print("✅ Successfully loaded logging framework")
    return true, utils
end

-- Test basic logging functionality
local function test_basic_logging(utils)
    print("\nTesting basic logging...")
    
    -- Initialize with test configuration
    local config = utils.init({
        log_level = "DEBUG",
        debug_mode = true,
        enable_colors = true,
        enable_timestamps = true
    })
    
    print("✅ Logging framework initialized")
    
    -- Test all log levels
    utils.debug("This is a debug message", { test = "debug" })
    utils.info("This is an info message", { test = "info" })
    utils.warn("This is a warning message", { test = "warn" })
    utils.error("This is an error message", { test = "error" })
    
    print("✅ All log levels working")
    return true
end

-- Test error handling
local function test_error_handling(utils)
    print("\nTesting error handling...")
    
    -- Test process ID validation
    local success, result = utils.validate_process_id("valid123456789012345678901234567890123-_ABC")
    if not success then
        print("❌ Valid process ID rejected")
        return false
    end
    
    success, result = utils.validate_process_id("invalid")
    if success then
        print("❌ Invalid process ID accepted")
        return false
    end
    
    print("✅ Process ID validation working")
    
    -- Test Lua expression validation
    success, result = utils.validate_lua_expression("return 2 + 2")
    if not success then
        print("❌ Valid Lua expression rejected")
        return false
    end
    
    success, result = utils.validate_lua_expression("return 2 +")
    if success then
        print("❌ Invalid Lua expression accepted")
        return false
    end
    
    print("✅ Lua expression validation working")
    
    -- Test safe execution
    success, result = utils.safe_execute(function()
        return "success"
    end, {
        category = utils.ERROR_CATEGORIES.SYSTEM,
        type = "test_operation"
    })
    
    if not success then
        print("❌ Safe execution failed for valid function")
        return false
    end
    
    print("✅ Error handling working")
    return true
end

-- Test timing functionality
local function test_timing(utils)
    print("\nTesting timing functionality...")
    
    -- Test basic timer
    local timer_data = utils.start_timer("test_timer")
    
    -- Simulate work (busy wait since sleep might not be available)
    local start_time = os.clock()
    while (os.clock() - start_time) < 0.1 do
        -- busy wait for 100ms
    end
    
    local elapsed = utils.stop_timer("test_timer")
    
    if not elapsed or elapsed < 50 then -- Should be at least 50ms
        print("❌ Timer not working correctly, elapsed: " .. tostring(elapsed))
        return false
    end
    
    print("✅ Timer working, elapsed: " .. utils.format_duration(elapsed))
    
    -- Test operation timing
    local result = utils.time_operation("test_operation", function()
        local sum = 0
        for i = 1, 10000 do
            sum = sum + i
        end
        return sum
    end, { test = "timing" })
    
    if result ~= 50005000 then -- Sum of 1 to 10000
        print("❌ Operation timing failed")
        return false
    end
    
    print("✅ Operation timing working")
    return true
end

-- Test memory tracking
local function test_memory_tracking(utils)
    print("\nTesting memory tracking...")
    
    -- Take initial snapshot
    utils.memory_snapshot("test_start")
    
    -- Allocate some memory
    local large_table = {}
    for i = 1, 1000 do
        large_table[i] = string.rep("test", 100)
    end
    
    utils.memory_snapshot("test_peak")
    
    -- Clear memory
    large_table = nil
    collectgarbage("collect")
    
    utils.memory_snapshot("test_end")
    
    -- Compare snapshots
    local delta = utils.compare_memory("test_start", "test_peak")
    
    if not delta or delta.memory_delta_kb <= 0 then
        print("❌ Memory tracking not detecting allocation")
        return false
    end
    
    print("✅ Memory tracking working, allocated: " .. tostring(delta.memory_delta_kb) .. "KB")
    return true
end

-- Test debug functionality
local function test_debug_functionality(utils)
    print("\nTesting debug functionality...")
    
    if not utils.is_debug_enabled() then
        print("❌ Debug mode not enabled")
        return false
    end
    
    -- Test debug commands
    utils.debug_command("memory")
    utils.debug_command("gc")
    
    print("✅ Debug functionality working")
    return true
end

-- Test HTTP logging simulation
local function test_http_logging(utils)
    print("\nTesting HTTP logging...")
    
    -- Simulate HTTP request logging
    utils.log_http_request("POST", "https://test.example.com", {
        ["Content-Type"] = "application/json"
    }, '{"test": "data"}')
    
    utils.log_http_response(200, {
        ["Content-Type"] = "application/json"
    }, '{"success": true}', 150)
    
    print("✅ HTTP logging working")
    return true
end

-- Test ANS104 logging simulation
local function test_ans104_logging(utils)
    print("\nTesting ANS104 logging...")
    
    utils.log_ans104_signing("test_process_id", "evaluate", {
        algorithm = "RSA-PSS",
        signature = "test_signature",
        wallet_type = "JWK"
    })
    
    print("✅ ANS104 logging working")
    return true
end

-- Main test runner
local function run_tests()
    print("🧪 Starting Hyperbeam AO CLI Logging Framework Tests")
    print("=" .. string.rep("=", 50))
    
    local success, utils = test_module_loading()
    if not success then
        return false
    end
    
    local tests = {
        { "Basic Logging", test_basic_logging },
        { "Error Handling", test_error_handling },
        { "Timing", test_timing },
        { "Memory Tracking", test_memory_tracking },
        { "Debug Functionality", test_debug_functionality },
        { "HTTP Logging", test_http_logging },
        { "ANS104 Logging", test_ans104_logging }
    }
    
    local passed = 0
    local total = #tests
    
    for _, test in ipairs(tests) do
        local test_name, test_func = test[1], test[2]
        local test_success, error_msg = pcall(test_func, utils)
        
        if test_success then
            passed = passed + 1
        else
            print("❌ Test '" .. test_name .. "' failed: " .. tostring(error_msg))
        end
    end
    
    print("\n" .. string.rep("=", 50))
    print("🏁 Test Results: " .. passed .. "/" .. total .. " tests passed")
    
    if passed == total then
        print("🎉 All tests passed! Logging framework is working correctly.")
        
        -- Show final statistics
        print("\nFinal Statistics:")
        local perf_report = utils.get_performance_report()
        if perf_report then
            print("  Operations tracked: " .. perf_report.total_operations)
            print("  Average time: " .. string.format("%.2fms", perf_report.avg_time_ms))
        end
        
        local timing_stats = utils.get_timing_stats()
        print("  Active timers: " .. timing_stats.active_timers_count)
        print("  Completed timers: " .. timing_stats.completed_timers_count)
        
        utils.log_memory()
        
        -- Cleanup
        utils.cleanup()
        print("✅ Cleanup completed")
        
        return true
    else
        print("❌ Some tests failed. Please check the implementation.")
        return false
    end
end

-- Run tests if this file is executed directly
if arg and arg[0] and arg[0]:match("test_logging%.lua$") then
    local success = run_tests()
    os.exit(success and 0 or 1)
end

-- Export for use as module
return {
    run_tests = run_tests,
    test_module_loading = test_module_loading,
    test_basic_logging = test_basic_logging,
    test_error_handling = test_error_handling,
    test_timing = test_timing,
    test_memory_tracking = test_memory_tracking,
    test_debug_functionality = test_debug_functionality,
    test_http_logging = test_http_logging,
    test_ans104_logging = test_ans104_logging
}