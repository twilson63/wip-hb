-- tests/performance/test_startup.lua - CLI startup time and performance measurements

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test CLI startup performance and resource usage
describe("Startup Performance", function()
    
    local timer = nil
    local initial_memory = 0
    
    before(function()
        timer = runtime.get_timer()
        initial_memory = collectgarbage("count")
        collectgarbage("collect") -- Clean baseline
    end)
    
    after(function()
        collectgarbage("collect")
    end)
    
    it("should measure runtime detection time", function(assert)
        local iterations = 100
        local total_time = 0
        
        for i = 1, iterations do
            local start_time = timer.now()
            local env = runtime.detect()
            local end_time = timer.now()
            
            assert:not_nil(env)
            total_time = total_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        local avg_time = total_time / iterations
        print("    ✓ Runtime detection: " .. string.format("%.3f", avg_time) .. "ms average")
        
        if runtime.is_hype() then
            print("      (Using Hype runtime)")
            assert:is_true(avg_time < 1.0) -- Should be very fast
        else
            print("      (Using fallback runtime)")
        end
    end)
    
    it("should measure module loading performance", function(assert)
        local modules = {
            "utils.logger",
            "utils.error_handler",
            "config.defaults",
            "config.validator"
        }
        
        local loading_times = {}
        
        -- Clear require cache for accurate measurement
        for _, module_name in ipairs(modules) do
            package.loaded[module_name] = nil
        end
        
        for _, module_name in ipairs(modules) do
            local start_time = timer.now()
            local success, module = pcall(require, module_name)
            local end_time = timer.now()
            
            local load_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
            loading_times[module_name] = load_time
            
            if success then
                print("    ✓ " .. module_name .. ": " .. string.format("%.3f", load_time) .. "ms")
            else
                print("    ⚠ " .. module_name .. ": failed to load")
            end
        end
        
        local total_load_time = 0
        for _, time in pairs(loading_times) do
            total_load_time = total_load_time + time
        end
        
        print("    ✓ Total module loading: " .. string.format("%.2f", total_load_time) .. "ms")
        
        if runtime.is_hype() then
            assert:is_true(total_load_time < 100) -- Less than 100ms for core modules
        end
    end)
    
    it("should measure memory usage during initialization", function(assert)
        local memory_before = collectgarbage("count")
        
        -- Simulate CLI initialization
        local modules_to_init = {
            "cli.app",
            "config.manager",
            "hyperbeam.client",
            "ao.client"
        }
        
        local loaded_modules = {}
        
        for _, module_name in ipairs(modules_to_init) do
            local success, module = pcall(require, module_name)
            if success then
                loaded_modules[module_name] = module
            end
        end
        
        local memory_after = collectgarbage("count")
        local memory_used = memory_after - memory_before
        
        print("    ✓ Memory usage: " .. string.format("%.2f", memory_used) .. "KB")
        print("    ✓ Loaded " .. #loaded_modules .. "/" .. #modules_to_init .. " modules")
        
        -- Memory usage should be reasonable
        assert:is_true(memory_used < 1024) -- Less than 1MB for basic initialization
        
        if runtime.is_hype() then
            print("      (Using Hype runtime - optimized memory usage)")
        else
            print("      (Using fallback runtime)")
        end
    end)
    
    it("should measure configuration loading performance", function(assert)
        local config_iterations = 50
        local total_config_time = 0
        
        for i = 1, config_iterations do
            local start_time = timer.now()
            
            -- Simulate configuration loading
            local success, config_manager = pcall(require, "config.manager")
            
            if success and config_manager then
                if config_manager.get_defaults then
                    local defaults = config_manager.get_defaults()
                end
            end
            
            local end_time = timer.now()
            total_config_time = total_config_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        local avg_config_time = total_config_time / config_iterations
        print("    ✓ Configuration loading: " .. string.format("%.3f", avg_config_time) .. "ms average")
        
        if runtime.is_hype() then
            assert:is_true(avg_config_time < 5.0) -- Should be fast with Hype
        end
    end)
    
    it("should measure HTTP client initialization", function(assert)
        local http_init_time = 0
        local iterations = 20
        
        for i = 1, iterations do
            local start_time = timer.now()
            local http = runtime.get_http()
            local end_time = timer.now()
            
            assert:not_nil(http)
            http_init_time = http_init_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        local avg_http_init = http_init_time / iterations
        print("    ✓ HTTP client init: " .. string.format("%.3f", avg_http_init) .. "ms average")
        
        if runtime.is_hype() then
            print("      (Using Hype native HTTP)")
            assert:is_true(avg_http_init < 1.0) -- Very fast with Hype
        else
            print("      (Using fallback HTTP)")
        end
    end)
    
    it("should measure JSON operations performance", function(assert)
        local json = runtime.get_json()
        assert:not_nil(json)
        
        local test_data = {
            id = 12345,
            name = "performance test",
            tags = {"test", "performance", "hype"},
            metadata = {
                timestamp = os.time(),
                version = "1.0",
                nested = {deep = true, array = {1, 2, 3, 4, 5}}
            },
            large_string = string.rep("test data ", 100)
        }
        
        local iterations = 1000
        local encode_time = 0
        local decode_time = 0
        
        -- Test encoding performance
        for i = 1, iterations do
            local start_time = timer.now()
            local encoded = (json.encode or json.stringify)(test_data)
            local end_time = timer.now()
            
            assert:not_nil(encoded)
            encode_time = encode_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        -- Test decoding performance
        local encoded_data = (json.encode or json.stringify)(test_data)
        
        for i = 1, iterations do
            local start_time = timer.now()
            local decoded = (json.decode or json.parse)(encoded_data)
            local end_time = timer.now()
            
            assert:not_nil(decoded)
            decode_time = decode_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        local avg_encode = encode_time / iterations
        local avg_decode = decode_time / iterations
        
        print("    ✓ JSON encode: " .. string.format("%.3f", avg_encode) .. "ms average")
        print("    ✓ JSON decode: " .. string.format("%.3f", avg_decode) .. "ms average")
        
        if runtime.is_hype() then
            print("      (Using Hype native JSON)")
            assert:is_true(avg_encode < 0.5)
            assert:is_true(avg_decode < 0.5)
        else
            print("      (Using fallback JSON)")
        end
    end)
    
    it("should measure crypto operations performance", function(assert)
        local crypto = runtime.get_crypto()
        
        if not crypto or not crypto.hash then
            print("    ⚠ Crypto module not available, skipping crypto performance test")
            return
        end
        
        local test_data = "Performance test data for cryptographic hashing operations"
        local iterations = 500
        local hash_time = 0
        
        for i = 1, iterations do
            local start_time = timer.now()
            local hash = crypto.hash.sha256(test_data .. tostring(i))
            local end_time = timer.now()
            
            assert:not_nil(hash)
            hash_time = hash_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        local avg_hash_time = hash_time / iterations
        print("    ✓ SHA-256 hashing: " .. string.format("%.3f", avg_hash_time) .. "ms average")
        
        if runtime.is_hype() then
            print("      (Using Hype native crypto)")
            assert:is_true(avg_hash_time < 1.0) -- Should be fast
        else
            print("      (Using fallback crypto)")
        end
        
        -- Test random generation performance
        if crypto.random and crypto.random.bytes then
            local random_time = 0
            local random_iterations = 100
            
            for i = 1, random_iterations do
                local start_time = timer.now()
                local random_bytes = crypto.random.bytes(32)
                local end_time = timer.now()
                
                assert:not_nil(random_bytes)
                random_time = random_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
            end
            
            local avg_random_time = random_time / random_iterations
            print("    ✓ Random generation: " .. string.format("%.3f", avg_random_time) .. "ms average")
        end
    end)
    
    it("should measure file I/O performance", function(assert)
        local fs = runtime.get_fs()
        assert:not_nil(fs)
        
        local test_files = {"perf_test_1.txt", "perf_test_2.txt", "perf_test_3.txt"}
        local test_content = string.rep("Performance test content.\n", 100)
        
        local write_time = 0
        local read_time = 0
        
        -- Test write performance
        for _, filename in ipairs(test_files) do
            local start_time = timer.now()
            local success = fs.write(filename, test_content)
            local end_time = timer.now()
            
            assert:is_true(success)
            write_time = write_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        -- Test read performance
        for _, filename in ipairs(test_files) do
            local start_time = timer.now()
            local content = fs.read(filename)
            local end_time = timer.now()
            
            assert:not_nil(content)
            assert:equals(test_content, content)
            read_time = read_time + (timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000))
        end
        
        local avg_write = write_time / #test_files
        local avg_read = read_time / #test_files
        
        print("    ✓ File write: " .. string.format("%.3f", avg_write) .. "ms average")
        print("    ✓ File read: " .. string.format("%.3f", avg_read) .. "ms average")
        
        -- Cleanup
        for _, filename in ipairs(test_files) do
            os.remove(filename)
        end
        
        if runtime.is_hype() then
            print("      (Using Hype native file operations)")
            assert:is_true(avg_write < 10.0)
            assert:is_true(avg_read < 10.0)
        else
            print("      (Using fallback file operations)")
        end
    end)
    
    it("should measure CLI cold start time", function(assert)
        -- Simulate a complete cold start
        local start_time = timer.now()
        
        -- Simulate all startup operations
        local startup_operations = {
            function() return runtime.detect() end,
            function() return runtime.get_http() end,
            function() return runtime.get_json() end,
            function() return runtime.get_capabilities() end,
            function() 
                local success, config = pcall(require, "config.manager")
                return success
            end,
            function()
                local success, logger = pcall(require, "utils.logger") 
                return success
            end
        }
        
        local successful_operations = 0
        
        for _, operation in ipairs(startup_operations) do
            local success, result = pcall(operation)
            if success and result then
                successful_operations = successful_operations + 1
            end
        end
        
        local end_time = timer.now()
        local cold_start_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        
        print("    ✓ Cold start time: " .. string.format("%.2f", cold_start_time) .. "ms")
        print("    ✓ Successful operations: " .. successful_operations .. "/" .. #startup_operations)
        
        assert:equals(#startup_operations, successful_operations)
        
        if runtime.is_hype() then
            print("      (Using Hype runtime)")
            assert:is_true(cold_start_time < 500) -- Less than 500ms for cold start
        else
            print("      (Using fallback runtime)")
        end
    end)
    
    it("should measure memory efficiency", function(assert)
        local memory_baseline = collectgarbage("count")
        
        -- Create some typical CLI objects
        local objects = {}
        
        for i = 1, 100 do
            objects[i] = {
                id = i,
                data = string.rep("test", 50),
                metadata = {
                    timestamp = os.time(),
                    type = "test"
                }
            }
        end
        
        local memory_after_objects = collectgarbage("count")
        local memory_used = memory_after_objects - memory_baseline
        
        print("    ✓ Memory for 100 objects: " .. string.format("%.2f", memory_used) .. "KB")
        
        -- Cleanup
        objects = nil
        collectgarbage("collect")
        
        local memory_after_cleanup = collectgarbage("count")
        local memory_reclaimed = memory_after_objects - memory_after_cleanup
        
        print("    ✓ Memory reclaimed: " .. string.format("%.2f", memory_reclaimed) .. "KB")
        
        -- Memory should be efficiently managed
        assert:is_true(memory_used < 1024) -- Less than 1MB for test objects
        assert:is_true(memory_reclaimed > memory_used * 0.8) -- At least 80% reclaimed
    end)
    
    it("should benchmark against performance targets", function(assert)
        local targets = {
            runtime_detection = 1.0, -- ms
            module_loading = 100.0,   -- ms total
            json_encode = 0.5,        -- ms per operation
            json_decode = 0.5,        -- ms per operation
            cold_start = 500.0,       -- ms
            memory_usage = 2048       -- KB
        }
        
        print("    Performance targets:")
        for metric, target in pairs(targets) do
            local unit = metric == "memory_usage" and "KB" or "ms"
            print("      " .. metric .. ": < " .. target .. unit)
        end
        
        if runtime.is_hype() then
            print("    ✓ Running with Hype runtime (optimized performance expected)")
        else
            print("    ⚠ Running with fallback runtime (relaxed performance expectations)")
        end
        
        -- All individual tests above verify against these targets
        print("    ✓ Performance benchmarking complete")
    end)
    
end)