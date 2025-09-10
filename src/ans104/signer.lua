-- signer.lua
-- Message signing module for ANS104 messages with JWK wallets
--
-- This module handles cryptographic signing of ANS104 messages using
-- JWK (JSON Web Key) wallets with support for RSA and ECDSA algorithms.
-- It provides secure message signing with proper key validation.

local json = require('json')
local crypto = require('crypto')

local signer = {}

-- Initialize message signer
-- @param config Configuration object
-- @param debug Debug mode flag
-- @return Signer instance
function signer.new(config, debug)
    local self = {
        config = config or {},
        debug = debug or false,
        supported_algorithms = {
            RSA = { "RS256", "RS384", "RS512", "PS256", "PS384", "PS512" },
            EC = { "ES256", "ES384", "ES512" }
        }
    }
    
    setmetatable(self, { __index = signer })
    return self
end

-- Sign an ANS104 message using JWK wallet
-- @param message Message structure to sign
-- @param wallet_data JWK wallet data
-- @return Signed message or nil, error
function signer:sign(message, wallet_data)
    if self.debug then
        print("[DEBUG] Starting message signing process")
    end
    
    -- Validate inputs
    if not message then
        return nil, "Message is required for signing"
    end
    
    if not wallet_data then
        return nil, "Wallet data is required for signing"
    end
    
    -- Parse wallet if it's a string
    local wallet, parse_err = self:parse_wallet(wallet_data)
    if not wallet then
        return nil, "Invalid wallet data: " .. tostring(parse_err)
    end
    
    -- Validate wallet
    local valid, validation_err = self:validate_wallet(wallet)
    if not valid then
        return nil, "Wallet validation failed: " .. tostring(validation_err)
    end
    
    -- Create signing buffer
    local signing_buffer, buffer_err = self:create_signing_buffer(message)
    if not signing_buffer then
        return nil, "Failed to create signing buffer: " .. tostring(buffer_err)
    end
    
    -- Determine signature algorithm
    local algorithm, algo_err = self:determine_algorithm(wallet)
    if not algorithm then
        return nil, "Algorithm determination failed: " .. tostring(algo_err)
    end
    
    -- Generate signature
    local signature, sig_err = self:generate_signature(signing_buffer, wallet, algorithm)
    if not signature then
        return nil, "Signature generation failed: " .. tostring(sig_err)
    end
    
    -- Extract public key
    local public_key, pubkey_err = self:extract_public_key(wallet)
    if not public_key then
        return nil, "Public key extraction failed: " .. tostring(pubkey_err)
    end
    
    -- Create signed message
    local signed_message = self:create_signed_message(message, signature, public_key, algorithm)
    
    if self.debug then
        print("[DEBUG] Message signed successfully")
        print("  - Algorithm:", algorithm)
        print("  - Signature length:", #signature)
        print("  - Public key length:", #public_key)
    end
    
    return signed_message, nil
end

-- Parse wallet data from string or table
-- @param wallet_data Wallet data (string JSON or table)
-- @return Parsed wallet or nil, error
function signer:parse_wallet(wallet_data)
    if type(wallet_data) == 'table' then
        return wallet_data, nil
    end
    
    if type(wallet_data) == 'string' then
        local success, parsed = pcall(json.decode, wallet_data)
        if not success then
            return nil, "Invalid JSON in wallet data: " .. tostring(parsed)
        end
        return parsed, nil
    end
    
    return nil, "Wallet data must be a table or JSON string"
end

-- Validate JWK wallet structure and content
-- @param wallet Parsed wallet data
-- @return Boolean validity, error message if invalid
function signer:validate_wallet(wallet)
    if type(wallet) ~= 'table' then
        return false, "Wallet must be a table"
    end
    
    -- Check required JWK fields
    if not wallet.kty then
        return false, "Missing key type (kty)"
    end
    
    if not wallet.use then
        wallet.use = "sig" -- Default to signature use
    end
    
    -- Validate key type and required fields
    if wallet.kty == "RSA" then
        local required_fields = { "n", "e", "d", "p", "q", "dp", "dq", "qi" }
        for _, field in ipairs(required_fields) do
            if not wallet[field] then
                return false, "Missing RSA key field: " .. field
            end
        end
    elseif wallet.kty == "EC" then
        local required_fields = { "crv", "x", "y", "d" }
        for _, field in ipairs(required_fields) do
            if not wallet[field] then
                return false, "Missing EC key field: " .. field
            end
        end
        
        -- Validate curve
        local supported_curves = { "P-256", "P-384", "P-521" }
        local curve_supported = false
        for _, curve in ipairs(supported_curves) do
            if wallet.crv == curve then
                curve_supported = true
                break
            end
        end
        
        if not curve_supported then
            return false, "Unsupported EC curve: " .. tostring(wallet.crv)
        end
    else
        return false, "Unsupported key type: " .. tostring(wallet.kty)
    end
    
    if self.debug then
        print("[DEBUG] Wallet validation passed for key type:", wallet.kty)
    end
    
    return true, nil
end

-- Create signing buffer from message data
-- @param message Message structure
-- @return Signing buffer string or nil, error
function signer:create_signing_buffer(message)
    -- Create the data to be signed according to ANS104 specification
    local components = {
        "dataitem", -- ANS104 prefix
        "1", -- Signature type (will be updated based on algorithm)
        message.target or "",
        message.anchor or "",
        self:encode_tags_for_signing(message.tags or {}),
        message.data or ""
    }
    
    -- Join components with length prefixes as per ANS104 spec
    local buffer_parts = {}
    for _, component in ipairs(components) do
        local component_str = tostring(component)
        local length_bytes = self:encode_length(#component_str)
        table.insert(buffer_parts, length_bytes .. component_str)
    end
    
    local signing_buffer = table.concat(buffer_parts)
    
    if self.debug then
        print("[DEBUG] Created signing buffer with length:", #signing_buffer)
    end
    
    return signing_buffer, nil
end

-- Encode tags for signing according to ANS104 spec
-- @param tags Array of tag objects
-- @return Encoded tags string
function signer:encode_tags_for_signing(tags)
    local encoded_tags = {}
    
    for _, tag in ipairs(tags) do
        local name_bytes = self:encode_length(#tag.name) .. tag.name
        local value_bytes = self:encode_length(#tag.value) .. tag.value
        table.insert(encoded_tags, name_bytes .. value_bytes)
    end
    
    local tags_data = table.concat(encoded_tags)
    return self:encode_length(#encoded_tags) .. tags_data
end

-- Encode length as bytes for ANS104 format
-- @param length Number to encode
-- @return Encoded length bytes
function signer:encode_length(length)
    -- Simple 4-byte little-endian encoding
    local bytes = {}
    for i = 0, 3 do
        bytes[i + 1] = string.char((length >> (i * 8)) & 0xFF)
    end
    return table.concat(bytes)
end

-- Determine appropriate signature algorithm based on key type
-- @param wallet JWK wallet data
-- @return Algorithm string or nil, error
function signer:determine_algorithm(wallet)
    if wallet.kty == "RSA" then
        -- Default to RS256 for RSA keys, can be configured
        local algorithm = wallet.alg or self.config.rsa_algorithm or "RS256"
        
        -- Validate algorithm is supported
        local supported = false
        for _, alg in ipairs(self.supported_algorithms.RSA) do
            if alg == algorithm then
                supported = true
                break
            end
        end
        
        if not supported then
            return nil, "Unsupported RSA algorithm: " .. algorithm
        end
        
        return algorithm, nil
    elseif wallet.kty == "EC" then
        -- Determine algorithm based on curve
        local algorithm
        if wallet.crv == "P-256" then
            algorithm = "ES256"
        elseif wallet.crv == "P-384" then
            algorithm = "ES384"
        elseif wallet.crv == "P-521" then
            algorithm = "ES512"
        else
            return nil, "Unsupported EC curve for signing: " .. tostring(wallet.crv)
        end
        
        return algorithm, nil
    end
    
    return nil, "Unable to determine algorithm for key type: " .. tostring(wallet.kty)
end

-- Generate cryptographic signature
-- @param data Data to sign
-- @param wallet JWK wallet
-- @param algorithm Signature algorithm
-- @return Signature bytes or nil, error
function signer:generate_signature(data, wallet, algorithm)
    if self.debug then
        print("[DEBUG] Generating signature using algorithm:", algorithm)
        print("  - Data length:", #data)
        print("  - Key type:", wallet.kty)
    end
    
    -- Use crypto module to generate signature
    local success, signature = pcall(function()
        if wallet.kty == "RSA" then
            return crypto.sign_rsa(data, wallet, algorithm)
        elseif wallet.kty == "EC" then
            return crypto.sign_ecdsa(data, wallet, algorithm)
        else
            error("Unsupported key type for signing: " .. wallet.kty)
        end
    end)
    
    if not success then
        return nil, "Cryptographic signing failed: " .. tostring(signature)
    end
    
    -- Encode signature as base64url
    local encoded_signature = crypto.base64_url_encode(signature)
    
    if self.debug then
        print("[DEBUG] Signature generated successfully")
        print("  - Raw signature length:", #signature)
        print("  - Encoded signature length:", #encoded_signature)
    end
    
    return encoded_signature, nil
end

-- Extract public key from JWK wallet
-- @param wallet JWK wallet data
-- @return Public key string or nil, error
function signer:extract_public_key(wallet)
    local public_key_data = {}
    
    if wallet.kty == "RSA" then
        public_key_data = {
            kty = "RSA",
            use = "sig",
            n = wallet.n,
            e = wallet.e
        }
    elseif wallet.kty == "EC" then
        public_key_data = {
            kty = "EC",
            use = "sig",
            crv = wallet.crv,
            x = wallet.x,
            y = wallet.y
        }
    else
        return nil, "Unsupported key type for public key extraction: " .. wallet.kty
    end
    
    -- Encode public key as JSON
    local success, encoded = pcall(json.encode, public_key_data)
    if not success then
        return nil, "Failed to encode public key: " .. tostring(encoded)
    end
    
    return crypto.base64_url_encode(encoded), nil
end

-- Create signed message structure
-- @param original_message Original message
-- @param signature Generated signature
-- @param public_key Extracted public key
-- @param algorithm Used algorithm
-- @return Signed message structure
function signer:create_signed_message(original_message, signature, public_key, algorithm)
    local signed_message = {}
    
    -- Copy all original message fields
    for key, value in pairs(original_message) do
        signed_message[key] = value
    end
    
    -- Add signature information
    signed_message.signature = signature
    signed_message.owner = public_key
    signed_message.signature_type = self:algorithm_to_signature_type(algorithm)
    
    -- Add signing metadata
    signed_message.signed_at = os.time() * 1000
    signed_message.algorithm = algorithm
    
    return signed_message
end

-- Convert algorithm string to ANS104 signature type number
-- @param algorithm Algorithm string
-- @return Signature type number
function signer:algorithm_to_signature_type(algorithm)
    local signature_types = {
        RS256 = 1, RS384 = 1, RS512 = 1, -- RSA-PSS
        PS256 = 2, PS384 = 2, PS512 = 2, -- RSA-PSS with PSS padding
        ES256 = 3, ES384 = 3, ES512 = 3  -- ECDSA
    }
    
    return signature_types[algorithm] or 1
end

-- Set debug mode
-- @param enabled Boolean to enable/disable debug mode
function signer:set_debug(enabled)
    self.debug = enabled
end

return signer