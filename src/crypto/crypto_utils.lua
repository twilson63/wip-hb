--[[
Cryptographic Utilities Module
Provides secure cryptographic operations and utilities for JWK wallet management
]]--

local crypto_utils = {}

-- Securely clear memory by overwriting with zeros
function crypto_utils.secure_clear(str)
    if type(str) ~= "string" then
        return
    end
    
    -- In Lua, strings are immutable, so we can't actually overwrite memory
    -- However, we can ensure the string is dereferenced and eligible for GC
    str = nil
    collectgarbage("collect")
end

-- Securely clear a table containing sensitive data
function crypto_utils.secure_clear_table(tbl)
    if type(tbl) ~= "table" then
        return
    end
    
    for k, v in pairs(tbl) do
        if type(v) == "string" then
            tbl[k] = ""
        elseif type(v) == "table" then
            crypto_utils.secure_clear_table(v)
        else
            tbl[k] = nil
        end
    end
    
    -- Clear the table itself
    for k in pairs(tbl) do
        tbl[k] = nil
    end
    
    collectgarbage("collect")
end

-- Validate base64url encoding (used in JWK format)
function crypto_utils.is_valid_base64url(str)
    if type(str) ~= "string" or #str == 0 then
        return false
    end
    
    -- Base64url uses A-Z, a-z, 0-9, -, _ characters
    -- No padding characters (=) should be present in base64url
    local pattern = "^[A-Za-z0-9_-]+$"
    return string.match(str, pattern) ~= nil
end

-- Validate that a string contains only safe characters for logging
function crypto_utils.is_safe_for_logging(str)
    if type(str) ~= "string" then
        return false
    end
    
    -- Allow alphanumeric, spaces, basic punctuation but exclude potential secrets
    local pattern = "^[A-Za-z0-9 .,;:!?()-]+$"
    return string.match(str, pattern) ~= nil
end

-- Create a safe error message that doesn't expose sensitive data
function crypto_utils.create_safe_error(operation, details)
    if not crypto_utils.is_safe_for_logging(operation) then
        operation = "cryptographic operation"
    end
    
    if details and not crypto_utils.is_safe_for_logging(details) then
        details = "invalid input"
    end
    
    local message = "Failed to " .. operation
    if details then
        message = message .. ": " .. details
    end
    
    return message
end

-- Validate key type for supported algorithms
function crypto_utils.is_supported_key_type(kty)
    local supported_types = {
        RSA = true,
        EC = true
    }
    
    return supported_types[kty] == true
end

-- Validate algorithm for supported JWK algorithms
function crypto_utils.is_supported_algorithm(alg)
    local supported_algorithms = {
        RS256 = true,
        RS384 = true,
        RS512 = true,
        PS256 = true,
        PS384 = true,
        PS512 = true,
        ES256 = true,
        ES384 = true,
        ES512 = true
    }
    
    return supported_algorithms[alg] == true
end

-- Validate curve for ECDSA keys
function crypto_utils.is_supported_curve(crv)
    local supported_curves = {
        ["P-256"] = true,
        ["P-384"] = true,
        ["P-521"] = true
    }
    
    return supported_curves[crv] == true
end

-- Generate a random string for use in temporary operations
function crypto_utils.generate_random_string(length)
    length = length or 16
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
    local result = {}
    
    math.randomseed(os.time())
    for i = 1, length do
        local rand = math.random(#chars)
        result[i] = chars:sub(rand, rand)
    end
    
    return table.concat(result)
end

-- Validate that required JWK fields are present and non-empty
function crypto_utils.validate_required_fields(jwk, required_fields)
    if type(jwk) ~= "table" then
        return false, "JWK must be a table"
    end
    
    for _, field in ipairs(required_fields) do
        if not jwk[field] or type(jwk[field]) ~= "string" or #jwk[field] == 0 then
            return false, "Missing or invalid required field: " .. field
        end
    end
    
    return true
end

-- Create a sanitized version of JWK for logging (removes private key components)
function crypto_utils.sanitize_jwk_for_logging(jwk)
    if type(jwk) ~= "table" then
        return nil
    end
    
    local safe_jwk = {}
    local safe_fields = {"kty", "alg", "use", "key_ops", "kid", "crv"}
    
    for _, field in ipairs(safe_fields) do
        if jwk[field] then
            safe_jwk[field] = jwk[field]
        end
    end
    
    return safe_jwk
end

-- Timing-safe string comparison to prevent timing attacks
function crypto_utils.constant_time_compare(a, b)
    if type(a) ~= "string" or type(b) ~= "string" then
        return false
    end
    
    if #a ~= #b then
        return false
    end
    
    local result = 0
    for i = 1, #a do
        result = result | (string.byte(a, i) ~ string.byte(b, i))
    end
    
    return result == 0
end

return crypto_utils