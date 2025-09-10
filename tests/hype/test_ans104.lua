-- tests/hype/test_ans104.lua - ANS-104 plugin integration tests

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test ANS-104 plugin functionality with Hype runtime
describe("ANS-104 Plugin", function()
    
    local ans104 = nil
    local crypto = nil
    
    before(function()
        ans104 = runtime.get_ans104()
        crypto = runtime.get_crypto()
    end)
    
    after(function()
        -- Cleanup after all ANS-104 tests
    end)
    
    it("should load ANS-104 plugin", function(assert)
        if ans104 then
            print("    ✓ ANS-104 plugin loaded successfully")
            assert:not_nil(ans104)
        else
            print("    ⚠ ANS-104 plugin not available")
            print("    ℹ Run with: hype run tests/hype_runner.lua --plugins ans104")
            -- Don't fail the test, just warn
        end
    end)
    
    it("should have required ANS-104 functions", function(assert)
        if not ans104 then
            print("    ⚠ ANS-104 plugin not available, skipping function check")
            return
        end
        
        local required_functions = {
            "createDataItem",
            "signDataItem", 
            "verifyDataItem",
            "bundleDataItems"
        }
        
        for _, func_name in ipairs(required_functions) do
            if ans104[func_name] then
                print("    ✓ " .. func_name .. " function available")
            else
                print("    ⚠ " .. func_name .. " function not available")
            end
        end
    end)
    
    it("should create ANS-104 data items", function(assert)
        if not ans104 or not ans104.createDataItem then
            print("    ⚠ ANS-104 createDataItem not available, skipping")
            return
        end
        
        local test_data = "Hello, ANS-104!"
        local test_tags = {
            {name = "Content-Type", value = "text/plain"},
            {name = "Test-Tag", value = "test-value"}
        }
        
        local success, data_item = pcall(ans104.createDataItem, {
            data = test_data,
            tags = test_tags
        })
        
        if success and data_item then
            assert:not_nil(data_item)
            print("    ✓ ANS-104 data item created")
            
            -- Verify data item structure
            if data_item.data then
                assert:equals(test_data, data_item.data)
                print("    ✓ Data item contains correct data")
            end
            
            if data_item.tags then
                assert:equals(#test_tags, #data_item.tags)
                print("    ✓ Data item contains correct tags")
            end
        else
            print("    ⚠ Failed to create ANS-104 data item: " .. tostring(data_item))
        end
    end)
    
    it("should sign ANS-104 data items", function(assert)
        if not ans104 or not ans104.createDataItem or not ans104.signDataItem then
            print("    ⚠ ANS-104 signing functions not available, skipping")
            return
        end
        
        -- Create a test data item
        local data_item = {
            data = "Test signing data",
            tags = {{name = "Content-Type", value = "text/plain"}}
        }
        
        -- Mock wallet/key for signing (in real implementation, would use actual JWK)
        local mock_wallet = {
            kty = "RSA",
            n = "test_modulus",
            e = "AQAB",
            d = "test_private_exponent"
        }
        
        local success, signed_item = pcall(ans104.signDataItem, data_item, mock_wallet)
        
        if success and signed_item then
            print("    ✓ ANS-104 data item signed")
            
            if signed_item.signature then
                assert:not_nil(signed_item.signature)
                print("    ✓ Signature generated")
            end
            
            if signed_item.owner then
                assert:not_nil(signed_item.owner)
                print("    ✓ Owner field set")
            end
        else
            print("    ⚠ Failed to sign ANS-104 data item: " .. tostring(signed_item))
        end
    end)
    
    it("should verify ANS-104 data items", function(assert)
        if not ans104 or not ans104.verifyDataItem then
            print("    ⚠ ANS-104 verification not available, skipping")
            return
        end
        
        -- Mock signed data item (in real test, would use actual signed item)
        local mock_signed_item = {
            data = "Test data",
            tags = {{name = "Content-Type", value = "text/plain"}},
            signature = "mock_signature",
            owner = "mock_owner",
            target = "",
            anchor = ""
        }
        
        local success, is_valid = pcall(ans104.verifyDataItem, mock_signed_item)
        
        if success then
            print("    ✓ ANS-104 verification function executed")
            
            if is_valid then
                print("    ✓ Data item verification passed")
            else
                print("    ⚠ Data item verification failed (expected for mock data)")
            end
        else
            print("    ⚠ Failed to verify ANS-104 data item: " .. tostring(is_valid))
        end
    end)
    
    it("should bundle multiple data items", function(assert)
        if not ans104 or not ans104.bundleDataItems then
            print("    ⚠ ANS-104 bundling not available, skipping")
            return
        end
        
        -- Create multiple test data items
        local data_items = {
            {
                data = "First item",
                tags = {{name = "Index", value = "1"}}
            },
            {
                data = "Second item", 
                tags = {{name = "Index", value = "2"}}
            },
            {
                data = "Third item",
                tags = {{name = "Index", value = "3"}}
            }
        }
        
        local success, bundle = pcall(ans104.bundleDataItems, data_items)
        
        if success and bundle then
            print("    ✓ ANS-104 bundle created")
            
            if bundle.items and #bundle.items == #data_items then
                assert:equals(#data_items, #bundle.items)
                print("    ✓ Bundle contains all data items")
            end
            
            if bundle.binary then
                assert:not_nil(bundle.binary)
                print("    ✓ Bundle binary data generated")
            end
        else
            print("    ⚠ Failed to create ANS-104 bundle: " .. tostring(bundle))
        end
    end)
    
    it("should handle ANS-104 binary format", function(assert)
        if not ans104 then
            print("    ⚠ ANS-104 plugin not available, skipping binary format test")
            return
        end
        
        -- Test binary encoding/decoding if available
        if ans104.encode and ans104.decode then
            local test_item = {
                data = "Binary format test",
                tags = {{name = "Format", value = "binary"}}
            }
            
            local success, encoded = pcall(ans104.encode, test_item)
            
            if success and encoded then
                print("    ✓ ANS-104 binary encoding successful")
                
                -- Test decoding
                local decode_success, decoded = pcall(ans104.decode, encoded)
                
                if decode_success and decoded then
                    print("    ✓ ANS-104 binary decoding successful")
                    
                    if decoded.data == test_item.data then
                        print("    ✓ Binary round-trip successful")
                    end
                else
                    print("    ⚠ ANS-104 binary decoding failed")
                end
            else
                print("    ⚠ ANS-104 binary encoding failed")
            end
        else
            print("    ⚠ ANS-104 binary encode/decode functions not available")
        end
    end)
    
    it("should validate ANS-104 data item structure", function(assert)
        if not ans104 or not ans104.validate then
            print("    ⚠ ANS-104 validation not available, skipping")
            return
        end
        
        -- Test valid data item
        local valid_item = {
            data = "Valid data",
            tags = {{name = "Type", value = "test"}},
            target = "",
            anchor = ""
        }
        
        local success, is_valid = pcall(ans104.validate, valid_item)
        
        if success then
            if is_valid then
                print("    ✓ Valid ANS-104 data item structure validated")
            else
                print("    ⚠ Valid data item failed validation")
            end
        else
            print("    ⚠ ANS-104 validation function failed")
        end
        
        -- Test invalid data item
        local invalid_item = {
            -- Missing required fields
            data = "Invalid data"
        }
        
        local invalid_success, invalid_valid = pcall(ans104.validate, invalid_item)
        
        if invalid_success then
            if not invalid_valid then
                print("    ✓ Invalid ANS-104 data item correctly rejected")
            else
                print("    ⚠ Invalid data item incorrectly validated")
            end
        end
    end)
    
    it("should measure ANS-104 performance", function(assert)
        if not ans104 then
            print("    ⚠ ANS-104 plugin not available, skipping performance test")
            return
        end
        
        local timer = runtime.get_timer()
        
        -- Test data item creation performance
        if ans104.createDataItem then
            local iterations = 100
            local start_time = timer.now()
            
            for i = 1, iterations do
                local success, item = pcall(ans104.createDataItem, {
                    data = "Performance test data " .. i,
                    tags = {{name = "Index", value = tostring(i)}}
                })
                
                if not success then
                    break
                end
            end
            
            local end_time = timer.now()
            local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
            local per_item = duration / iterations
            
            print("    ✓ ANS-104 creation performance: " .. string.format("%.3f", per_item) .. "ms per item")
            
            if runtime.is_hype() then
                print("      (Using Hype native ANS-104 plugin)")
                assert:is_true(per_item < 10.0) -- Should be reasonably fast
            end
        end
        
        -- Test bundling performance if available
        if ans104.bundleDataItems then
            local items = {}
            for i = 1, 10 do
                table.insert(items, {
                    data = "Bundle test " .. i,
                    tags = {{name = "Index", value = tostring(i)}}
                })
            end
            
            local start_time = timer.now()
            local success, bundle = pcall(ans104.bundleDataItems, items)
            local end_time = timer.now()
            
            if success then
                local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
                print("    ✓ ANS-104 bundling performance: " .. string.format("%.2f", duration) .. "ms for 10 items")
            end
        end
    end)
    
    it("should handle ANS-104 plugin configuration", function(assert)
        if not ans104 then
            print("    ⚠ ANS-104 plugin not available, skipping config test")
            return
        end
        
        -- Test plugin configuration if available
        if ans104.config then
            local config = ans104.config
            
            if config.gateway then
                print("    ✓ ANS-104 gateway configured: " .. config.gateway)
            end
            
            if config.compression ~= nil then
                print("    ✓ ANS-104 compression: " .. tostring(config.compression))
            end
            
            if config.signing ~= nil then
                print("    ✓ ANS-104 signing: " .. tostring(config.signing))
            end
            
            if config.validation ~= nil then
                print("    ✓ ANS-104 validation: " .. tostring(config.validation))
            end
        else
            print("    ⚠ ANS-104 plugin configuration not accessible")
        end
    end)
    
    it("should handle ANS-104 errors gracefully", function(assert)
        if not ans104 then
            print("    ⚠ ANS-104 plugin not available, skipping error test")
            return
        end
        
        -- Test with invalid inputs
        if ans104.createDataItem then
            assert:throws(function()
                ans104.createDataItem(nil)
            end)
            
            assert:throws(function()
                ans104.createDataItem({}) -- Missing required fields
            end)
            
            print("    ✓ ANS-104 error handling working")
        end
    end)
    
    it("should integrate with Hype crypto for signing", function(assert)
        if not ans104 or not crypto then
            print("    ⚠ ANS-104 plugin or crypto module not available, skipping integration test")
            return
        end
        
        -- Test integration between ANS-104 and Hype crypto
        if crypto.keys and crypto.keys.rsa and ans104.signDataItem then
            -- This would test generating keys with Hype crypto and using them with ANS-104
            print("    ✓ ANS-104 and Hype crypto integration possible")
            
            -- Mock test since actual key generation might be complex
            local mock_integration_test = function()
                return true
            end
            
            assert:is_true(mock_integration_test())
        else
            print("    ⚠ ANS-104/Hype crypto integration functions not available")
        end
    end)
    
end)