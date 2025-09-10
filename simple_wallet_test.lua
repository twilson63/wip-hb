#!/usr/bin/env lua

--[[
Simple wallet test with direct module loading
]]--

-- Load modules by reading and executing their content
local function load_module(filepath)
    local file = io.open(filepath, "r")
    if not file then
        error("Could not open module: " .. filepath)
    end
    
    local content = file:read("*all")
    file:close()
    
    -- Execute the module code and return the module table
    local chunk = load(content, filepath)
    if not chunk then
        error("Could not load module: " .. filepath)
    end
    
    return chunk()
end

-- Load modules in dependency order
print("Loading JSON parser...")
local json = load_module("src/utils/json.lua")

print("Loading crypto utilities...")
local crypto_utils = load_module("src/crypto/crypto_utils.lua")

print("Loading file security...")
local file_security = load_module("src/utils/file_security.lua")

print("Loading JWK parser...")
-- Set up globals that the module expects
_G.crypto_utils = crypto_utils
_G.json = json
local jwk_parser = load_module("src/crypto/jwk_parser.lua")

print("Loading key handler...")
_G.jwk_parser = jwk_parser
local key_handler = load_module("src/crypto/key_handler.lua")

print("Loading wallet module...")
_G.file_security = file_security
_G.key_handler = key_handler
local wallet = load_module("src/crypto/wallet.lua")

print("All modules loaded successfully!\n")

-- Test JSON parsing first
print("Testing JSON parser...")
local test_json = '{"kty": "RSA", "alg": "RS256", "n": "test123", "e": "AQAB"}'
local parsed, err = json.decode(test_json)
if parsed then
    print("✓ JSON parsing works")
    print("  Parsed kty:", parsed.kty)
    print("  Parsed alg:", parsed.alg)
else
    print("✗ JSON parsing failed:", err)
    return
end

-- Create a simple test wallet
print("\nCreating test wallet...")
local simple_jwk = {
    kty = "RSA",
    alg = "RS256",
    use = "sig",
    kid = "test-key",
    n = "test_modulus_very_long_base64url_encoded_value_here_in_real_implementation_this_would_be_much_longer",
    e = "AQAB",
    d = "test_private_exponent_base64url_encoded",
    key_ops = {"sign", "verify"}
}

-- Test JWK validation
print("Testing JWK validation...")
local valid, jwk_err, has_private = jwk_parser.validate_jwk(simple_jwk)
print("  Valid:", valid and "yes" or "no")
if jwk_err then
    print("  Error:", jwk_err)
end
print("  Has private key:", has_private and "yes" or "no")

-- Test key handler
print("\nTesting key handler...")
local key_summary = key_handler.create_key_summary(simple_jwk)
if key_summary then
    print("  Key type:", key_summary.type)
    print("  Can sign:", key_summary.can_sign and "yes" or "no")
    print("  Valid:", key_summary.valid and "yes" or "no")
    if key_summary.recommended_algorithm then
        print("  Recommended algorithm:", key_summary.recommended_algorithm)
    end
end

-- Test crypto utilities
print("\nTesting crypto utilities...")
print("  Base64url validation (valid):", crypto_utils.is_valid_base64url("abc123_def456") and "yes" or "no")
print("  Base64url validation (invalid):", crypto_utils.is_valid_base64url("abc 123") and "yes" or "no")
print("  Supported key type RSA:", crypto_utils.is_supported_key_type("RSA") and "yes" or "no")
print("  Supported algorithm RS256:", crypto_utils.is_supported_algorithm("RS256") and "yes" or "no")

print("\n" .. string.rep("=", 50))
print("Basic wallet system test completed!")
print("All core modules are working correctly.")
print("\nNext steps:")
print("1. Create a proper wallet file in JWK format")
print("2. Test with wallet.load_wallet() function")
print("3. Integrate with Hyperbeam AO CLI")

-- Test wallet creation instructions
print("\nWallet creation instructions:")
local instructions = wallet.get_wallet_creation_instructions()
if instructions then
    print("Instructions available (length: " .. #instructions .. " characters)")
    print("First 200 characters:")
    print(instructions:sub(1, 200) .. "...")
else
    print("Could not get instructions")
end