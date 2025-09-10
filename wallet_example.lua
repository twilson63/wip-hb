#!/usr/bin/env lua

--[[
Simple usage example for the JWK Wallet Management System
Demonstrates basic wallet operations for Hyperbeam AO CLI
]]--

-- Add src directory to Lua path
package.path = package.path .. ";./?.lua"

local wallet = require("src.crypto.wallet")

-- Example: Load wallet and perform basic operations
local function wallet_example()
    print("Hyperbeam AO CLI - Wallet Management Example")
    print("=" .. string.rep("=", 45))
    
    -- Try to load wallet from default location
    print("\n1. Loading wallet from default location (~hbos.json)...")
    local success, err = wallet.load_wallet()
    
    if not success then
        print("   Failed to load wallet: " .. err)
        print("\n   This is expected if you don't have a wallet file yet.")
        print("   Run the following to get wallet creation instructions:")
        print("   lua -e \"print(require('src.crypto.wallet').get_wallet_creation_instructions())\"")
        return
    end
    
    print("   ✓ Wallet loaded successfully!")
    
    -- Get wallet information
    print("\n2. Wallet Information:")
    local info = wallet.get_wallet_info()
    if info then
        print("   Key Type: " .. (info.key_type or "unknown"))
        print("   Algorithm: " .. (info.algorithm or "auto-detect"))
        print("   Has Private Key: " .. (info.has_private_key and "yes" or "no"))
        print("   Can Sign: " .. (info.can_sign and "yes" or "no"))
        print("   Fingerprint: " .. (info.fingerprint or "unknown"))
        
        if info.key_type == "RSA" then
            print("   Key Size: " .. (info.key_size or "unknown") .. " bits")
        elseif info.key_type == "EC" then
            print("   Curve: " .. (info.curve or "unknown"))
            print("   Curve Bits: " .. (info.curve_bits or "unknown"))
        end
    end
    
    -- Check signing capability
    print("\n3. Signing Capability Check:")
    if wallet.can_sign() then
        print("   ✓ Wallet can be used for signing operations")
        
        local recommended_alg = wallet.get_recommended_algorithm()
        if recommended_alg then
            print("   Recommended Algorithm: " .. recommended_alg)
        end
    else
        print("   ✗ Wallet cannot be used for signing (missing private key)")
    end
    
    -- Test algorithm compatibility
    print("\n4. Algorithm Compatibility:")
    local algorithms = {"RS256", "RS512", "ES256", "ES384"}
    
    for _, alg in ipairs(algorithms) do
        local compatible, comp_err = wallet.validate_for_algorithm(alg)
        local status = compatible and "✓" or "✗"
        print("   " .. status .. " " .. alg .. (comp_err and (" - " .. comp_err) or ""))
    end
    
    -- Get public key (safe to share/log)
    print("\n5. Public Key Extraction:")
    local public_jwk = wallet.get_public_jwk()
    if public_jwk then
        print("   ✓ Public key extracted (private components removed)")
        print("   Public Key Type: " .. (public_jwk.kty or "unknown"))
        if public_jwk.kid then
            print("   Key ID: " .. public_jwk.kid)
        end
    else
        print("   ✗ Could not extract public key")
    end
    
    -- Demonstrate secure cleanup
    print("\n6. Secure Cleanup:")
    wallet.clear_wallet()
    
    if not wallet.is_wallet_loaded() then
        print("   ✓ Wallet cleared from memory")
    else
        print("   ✗ Wallet still in memory")
    end
    
    print("\n" .. string.rep("=", 50))
    print("Example completed. Wallet operations demonstrated:")
    print("- Secure wallet loading with validation")
    print("- Metadata extraction (safe for logging)")
    print("- Algorithm compatibility checking")
    print("- Public key extraction")
    print("- Secure memory cleanup")
end

-- Example: Create test wallet and demonstrate operations
local function create_test_wallet_example()
    print("\nCreating Test Wallet Example")
    print("=" .. string.rep("=", 30))
    
    -- Simple test RSA JWK (for demonstration only)
    local test_jwk = [[{
  "kty": "RSA",
  "alg": "RS256",
  "use": "sig",
  "kid": "demo-key",
  "n": "test_modulus_base64url_would_be_very_long_in_real_key",
  "e": "AQAB",
  "d": "test_private_exponent_base64url",
  "key_ops": ["sign", "verify"]
}]]
    
    -- Create temporary test wallet
    local temp_path = "/tmp/demo_wallet.json"
    local file = io.open(temp_path, "w")
    if file then
        file:write(test_jwk)
        file:close()
        
        print("Created temporary test wallet: " .. temp_path)
        
        -- Load and test
        local success, err = wallet.load_wallet(temp_path)
        if success then
            print("✓ Test wallet loaded successfully")
            
            local info = wallet.get_wallet_info()
            if info then
                print("Test wallet info:")
                print("  Type: " .. (info.key_type or "unknown"))
                print("  Can sign: " .. (info.can_sign and "yes" or "no"))
            end
        else
            print("✗ Failed to load test wallet: " .. err)
        end
        
        -- Cleanup
        wallet.clear_wallet()
        os.remove(temp_path)
        print("Cleaned up test wallet")
    end
end

-- Main execution
print("Starting wallet management examples...")

-- Run the main example
wallet_example()

-- Run test wallet example
create_test_wallet_example()

print("\n" .. string.rep("=", 50))
print("All examples completed!")
print("\nNext steps:")
print("1. Create your own wallet using the instructions")
print("2. Place it at ~/hbos.json or set WALLET environment variable") 
print("3. Use wallet.load_wallet() in your Hyperbeam AO CLI application")
print("4. Use wallet.get_jwk() to get keys for ANS-104 signing")