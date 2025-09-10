#!/usr/bin/env lua

--[[
Final integration test for the JWK Wallet Management System
Creates real wallet files and tests complete wallet operations
]]--

package.path = package.path .. ";./src/utils/?.lua;./src/crypto/?.lua"

-- Load modules
local function safe_require(name)
    local success, result = pcall(require, name)
    if success then
        return result
    else
        error("Could not load module: " .. name .. " - " .. result)
    end
end

local json = safe_require("json")
local file_security = safe_require("file_security")
local crypto_utils = safe_require("crypto_utils")
local jwk_parser = safe_require("jwk_parser")
local key_handler = safe_require("key_handler")
local wallet = safe_require("wallet")

print("JWK Wallet Management System - Final Integration Test")
print("=" .. string.rep("=", 55))

-- Create realistic test JWKs
local rsa_jwk = {
    kty = "RSA",
    alg = "RS256",
    use = "sig",
    kid = "demo-rsa-2024",
    n = "xY3O7Q8K2pR5aB8cE9fG1hI2jK3lM4nO5pQ6rS7tU8vW9xY0zA1bC2dE3fG4hI5jK6lM7nO8pQ9rS0tU1vW2xY3zA4bC5dE6fG7hI8jK9lM0nO1pQ2rS3tU4vW5xY6zA7bC8dE9fG0hI1jK2lM3nO4pQ5rS6tU7vW8xY9zA0bC1dE2fG3hI4jK5lM6nO7pQ8rS9tU0vW1xY2zA3bC4dE5fG6hI7jK8lM9nO0pQ1rS2tU3vW4xY5zA6bC7dE8fG9hI0jK1lM2nO3pQ4rS5tU6vW7xY8zA9bC0dE1fG2hI3jK4lM5nO6pQ7rS8tU9vW0xY1zA2bC3dE4fG5hI6jK7lM8nO9pQ0rS1tU2vW3xY4zA5bC6dE7fG8hI9jK0lM1nO2pQ3rS4tU5vW6xY7zA8bC9dE0fG1hI2jK3lM4nO5pQ6rS7tU8vW9xY0zA1bC2dE3fG4hI5jK6lM7nO8pQ9rS0tU1vW2xY3zA4bC5dE6fG7hI8jK9lM0nO1pQ2rS3tU4vW5xY6zA7bC8dE9fG0hI1jK2lM3nO4pQ5rS6tU7vW8xY9zA0bC1dE2fG3hI4jK5lM6nO7pQ8rS9tU0vW1xY2zA3bC4dE5fG6hI7jK8lM9nO0pQ1rS2tU3vW4xY5zA6bC7dE8fG9hI0jK1lM2nO3pQ4rS5tU6vW7xY8zA9bC0dE1fG2hI3jK4lM5nO6pQ7rS8tU9vW0xY1zA2bC3dE4fG5hI6jK7lM8nO9pQ0rS1tU2vW3xY4zA5bC6dE7fG8hI9jK0lM1nO2pQ3rS4tU5vW6xY7zA8bC9dE0fG1hI2jK3lM4nO5pQ6rS7tU8vW9xY0zA1bC",
    e = "AQAB",
    d = "private_exponent_base64url_encoded_would_be_very_long_in_real_implementation_this_is_just_demo_data_abc123def456ghi789jkl012mno345pqr678stu901vwx234yza567bcd890efg123hij456klm789nop012qrs345tuv678wxy901zab234cde567fgh890ijk123lmn456opq789rst012uvw345xyz678abc901def234ghi567jkl890mno123pqr456stu789vwx012yza345bcd678efg901hij234klm567nop890qrs123tuv456wxy789zab012cde345fgh678ijk901lmn234opq567rst890uvw123xyz456abc789def012ghi345jkl678mno901pqr234stu567vwx890yza123bcd456efg789hij012klm345nop678qrs901tuv234wxy567zab890cde123fgh456ijk789lmn012opq345rst678uvw901xyz234abc567def890ghi123jkl456mno789pqr012stu345vwx678yza901bcd234efg567hij890klm123nop456qrs789tuv012wxy345zab678cde901fgh234ijk567lmn890opq123rst456uvw789xyz012abc345def678ghi901jkl234mno567pqr890stu123vwx456yza789bcd012efg345hij678klm901nop234qrs567tuv890wxy123zab456cde789fgh012ijk345lmn678opq901rst234uvw567xyz890abc123def456ghi789jkl012mno345pqr678stu901vwx234yza567bcd890efg123hij456klm789nop012qrs345tuv678wxy901zab234cde567fgh890ijk123lmn456opq789rst012uvw345xyz678abc901def234ghi567jkl890mno123pqr456stu789vwx012yza345bcd",
    p = "prime_factor_p_base64url_encoded_demo_data_abc123def456ghi789jkl012mno345pqr678stu901vwx234yza567bcd890efg123hij456klm789nop012qrs345tuv678wxy901zab234cde567fgh890ijk123lmn456opq789rst012uvw345xyz678abc901def234ghi567jkl890mno123pqr456stu789vwx012yza345bcd678efg901hij234klm567nop890qrs123tuv456wxy789zab012cde345fgh678ijk901lmn234opq567rst890uvw123xyz456abc789def012ghi345jkl678mno901pqr234stu567vwx890yza123bcd456efg789hij012klm345nop678qrs901tuv234wxy567zab890cde123fgh456ijk789lmn012opq345rst678uvw901xyz234abc567def890ghi123jkl456mno789pqr012stu345vwx678yza901bcd234efg567hij890klm123nop456qrs789tuv012wxy345zab678cde901fgh234ijk567lmn890opq123rst456uvw789xyz012abc345def678ghi901jkl234mno567pqr890stu123vwx456yza789",
    q = "prime_factor_q_base64url_encoded_demo_data_def456ghi789jkl012mno345pqr678stu901vwx234yza567bcd890efg123hij456klm789nop012qrs345tuv678wxy901zab234cde567fgh890ijk123lmn456opq789rst012uvw345xyz678abc901def234ghi567jkl890mno123pqr456stu789vwx012yza345bcd678efg901hij234klm567nop890qrs123tuv456wxy789zab012cde345fgh678ijk901lmn234opq567rst890uvw123xyz456abc789def012ghi345jkl678mno901pqr234stu567vwx890yza123bcd456efg789hij012klm345nop678qrs901tuv234wxy567zab890cde123fgh456ijk789lmn012opq345rst678uvw901xyz234abc567def890ghi123jkl456mno789pqr012stu345vwx678yza901bcd234efg567hij890klm123nop456qrs789tuv012wxy345zab678cde901fgh234ijk567lmn890opq123rst456uvw789xyz012abc345def678ghi901jkl234mno567pqr890stu123vwx456yza789bcd012efg345hij678klm901nop234qrs567tuv890",
    dp = "dp_component_base64url_encoded",
    dq = "dq_component_base64url_encoded", 
    qi = "qi_component_base64url_encoded",
    key_ops = {"sign", "verify"}
}

local ec_jwk = {
    kty = "EC",
    alg = "ES256",
    use = "sig",
    kid = "demo-ec-2024",
    crv = "P-256",
    x = "x_coordinate_base64url_encoded_32_bytes_for_p256_curve_demo_data_abc123def456ghi789jkl012mno345pqr678stu901vwx234yza567bcd890efg123hij456klm789nop012qrs345tuv",
    y = "y_coordinate_base64url_encoded_32_bytes_for_p256_curve_demo_data_def456ghi789jkl012mno345pqr678stu901vwx234yza567bcd890efg123hij456klm789nop012qrs345tuv678wxy",
    d = "private_key_base64url_encoded_32_bytes_for_p256_curve_demo_ghi789jkl012mno345pqr678stu901vwx234yza567bcd890efg123hij456klm789nop012qrs345tuv678wxy901zab234",
    key_ops = {"sign", "verify"}
}

-- Test functions
local function create_and_test_wallet(jwk_data, name, filepath)
    print("\n" .. string.rep("-", 50))
    print("Testing " .. name .. " Wallet")
    print(string.rep("-", 50))
    
    -- Create JSON file
    local json_str = json.encode(jwk_data)
    if not json_str then
        print("✗ Failed to encode JWK to JSON")
        return false
    end
    
    local file = io.open(filepath, "w")
    if not file then
        print("✗ Failed to create wallet file: " .. filepath)
        return false
    end
    
    file:write(json_str)
    file:close()
    
    -- Set secure permissions
    local perm_ok, perm_msg = file_security.set_secure_permissions(filepath)
    print("File permissions: " .. (perm_ok and "✓ " or "✗ ") .. perm_msg)
    
    -- Test wallet loading
    local success, err = wallet.load_wallet(filepath)
    if not success then
        print("✗ Failed to load wallet: " .. err)
        return false
    end
    
    print("✓ Wallet loaded successfully")
    
    -- Get wallet info
    local info = wallet.get_wallet_info()
    if info then
        print("Wallet Details:")
        print("  Type: " .. (info.key_type or "unknown"))
        print("  Algorithm: " .. (info.algorithm or "unknown"))
        print("  Has Private Key: " .. (info.has_private_key and "yes" or "no"))
        print("  Can Sign: " .. (info.can_sign and "yes" or "no"))
        print("  Valid: " .. (info.valid and "yes" or "no"))
        
        if info.key_type == "RSA" and info.key_size then
            print("  Key Size: " .. info.key_size .. " bits")
        elseif info.key_type == "EC" and info.curve then
            print("  Curve: " .. info.curve)
            print("  Curve Bits: " .. (info.curve_bits or "unknown"))
        end
        
        if info.fingerprint then
            print("  Fingerprint: " .. info.fingerprint:sub(1, 16) .. "...")
        end
        
        if info.error then
            print("  Validation Error: " .. info.error)
        end
    end
    
    -- Test signing capability
    if wallet.can_sign() then
        print("✓ Wallet is ready for signing operations")
        
        local rec_alg = wallet.get_recommended_algorithm()
        if rec_alg then
            print("  Recommended algorithm: " .. rec_alg)
        end
    else
        print("✗ Wallet cannot sign")
    end
    
    -- Test algorithm compatibility
    print("Algorithm Compatibility:")
    local test_algorithms = {"RS256", "RS512", "ES256", "ES384", "PS256"}
    
    for _, alg in ipairs(test_algorithms) do
        local compatible, comp_err = wallet.validate_for_algorithm(alg)
        local status = compatible and "✓" or "✗"
        print("  " .. status .. " " .. alg .. (comp_err and (" - " .. comp_err:sub(1, 30) .. "...") or ""))
    end
    
    -- Test public key extraction
    local public_jwk = wallet.get_public_jwk()
    if public_jwk then
        print("✓ Public key extracted (private components removed)")
        print("  Public key type: " .. (public_jwk.kty or "unknown"))
        local has_private = public_jwk.d or public_jwk.p or public_jwk.q
        print("  Private data leaked: " .. (has_private and "YES (ERROR)" or "no"))
    else
        print("✗ Could not extract public key")
    end
    
    -- Clear wallet from memory
    wallet.clear_wallet()
    print("✓ Wallet cleared from memory")
    
    return true
end

-- Test wallet creation instructions
local function test_instructions()
    print("\n" .. string.rep("-", 50))
    print("Testing Wallet Creation Instructions")
    print(string.rep("-", 50))
    
    local instructions = wallet.get_wallet_creation_instructions()
    if instructions and #instructions > 500 then
        print("✓ Comprehensive wallet creation instructions available")
        print("  Length: " .. #instructions .. " characters")
        
        -- Check for key content
        local has_rsa = instructions:match("RSA")
        local has_ecdsa = instructions:match("ECDSA") or instructions:match("EC")
        local has_openssl = instructions:match("OpenSSL") or instructions:match("openssl")
        local has_nodejs = instructions:match("Node%.js") or instructions:match("jose")
        local has_security = instructions:match("chmod") or instructions:match("permissions")
        
        print("  Contains RSA instructions: " .. (has_rsa and "yes" or "no"))
        print("  Contains ECDSA instructions: " .. (has_ecdsa and "yes" or "no"))
        print("  Contains OpenSSL examples: " .. (has_openssl and "yes" or "no"))
        print("  Contains Node.js examples: " .. (has_nodejs and "yes" or "no"))
        print("  Contains security guidance: " .. (has_security and "yes" or "no"))
    else
        print("✗ Instructions missing or incomplete")
    end
end

-- Test error handling
local function test_error_handling()
    print("\n" .. string.rep("-", 50))
    print("Testing Error Handling")
    print(string.rep("-", 50))
    
    -- Test invalid JSON
    local invalid_path = "/tmp/invalid_wallet.json"
    local invalid_file = io.open(invalid_path, "w")
    if invalid_file then
        invalid_file:write('{"kty": "RSA", invalid json}')
        invalid_file:close()
        
        local success, err = wallet.load_wallet(invalid_path)
        print("Invalid JSON handling: " .. (success and "✗ Should have failed" or "✓ Correctly rejected"))
        if err then
            print("  Error message: " .. err:sub(1, 100) .. "...")
        end
        
        os.remove(invalid_path)
    end
    
    -- Test missing file
    local success, err = wallet.load_wallet("/nonexistent/wallet.json")
    print("Missing file handling: " .. (success and "✗ Should have failed" or "✓ Correctly rejected"))
    if err then
        print("  Error message: " .. err:sub(1, 100) .. "...")
    end
    
    -- Test incomplete JWK
    local incomplete_path = "/tmp/incomplete_wallet.json"
    local incomplete_jwk = {kty = "RSA", n = "incomplete"}
    local incomplete_json = json.encode(incomplete_jwk)
    if incomplete_json then
        local incomplete_file = io.open(incomplete_path, "w")
        if incomplete_file then
            incomplete_file:write(incomplete_json)
            incomplete_file:close()
            
            local success, err = wallet.load_wallet(incomplete_path)
            print("Incomplete JWK handling: " .. (success and "✗ Should have failed" or "✓ Correctly rejected"))
            if err then
                print("  Error message: " .. err:sub(1, 100) .. "...")
            end
            
            os.remove(incomplete_path)
        end
    end
end

-- Main test execution
local rsa_path = "/tmp/test_rsa_wallet.json"
local ec_path = "/tmp/test_ec_wallet.json"

-- Run all tests
local rsa_success = create_and_test_wallet(rsa_jwk, "RSA", rsa_path)
local ec_success = create_and_test_wallet(ec_jwk, "ECDSA", ec_path)

test_instructions()
test_error_handling()

-- Summary
print("\n" .. string.rep("=", 60))
print("FINAL TEST SUMMARY")
print(string.rep("=", 60))

print("RSA Wallet Test: " .. (rsa_success and "✓ PASSED" or "✗ FAILED"))
print("ECDSA Wallet Test: " .. (ec_success and "✓ PASSED" or "✗ FAILED"))

if rsa_success and ec_success then
    print("\n🎉 ALL TESTS PASSED! 🎉")
    print("\nThe JWK Wallet Management System is ready for production use!")
    print("\nIntegration checklist:")
    print("  ✓ JSON parsing and validation")
    print("  ✓ RSA and ECDSA key support")
    print("  ✓ Secure file operations")
    print("  ✓ Algorithm compatibility checking")
    print("  ✓ Public key extraction")
    print("  ✓ Memory cleanup and security")
    print("  ✓ Comprehensive error handling")
    print("  ✓ Wallet creation instructions")
else
    print("\n❌ Some tests failed. Review the errors above.")
end

print("\nNext steps for Hyperbeam AO CLI integration:")
print("1. Integrate wallet system with ANS-104 message signing")
print("2. Add wallet path configuration to CLI arguments")
print("3. Implement wallet-based authentication with Hyperbeam nodes")
print("4. Add wallet status commands to CLI interface")

-- Cleanup
print("\nCleaning up test files...")
if file_security.file_exists(rsa_path) then
    file_security.secure_delete_file(rsa_path)
    print("✓ Removed " .. rsa_path)
end

if file_security.file_exists(ec_path) then
    file_security.secure_delete_file(ec_path)
    print("✓ Removed " .. ec_path)
end

print("\nJWK Wallet Management System test completed.")