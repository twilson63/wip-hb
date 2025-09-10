--[[
Security Tests for Wallet System
Tests for wallet security, cryptographic operations, and data protection
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local WalletManager = require('src.wallet.manager')

local suite = TestFramework.suite("Wallet Security")

describe("Wallet File Security", function()
    local fs_mock, wallet_manager
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        wallet_manager = WalletManager.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should set secure file permissions on wallet creation", function()
        local wallet = test.fixtures.valid_wallet
        
        local success = wallet_manager:save(wallet, "/secure/new-wallet.json")
        
        assert.is_true(success)
        
        local file_info = fs_mock.files["/secure/new-wallet.json"]
        assert.equal(file_info.permissions, "600")  -- Owner read/write only
    end)
    
    it("should detect and warn about unsafe permissions", function()
        local captured_warnings = {}
        local original_print = print
        print = function(msg)
            if msg:match("WARNING") or msg:match("SECURITY") then
                table.insert(captured_warnings, msg)
            end
        end
        
        -- Create wallet with unsafe permissions
        fs_mock.create_file("/unsafe/wallet.json", 
            require('utils.json').encode(test.fixtures.valid_wallet))
        fs_mock.files["/unsafe/wallet.json"].permissions = "644"  -- World readable
        
        wallet_manager:load("/unsafe/wallet.json")
        
        print = original_print
        
        assert.greater_than(#captured_warnings, 0)
        assert.contains(captured_warnings[1], "unsafe")
    end)
    
    it("should validate wallet file integrity", function()
        local wallet = test.fixtures.valid_wallet
        local wallet_json = require('utils.json').encode(wallet)
        
        -- Create wallet file
        fs_mock.create_file("/integrity/wallet.json", wallet_json)
        
        -- Tamper with file content
        local tampered_content = wallet_json:gsub('"kty":"RSA"', '"kty":"TAMPERED"')
        fs_mock.files["/integrity/wallet.json"].content = tampered_content
        
        local success, error = wallet_manager:load("/integrity/wallet.json")
        
        assert.is_false(success)
        assert.contains(error, "Invalid")
    end)
    
    it("should detect missing critical wallet components", function()
        local incomplete_wallet = {
            kty = "RSA",
            n = "valid_n_component",
            e = "AQAB"
            -- Missing private key components
        }
        
        fs_mock.create_file("/incomplete/wallet.json",
            require('utils.json').encode(incomplete_wallet))
        
        local success, error = wallet_manager:load("/incomplete/wallet.json")
        
        assert.is_false(success)
        assert.contains(error, "Missing required")
    end)
end)

describe("Cryptographic Security", function()
    local wallet_manager, crypto_mock
    
    setup(function()
        crypto_mock = mock.mock_crypto()
        wallet_manager = WalletManager.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should generate cryptographically secure wallets", function()
        local wallet1 = wallet_manager:create("RSA")
        local wallet2 = wallet_manager:create("RSA")
        
        -- Wallets should be unique
        assert.not_equal(wallet1.n, wallet2.n)
        assert.not_equal(wallet1.d, wallet2.d)
        assert.not_equal(wallet1.p, wallet2.p)
        assert.not_equal(wallet1.q, wallet2.q)
        
        -- Should have proper RSA key structure
        assert.equal(wallet1.kty, "RSA")
        assert.equal(wallet1.e, "AQAB")  -- Standard RSA exponent
        
        -- Validate key consistency
        local valid1, error1 = wallet_manager:validate_jwk(wallet1)
        local valid2, error2 = wallet_manager:validate_jwk(wallet2)
        
        assert.is_true(valid1, error1)
        assert.is_true(valid2, error2)
    end)
    
    it("should produce verifiable signatures", function()
        local wallet = test.fixtures.valid_wallet
        local message = "Critical security test message"
        
        local signature = wallet_manager:sign(wallet, message)
        
        assert.is_string(signature)
        assert.greater_than(#signature, 0)
        
        -- Signature should verify correctly
        local is_valid = wallet_manager:verify(wallet, message, signature)
        assert.is_true(is_valid)
        
        -- Modified message should fail verification
        local is_invalid = wallet_manager:verify(wallet, message .. "tampered", signature)
        assert.is_false(is_invalid)
    end)
    
    it("should reject signatures from wrong keys", function()
        local wallet1 = test.fixtures.valid_wallet
        local wallet2 = test.generate_test_wallet()
        
        local message = "Cross-key verification test"
        local signature = wallet_manager:sign(wallet1, message)
        
        -- Signature from wallet1 should not verify with wallet2
        local is_valid = wallet_manager:verify(wallet2, message, signature)
        assert.is_false(is_valid)
    end)
    
    it("should handle malformed signatures gracefully", function()
        local wallet = test.fixtures.valid_wallet
        local message = "Malformed signature test"
        
        local malformed_signatures = {
            "",                    -- Empty
            "invalid_base64_!@#",  -- Invalid base64
            "dGVzdA==",           -- Valid base64 but wrong signature
            string.rep("A", 1000) -- Too long
        }
        
        for _, bad_sig in ipairs(malformed_signatures) do
            local is_valid = wallet_manager:verify(wallet, message, bad_sig)
            assert.is_false(is_valid, "Should reject malformed signature: " .. bad_sig)
        end
    end)
end)

describe("Memory Security", function()
    local wallet_manager
    
    setup(function()
        wallet_manager = WalletManager.new()
    end)
    
    it("should clear sensitive data from memory", function()
        local wallet = test.fixtures.valid_wallet
        
        -- Load wallet into memory
        wallet_manager:load_memory(wallet)
        assert.is_not_nil(wallet_manager.current_wallet)
        
        -- Clear sensitive data
        wallet_manager:clear_memory()
        
        -- Wallet should be cleared
        assert.is_nil(wallet_manager.current_wallet)
    end)
    
    it("should not expose private keys in error messages", function()
        local wallet = test.fixtures.valid_wallet
        local private_key = wallet.d
        
        -- Trigger an error that might expose the private key
        local success, error_msg = pcall(function()
            wallet_manager:sign(nil, "test message")
        end)
        
        assert.is_false(success)
        assert.is_string(error_msg)
        
        -- Error message should not contain private key
        assert.not_contains(error_msg, private_key)
    end)
    
    it("should handle memory pressure gracefully", function()
        -- Create many wallets to simulate memory pressure
        local wallets = {}
        
        for i = 1, 100 do
            local wallet = wallet_manager:create("RSA")
            table.insert(wallets, wallet)
        end
        
        -- Force garbage collection
        collectgarbage("collect")
        
        -- Should still be able to create new wallets
        local final_wallet = wallet_manager:create("RSA")
        assert.is_not_nil(final_wallet)
        assert.equal(final_wallet.kty, "RSA")
    end)
end)

describe("Input Validation Security", function()
    local wallet_manager
    
    setup(function()
        wallet_manager = WalletManager.new()
    end)
    
    it("should validate wallet JSON structure", function()
        local malicious_inputs = {
            {}, -- Empty object
            {kty = "XSS<script>alert('hack')</script>"}, -- XSS attempt
            {kty = "RSA", n = string.rep("A", 100000)}, -- Extremely long values
            {kty = "RSA", malicious_field = "../../etc/passwd"}, -- Path traversal
            string.rep("{", 10000), -- JSON bomb attempt
        }
        
        for _, malicious in ipairs(malicious_inputs) do
            local is_valid, error = wallet_manager:validate_jwk(malicious)
            assert.is_false(is_valid, "Should reject malicious input: " .. tostring(malicious))
        end
    end)
    
    it("should sanitize file paths", function()
        local dangerous_paths = {
            "../../etc/passwd",
            "/etc/shadow",
            "wallet.json/../../../home/user/.ssh/id_rsa",
            "C:\\Windows\\System32\\config\\SAM",
            "/dev/null",
            "/proc/self/environ"
        }
        
        for _, path in ipairs(dangerous_paths) do
            local success, error = wallet_manager:load(path)
            
            -- Should either sanitize the path or fail safely
            assert.is_false(success)
            assert.is_string(error)
            assert.not_contains(error, "Permission denied")  -- Shouldn't reach filesystem
        end
    end)
    
    it("should validate message content for signing", function()
        local wallet = test.fixtures.valid_wallet
        
        local dangerous_messages = {
            string.rep("A", 1000000), -- Very long message
            "\x00\x01\x02\x03",      -- Binary data
            "",                       -- Empty message
        }
        
        for _, message in ipairs(dangerous_messages) do
            -- Should handle dangerous messages gracefully
            local success, result = pcall(function()
                return wallet_manager:sign(wallet, message)
            end)
            
            -- Should either succeed or fail gracefully
            if not success then
                assert.is_string(result)  -- Error message should be string
                assert.not_contains(result, wallet.d)  -- No key exposure
            end
        end
    end)
end)

describe("Access Control Security", function()
    local fs_mock, wallet_manager
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        wallet_manager = WalletManager.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should respect file system permissions", function()
        -- Create wallet with restricted permissions
        fs_mock.create_file("/restricted/wallet.json",
            require('utils.json').encode(test.fixtures.valid_wallet))
        fs_mock.files["/restricted/wallet.json"].readable = false
        
        local success, error = wallet_manager:load("/restricted/wallet.json")
        
        assert.is_false(success)
        assert.contains(error, "Permission")
    end)
    
    it("should prevent unauthorized wallet modifications", function()
        -- Create read-only wallet
        fs_mock.create_file("/readonly/wallet.json",
            require('utils.json').encode(test.fixtures.valid_wallet))
        fs_mock.files["/readonly/wallet.json"].writable = false
        
        local new_wallet = test.generate_test_wallet()
        local success, error = wallet_manager:save(new_wallet, "/readonly/wallet.json")
        
        assert.is_false(success)
        assert.contains(error, "Permission")
    end)
    
    it("should validate wallet ownership", function()
        local wallet = test.fixtures.valid_wallet
        
        -- Compute expected address
        local expected_address = wallet_manager:get_address(wallet)
        
        -- Verify wallet owns expected address
        local owns_address = wallet_manager:owns_address(wallet, expected_address)
        assert.is_true(owns_address)
        
        -- Verify wallet doesn't own different address
        local different_address = "different_" .. expected_address
        local owns_different = wallet_manager:owns_address(wallet, different_address)
        assert.is_false(owns_different)
    end)
end)

describe("Cryptographic Standards Compliance", function()
    local wallet_manager
    
    setup(function()
        wallet_manager = WalletManager.new()
    end)
    
    it("should comply with RSA key generation standards", function()
        local wallet = wallet_manager:create("RSA", {key_size = 2048})
        
        -- Verify RSA structure
        assert.equal(wallet.kty, "RSA")
        assert.equal(wallet.e, "AQAB")  -- Standard public exponent (65537)
        
        -- Verify key components are present
        local required_components = {"n", "e", "d", "p", "q", "dp", "dq", "qi"}
        for _, component in ipairs(required_components) do
            assert.is_not_nil(wallet[component], "Missing RSA component: " .. component)
            assert.greater_than(#wallet[component], 0, "Empty RSA component: " .. component)
        end
    end)
    
    it("should use secure random number generation", function()
        local wallets = {}
        
        -- Generate multiple wallets
        for i = 1, 10 do
            local wallet = wallet_manager:create("RSA")
            table.insert(wallets, wallet)
        end
        
        -- Verify uniqueness (probability of collision should be negligible)
        for i = 1, #wallets do
            for j = i + 1, #wallets do
                assert.not_equal(wallets[i].n, wallets[j].n, "Non-unique wallet detected")
                assert.not_equal(wallets[i].d, wallets[j].d, "Non-unique private key detected")
            end
        end
    end)
    
    it("should implement proper signature padding", function()
        local wallet = test.fixtures.valid_wallet
        local message = "Signature padding test"
        
        local signature1 = wallet_manager:sign(wallet, message)
        local signature2 = wallet_manager:sign(wallet, message)
        
        -- With proper padding, same message should produce different signatures
        -- (unless deterministic signing is used)
        assert.is_string(signature1)
        assert.is_string(signature2)
        
        -- Both signatures should verify
        assert.is_true(wallet_manager:verify(wallet, message, signature1))
        assert.is_true(wallet_manager:verify(wallet, message, signature2))
    end)
end)

describe("Side-Channel Attack Protection", function()
    local wallet_manager
    
    setup(function()
        wallet_manager = WalletManager.new()
    end)
    
    it("should implement constant-time operations where possible", function()
        local wallet = test.fixtures.valid_wallet
        local message = "Timing attack test message"
        
        local timings = {}
        
        -- Measure signature timing
        for i = 1, 50 do
            local start_time = os.clock()
            wallet_manager:sign(wallet, message .. i)  -- Slightly different messages
            local end_time = os.clock()
            table.insert(timings, end_time - start_time)
        end
        
        -- Calculate timing variance
        local sum = 0
        for _, time in ipairs(timings) do
            sum = sum + time
        end
        local mean = sum / #timings
        
        local variance_sum = 0
        for _, time in ipairs(timings) do
            variance_sum = variance_sum + (time - mean) ^ 2
        end
        local variance = variance_sum / #timings
        local std_dev = math.sqrt(variance)
        
        -- Standard deviation should be relatively small
        local coefficient_of_variation = std_dev / mean
        assert.less_than(coefficient_of_variation, 0.5, "High timing variance detected")
        
        print(string.format("Timing analysis - Mean: %.4fms, StdDev: %.4fms, CV: %.3f", 
            mean * 1000, std_dev * 1000, coefficient_of_variation))
    end)
    
    it("should not leak information through error messages", function()
        local wallet = test.fixtures.valid_wallet
        local message = "Error message test"
        
        -- Test various invalid signatures
        local invalid_signatures = {
            "short", 
            string.rep("A", 100), 
            "invalid_base64_!",
            ""
        }
        
        local error_messages = {}
        for _, sig in ipairs(invalid_signatures) do
            local success, error = pcall(function()
                wallet_manager:verify(wallet, message, sig)
            end)
            
            if not success then
                table.insert(error_messages, error)
            end
        end
        
        -- Error messages should not reveal key information
        for _, msg in ipairs(error_messages) do
            assert.not_contains(msg, wallet.d)
            assert.not_contains(msg, wallet.p)
            assert.not_contains(msg, wallet.q)
        end
    end)
end)

return suite