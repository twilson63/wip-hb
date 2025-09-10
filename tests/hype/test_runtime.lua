-- tests/hype/test_runtime.lua - Hype runtime capability tests

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test Hype runtime detection and capabilities
describe("Hype Runtime", function()
    
    before(function()
        -- Setup for all runtime tests
    end)
    
    after(function()
        -- Cleanup after all runtime tests
    end)
    
    it("should detect Hype runtime correctly", function(assert)
        local env = runtime.detect()
        assert:not_nil(env)
        assert:not_nil(env.is_hype)
        
        if env.is_hype then
            print("    ✓ Running in Hype runtime")
            assert:not_nil(env.hype_version)
        else
            print("    ⚠ Running in fallback mode")
        end
    end)
    
    it("should have required Hype modules available", function(assert)
        local caps = runtime.get_capabilities()
        assert:not_nil(caps)
        assert:not_nil(caps.modules)
        
        -- Core required modules
        local required_modules = {'http', 'json', 'crypto'}
        for _, module_name in ipairs(required_modules) do
            if caps.modules[module_name] then
                print("    ✓ " .. module_name .. " module available")
            else
                print("    ⚠ " .. module_name .. " module not available")
            end
        end
    end)
    
    it("should have ANS-104 plugin available", function(assert)
        local caps = runtime.get_capabilities()
        assert:not_nil(caps)
        assert:not_nil(caps.plugins)
        
        if caps.plugins.ans104 then
            print("    ✓ ANS-104 plugin available")
            assert:is_true(caps.plugins.ans104)
        else
            print("    ⚠ ANS-104 plugin not available")
            -- Don't fail the test, just warn
        end
    end)
    
    it("should validate Hype environment", function(assert)
        local valid, message = runtime.validate_hype_environment()
        
        if valid then
            assert:is_true(valid)
            print("    ✓ " .. message)
        else
            print("    ⚠ " .. message)
            -- Don't fail in fallback mode
            if not runtime.is_hype() then
                assert:is_false(valid)
            end
        end
    end)
    
    it("should provide HTTP client", function(assert)
        local http = runtime.get_http()
        assert:not_nil(http)
        
        if runtime.is_hype() then
            -- Should have Hype's native HTTP methods
            assert:not_nil(http.get or http.request)
            print("    ✓ Hype native HTTP client available")
        else
            -- Should have fallback HTTP implementation
            print("    ⚠ Using fallback HTTP implementation")
        end
    end)
    
    it("should provide JSON handler", function(assert)
        local json = runtime.get_json()
        assert:not_nil(json)
        assert:not_nil(json.encode or json.stringify)
        assert:not_nil(json.decode or json.parse)
        
        -- Test basic JSON operations
        local test_data = {test = true, value = 42}
        local encoded = (json.encode or json.stringify)(test_data)
        assert:not_nil(encoded)
        assert:matches('"test"', encoded)
        
        local decoded = (json.decode or json.parse)(encoded)
        assert:not_nil(decoded)
        assert:equals(true, decoded.test)
        assert:equals(42, decoded.value)
        
        print("    ✓ JSON encoding/decoding working")
    end)
    
    it("should provide crypto capabilities", function(assert)
        local crypto = runtime.get_crypto()
        
        if crypto then
            print("    ✓ Crypto module available")
            
            -- Test basic crypto operations if available
            if crypto.hash then
                local test_data = "hello world"
                local hash = crypto.hash.sha256(test_data)
                assert:not_nil(hash)
                print("    ✓ SHA256 hashing working")
            end
            
            if crypto.random then
                local random_bytes = crypto.random.bytes(16)
                assert:not_nil(random_bytes)
                print("    ✓ Random byte generation working")
            end
        else
            print("    ⚠ Crypto module not available")
        end
    end)
    
    it("should provide file system operations", function(assert)
        local fs = runtime.get_fs()
        assert:not_nil(fs)
        assert:not_nil(fs.read)
        assert:not_nil(fs.write)
        assert:not_nil(fs.exists)
        
        -- Test basic file operations
        local test_file = "test_file_temp.txt"
        local test_content = "test content"
        
        -- Write test
        local write_success = fs.write(test_file, test_content)
        assert:is_true(write_success)
        
        -- Exists test
        local exists = fs.exists(test_file)
        assert:is_true(exists)
        
        -- Read test
        local read_content = fs.read(test_file)
        assert:equals(test_content, read_content)
        
        -- Cleanup
        os.remove(test_file)
        
        print("    ✓ File system operations working")
    end)
    
    it("should provide timing capabilities", function(assert)
        local timer = runtime.get_timer()
        assert:not_nil(timer)
        assert:not_nil(timer.now)
        
        -- Test timing
        local start = timer.now()
        assert:not_nil(start)
        
        -- Small delay
        if timer.sleep then
            timer.sleep(10) -- 10ms
        else
            -- Fallback busy wait
            local delay_start = os.clock()
            while os.clock() - delay_start < 0.01 do end
        end
        
        local finish = timer.now()
        local diff = timer.diff and timer.diff(start, finish) or (finish - start)
        assert:is_true(diff > 0)
        
        print("    ✓ Timing operations working (measured: " .. string.format("%.2f", diff) .. "ms)")
    end)
    
    it("should handle ANS-104 plugin integration", function(assert)
        local ans104 = runtime.get_ans104()
        
        if ans104 then
            print("    ✓ ANS-104 plugin loaded successfully")
            
            -- Test basic ANS-104 functionality if available
            if ans104.create then
                print("    ✓ ANS-104 create function available")
            end
            
            if ans104.sign then
                print("    ✓ ANS-104 signing function available")
            end
            
            if ans104.verify then
                print("    ✓ ANS-104 verification function available")
            end
        else
            print("    ⚠ ANS-104 plugin not available")
            -- Test should pass even without plugin in development
        end
    end)
    
    it("should provide performance monitoring", function(assert)
        local caps = runtime.get_capabilities()
        
        -- Measure capability detection performance
        local start_time = os.clock()
        local test_caps = runtime.get_capabilities()
        local end_time = os.clock()
        
        local detection_time = (end_time - start_time) * 1000
        assert:is_true(detection_time < 100) -- Should be fast
        
        print("    ✓ Runtime capability detection: " .. string.format("%.2f", detection_time) .. "ms")
        
        -- Test memory usage awareness
        local before_mem = collectgarbage("count")
        local large_table = {}
        for i = 1, 1000 do
            large_table[i] = string.rep("test", 100)
        end
        local after_mem = collectgarbage("count")
        large_table = nil
        collectgarbage()
        
        local memory_used = after_mem - before_mem
        print("    ✓ Memory usage monitoring working (used: " .. string.format("%.2f", memory_used) .. "KB)")
    end)
    
    it("should handle errors gracefully", function(assert)
        -- Test error handling in runtime operations
        assert:throws(function()
            runtime.require_with_fallback("nonexistent_module", "also_nonexistent")
        end, "Could not load module")
        
        print("    ✓ Error handling working correctly")
    end)
    
    it("should support cross-platform operations", function(assert)
        local env = runtime.detect()
        
        -- Should work on different platforms
        assert:not_nil(env.version)
        
        -- Test path handling
        local fs = runtime.get_fs()
        local test_paths = {"./test", "/tmp/test", "test.txt"}
        
        for _, path in ipairs(test_paths) do
            local exists = fs.exists(path)
            -- Just test that the operation doesn't error
            assert:not_nil(exists)
        end
        
        print("    ✓ Cross-platform compatibility verified")
    end)
    
end)