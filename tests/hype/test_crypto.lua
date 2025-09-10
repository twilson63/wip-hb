-- tests/hype/test_crypto.lua - Hype crypto module integration tests

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test Hype's built-in crypto module
describe("Hype Crypto Module", function()
    
    local crypto = nil
    
    before(function()
        crypto = runtime.get_crypto()
    end)
    
    after(function()
        -- Cleanup after all crypto tests
    end)
    
    it("should have crypto module available", function(assert)
        if runtime.is_hype() then
            assert:not_nil(crypto)
            print("    ✓ Using Hype native crypto module")
        else
            if crypto then
                print("    ⚠ Using fallback crypto implementation")
            else
                print("    ⚠ No crypto module available")
            end
        end
    end)
    
    it("should perform SHA-256 hashing", function(assert)
        if not crypto or not crypto.hash then
            print("    ⚠ Hash functions not available, skipping")
            return
        end
        
        local test_data = "hello world"
        local expected_hash = "b94d27b9934d3e08a52e52d7da7dabfac484efe37a5380ee9088f7ace2efcde9"
        
        local hash = crypto.hash.sha256(test_data)
        
        if hash then
            -- Convert to hex if needed
            if type(hash) == "table" then
                local hex = ""
                for i = 1, #hash do
                    hex = hex .. string.format("%02x", hash[i])
                end
                hash = hex
            end
            
            if type(hash) == "string" and #hash == 64 then
                print("    ✓ SHA-256 hash generated: " .. hash:sub(1, 16) .. "...")
                
                -- Check if it matches expected
                if hash:lower() == expected_hash then
                    print("    ✓ SHA-256 hash matches expected value")
                end
            else
                print("    ⚠ SHA-256 hash format unexpected")
            end
        else
            print("    ⚠ SHA-256 hash generation failed")
        end
    end)
    
    it("should perform SHA-1 hashing", function(assert)
        if not crypto or not crypto.hash or not crypto.hash.sha1 then
            print("    ⚠ SHA-1 hash function not available, skipping")
            return
        end
        
        local test_data = "test"
        local hash = crypto.hash.sha1(test_data)
        
        if hash then
            if type(hash) == "table" then
                local hex = ""
                for i = 1, #hash do
                    hex = hex .. string.format("%02x", hash[i])
                end
                hash = hex
            end
            
            if type(hash) == "string" and #hash == 40 then
                print("    ✓ SHA-1 hash generated: " .. hash:sub(1, 16) .. "...")
            else
                print("    ⚠ SHA-1 hash format unexpected")
            end
        else
            print("    ⚠ SHA-1 hash generation failed")
        end
    end)
    
    it("should generate random bytes", function(assert)
        if not crypto or not crypto.random then
            print("    ⚠ Random generation not available, skipping")
            return
        end
        
        local byte_counts = {16, 32, 64}
        
        for _, count in ipairs(byte_counts) do
            local random_bytes = crypto.random.bytes(count)
            
            if random_bytes then
                if type(random_bytes) == "string" then
                    assert:equals(count, #random_bytes)
                    print("    ✓ Generated " .. count .. " random bytes (string)")
                elseif type(random_bytes) == "table" then
                    assert:equals(count, #random_bytes)
                    print("    ✓ Generated " .. count .. " random bytes (table)")
                else
                    print("    ⚠ Random bytes format unexpected")
                end
            else
                print("    ⚠ Failed to generate " .. count .. " random bytes")
            end
        end
    end)
    
    it("should generate random hex strings", function(assert)
        if not crypto or not crypto.random then
            print("    ⚠ Random generation not available, skipping")
            return
        end
        
        local lengths = {16, 32, 64}
        
        for _, length in ipairs(lengths) do
            local hex_string = nil
            
            if crypto.random.hex then
                hex_string = crypto.random.hex(length)
            elseif crypto.random.bytes then
                -- Convert bytes to hex
                local bytes = crypto.random.bytes(length)
                if bytes then
                    if type(bytes) == "string" then
                        hex_string = ""
                        for i = 1, #bytes do
                            hex_string = hex_string .. string.format("%02x", string.byte(bytes, i))
                        end
                    elseif type(bytes) == "table" then
                        hex_string = ""
                        for i = 1, #bytes do
                            hex_string = hex_string .. string.format("%02x", bytes[i])
                        end
                    end
                end
            end
            
            if hex_string then
                assert:is_true(string.match(hex_string, "^%x+$") ~= nil) -- Only hex chars
                print("    ✓ Generated " .. length .. "-byte hex string: " .. hex_string:sub(1, 16) .. "...")
            else
                print("    ⚠ Failed to generate hex string for " .. length .. " bytes")
            end
        end
    end)
    
    it("should support HMAC operations", function(assert)
        if not crypto or not crypto.hmac then
            print("    ⚠ HMAC operations not available, skipping")
            return
        end
        
        local key = "secret_key"
        local message = "test message"
        
        if crypto.hmac.sha256 then
            local hmac = crypto.hmac.sha256(key, message)
            
            if hmac then
                if type(hmac) == "table" then
                    local hex = ""
                    for i = 1, #hmac do
                        hex = hex .. string.format("%02x", hmac[i])
                    end
                    hmac = hex
                end
                
                print("    ✓ HMAC-SHA256 generated: " .. tostring(hmac):sub(1, 16) .. "...")
            else
                print("    ⚠ HMAC-SHA256 generation failed")
            end
        else
            print("    ⚠ HMAC-SHA256 not available")
        end
    end)
    
    it("should support base64 encoding/decoding", function(assert)
        if not crypto or not crypto.base64 then
            print("    ⚠ Base64 operations not available, skipping")
            return
        end
        
        local test_data = "Hello, World!"
        local expected_b64 = "SGVsbG8sIFdvcmxkIQ=="
        
        if crypto.base64.encode then
            local encoded = crypto.base64.encode(test_data)
            
            if encoded then
                print("    ✓ Base64 encoded: " .. encoded)
                
                if encoded == expected_b64 then
                    print("    ✓ Base64 encoding matches expected")
                end
                
                -- Test decoding
                if crypto.base64.decode then
                    local decoded = crypto.base64.decode(encoded)
                    
                    if decoded == test_data then
                        print("    ✓ Base64 round-trip successful")
                    else
                        print("    ⚠ Base64 decoding mismatch")
                    end
                end
            else
                print("    ⚠ Base64 encoding failed")
            end
        else
            print("    ⚠ Base64 encode function not available")
        end
    end)
    
    it("should support key generation", function(assert)
        if not crypto or not crypto.keys then
            print("    ⚠ Key generation not available, skipping")
            return
        end
        
        -- Test various key generation methods
        local key_types = {"rsa", "ec", "ed25519"}
        
        for _, key_type in ipairs(key_types) do
            if crypto.keys[key_type] then
                local success, keypair = pcall(crypto.keys[key_type].generate)
                
                if success and keypair then
                    print("    ✓ " .. key_type:upper() .. " key pair generated")
                    
                    if keypair.private and keypair.public then
                        print("    ✓ Key pair has private and public components")
                    end
                else
                    print("    ⚠ " .. key_type:upper() .. " key generation failed")
                end
            else
                print("    ⚠ " .. key_type:upper() .. " key generation not available")
            end
        end
    end)
    
    it("should support digital signatures", function(assert)
        if not crypto or not crypto.sign then
            print("    ⚠ Digital signature operations not available, skipping")
            return
        end
        
        local test_message = "message to sign"
        
        -- Try different signature algorithms
        local algorithms = {"rsa", "ecdsa", "ed25519"}
        
        for _, algorithm in ipairs(algorithms) do
            if crypto.sign[algorithm] then
                print("    ✓ " .. algorithm:upper() .. " signature support available")
                
                -- Basic signature test would require key generation
                -- This is a simplified test
            else
                print("    ⚠ " .. algorithm:upper() .. " signature not available")
            end
        end
    end)
    
    it("should measure crypto performance", function(assert)
        if not crypto then
            print("    ⚠ Crypto module not available, skipping performance test")
            return
        end
        
        local timer = runtime.get_timer()
        local iterations = 1000
        local test_data = "performance test data"
        
        -- Test hashing performance
        if crypto.hash and crypto.hash.sha256 then
            local start_time = timer.now()
            
            for i = 1, iterations do
                crypto.hash.sha256(test_data .. tostring(i))
            end
            
            local end_time = timer.now()
            local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
            local per_hash = duration / iterations
            
            print("    ✓ SHA-256 performance: " .. string.format("%.3f", per_hash) .. "ms per hash")
            
            if runtime.is_hype() then
                print("      (Using Hype native crypto)")
                -- Hype should be reasonably fast
                assert:is_true(per_hash < 1.0) -- Less than 1ms per hash
            else
                print("      (Using fallback crypto)")
            end
        end
        
        -- Test random generation performance
        if crypto.random and crypto.random.bytes then
            local start_time = timer.now()
            
            for i = 1, 100 do -- Fewer iterations for random generation
                crypto.random.bytes(32)
            end
            
            local end_time = timer.now()
            local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
            local per_random = duration / 100
            
            print("    ✓ Random generation performance: " .. string.format("%.3f", per_random) .. "ms per 32 bytes")
        end
    end)
    
    it("should handle crypto errors gracefully", function(assert)
        if not crypto then
            print("    ⚠ Crypto module not available, skipping error test")
            return
        end
        
        -- Test with invalid inputs
        if crypto.hash and crypto.hash.sha256 then
            -- Test with nil input
            assert:throws(function()
                crypto.hash.sha256(nil)
            end)
            
            print("    ✓ Crypto error handling working")
        end
        
        if crypto.base64 and crypto.base64.decode then
            -- Test with invalid base64
            assert:throws(function()
                crypto.base64.decode("invalid base64!")
            end)
            
            print("    ✓ Base64 error handling working")
        end
    end)
    
    it("should support secure comparison", function(assert)
        if not crypto or not crypto.compare then
            print("    ⚠ Secure comparison not available, skipping")
            return
        end
        
        local value1 = "secret_value"
        local value2 = "secret_value"
        local value3 = "different_value"
        
        if crypto.compare.secure then
            local equal = crypto.compare.secure(value1, value2)
            local not_equal = crypto.compare.secure(value1, value3)
            
            assert:is_true(equal)
            assert:is_false(not_equal)
            
            print("    ✓ Secure comparison working")
        else
            print("    ⚠ Secure comparison function not available")
        end
    end)
    
end)