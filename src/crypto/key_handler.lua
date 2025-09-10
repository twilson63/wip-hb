--[[
Key Handler Module
Handles RSA and ECDSA key operations for JWK wallets
Provides secure key validation and cryptographic operations
]]--

-- Adjust require paths to work with different module loading scenarios
local function safe_require(module_name)
    local paths = {
        module_name,
        "src.utils." .. module_name,
        "src.crypto." .. module_name,
        "utils." .. module_name,
        "crypto." .. module_name
    }
    
    for _, path in ipairs(paths) do
        local success, result = pcall(require, path)
        if success then
            return result
        end
    end
    
    -- Try direct require as fallback
    return require(module_name)
end

local crypto_utils = safe_require("crypto_utils")
local jwk_parser = safe_require("jwk_parser")

local key_handler = {}

-- Key size validation for RSA keys
local RSA_MIN_KEY_SIZE = 2048  -- Minimum secure RSA key size
local RSA_MAX_KEY_SIZE = 8192  -- Maximum reasonable RSA key size

-- Supported elliptic curves and their properties
local EC_CURVES = {
    ["P-256"] = {
        size_bits = 256,
        hash_alg = "SHA256",
        openssl_name = "prime256v1"
    },
    ["P-384"] = {
        size_bits = 384,
        hash_alg = "SHA384", 
        openssl_name = "secp384r1"
    },
    ["P-521"] = {
        size_bits = 521,
        hash_alg = "SHA512",
        openssl_name = "secp521r1"
    }
}

-- Estimate RSA key size from modulus
local function estimate_rsa_key_size(modulus_b64url)
    if not modulus_b64url then
        return 0
    end
    
    -- Base64url decoding: 4 chars = 3 bytes, but we approximate
    local encoded_length = #modulus_b64url
    local byte_length = math.floor(encoded_length * 3 / 4)
    
    -- Account for potential padding in actual implementation
    local bit_length = byte_length * 8
    
    -- Round to common key sizes
    if bit_length < 1536 then
        return 1024
    elseif bit_length < 3072 then
        return 2048
    elseif bit_length < 4608 then
        return 4096
    else
        return 8192
    end
end

-- Validate RSA key security
function key_handler.validate_rsa_key(jwk)
    if not jwk or jwk.kty ~= "RSA" then
        return false, "Invalid RSA key"
    end
    
    -- Estimate key size
    local key_size = estimate_rsa_key_size(jwk.n)
    
    if key_size < RSA_MIN_KEY_SIZE then
        return false, string.format("RSA key size %d bits is below minimum %d bits", 
            key_size, RSA_MIN_KEY_SIZE)
    end
    
    if key_size > RSA_MAX_KEY_SIZE then
        return false, string.format("RSA key size %d bits exceeds maximum %d bits",
            key_size, RSA_MAX_KEY_SIZE)
    end
    
    -- Validate public exponent (e)
    if not jwk.e then
        return false, "Missing RSA public exponent"
    end
    
    -- Check for common weak exponents (this is basic validation)
    -- In production, you'd decode the base64url and check the actual value
    local weak_exponents = {
        "AQ==",    -- e = 1 (extremely weak)
        "Ag==",    -- e = 2 (weak) 
        "BA==",    -- e = 4 (weak)
    }
    
    for _, weak_e in ipairs(weak_exponents) do
        if jwk.e == weak_e then
            return false, "Weak RSA public exponent detected"
        end
    end
    
    -- If private key is present, validate private components
    if jwk_parser.has_private_key(jwk) then
        local private_components = {"d", "p", "q"}
        for _, component in ipairs(private_components) do
            if jwk[component] and not crypto_utils.is_valid_base64url(jwk[component]) then
                return false, "Invalid RSA private key component: " .. component
            end
        end
    end
    
    return true, nil, key_size
end

-- Validate ECDSA key security
function key_handler.validate_ecdsa_key(jwk)
    if not jwk or jwk.kty ~= "EC" then
        return false, "Invalid ECDSA key"
    end
    
    -- Validate curve
    if not jwk.crv then
        return false, "Missing ECDSA curve"
    end
    
    local curve_info = EC_CURVES[jwk.crv]
    if not curve_info then
        return false, "Unsupported ECDSA curve: " .. jwk.crv
    end
    
    -- Validate public key coordinates
    if not jwk.x or not crypto_utils.is_valid_base64url(jwk.x) then
        return false, "Invalid ECDSA x coordinate"
    end
    
    if not jwk.y or not crypto_utils.is_valid_base64url(jwk.y) then
        return false, "Invalid ECDSA y coordinate"
    end
    
    -- If private key is present, validate it
    if jwk_parser.has_private_key(jwk) then
        if not jwk.d or not crypto_utils.is_valid_base64url(jwk.d) then
            return false, "Invalid ECDSA private key"
        end
    end
    
    return true, nil, curve_info.size_bits
end

-- Get recommended algorithm for a key
function key_handler.get_recommended_algorithm(jwk)
    if not jwk or not jwk.kty then
        return nil, "Invalid key"
    end
    
    if jwk.kty == "RSA" then
        local valid, err, key_size = key_handler.validate_rsa_key(jwk)
        if not valid then
            return nil, err
        end
        
        -- Recommend algorithm based on key size
        if key_size >= 4096 then
            return "RS512"  -- Strong hash for large keys
        elseif key_size >= 2048 then
            return "RS256"  -- Standard for 2048-bit keys
        else
            return nil, "Key too small for secure operations"
        end
        
    elseif jwk.kty == "EC" then
        local valid, err = key_handler.validate_ecdsa_key(jwk)
        if not valid then
            return nil, err
        end
        
        local curve_info = EC_CURVES[jwk.crv]
        if not curve_info then
            return nil, "Unsupported curve"
        end
        
        -- Recommend algorithm based on curve
        if jwk.crv == "P-256" then
            return "ES256"
        elseif jwk.crv == "P-384" then
            return "ES384"
        elseif jwk.crv == "P-521" then
            return "ES512"
        end
    end
    
    return nil, "Unsupported key type"
end

-- Validate key for specific use case
function key_handler.validate_key_for_use(jwk, intended_use)
    if not jwk then
        return false, "No key provided"
    end
    
    -- Basic JWK validation
    local jwk_valid, jwk_err = jwk_parser.validate_jwk(jwk)
    if not jwk_valid then
        return false, jwk_err
    end
    
    -- Validate key security based on type
    local key_valid, key_err
    if jwk.kty == "RSA" then
        key_valid, key_err = key_handler.validate_rsa_key(jwk)
    elseif jwk.kty == "EC" then
        key_valid, key_err = key_handler.validate_ecdsa_key(jwk)
    else
        return false, "Unsupported key type: " .. jwk.kty
    end
    
    if not key_valid then
        return false, key_err
    end
    
    -- Check if key supports intended use
    if intended_use == "signing" then
        local can_sign, sign_err = jwk_parser.is_signing_key(jwk)
        if not can_sign then
            return false, sign_err
        end
    end
    
    return true
end

-- Get key fingerprint for identification
function key_handler.get_key_fingerprint(jwk)
    if not jwk then
        return nil, "No key provided"
    end
    
    -- Create a simple fingerprint from key components
    local fingerprint_data = {}
    
    if jwk.kty == "RSA" then
        table.insert(fingerprint_data, jwk.kty or "")
        table.insert(fingerprint_data, jwk.n or "")
        table.insert(fingerprint_data, jwk.e or "")
    elseif jwk.kty == "EC" then
        table.insert(fingerprint_data, jwk.kty or "")
        table.insert(fingerprint_data, jwk.crv or "")
        table.insert(fingerprint_data, jwk.x or "")
        table.insert(fingerprint_data, jwk.y or "")
    else
        return nil, "Unsupported key type for fingerprint"
    end
    
    -- Create a simple hash-like fingerprint
    local combined = table.concat(fingerprint_data, "|")
    local hash = 0
    
    for i = 1, #combined do
        hash = (hash * 31 + string.byte(combined, i)) % (2^32)
    end
    
    return string.format("%08x", hash)
end

-- Check key compatibility with algorithm
function key_handler.is_algorithm_compatible(jwk, algorithm)
    if not jwk or not algorithm then
        return false, "Missing key or algorithm"
    end
    
    if jwk.kty == "RSA" then
        local rsa_algorithms = {
            RS256 = true, RS384 = true, RS512 = true,
            PS256 = true, PS384 = true, PS512 = true
        }
        return rsa_algorithms[algorithm] == true, nil
        
    elseif jwk.kty == "EC" then
        local ec_algorithms = {
            ES256 = true, ES384 = true, ES512 = true
        }
        
        if not ec_algorithms[algorithm] then
            return false, "Algorithm not compatible with EC keys"
        end
        
        -- Check curve compatibility with algorithm
        local curve_alg_map = {
            ["P-256"] = "ES256",
            ["P-384"] = "ES384", 
            ["P-521"] = "ES512"
        }
        
        local expected_alg = curve_alg_map[jwk.crv]
        if expected_alg ~= algorithm then
            return false, string.format("Curve %s not compatible with algorithm %s", 
                jwk.crv or "unknown", algorithm)
        end
        
        return true, nil
    end
    
    return false, "Unsupported key type: " .. (jwk.kty or "unknown")
end

-- Create key usage summary for display
function key_handler.create_key_summary(jwk)
    if not jwk then
        return nil, "No key provided"
    end
    
    local summary = {
        type = jwk.kty,
        has_private_key = jwk_parser.has_private_key(jwk),
        can_sign = false,
        algorithm = jwk.alg,
        use = jwk.use,
        key_ops = jwk.key_ops,
        kid = jwk.kid
    }
    
    -- Check signing capability
    if summary.has_private_key then
        summary.can_sign = jwk_parser.is_signing_key(jwk)
    end
    
    -- Add type-specific information
    if jwk.kty == "RSA" then
        local valid, err, key_size = key_handler.validate_rsa_key(jwk)
        summary.valid = valid
        summary.error = err
        summary.key_size = key_size
        
        if valid and not summary.algorithm then
            summary.recommended_algorithm = key_handler.get_recommended_algorithm(jwk)
        end
        
    elseif jwk.kty == "EC" then
        local valid, err, curve_bits = key_handler.validate_ecdsa_key(jwk)
        summary.valid = valid
        summary.error = err
        summary.curve = jwk.crv
        summary.curve_bits = curve_bits
        
        if valid and not summary.algorithm then
            summary.recommended_algorithm = key_handler.get_recommended_algorithm(jwk)
        end
    end
    
    -- Generate fingerprint
    summary.fingerprint = key_handler.get_key_fingerprint(jwk)
    
    return summary
end

return key_handler