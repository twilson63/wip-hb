#!/usr/bin/env lua

--[[
Test script for the JWK Wallet Management System
Demonstrates wallet loading, validation, and security features
]]--

-- Add src directory to Lua path
package.path = package.path .. ";./?.lua"

local wallet = require("src.crypto.wallet")
local file_security = require("src.utils.file_security")

-- Test configuration
local test_wallet_path = "/tmp/test_hbos_wallet.json"

-- Example RSA JWK for testing (4096-bit key)
local test_rsa_jwk = [[{
  "kty": "RSA",
  "alg": "RS256",
  "use": "sig",
  "kid": "test-rsa-key-1",
  "n": "xGN8dGgEG0RFJ_aLxAZKLkOgVKMLk4LzjJzJ_r8dKNq5L3x8JQD1Q2z5k9Jh3Y7L8M4_S2F9G3H6K1D8Q5N7A2R4T6V8X0B3C5E7F9H1I3J5K7L9M1N3O5P7Q9R1S3T5U7V9W1X3Y5Z7A9B1C3D5E7F9G1H3I5J7K9L1M3N5O7P9Q1R3S5T7U9V1W3X5Y7Z9A1B3C5D7E9F1G3H5I7J9K1L3M5N7O9P1Q3R5S7T9U1V3W5X7Y9Z1A3B5C7D9E1F3G5H7I9J1K3L5M7N9O1P3Q5R7S9T1U3V5W7X9Y1Z3A5B7C9D1E3F5G7H9I1J3K5L7M9N1O3P5Q7R9S1T3U5V7W9X1Y3Z5A7B9C1D3E5F7G9H1I3J5K7L9M1N3O5P7Q9R1S3T5U7V9W1X3Y5Z7A9B1C3D5E7F9G1H3I5J7K9L1M3N5O7P9Q1R3S5T7U9V1W3X5Y7Z9A1B3C5D7E9F1G3H5I7J9K1L3M5N7O9P1Q3R5S7T9U1V3W5X7Y9Z1A3B5C7D9E1F3G5H7I9J1K3L5M7N9O1P3Q5R7S9T1U3V5W7X9Y1Z3A5B7C9D1E3F5G7H9I1J3K5L7M9N1O3P5Q7R9S1T3U5V7W9X1Y3Z5A7B9C1D3E5F7G9H1I3J5K7L9M1N3O5P7Q9R1S3T5U7V9W1X3Y5Z7A9B1",
  "e": "AQAB",
  "d": "abc123_private_component_this_would_be_much_longer_in_real_key_def456",
  "p": "abc123_private_prime_factor_p_def456",
  "q": "abc123_private_prime_factor_q_def456",
  "dp": "abc123_private_exponent_dp_def456",
  "dq": "abc123_private_exponent_dq_def456",
  "qi": "abc123_private_coefficient_qi_def456",
  "key_ops": ["sign", "verify"]
}]]

-- Example ECDSA JWK for testing (P-256 curve)
local test_ec_jwk = [[{
  "kty": "EC",
  "alg": "ES256", 
  "use": "sig",
  "kid": "test-ec-key-1",
  "crv": "P-256",
  "x": "abc123_public_x_coordinate_def456",
  "y": "abc123_public_y_coordinate_def456", 
  "d": "abc123_private_key_component_def456",
  "key_ops": ["sign", "verify"]
}]]

-- Utility functions for testing
local function print_header(title)
    print("\n" .. string.rep("=", 60))
    print("  " .. title)
    print(string.rep("=", 60))
end

local function print_result(test_name, success, message)
    local status = success and "✓ PASS" or "✗ FAIL"
    print(string.format("%-40s %s", test_name, status))
    if message then
        print("  → " .. message)
    end
end

-- Create test wallet file
local function create_test_wallet(jwk_content, path)
    path = path or test_wallet_path
    
    local file, err = io.open(path, "w")
    if not file then
        return false, "Could not create test wallet: " .. (err or "unknown error")
    end
    
    file:write(jwk_content)
    file:close()
    
    -- Set secure permissions
    local success, perm_err = file_security.set_secure_permissions(path)
    if not success then
        return false, "Could not set secure permissions: " .. perm_err
    end
    
    return true
end

-- Test wallet creation and loading
local function test_wallet_loading()
    print_header("Wallet Loading Tests")
    
    -- Test 1: Load non-existent wallet
    local success, err = wallet.load_wallet("/non/existent/wallet.json")
    print_result("Load non-existent wallet", not success, err and err:sub(1, 50) .. "..." or "No error message")
    
    -- Test 2: Create and load RSA wallet
    local created, create_err = create_test_wallet(test_rsa_jwk, test_wallet_path)
    print_result("Create test RSA wallet", created, create_err)
    
    if created then
        success, err = wallet.load_wallet(test_wallet_path)
        print_result("Load RSA wallet", success, err)
        
        if success then
            local info = wallet.get_wallet_info()
            if info then
                print("  → Key type: " .. (info.key_type or "unknown"))
                print("  → Algorithm: " .. (info.algorithm or "unknown"))
                print("  → Key size: " .. (info.key_size or "unknown") .. " bits")
                print("  → Can sign: " .. (info.can_sign and "yes" or "no"))
                print("  → Fingerprint: " .. (info.fingerprint or "unknown"))
            end
        end
    end
    
    -- Test 3: Clear and load ECDSA wallet
    wallet.clear_wallet()
    created, create_err = create_test_wallet(test_ec_jwk, test_wallet_path)
    
    if created then
        success, err = wallet.load_wallet(test_wallet_path)
        print_result("Load ECDSA wallet", success, err)
        
        if success then
            local info = wallet.get_wallet_info()
            if info then
                print("  → Key type: " .. (info.key_type or "unknown"))
                print("  → Curve: " .. (info.curve or "unknown"))
                print("  → Algorithm: " .. (info.algorithm or "unknown"))
                print("  → Can sign: " .. (info.can_sign and "yes" or "no"))
            end
        end
    end
end

-- Test wallet validation
local function test_wallet_validation()
    print_header("Wallet Validation Tests")
    
    -- Test algorithm compatibility
    if wallet.is_wallet_loaded() then
        local compatible, err = wallet.validate_for_algorithm("ES256")
        print_result("Validate ES256 algorithm", compatible, err)
        
        compatible, err = wallet.validate_for_algorithm("RS256")
        print_result("Validate RS256 algorithm", not compatible, err)
        
        -- Test signing capability
        local can_sign, sign_err = wallet.can_sign()
        print_result("Check signing capability", can_sign, sign_err)
        
        -- Test recommended algorithm
        local rec_alg = wallet.get_recommended_algorithm()
        print_result("Get recommended algorithm", rec_alg ~= nil, "Recommended: " .. (rec_alg or "none"))
    end
end

-- Test security features
local function test_security_features()
    print_header("Security Feature Tests")
    
    -- Test file permission validation
    local perms_ok, perms_msg = file_security.check_file_permissions(test_wallet_path)
    print_result("File permission check", perms_ok, perms_msg)
    
    -- Test wallet info sanitization
    local info = wallet.get_wallet_info()
    if info then
        local has_sensitive = false
        for k, v in pairs(info) do
            if type(v) == "string" and (#v > 50 or v:match("[a-zA-Z0-9+/=]{20,}")) then
                has_sensitive = true
                break
            end
        end
        print_result("Wallet info sanitization", not has_sensitive, "No sensitive data in metadata")
    end
    
    -- Test public key extraction
    local public_jwk = wallet.get_public_jwk()
    if public_jwk then
        local has_private = public_jwk.d or public_jwk.p or public_jwk.q
        print_result("Public key extraction", not has_private, "Private components removed")
    end
end

-- Test error handling
local function test_error_handling()
    print_header("Error Handling Tests")
    
    -- Test invalid JSON
    local invalid_json = '{"kty": "RSA", "invalid": json}'
    local created = create_test_wallet(invalid_json, test_wallet_path .. "_invalid")
    
    if created then
        wallet.clear_wallet()
        local success, err = wallet.load_wallet(test_wallet_path .. "_invalid")
        print_result("Handle invalid JSON", not success, err and err:sub(1, 50) .. "..." or "No error")
    end
    
    -- Test missing required fields
    local incomplete_jwk = '{"kty": "RSA", "n": "incomplete"}'
    created = create_test_wallet(incomplete_jwk, test_wallet_path .. "_incomplete")
    
    if created then
        wallet.clear_wallet()
        local success, err = wallet.load_wallet(test_wallet_path .. "_incomplete")
        print_result("Handle incomplete JWK", not success, err and err:sub(1, 50) .. "..." or "No error")
    end
    
    -- Test unsupported key type
    local unsupported_jwk = '{"kty": "oct", "k": "secret_key_value"}'
    created = create_test_wallet(unsupported_jwk, test_wallet_path .. "_unsupported")
    
    if created then
        wallet.clear_wallet()
        local success, err = wallet.load_wallet(test_wallet_path .. "_unsupported")
        print_result("Handle unsupported key type", not success, err and err:sub(1, 50) .. "..." or "No error")
    end
end

-- Test wallet creation instructions
local function test_instructions()
    print_header("Wallet Creation Instructions")
    
    local instructions = wallet.get_wallet_creation_instructions()
    local has_instructions = instructions and #instructions > 100
    print_result("Get creation instructions", has_instructions, "Instructions available")
    
    if has_instructions then
        print("\nFirst 200 characters of instructions:")
        print("  " .. instructions:sub(1, 200) .. "...")
    end
end

-- Cleanup function
local function cleanup_test_files()
    print_header("Cleanup")
    
    local files_to_remove = {
        test_wallet_path,
        test_wallet_path .. "_invalid",
        test_wallet_path .. "_incomplete", 
        test_wallet_path .. "_unsupported"
    }
    
    for _, file_path in ipairs(files_to_remove) do
        if file_security.file_exists(file_path) then
            local removed = file_security.secure_delete_file(file_path)
            print_result("Remove " .. file_path, removed, removed and "Deleted" or "Failed to delete")
        end
    end
    
    -- Clear wallet from memory
    wallet.clear_wallet()
    print_result("Clear wallet from memory", true, "Memory cleared")
end

-- Main test execution
local function run_tests()
    print_header("Hyperbeam AO CLI - JWK Wallet Management System Test")
    print("Testing wallet loading, validation, and security features...")
    
    -- Run all test suites
    test_wallet_loading()
    test_wallet_validation()
    test_security_features()
    test_error_handling()
    test_instructions()
    cleanup_test_files()
    
    print_header("Test Completion")
    print("All tests completed. Check results above for any failures.")
    print("\nTo use the wallet system in your application:")
    print("  local wallet = require('src.crypto.wallet')")
    print("  local success, err = wallet.load_wallet('~/hbos.json')")
    print("  if success then")
    print("    local jwk = wallet.get_jwk()")
    print("    -- Use jwk for signing operations")
    print("  end")
end

-- Execute tests
run_tests()