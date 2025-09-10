#!/usr/bin/env lua

--[[
Demo script showing Hype integration capabilities
Demonstrates how modules gracefully handle both Hype and non-Hype environments
]]

print("=== HBOS Hype Integration Demo ===")
print("Platform: " .. (_VERSION or "Unknown"))
print()

-- Test 1: JSON handling
print("1. Testing JSON Processing:")
local json_success, json_mod = pcall(require, "json")
if json_success then
    print("   ✓ Hype JSON module loaded")
    local test_obj = {name = "test", value = 123}
    local encoded = json_mod.encode(test_obj)
    print("   ✓ JSON encode: " .. encoded)
else
    print("   ✗ Hype JSON not available - would use fallback")
    -- Simulate fallback
    local fallback_success, fallback_json = pcall(require, "src.utils.json")
    if fallback_success then
        print("   ✓ Fallback JSON module loaded")
        local test_obj = {name = "test", value = 123}
        local encoded = fallback_json.encode(test_obj)
        print("   ✓ Fallback JSON encode: " .. encoded)
    else
        print("   ✗ Fallback JSON not available")
    end
end
print()

-- Test 2: HTTP capabilities
print("2. Testing HTTP Capabilities:")
local http_success, http_mod = pcall(require, "http")
if http_success then
    print("   ✓ Hype HTTP module loaded")
    print("   ✓ Would use http.get(), http.post(), etc.")
else
    print("   ✗ Hype HTTP not available - would use fallback")
    local fallback_success, fallback_http = pcall(require, "src.utils.http_mock")
    if fallback_success then
        print("   ✓ Fallback HTTP mock loaded")
        local mock_response = fallback_http.request("https://test.example.com/health", {method = "GET"})
        print("   ✓ Mock response status: " .. mock_response.status)
    else
        print("   ✗ Fallback HTTP not available")
    end
end
print()

-- Test 3: Crypto capabilities
print("3. Testing Crypto Capabilities:")
local crypto_success, crypto_mod = pcall(require, "crypto")
if crypto_success then
    print("   ✓ Hype crypto module loaded")
    print("   ✓ Would use crypto.sha256(), crypto.generateKeyPair(), etc.")
else
    print("   ✗ Hype crypto not available - would use fallback")
    local fallback_success, fallback_crypto = pcall(require, "src.utils.crypto_utils")
    if fallback_success then
        print("   ✓ Fallback crypto utilities loaded")
        local is_valid = fallback_crypto.is_valid_base64url("dGVzdA")
        print("   ✓ Base64URL validation: " .. tostring(is_valid))
    else
        print("   ✗ Fallback crypto not available")
    end
end
print()

-- Test 4: ANS-104 plugin
print("4. Testing ANS-104 Plugin:")
local ans104_success, ans104_mod = pcall(require, "ans104")
if ans104_success then
    print("   ✓ ANS-104 plugin loaded")
    print("   ✓ Would use ans104.createDataItem(), ans104.sign(), etc.")
else
    print("   ✗ ANS-104 plugin not available")
    print("   ✓ Would use custom ANS-104 implementation")
end
print()

-- Test 5: File system capabilities  
print("5. Testing File System Capabilities:")
local fs_success, fs_mod = pcall(require, "fs")
if fs_success then
    print("   ✓ Hype fs module loaded")
    print("   ✓ Would use fs.read(), fs.write(), etc.")
else
    print("   ✗ Hype fs not available - would use standard io")
    print("   ✓ Would use io.open(), file:read(), etc.")
end
print()

-- Test 6: Timing capabilities
print("6. Testing Timing Capabilities:")
local time_success, time_mod = pcall(require, "time")
if time_success then
    print("   ✓ Hype time module loaded")
    print("   ✓ Would use time.now(), time.sleep(), etc.")
else
    print("   ✗ Hype time not available - would use os.clock()")
    local start_time = os.clock()
    print("   ✓ Current time: " .. string.format("%.3f", start_time))
end
print()

-- Summary
print("=== Summary ===")
local hype_modules = 0
local total_modules = 6

if json_success then hype_modules = hype_modules + 1 end
if http_success then hype_modules = hype_modules + 1 end
if crypto_success then hype_modules = hype_modules + 1 end
if ans104_success then hype_modules = hype_modules + 1 end
if fs_success then hype_modules = hype_modules + 1 end
if time_success then hype_modules = hype_modules + 1 end

print("Hype modules available: " .. hype_modules .. "/" .. total_modules)

if hype_modules == total_modules then
    print("🎉 Running in full Hype runtime environment!")
    print("✓ All features available with optimal performance")
elseif hype_modules > 0 then
    print("🔄 Running in partial Hype environment")
    print("✓ Some Hype features available, fallbacks for others")
else
    print("🔧 Running in fallback mode")
    print("✓ All functionality available via custom implementations")
end

print("\nRecommendation:")
if hype_modules < total_modules then
    print("• For optimal performance, run with: hype run script.lua --plugins ans104")
    print("• Current setup is suitable for development and testing")
else
    print("• Perfect! You're running with full Hype runtime capabilities")
end