--[[
Unit Tests for Wallet Manager
Tests for JWK wallet loading, creation, and security
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local WalletManager = require('src.wallet.manager')

local suite = TestFramework.suite("Wallet Manager")

describe("Wallet Creation", function()
    local fs_mock, wallet_manager
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        wallet_manager = WalletManager.new({
            default_path = "/test/wallet.json"
        })
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should create new wallet manager", function()
        assert.is_not_nil(wallet_manager)
        assert.is_function(wallet_manager.load)
        assert.is_function(wallet_manager.create)
        assert.is_function(wallet_manager.save)
    end)
    
    it("should have correct default path", function()
        local default_manager = WalletManager.new()
        
        -- Should have reasonable default path
        assert.matches(default_manager.default_path, "%.hbos/wallet%.json$")
    end)
end)

describe("Wallet Loading", function()
    local fs_mock, wallet_manager
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        wallet_manager = WalletManager.new({
            default_path = "/test/wallet.json"
        })
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should load valid JWK wallet", function()
        local valid_wallet = test.fixtures.valid_wallet
        fs_mock.create_file("/test/wallet.json", 
            require('utils.json').encode(valid_wallet))
        
        local success, wallet_or_error = wallet_manager:load("/test/wallet.json")
        
        assert.is_true(success)
        assert.is_table(wallet_or_error)
        assert.equal(wallet_or_error.kty, "RSA")
        assert.is_not_nil(wallet_or_error.n)
        assert.is_not_nil(wallet_or_error.d)
    end)
    
    it("should reject invalid JWK wallet", function()
        local invalid_wallet = test.fixtures.invalid_wallet
        fs_mock.create_file("/test/invalid.json",
            require('utils.json').encode(invalid_wallet))
        
        local success, error_msg = wallet_manager:load("/test/invalid.json")
        
        assert.is_false(success)
        assert.is_string(error_msg)
        assert.contains(error_msg, "Invalid JWK")
    end)
    
    it("should handle missing wallet file", function()
        local success, error_msg = wallet_manager:load("/nonexistent/wallet.json")
        
        assert.is_false(success)
        assert.contains(error_msg, "Failed to open wallet file")
    end)
    
    it("should handle empty wallet file", function()
        fs_mock.create_file("/test/empty.json", "")
        
        local success, error_msg = wallet_manager:load("/test/empty.json")
        
        assert.is_false(success)
        assert.contains(error_msg, "Wallet file is empty")
    end)
    
    it("should handle malformed JSON", function()
        fs_mock.create_file("/test/malformed.json", "{invalid json content")
        
        local success, error_msg = wallet_manager:load("/test/malformed.json")
        
        assert.is_false(success)
        assert.contains(error_msg, "Invalid JSON")
    end)
    
    it("should expand home directory path", function()
        -- Mock home directory
        local original_getenv = os.getenv
        os.getenv = function(name)
            if name == "HOME" then
                return "/home/user"
            end
            return original_getenv(name)
        end
        
        fs_mock.create_file("/home/user/.hbos/wallet.json",
            require('utils.json').encode(test.fixtures.valid_wallet))
        
        local success, wallet = wallet_manager:load("~/.hbos/wallet.json")
        
        os.getenv = original_getenv
        
        assert.is_true(success)
        assert.is_table(wallet)
    end)
end)

describe("Wallet Creation", function()
    local fs_mock, wallet_manager, crypto_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        crypto_mock = mock.mock_crypto()
        wallet_manager = WalletManager.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should create new RSA wallet", function()
        local wallet = wallet_manager:create("RSA", {key_size = 2048})
        
        assert.is_table(wallet)
        assert.equal(wallet.kty, "RSA")
        assert.is_not_nil(wallet.n)
        assert.is_not_nil(wallet.e)
        assert.is_not_nil(wallet.d)
        assert.is_not_nil(wallet.p)
        assert.is_not_nil(wallet.q)
    end)
    
    it("should validate created wallet", function()
        local wallet = wallet_manager:create("RSA")
        
        local is_valid, error = wallet_manager:validate_jwk(wallet)
        
        assert.is_true(is_valid)
        assert.is_nil(error)
    end)
    
    it("should support different key sizes", function()
        local wallet_2048 = wallet_manager:create("RSA", {key_size = 2048})
        local wallet_4096 = wallet_manager:create("RSA", {key_size = 4096})
        
        assert.is_table(wallet_2048)
        assert.is_table(wallet_4096)
        -- Key sizes should be reflected in the key material
        assert.not_equal(wallet_2048.n, wallet_4096.n)
    end)
end)

describe("Wallet Saving", function()
    local fs_mock, wallet_manager
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        wallet_manager = WalletManager.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should save wallet to file", function()
        local wallet = test.fixtures.valid_wallet
        
        local success, error = wallet_manager:save(wallet, "/test/saved_wallet.json")
        
        assert.is_true(success)
        assert.is_nil(error)
        assert.is_true(fs_mock.file_exists("/test/saved_wallet.json"))
    end)
    
    it("should format JSON properly", function()
        local wallet = test.fixtures.valid_wallet
        
        wallet_manager:save(wallet, "/test/formatted_wallet.json")
        
        local content = fs_mock.files["/test/formatted_wallet.json"].content
        
        assert.is_string(content)
        assert.is_true(test.is_valid_json(content))
        
        local parsed = require('utils.json').decode(content)
        assert.deep_equal(parsed, wallet)
    end)
    
    it("should create directory if needed", function()
        local wallet = test.fixtures.valid_wallet
        
        local success = wallet_manager:save(wallet, "/new/directory/wallet.json")
        
        assert.is_true(success)
        assert.is_true(fs_mock.file_exists("/new/directory/wallet.json"))
    end)
    
    it("should handle write permissions", function()
        fs_mock.create_file("/readonly/wallet.json", "")
        fs_mock.files["/readonly/wallet.json"].writable = false
        
        local success, error = wallet_manager:save(
            test.fixtures.valid_wallet, 
            "/readonly/wallet.json"
        )
        
        assert.is_false(success)
        assert.contains(error, "Permission")
    end)
end)

describe("Wallet Validation", function()
    local wallet_manager
    
    setup(function()
        wallet_manager = WalletManager.new()
    end)
    
    it("should validate complete RSA JWK", function()
        local wallet = test.fixtures.valid_wallet
        
        local is_valid, error = wallet_manager:validate_jwk(wallet)
        
        assert.is_true(is_valid)
        assert.is_nil(error)
    end)
    
    it("should reject JWK with missing required fields", function()
        local incomplete_wallet = {
            kty = "RSA",
            n = "test_n_value"
            -- Missing other required fields
        }
        
        local is_valid, error = wallet_manager:validate_jwk(incomplete_wallet)
        
        assert.is_false(is_valid)
        assert.is_string(error)
        assert.contains(error, "Missing required")
    end)
    
    it("should reject unsupported key types", function()
        local unsupported_wallet = {
            kty = "EC",  -- Elliptic Curve not supported
            crv = "P-256"
        }
        
        local is_valid, error = wallet_manager:validate_jwk(unsupported_wallet)
        
        assert.is_false(is_valid)
        assert.contains(error, "Unsupported key type")
    end)
    
    it("should validate key format", function()
        local malformed_wallet = test.deep_copy(test.fixtures.valid_wallet)
        malformed_wallet.n = "invalid_base64_!"  -- Invalid base64
        
        local is_valid, error = wallet_manager:validate_jwk(malformed_wallet)
        
        assert.is_false(is_valid)
        assert.contains(error, "Invalid base64")
    end)
    
    it("should check key consistency", function()
        local inconsistent_wallet = test.deep_copy(test.fixtures.valid_wallet)
        inconsistent_wallet.p = "wrong_p_value"
        
        local is_valid, error = wallet_manager:validate_jwk(inconsistent_wallet)
        
        assert.is_false(is_valid)
        assert.contains(error, "Key consistency")
    end)
end)

describe("Wallet Operations", function()
    local wallet_manager, crypto_mock
    
    setup(function()
        crypto_mock = mock.mock_crypto()
        wallet_manager = WalletManager.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should get public key from wallet", function()
        local wallet = test.fixtures.valid_wallet
        
        local public_key = wallet_manager:get_public_key(wallet)
        
        assert.is_table(public_key)
        assert.equal(public_key.kty, "RSA")
        assert.equal(public_key.n, wallet.n)
        assert.equal(public_key.e, wallet.e)
        assert.is_nil(public_key.d)  -- Private key should be excluded
    end)
    
    it("should get wallet fingerprint", function()
        local wallet = test.fixtures.valid_wallet
        
        local fingerprint = wallet_manager:get_fingerprint(wallet)
        
        assert.is_string(fingerprint)
        assert.greater_than(#fingerprint, 0)
        
        -- Same wallet should produce same fingerprint
        local fingerprint2 = wallet_manager:get_fingerprint(wallet)
        assert.equal(fingerprint, fingerprint2)
    end)
    
    it("should get wallet address", function()
        local wallet = test.fixtures.valid_wallet
        
        local address = wallet_manager:get_address(wallet)
        
        assert.is_string(address)
        assert.greater_than(#address, 40)  -- Should be long enough for crypto address
        assert.matches(address, "^[A-Za-z0-9_-]+$")  -- Base64url format
    end)
    
    it("should sign data with wallet", function()
        local wallet = test.fixtures.valid_wallet
        local data = "Hello, Arweave!"
        
        local signature = wallet_manager:sign(wallet, data)
        
        assert.is_string(signature)
        assert.greater_than(#signature, 0)
        
        -- Mock verification
        local is_valid = crypto_mock.verify_signature(data, signature, wallet)
        assert.is_true(is_valid)
    end)
    
    it("should verify signatures", function()
        local wallet = test.fixtures.valid_wallet
        local data = "Test message for verification"
        local signature = wallet_manager:sign(wallet, data)
        
        local is_valid = wallet_manager:verify(wallet, data, signature)
        
        assert.is_true(is_valid)
    end)
    
    it("should reject invalid signatures", function()
        local wallet = test.fixtures.valid_wallet
        local data = "Original message"
        local signature = wallet_manager:sign(wallet, data)
        
        local is_valid = wallet_manager:verify(wallet, "Modified message", signature)
        
        assert.is_false(is_valid)
    end)
end)

describe("Wallet Security", function()
    local wallet_manager, fs_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        wallet_manager = WalletManager.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should set secure file permissions", function()
        local wallet = test.fixtures.valid_wallet
        
        wallet_manager:save(wallet, "/secure/wallet.json")
        
        -- Check that file permissions are set correctly
        local file_info = fs_mock.files["/secure/wallet.json"]
        assert.is_not_nil(file_info.permissions)
        -- Should be owner read/write only (600)
        assert.equal(file_info.permissions, "600")
    end)
    
    it("should warn about unsafe permissions", function()
        fs_mock.create_file("/unsafe/wallet.json", "{}")
        fs_mock.files["/unsafe/wallet.json"].permissions = "644"  -- World readable
        
        local captured_warnings = {}
        local original_warn = print  -- Capture warnings
        print = function(msg)
            if msg:match("WARNING") then
                table.insert(captured_warnings, msg)
            end
        end
        
        wallet_manager:load("/unsafe/wallet.json")
        
        print = original_warn
        
        assert.greater_than(#captured_warnings, 0)
        assert.contains(captured_warnings[1], "unsafe permissions")
    end)
    
    it("should clear sensitive data from memory", function()
        local wallet = test.fixtures.valid_wallet
        
        wallet_manager:load_memory(wallet)
        
        assert.is_not_nil(wallet_manager.current_wallet)
        
        wallet_manager:clear_memory()
        
        assert.is_nil(wallet_manager.current_wallet)
    end)
    
    it("should handle backup and recovery", function()
        local wallet = test.fixtures.valid_wallet
        
        -- Create backup
        local backup_data = wallet_manager:create_backup(wallet, "test_passphrase")
        
        assert.is_string(backup_data)
        assert.not_contains(backup_data, wallet.d)  -- Private key should be encrypted
        
        -- Restore from backup
        local restored_wallet = wallet_manager:restore_backup(backup_data, "test_passphrase")
        
        assert.deep_equal(restored_wallet, wallet)
    end)
    
    it("should reject wrong passphrase for backup", function()
        local wallet = test.fixtures.valid_wallet
        local backup_data = wallet_manager:create_backup(wallet, "correct_passphrase")
        
        assert.throws(function()
            wallet_manager:restore_backup(backup_data, "wrong_passphrase")
        end, "Invalid passphrase")
    end)
end)

return suite