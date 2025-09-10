--[[
Wallet Module
Main wallet management system for Hyperbeam AO CLI Client
Handles JWK wallet loading, validation, and secure operations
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

local file_security = safe_require("file_security")
local crypto_utils = safe_require("crypto_utils")
local jwk_parser = safe_require("jwk_parser")
local key_handler = safe_require("key_handler")

local wallet = {}

-- Default wallet configuration
local DEFAULT_WALLET_PATH = "~/hbos.json"
local MAX_WALLET_SIZE = 64 * 1024  -- 64KB max wallet file size

-- Wallet state management
local _loaded_wallet = nil
local _wallet_path = nil
local _wallet_metadata = nil

-- Get wallet path from various sources (CLI > ENV > Default)
local function resolve_wallet_path(cli_path)
    -- Priority: CLI argument > Environment variable > Default path
    local path = cli_path or os.getenv("WALLET") or DEFAULT_WALLET_PATH
    
    -- Validate and expand the path
    local valid, err = file_security.validate_file_path(path)
    if not valid then
        return nil, crypto_utils.create_safe_error("validate wallet path", err)
    end
    
    local expanded_path, expand_err = file_security.expand_path(path)
    if not expanded_path then
        return nil, crypto_utils.create_safe_error("expand wallet path", expand_err)
    end
    
    return expanded_path
end

-- Load and parse wallet file
local function load_wallet_file(filepath)
    -- Read the wallet file securely
    local content, actual_path, read_err = file_security.secure_read_file(filepath, MAX_WALLET_SIZE)
    if not content then
        return nil, nil, crypto_utils.create_safe_error("read wallet file", read_err)
    end
    
    -- Parse the JWK
    local jwk, parse_err, has_private = jwk_parser.parse_jwk_json(content)
    if not jwk then
        crypto_utils.secure_clear(content)
        return nil, nil, crypto_utils.create_safe_error("parse wallet", parse_err)
    end
    
    -- Clear the file content from memory
    crypto_utils.secure_clear(content)
    
    return jwk, actual_path, nil, has_private
end

-- Validate wallet for intended use
local function validate_wallet_for_use(jwk, intended_use)
    intended_use = intended_use or "signing"
    
    local valid, err = key_handler.validate_key_for_use(jwk, intended_use)
    if not valid then
        return false, crypto_utils.create_safe_error("validate wallet for " .. intended_use, err)
    end
    
    return true
end

-- Create wallet metadata for tracking
local function create_wallet_metadata(jwk, filepath)
    local key_summary = key_handler.create_key_summary(jwk)
    if not key_summary then
        return nil, "Could not create key summary"
    end
    
    local metadata = {
        path = filepath,
        loaded_at = os.time(),
        key_type = key_summary.type,
        algorithm = key_summary.algorithm or key_summary.recommended_algorithm,
        has_private_key = key_summary.has_private_key,
        can_sign = key_summary.can_sign,
        fingerprint = key_summary.fingerprint,
        valid = key_summary.valid,
        error = key_summary.error
    }
    
    -- Add type-specific metadata
    if key_summary.type == "RSA" then
        metadata.key_size = key_summary.key_size
    elseif key_summary.type == "EC" then
        metadata.curve = key_summary.curve
        metadata.curve_bits = key_summary.curve_bits
    end
    
    return metadata
end

-- Load wallet from file path
function wallet.load_wallet(cli_path)
    -- Clear any existing wallet
    wallet.clear_wallet()
    
    -- Resolve wallet path
    local wallet_path, path_err = resolve_wallet_path(cli_path)
    if not wallet_path then
        return false, path_err
    end
    
    -- Check if wallet file exists
    if not file_security.file_exists(wallet_path) then
        local err_msg = "Wallet file not found: " .. wallet_path .. "\n\n" ..
                       "To create a wallet:\n" ..
                       "1. Generate an RSA or ECDSA key pair\n" ..
                       "2. Convert to JWK format\n" ..
                       "3. Save to " .. wallet_path .. "\n" ..
                       "4. Ensure file permissions are secure (chmod 600)\n\n" ..
                       "For more information, see the documentation."
        return false, err_msg
    end
    
    -- Load the wallet file
    local jwk, actual_path, load_err, has_private = load_wallet_file(wallet_path)
    if not jwk then
        return false, load_err
    end
    
    -- Validate wallet for signing operations
    local valid, validation_err = validate_wallet_for_use(jwk, "signing")
    if not valid then
        crypto_utils.secure_clear_table(jwk)
        return false, validation_err
    end
    
    -- Create metadata
    local metadata, metadata_err = create_wallet_metadata(jwk, actual_path)
    if not metadata then
        crypto_utils.secure_clear_table(jwk)
        return false, crypto_utils.create_safe_error("create wallet metadata", metadata_err)
    end
    
    -- Store wallet in memory
    _loaded_wallet = jwk
    _wallet_path = actual_path
    _wallet_metadata = metadata
    
    return true
end

-- Check if wallet is loaded
function wallet.is_wallet_loaded()
    return _loaded_wallet ~= nil
end

-- Get wallet metadata (safe for logging)
function wallet.get_wallet_info()
    if not _wallet_metadata then
        return nil, "No wallet loaded"
    end
    
    -- Return a copy to prevent modification
    local info = {}
    for k, v in pairs(_wallet_metadata) do
        info[k] = v
    end
    
    return info
end

-- Get the loaded JWK (for cryptographic operations)
function wallet.get_jwk()
    if not _loaded_wallet then
        return nil, "No wallet loaded"
    end
    
    -- Return a copy to prevent accidental modification
    local jwk_copy = {}
    for k, v in pairs(_loaded_wallet) do
        jwk_copy[k] = v
    end
    
    return jwk_copy
end

-- Get public JWK (removes private key components)
function wallet.get_public_jwk()
    if not _loaded_wallet then
        return nil, "No wallet loaded"
    end
    
    return jwk_parser.extract_public_jwk(_loaded_wallet)
end

-- Validate wallet for specific algorithm
function wallet.validate_for_algorithm(algorithm)
    if not _loaded_wallet then
        return false, "No wallet loaded"
    end
    
    if not algorithm then
        return false, "No algorithm specified"
    end
    
    local compatible, err = key_handler.is_algorithm_compatible(_loaded_wallet, algorithm)
    if not compatible then
        return false, crypto_utils.create_safe_error("validate algorithm compatibility", err)
    end
    
    return true
end

-- Check if wallet can perform signing operations
function wallet.can_sign()
    if not _loaded_wallet then
        return false, "No wallet loaded"
    end
    
    return jwk_parser.is_signing_key(_loaded_wallet)
end

-- Get recommended algorithm for loaded wallet
function wallet.get_recommended_algorithm()
    if not _loaded_wallet then
        return nil, "No wallet loaded"
    end
    
    return key_handler.get_recommended_algorithm(_loaded_wallet)
end

-- Clear loaded wallet from memory
function wallet.clear_wallet()
    if _loaded_wallet then
        crypto_utils.secure_clear_table(_loaded_wallet)
        _loaded_wallet = nil
    end
    
    if _wallet_metadata then
        crypto_utils.secure_clear_table(_wallet_metadata)
        _wallet_metadata = nil
    end
    
    _wallet_path = nil
    
    -- Force garbage collection
    collectgarbage("collect")
end

-- Reload the current wallet
function wallet.reload_wallet()
    if not _wallet_path then
        return false, "No wallet path available for reload"
    end
    
    local current_path = _wallet_path
    return wallet.load_wallet(current_path)
end

-- Get wallet file path
function wallet.get_wallet_path()
    return _wallet_path
end

-- Validate external JWK without loading
function wallet.validate_jwk_content(jwk_content)
    if type(jwk_content) == "string" then
        local jwk, err = jwk_parser.parse_jwk_json(jwk_content)
        if not jwk then
            return false, crypto_utils.create_safe_error("parse JWK content", err)
        end
        jwk_content = jwk
    end
    
    if type(jwk_content) ~= "table" then
        return false, "JWK must be a table or JSON string"
    end
    
    local valid, err = key_handler.validate_key_for_use(jwk_content, "signing")
    if not valid then
        return false, crypto_utils.create_safe_error("validate JWK content", err)
    end
    
    return true
end

-- Create usage instructions for wallet creation
function wallet.get_wallet_creation_instructions()
    local instructions = [[
Hyperbeam AO CLI - Wallet Creation Instructions

A wallet file contains your cryptographic keys in JWK (JSON Web Key) format.

SUPPORTED KEY TYPES:
- RSA keys (2048-bit minimum, 4096-bit recommended)
- ECDSA keys (P-256, P-384, P-521 curves)

WALLET CREATION METHODS:

1. Using OpenSSL (RSA example):
   # Generate private key
   openssl genpkey -algorithm RSA -pkcs8 -out private.pem -pkeyopt rsa_keygen_bits:4096
   
   # Convert to JWK format (requires additional tooling)
   # Use online converters or libraries like jose-util

2. Using Node.js with jose library:
   npm install jose
   node -e "
   const {generateKeyPair, exportJWK} = require('jose');
   (async () => {
     const {privateKey} = await generateKeyPair('RS256', {modulusLength: 4096});
     const jwk = await exportJWK(privateKey);
     console.log(JSON.stringify(jwk, null, 2));
   })();
   " > ~/hbos.json

3. Using Python with cryptography library:
   pip install cryptography jwcrypto
   python3 -c "
   from jwcrypto import jwk
   import json
   key = jwk.JWK.generate(kty='RSA', size=4096)
   with open('~/hbos.json', 'w') as f:
       json.dump(key.export_private(), f, indent=2)
   "

SECURITY REQUIREMENTS:
- Store wallet file with secure permissions: chmod 600 ~/hbos.json
- Never share your private key
- Use strong key sizes (RSA ≥2048 bits, EC ≥256 bits)
- Keep backups in secure locations

DEFAULT WALLET LOCATION: ~/hbos.json
CUSTOM WALLET: Use --wallet /path/to/wallet.json or WALLET environment variable

For more detailed instructions, visit: https://hyperbeam.ar.io/docs/wallet-setup
]]
    
    return instructions
end

-- Module cleanup function
function wallet.cleanup()
    wallet.clear_wallet()
end

return wallet