--[[
JWK Parser Module  
Handles parsing and validation of JSON Web Key (JWK) format files
Supports RSA and ECDSA key formats with comprehensive validation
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
local json = safe_require("json")

local jwk_parser = {}

-- Parse JSON string using proper JSON parser
local function parse_json(json_str)
    return json.decode(json_str)
end

-- Validate RSA JWK structure
local function validate_rsa_jwk(jwk)
    local required_fields = {"kty", "n", "e"}
    local valid, err = crypto_utils.validate_required_fields(jwk, required_fields)
    if not valid then
        return false, err
    end
    
    -- Validate key type
    if jwk.kty ~= "RSA" then
        return false, "Key type must be RSA"
    end
    
    -- Validate modulus (n) - must be base64url
    if not crypto_utils.is_valid_base64url(jwk.n) then
        return false, "RSA modulus (n) must be valid base64url"
    end
    
    -- Validate exponent (e) - must be base64url  
    if not crypto_utils.is_valid_base64url(jwk.e) then
        return false, "RSA exponent (e) must be valid base64url"
    end
    
    -- Check for private key components
    local private_fields = {"d", "p", "q", "dp", "dq", "qi"}
    local has_private_key = false
    
    for _, field in ipairs(private_fields) do
        if jwk[field] then
            if not crypto_utils.is_valid_base64url(jwk[field]) then
                return false, "RSA private key component " .. field .. " must be valid base64url"
            end
            has_private_key = true
        end
    end
    
    -- Validate algorithm if present
    if jwk.alg and not crypto_utils.is_supported_algorithm(jwk.alg) then
        return false, "Unsupported RSA algorithm: " .. jwk.alg
    end
    
    return true, nil, has_private_key
end

-- Validate ECDSA JWK structure
local function validate_ecdsa_jwk(jwk)
    local required_fields = {"kty", "crv", "x", "y"}
    local valid, err = crypto_utils.validate_required_fields(jwk, required_fields)
    if not valid then
        return false, err
    end
    
    -- Validate key type
    if jwk.kty ~= "EC" then
        return false, "Key type must be EC"
    end
    
    -- Validate curve
    if not crypto_utils.is_supported_curve(jwk.crv) then
        return false, "Unsupported curve: " .. jwk.crv
    end
    
    -- Validate x coordinate - must be base64url
    if not crypto_utils.is_valid_base64url(jwk.x) then
        return false, "EC x coordinate must be valid base64url"
    end
    
    -- Validate y coordinate - must be base64url
    if not crypto_utils.is_valid_base64url(jwk.y) then
        return false, "EC y coordinate must be valid base64url"
    end
    
    -- Check for private key component
    local has_private_key = false
    if jwk.d then
        if not crypto_utils.is_valid_base64url(jwk.d) then
            return false, "EC private key (d) must be valid base64url"
        end
        has_private_key = true
    end
    
    -- Validate algorithm if present
    if jwk.alg and not crypto_utils.is_supported_algorithm(jwk.alg) then
        return false, "Unsupported EC algorithm: " .. jwk.alg
    end
    
    return true, nil, has_private_key
end

-- Validate JWK structure and format
function jwk_parser.validate_jwk(jwk)
    if type(jwk) ~= "table" then
        return false, "JWK must be a table/object"
    end
    
    -- Check for required kty field
    if not jwk.kty then
        return false, "Missing required field: kty"
    end
    
    if not crypto_utils.is_supported_key_type(jwk.kty) then
        return false, "Unsupported key type: " .. jwk.kty
    end
    
    -- Validate based on key type
    local valid, err, has_private
    if jwk.kty == "RSA" then
        valid, err, has_private = validate_rsa_jwk(jwk)
    elseif jwk.kty == "EC" then
        valid, err, has_private = validate_ecdsa_jwk(jwk)
    else
        return false, "Unsupported key type for validation: " .. jwk.kty
    end
    
    if not valid then
        return false, err
    end
    
    -- Validate key_ops if present
    if jwk.key_ops then
        if type(jwk.key_ops) ~= "table" then
            return false, "key_ops must be an array"
        end
        
        local valid_ops = {
            sign = true,
            verify = true,
            encrypt = true,
            decrypt = true,
            wrapKey = true,
            unwrapKey = true,
            deriveKey = true,
            deriveBits = true
        }
        
        for _, op in ipairs(jwk.key_ops) do
            if not valid_ops[op] then
                return false, "Invalid key operation: " .. op
            end
        end
    end
    
    -- Validate use if present
    if jwk.use then
        local valid_uses = {sig = true, enc = true}
        if not valid_uses[jwk.use] then
            return false, "Invalid use value: " .. jwk.use
        end
    end
    
    return true, nil, has_private
end

-- Parse JWK from JSON string
function jwk_parser.parse_jwk_json(json_str)
    if type(json_str) ~= "string" then
        return nil, crypto_utils.create_safe_error("parse JWK JSON", "input must be string")
    end
    
    -- Parse JSON
    local jwk, parse_err = parse_json(json_str)
    if not jwk then
        return nil, crypto_utils.create_safe_error("parse JSON", parse_err)
    end
    
    -- Validate JWK structure
    local valid, validation_err, has_private = jwk_parser.validate_jwk(jwk)
    if not valid then
        return nil, crypto_utils.create_safe_error("validate JWK", validation_err)
    end
    
    return jwk, nil, has_private
end

-- Extract key information for logging/display (removes sensitive data)
function jwk_parser.extract_key_info(jwk)
    if type(jwk) ~= "table" then
        return nil, "Invalid JWK"
    end
    
    local info = {
        kty = jwk.kty,
        alg = jwk.alg,
        use = jwk.use,
        kid = jwk.kid,
        key_ops = jwk.key_ops
    }
    
    -- Add curve for EC keys
    if jwk.kty == "EC" then
        info.crv = jwk.crv
    end
    
    -- Add key size estimate for RSA keys
    if jwk.kty == "RSA" and jwk.n then
        -- Estimate key size from modulus length
        local n_length = #jwk.n
        -- Base64url encoding: every 4 chars = 3 bytes
        local byte_length = math.floor(n_length * 3 / 4)
        info.estimated_bits = byte_length * 8
    end
    
    return info
end

-- Check if JWK has private key components
function jwk_parser.has_private_key(jwk)
    if type(jwk) ~= "table" then
        return false
    end
    
    if jwk.kty == "RSA" then
        return jwk.d ~= nil
    elseif jwk.kty == "EC" then
        return jwk.d ~= nil
    end
    
    return false
end

-- Check if JWK is suitable for signing operations
function jwk_parser.is_signing_key(jwk)
    if type(jwk) ~= "table" then
        return false, "Invalid JWK"
    end
    
    -- Must have private key for signing
    if not jwk_parser.has_private_key(jwk) then
        return false, "Signing requires private key"
    end
    
    -- Check use field if present
    if jwk.use and jwk.use ~= "sig" then
        return false, "Key use is not for signing"
    end
    
    -- Check key_ops if present
    if jwk.key_ops then
        local has_sign = false
        for _, op in ipairs(jwk.key_ops) do
            if op == "sign" then
                has_sign = true
                break
            end
        end
        if not has_sign then
            return false, "Key operations do not include signing"
        end
    end
    
    return true
end

-- Create a minimal JWK for public key operations (removes private components)
function jwk_parser.extract_public_jwk(jwk)
    if type(jwk) ~= "table" then
        return nil, "Invalid JWK"
    end
    
    local public_jwk = {}
    
    -- Copy public fields
    local public_fields = {"kty", "alg", "use", "key_ops", "kid"}
    for _, field in ipairs(public_fields) do
        if jwk[field] then
            public_jwk[field] = jwk[field]
        end
    end
    
    -- Copy key-type specific public fields
    if jwk.kty == "RSA" then
        public_jwk.n = jwk.n
        public_jwk.e = jwk.e
    elseif jwk.kty == "EC" then
        public_jwk.crv = jwk.crv
        public_jwk.x = jwk.x
        public_jwk.y = jwk.y
    end
    
    return public_jwk
end

return jwk_parser