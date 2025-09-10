-- validator.lua
-- Message validation and verification module for ANS104 messages
--
-- This module provides comprehensive validation and verification of ANS104
-- messages including structure validation, signature verification, and
-- compliance with ANS104 specification requirements.

local json = require('json')
local crypto = require('crypto')

local validator = {}

-- Initialize message validator
-- @param config Configuration object
-- @param debug Debug mode flag
-- @return Validator instance
function validator.new(config, debug)
    local self = {
        config = config or {},
        debug = debug or false,
        required_fields = {
            "format", "id", "timestamp", "tags", "data"
        },
        signed_fields = {
            "signature", "owner", "signature_type"
        },
        max_tag_count = 128,
        max_tag_name_length = 1024,
        max_tag_value_length = 3072,
        max_data_length = 12 * 1024 * 1024, -- 12MB
        supported_formats = { 2 }, -- ANS104 format version 2
        supported_signature_types = { 1, 2, 3 } -- RSA-PSS, RSA-PSS-PSS, ECDSA
    }
    
    setmetatable(self, { __index = validator })
    return self
end

-- Validate ANS104 message structure and content
-- @param message Message to validate
-- @return Boolean validity, error message if invalid
function validator:validate(message)
    if self.debug then
        print("[DEBUG] Starting message validation")
    end
    
    -- Basic structure validation
    local valid, err = self:validate_structure(message)
    if not valid then
        return false, "Structure validation failed: " .. tostring(err)
    end
    
    -- Field content validation
    valid, err = self:validate_content(message)
    if not valid then
        return false, "Content validation failed: " .. tostring(err)
    end
    
    -- Tags validation
    valid, err = self:validate_tags(message.tags)
    if not valid then
        return false, "Tags validation failed: " .. tostring(err)
    end
    
    -- Signed message validation (if applicable)
    if self:is_signed_message(message) then
        valid, err = self:validate_signed_message(message)
        if not valid then
            return false, "Signed message validation failed: " .. tostring(err)
        end
    end
    
    if self.debug then
        print("[DEBUG] Message validation completed successfully")
    end
    
    return true, nil
end

-- Validate basic message structure
-- @param message Message to validate
-- @return Boolean validity, error message if invalid
function validator:validate_structure(message)
    if not message then
        return false, "Message is nil"
    end
    
    if type(message) ~= 'table' then
        return false, "Message must be a table"
    end
    
    -- Check required fields
    for _, field in ipairs(self.required_fields) do
        if message[field] == nil then
            return false, "Missing required field: " .. field
        end
    end
    
    if self.debug then
        print("[DEBUG] Basic structure validation passed")
    end
    
    return true, nil
end

-- Validate message content and field values
-- @param message Message to validate
-- @return Boolean validity, error message if invalid
function validator:validate_content(message)
    -- Validate format
    if type(message.format) ~= 'number' then
        return false, "Format must be a number"
    end
    
    local format_supported = false
    for _, fmt in ipairs(self.supported_formats) do
        if message.format == fmt then
            format_supported = true
            break
        end
    end
    
    if not format_supported then
        return false, "Unsupported format version: " .. tostring(message.format)
    end
    
    -- Validate ID
    if type(message.id) ~= 'string' or #message.id == 0 then
        return false, "ID must be a non-empty string"
    end
    
    if #message.id > 64 then
        return false, "ID too long (max 64 characters)"
    end
    
    -- Validate timestamp
    if type(message.timestamp) ~= 'number' then
        return false, "Timestamp must be a number"
    end
    
    if message.timestamp <= 0 then
        return false, "Timestamp must be positive"
    end
    
    -- Validate current timestamp (not too far in future)
    local current_time = os.time() * 1000
    if message.timestamp > current_time + 300000 then -- 5 minutes tolerance
        return false, "Timestamp too far in the future"
    end
    
    -- Validate data
    if type(message.data) ~= 'string' then
        return false, "Data must be a string"
    end
    
    if #message.data > self.max_data_length then
        return false, "Data too large (max " .. self.max_data_length .. " bytes)"
    end
    
    -- Validate optional fields
    if message.target and type(message.target) ~= 'string' then
        return false, "Target must be a string"
    end
    
    if message.anchor and type(message.anchor) ~= 'string' then
        return false, "Anchor must be a string"
    end
    
    if self.debug then
        print("[DEBUG] Content validation passed")
    end
    
    return true, nil
end

-- Validate message tags
-- @param tags Tags array to validate
-- @return Boolean validity, error message if invalid
function validator:validate_tags(tags)
    if type(tags) ~= 'table' then
        return false, "Tags must be an array"
    end
    
    if #tags > self.max_tag_count then
        return false, "Too many tags (max " .. self.max_tag_count .. ")"
    end
    
    -- Validate each tag
    for i, tag in ipairs(tags) do
        if type(tag) ~= 'table' then
            return false, "Tag " .. i .. " must be a table"
        end
        
        if not tag.name or type(tag.name) ~= 'string' then
            return false, "Tag " .. i .. " missing name or name not string"
        end
        
        if not tag.value or type(tag.value) ~= 'string' then
            return false, "Tag " .. i .. " missing value or value not string"
        end
        
        if #tag.name > self.max_tag_name_length then
            return false, "Tag " .. i .. " name too long (max " .. self.max_tag_name_length .. ")"
        end
        
        if #tag.value > self.max_tag_value_length then
            return false, "Tag " .. i .. " value too long (max " .. self.max_tag_value_length .. ")"
        end
        
        -- Validate tag name format (no control characters)
        if tag.name:find("[\0-\31\127-\159]") then
            return false, "Tag " .. i .. " name contains invalid characters"
        end
    end
    
    -- Check for required AO tags
    local has_data_protocol = false
    local has_variant = false
    
    for _, tag in ipairs(tags) do
        if tag.name == "Data-Protocol" and tag.value == "ao" then
            has_data_protocol = true
        end
        if tag.name == "Variant" then
            has_variant = true
        end
    end
    
    if not has_data_protocol then
        return false, "Missing required Data-Protocol tag with value 'ao'"
    end
    
    if not has_variant then
        return false, "Missing required Variant tag"
    end
    
    if self.debug then
        print("[DEBUG] Tags validation passed for", #tags, "tags")
    end
    
    return true, nil
end

-- Check if message is signed
-- @param message Message to check
-- @return Boolean indicating if message is signed
function validator:is_signed_message(message)
    return message.signature and message.owner and message.signature_type
end

-- Validate signed message specific fields
-- @param message Signed message to validate
-- @return Boolean validity, error message if invalid
function validator:validate_signed_message(message)
    -- Validate signature type
    if type(message.signature_type) ~= 'number' then
        return false, "Signature type must be a number"
    end
    
    local sig_type_supported = false
    for _, sig_type in ipairs(self.supported_signature_types) do
        if message.signature_type == sig_type then
            sig_type_supported = true
            break
        end
    end
    
    if not sig_type_supported then
        return false, "Unsupported signature type: " .. tostring(message.signature_type)
    end
    
    -- Validate signature
    if type(message.signature) ~= 'string' or #message.signature == 0 then
        return false, "Signature must be a non-empty string"
    end
    
    -- Validate owner (public key)
    if type(message.owner) ~= 'string' or #message.owner == 0 then
        return false, "Owner must be a non-empty string"
    end
    
    -- Validate base64url encoding of signature and owner
    if not self:is_valid_base64url(message.signature) then
        return false, "Signature is not valid base64url encoded"
    end
    
    if not self:is_valid_base64url(message.owner) then
        return false, "Owner is not valid base64url encoded"
    end
    
    if self.debug then
        print("[DEBUG] Signed message validation passed")
    end
    
    return true, nil
end

-- Verify message signature cryptographically
-- @param message Signed message to verify
-- @param public_key Optional public key for verification
-- @return Boolean validity, error message if invalid
function validator:verify_signature(message, public_key)
    if self.debug then
        print("[DEBUG] Starting signature verification")
    end
    
    if not self:is_signed_message(message) then
        return false, "Message is not signed"
    end
    
    -- Extract public key from message if not provided
    local verification_key = public_key
    if not verification_key then
        local key_data, key_err = self:extract_public_key_from_message(message)
        if not key_data then
            return false, "Failed to extract public key: " .. tostring(key_err)
        end
        verification_key = key_data
    end
    
    -- Create verification data
    local verification_data, data_err = self:create_verification_data(message)
    if not verification_data then
        return false, "Failed to create verification data: " .. tostring(data_err)
    end
    
    -- Perform cryptographic verification
    local algorithm = self:signature_type_to_algorithm(message.signature_type)
    local verified, verify_err = self:perform_cryptographic_verification(
        verification_data, message.signature, verification_key, algorithm
    )
    
    if not verified then
        return false, "Cryptographic verification failed: " .. tostring(verify_err)
    end
    
    if self.debug then
        print("[DEBUG] Signature verification successful")
    end
    
    return true, nil
end

-- Extract public key from message owner field
-- @param message Message containing owner field
-- @return Public key data or nil, error
function validator:extract_public_key_from_message(message)
    if not message.owner then
        return nil, "Message has no owner field"
    end
    
    -- Decode base64url owner field
    local decoded_owner = crypto.base64_url_decode(message.owner)
    
    -- Parse as JSON
    local success, public_key = pcall(json.decode, decoded_owner)
    if not success then
        return nil, "Failed to parse owner as JSON: " .. tostring(public_key)
    end
    
    -- Validate public key structure
    if not public_key.kty then
        return nil, "Public key missing key type"
    end
    
    return public_key, nil
end

-- Create data for signature verification
-- @param message Message to create verification data for
-- @return Verification data string or nil, error
function validator:create_verification_data(message)
    -- Recreate the data that was signed
    local components = {
        "dataitem",
        tostring(message.signature_type or 1),
        message.target or "",
        message.anchor or "",
        self:encode_tags_for_verification(message.tags or {}),
        message.data or ""
    }
    
    -- Join with length prefixes as per ANS104 spec
    local buffer_parts = {}
    for _, component in ipairs(components) do
        local component_str = tostring(component)
        local length_bytes = self:encode_length(#component_str)
        table.insert(buffer_parts, length_bytes .. component_str)
    end
    
    return table.concat(buffer_parts), nil
end

-- Encode tags for verification (same as signing)
-- @param tags Array of tag objects
-- @return Encoded tags string
function validator:encode_tags_for_verification(tags)
    local encoded_tags = {}
    
    for _, tag in ipairs(tags) do
        local name_bytes = self:encode_length(#tag.name) .. tag.name
        local value_bytes = self:encode_length(#tag.value) .. tag.value
        table.insert(encoded_tags, name_bytes .. value_bytes)
    end
    
    local tags_data = table.concat(encoded_tags)
    return self:encode_length(#encoded_tags) .. tags_data
end

-- Encode length as bytes (same as signer)
-- @param length Number to encode
-- @return Encoded length bytes
function validator:encode_length(length)
    local bytes = {}
    for i = 0, 3 do
        bytes[i + 1] = string.char((length >> (i * 8)) & 0xFF)
    end
    return table.concat(bytes)
end

-- Convert signature type to algorithm name
-- @param signature_type Numeric signature type
-- @return Algorithm string
function validator:signature_type_to_algorithm(signature_type)
    local type_to_algorithm = {
        [1] = "RS256", -- RSA-PSS
        [2] = "PS256", -- RSA-PSS with PSS padding
        [3] = "ES256"  -- ECDSA
    }
    
    return type_to_algorithm[signature_type] or "RS256"
end

-- Perform cryptographic signature verification
-- @param data Data that was signed
-- @param signature Signature to verify
-- @param public_key Public key for verification
-- @param algorithm Signature algorithm
-- @return Boolean validity, error message if invalid
function validator:perform_cryptographic_verification(data, signature, public_key, algorithm)
    if self.debug then
        print("[DEBUG] Performing cryptographic verification")
        print("  - Algorithm:", algorithm)
        print("  - Data length:", #data)
        print("  - Key type:", public_key.kty)
    end
    
    -- Decode signature
    local signature_bytes = crypto.base64_url_decode(signature)
    
    -- Perform verification based on key type
    local success, result = pcall(function()
        if public_key.kty == "RSA" then
            return crypto.verify_rsa(data, signature_bytes, public_key, algorithm)
        elseif public_key.kty == "EC" then
            return crypto.verify_ecdsa(data, signature_bytes, public_key, algorithm)
        else
            error("Unsupported key type for verification: " .. public_key.kty)
        end
    end)
    
    if not success then
        return false, "Cryptographic verification error: " .. tostring(result)
    end
    
    return result, nil
end

-- Validate base64url encoding
-- @param str String to validate
-- @return Boolean indicating valid base64url
function validator:is_valid_base64url(str)
    if type(str) ~= 'string' then
        return false
    end
    
    -- Base64url only contains A-Z, a-z, 0-9, -, _
    return str:match("^[A-Za-z0-9_-]*$") ~= nil
end

-- Set debug mode
-- @param enabled Boolean to enable/disable debug mode
function validator:set_debug(enabled)
    self.debug = enabled
end

return validator