-- tests/setup.lua - Test environment setup for Hype runtime

-- Add src directory to module path
package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test setup configuration
local setup = {
    test_timeout = 30000, -- 30 seconds
    verbose = os.getenv("VERBOSE") == "true",
    hype_test_mode = os.getenv("HYPE_TEST_MODE") == "ci",
    fallback_mode = os.getenv("HYPE_FALLBACK_MODE") == "true"
}

-- Global test state
_G.TEST_STATE = {
    setup_complete = false,
    runtime_info = nil,
    temp_files = {},
    mock_responses = {},
    performance_data = {}
}

-- Initialize test environment
local function initialize_test_env()
    print("Initializing Hype test environment...")
    
    -- Detect runtime capabilities
    _G.TEST_STATE.runtime_info = runtime.get_capabilities()
    
    if _G.TEST_STATE.runtime_info.hype_available then
        print("✓ Hype runtime detected")
        print("  Version: " .. (_G.TEST_STATE.runtime_info.runtime.hype_version or "unknown"))
    else
        print("⚠ Running in fallback mode")
    end
    
    -- Check required modules
    local required_modules = {"http", "json", "crypto"}
    local missing_modules = {}
    
    for _, module_name in ipairs(required_modules) do
        if not _G.TEST_STATE.runtime_info.modules[module_name] then
            table.insert(missing_modules, module_name)
        end
    end
    
    if #missing_modules > 0 then
        print("⚠ Missing modules: " .. table.concat(missing_modules, ", "))
    else
        print("✓ All required modules available")
    end
    
    -- Check ANS-104 plugin
    if _G.TEST_STATE.runtime_info.plugins.ans104 then
        print("✓ ANS-104 plugin available")
    else
        print("⚠ ANS-104 plugin not available")
    end
    
    _G.TEST_STATE.setup_complete = true
    print("Test environment initialized")
end

-- Setup mock HTTP responses for testing
local function setup_mock_responses()
    _G.TEST_STATE.mock_responses = {
        ["https://httpbin.org/get"] = {
            status = 200,
            body = '{"args": {}, "headers": {"User-Agent": "HBOS-Test"}, "origin": "127.0.0.1", "url": "https://httpbin.org/get"}'
        },
        ["https://httpbin.org/post"] = {
            status = 200,
            body = '{"json": {"test": true}, "form": {}, "files": {}}'
        },
        ["https://hyperbeam.ar.io/health"] = {
            status = 200,
            body = '{"status": "healthy", "version": "1.0.0", "timestamp": ' .. os.time() .. '}'
        },
        ["https://httpbin.org/status/404"] = {
            status = 404,
            body = "Not Found"
        },
        ["https://httpbin.org/delay/2"] = {
            status = 200,
            body = '{"delayed": true}',
            delay = 2000
        }
    }
end

-- Setup performance monitoring
local function setup_performance_monitoring()
    local timer = runtime.get_timer()
    
    _G.TEST_STATE.performance_data = {
        start_time = timer.now(),
        memory_baseline = collectgarbage("count"),
        test_timings = {},
        module_load_times = {},
        http_request_times = {}
    }
    
    -- Hook into require to track module load times
    local original_require = require
    require = function(module_name)
        local start_time = timer.now()
        local result = original_require(module_name)
        local end_time = timer.now()
        
        local load_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        _G.TEST_STATE.performance_data.module_load_times[module_name] = load_time
        
        return result
    end
end

-- Setup temporary file tracking
local function setup_temp_file_tracking()
    _G.TEST_STATE.temp_files = {}
    
    -- Helper function to register temp files for cleanup
    _G.register_temp_file = function(filename)
        table.insert(_G.TEST_STATE.temp_files, filename)
        return filename
    end
    
    -- Helper function to create temp file
    _G.create_temp_file = function(content, extension)
        extension = extension or "txt"
        local filename = "temp_test_" .. os.time() .. "_" .. math.random(1000, 9999) .. "." .. extension
        
        local fs = runtime.get_fs()
        if fs and fs.write(filename, content) then
            _G.register_temp_file(filename)
            return filename
        end
        
        return nil
    end
end

-- Setup test utilities
local function setup_test_utilities()
    -- Helper to skip tests based on runtime availability
    _G.skip_if_no_hype = function(test_func)
        return function(...)
            if not _G.TEST_STATE.runtime_info.hype_available then
                print("    ⚠ Skipping test - Hype runtime not available")
                return
            end
            return test_func(...)
        end
    end
    
    _G.skip_if_no_ans104 = function(test_func)
        return function(...)
            if not _G.TEST_STATE.runtime_info.plugins.ans104 then
                print("    ⚠ Skipping test - ANS-104 plugin not available")
                return
            end
            return test_func(...)
        end
    end
    
    _G.skip_if_no_network = function(test_func)
        return function(...)
            if setup.hype_test_mode then
                -- In CI, assume network is available
                return test_func(...)
            end
            
            -- Try a quick network test
            local http = runtime.get_http()
            if not http then
                print("    ⚠ Skipping test - No HTTP client available")
                return
            end
            
            local success, response = pcall(function()
                if http.get then
                    return http.get("https://httpbin.org/get", {timeout = 2000})
                else
                    return {status = 200}
                end
            end)
            
            if not success or not response or (response.status or response.statusCode or 500) ~= 200 then
                print("    ⚠ Skipping test - Network not available")
                return
            end
            
            return test_func(...)
        end
    end
    
    -- Helper to measure test performance
    _G.measure_test_performance = function(test_name, test_func)
        return function(...)
            local timer = runtime.get_timer()
            local start_time = timer.now()
            local memory_before = collectgarbage("count")
            
            local results = {test_func(...)}
            
            local end_time = timer.now()
            local memory_after = collectgarbage("count")
            
            local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
            local memory_used = memory_after - memory_before
            
            _G.TEST_STATE.performance_data.test_timings[test_name] = {
                duration = duration,
                memory_used = memory_used
            }
            
            if setup.verbose then
                print("    📊 " .. test_name .. ": " .. string.format("%.3f", duration) .. "ms, " .. 
                      string.format("%.2f", memory_used) .. "KB")
            end
            
            return table.unpack(results)
        end
    end
end

-- Cleanup function
local function cleanup_test_env()
    print("Cleaning up test environment...")
    
    -- Remove temporary files
    for _, filename in ipairs(_G.TEST_STATE.temp_files) do
        local success = pcall(os.remove, filename)
        if setup.verbose and success then
            print("  Removed: " .. filename)
        end
    end
    
    -- Final garbage collection
    collectgarbage("collect")
    
    -- Report final performance stats
    if _G.TEST_STATE.performance_data.start_time then
        local timer = runtime.get_timer()
        local total_time = timer.diff and timer.diff(_G.TEST_STATE.performance_data.start_time, timer.now()) 
                          or ((timer.now() - _G.TEST_STATE.performance_data.start_time) * 1000)
        
        local final_memory = collectgarbage("count")
        local memory_change = final_memory - _G.TEST_STATE.performance_data.memory_baseline
        
        print("\nTest session performance:")
        print("  Total time: " .. string.format("%.2f", total_time) .. "ms")
        print("  Memory change: " .. string.format("%.2f", memory_change) .. "KB")
        
        if setup.verbose and _G.TEST_STATE.performance_data.module_load_times then
            print("  Module load times:")
            for module, time in pairs(_G.TEST_STATE.performance_data.module_load_times) do
                print("    " .. module .. ": " .. string.format("%.3f", time) .. "ms")
            end
        end
    end
    
    print("Test environment cleanup complete")
end

-- Export setup functions
local test_setup = {
    initialize = initialize_test_env,
    cleanup = cleanup_test_env,
    config = setup,
    
    -- Setup individual components
    setup_mocks = setup_mock_responses,
    setup_performance = setup_performance_monitoring,
    setup_temp_files = setup_temp_file_tracking,
    setup_utilities = setup_test_utilities
}

-- Auto-initialize if running as main module
if not pcall(debug.getlocal, 4, 1) then
    -- Running as main script
    test_setup.initialize()
    test_setup.setup_mocks()
    test_setup.setup_performance()
    test_setup.setup_temp_files()
    test_setup.setup_utilities()
    
    -- Setup cleanup on exit
    local original_exit = os.exit
    os.exit = function(code)
        cleanup_test_env()
        original_exit(code)
    end
    
    print("Test setup complete. Use test_setup.cleanup() to cleanup manually.")
end

return test_setup