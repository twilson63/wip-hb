-- ans104.lua
-- Main ANS104 plugin interface for Hyperbeam AO CLI Client
--
-- This module provides the primary interface for ANS104 message operations,
-- integrating with the hype-plugin-ans104 plugin for enhanced functionality.
-- It orchestrates message creation, signing, and transmission operations.

-- Try to use Hype's built-in modules with fallbacks
local json, crypto, http
local json_success, json_mod = pcall(require, 'json')
local crypto_success, crypto_mod = pcall(require, 'crypto')
local http_success, http_mod = pcall(require, 'http')

-- Use Hype modules if available, otherwise try fallbacks
if json_success then
    json = json_mod
else
    -- Try multiple fallback paths for JSON
    local fallback_paths = {"utils.json", "src.utils.json"}
    local fallback_found = false
    
    for _, path in ipairs(fallback_paths) do
        local fallback_success, fallback_json = pcall(require, path)
        if fallback_success then
            json = fallback_json
            fallback_found = true
            break
        end
    end
    
    if not fallback_found then
        error("JSON module not available - run with Hype runtime or provide fallback implementation")
    end
end

if crypto_success then
    crypto = crypto_mod
end

if http_success then
    http = http_mod
end

-- Try to load the ANS-104 plugin
local ans104_plugin = nil
local plugin_available = false

local success, plugin = pcall(require, 'ans104')
if success then
    ans104_plugin = plugin
    plugin_available = true
end

local message_builder = require('ans104.message_builder')
local signer = require('ans104.signer')
local transmitter = require('ans104.transmitter')
local validator = require('ans104.validator')

local ans104 = {}

-- Initialize the ANS104 plugin interface
-- @param config Configuration object containing plugin settings
-- @return ANS104 interface instance
function ans104.new(config)
    local self = {
        config = config or {},
        plugin = ans104_plugin,
        plugin_available = plugin_available,
        debug = config and config.debug or false,
        performance_metrics = {
            message_creation_time = 0,
            signing_time = 0,
            transmission_time = 0,
            validation_time = 0
        }
    }
    
    if plugin_available then
        if self.debug then
            print("[DEBUG] ANS-104 plugin loaded successfully")
        end
    else
        print("[WARN] ANS-104 plugin not available - some features may be limited")
        print("[WARN] Run with: hype run hbos.lua --plugins ans104")
    end
    
    -- Initialize sub-modules with Hype integration
    self.message_builder = message_builder.new(self.config, self.debug)
    self.signer = signer.new(self.config, self.debug)
    self.transmitter = transmitter.new(self.config, self.debug)
    self.validator = validator.new(self.config, self.debug)
    
    setmetatable(self, { __index = ans104 })
    return self
end

-- Create and sign an ANS104 message with Lua payload
-- @param payload Lua expression or code to include in message
-- @param wallet_data JWK wallet data for signing
-- @param options Optional parameters for message creation
-- @return Signed ANS104 message or nil, error
function ans104:create_message(payload, wallet_data, options)
    local start_time = os.clock()
    
    if self.debug then
        print("[DEBUG] Creating ANS104 message with payload length:", #payload)
    end
    
    -- Validate inputs
    if not payload or type(payload) ~= 'string' then
        return nil, "Invalid payload: must be a non-empty string"
    end
    
    if not wallet_data then
        return nil, "Wallet data is required for message signing"
    end
    
    -- Try to use ANS-104 plugin if available
    if self.plugin_available and self.plugin.createDataItem then
        local success, data_item = pcall(self.plugin.createDataItem, {
            data = payload,
            tags = options and options.tags or {},
            target = options and options.target or "",
            anchor = options and options.anchor or ""
        })
        
        if success then
            -- Sign with plugin
            local sign_success, signed_item = pcall(self.plugin.sign, data_item, wallet_data)
            if sign_success then
                if self.debug then
                    local total_time = os.clock() - start_time
                    print("[DEBUG] ANS-104 plugin created message in", string.format("%.3f", total_time * 1000), "ms")
                end
                return signed_item, nil
            else
                if self.debug then
                    print("[DEBUG] Plugin signing failed, falling back to custom implementation")
                end
            end
        else
            if self.debug then
                print("[DEBUG] Plugin createDataItem failed, falling back to custom implementation")
            end
        end
    end
    
    -- Fallback to custom implementation
    local message_start = os.clock()
    local message, err = self.message_builder:build(payload, options)
    if not message then
        return nil, "Message building failed: " .. tostring(err)
    end
    self.performance_metrics.message_creation_time = os.clock() - message_start
    
    -- Sign the message
    local signing_start = os.clock()
    local signed_message, sign_err = self.signer:sign(message, wallet_data)
    if not signed_message then
        return nil, "Message signing failed: " .. tostring(sign_err)
    end
    self.performance_metrics.signing_time = os.clock() - signing_start
    
    -- Validate the signed message
    local validation_start = os.clock()
    local is_valid, validation_err = self.validator:validate(signed_message)
    if not is_valid then
        return nil, "Message validation failed: " .. tostring(validation_err)
    end
    self.performance_metrics.validation_time = os.clock() - validation_start
    
    local total_time = os.clock() - start_time
    
    if self.debug then
        print("[DEBUG] Message created successfully in", string.format("%.3f", total_time * 1000), "ms")
        print("[DEBUG] Performance breakdown:")
        print("  - Message creation:", string.format("%.3f", self.performance_metrics.message_creation_time * 1000), "ms")
        print("  - Signing:", string.format("%.3f", self.performance_metrics.signing_time * 1000), "ms")
        print("  - Validation:", string.format("%.3f", self.performance_metrics.validation_time * 1000), "ms")
    end
    
    return signed_message, nil
end

-- Transmit a signed ANS104 message to a Hyperbeam node
-- @param message Signed ANS104 message
-- @param endpoint Target Hyperbeam node endpoint
-- @param options Optional transmission parameters
-- @return Response data or nil, error
function ans104:transmit_message(message, endpoint, options)
    local start_time = os.clock()
    
    if self.debug then
        print("[DEBUG] Transmitting message to endpoint:", endpoint)
    end
    
    -- Validate inputs
    if not message then
        return nil, "Message is required for transmission"
    end
    
    if not endpoint or type(endpoint) ~= 'string' then
        return nil, "Valid endpoint is required for transmission"
    end
    
    -- Transmit the message
    local transmission_start = os.clock()
    local response, err = self.transmitter:send(message, endpoint, options)
    if not response then
        return nil, "Message transmission failed: " .. tostring(err)
    end
    self.performance_metrics.transmission_time = os.clock() - transmission_start
    
    local total_time = os.clock() - start_time
    
    if self.debug then
        print("[DEBUG] Message transmitted successfully in", string.format("%.3f", total_time * 1000), "ms")
        print("  - Transmission time:", string.format("%.3f", self.performance_metrics.transmission_time * 1000), "ms")
    end
    
    return response, nil
end

-- Create and transmit an ANS104 message in one operation
-- @param payload Lua expression or code to include in message
-- @param wallet_data JWK wallet data for signing
-- @param endpoint Target Hyperbeam node endpoint
-- @param options Optional parameters
-- @return Response data or nil, error
function ans104:send_message(payload, wallet_data, endpoint, options)
    local start_time = os.clock()
    
    if self.debug then
        print("[DEBUG] Starting complete send operation")
    end
    
    -- Create the message
    local message, create_err = self:create_message(payload, wallet_data, options)
    if not message then
        return nil, create_err
    end
    
    -- Transmit the message
    local response, transmit_err = self:transmit_message(message, endpoint, options)
    if not response then
        return nil, transmit_err
    end
    
    local total_time = os.clock() - start_time
    
    if self.debug then
        print("[DEBUG] Complete send operation finished in", string.format("%.3f", total_time * 1000), "ms")
    end
    
    return response, nil
end

-- Verify an ANS104 message signature
-- @param message ANS104 message to verify
-- @param public_key Optional public key for verification
-- @return Boolean indicating validity, error message if invalid
function ans104:verify_message(message, public_key)
    if self.debug then
        print("[DEBUG] Verifying ANS104 message signature")
    end
    
    if not message then
        return false, "Message is required for verification"
    end
    
    return self.validator:verify_signature(message, public_key)
end

-- Get performance metrics for the last operations
-- @return Table containing timing information
function ans104:get_performance_metrics()
    return {
        message_creation_time = self.performance_metrics.message_creation_time,
        signing_time = self.performance_metrics.signing_time,
        transmission_time = self.performance_metrics.transmission_time,
        validation_time = self.performance_metrics.validation_time,
        total_time = self.performance_metrics.message_creation_time + 
                    self.performance_metrics.signing_time + 
                    self.performance_metrics.transmission_time + 
                    self.performance_metrics.validation_time
    }
end

-- Reset performance metrics
function ans104:reset_metrics()
    self.performance_metrics = {
        message_creation_time = 0,
        signing_time = 0,
        transmission_time = 0,
        validation_time = 0
    }
end

-- Get plugin information and status
-- @return Plugin information table
function ans104:get_plugin_info()
    if not self.plugin then
        return { status = "not_initialized", error = "Plugin not initialized" }
    end
    
    return {
        status = "initialized",
        plugin_name = "hype-plugin-ans104",
        version = self.plugin.version or "unknown",
        capabilities = {
            message_creation = true,
            message_signing = true,
            message_validation = true,
            jwk_support = true,
            debug_logging = self.debug
        }
    }
end

-- Enable or disable debug mode
-- @param enabled Boolean to enable/disable debug mode
function ans104:set_debug(enabled)
    self.debug = enabled
    if self.message_builder then self.message_builder:set_debug(enabled) end
    if self.signer then self.signer:set_debug(enabled) end
    if self.transmitter then self.transmitter:set_debug(enabled) end
    if self.validator then self.validator:set_debug(enabled) end
end

return ans104