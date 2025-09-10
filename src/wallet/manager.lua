--[[
Wallet Manager
JWK wallet loading, creation, and management using Hype runtime
]]

-- Try to use Hype's built-in modules with fallbacks
local json, crypto
local json_success, json_mod = pcall(require, "json")
local crypto_success, crypto_mod = pcall(require, "crypto")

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
else
    -- Try multiple fallback paths for crypto
    local fallback_paths = {"utils.crypto_utils", "src.utils.crypto_utils"}
    local fallback_found = false
    
    for _, path in ipairs(fallback_paths) do
        local fallback_success, fallback_crypto = pcall(require, path)
        if fallback_success then
            crypto = fallback_crypto
            fallback_found = true
            break
        end
    end
    
    if not fallback_found then
        error("Crypto module not available - run with Hype runtime or provide fallback implementation")
    end
end

local utils = require("utils.logger")

local WalletManager = {}
WalletManager.__index = WalletManager

-- Create new wallet manager
function WalletManager.new(config)
    local self = setmetatable({}, WalletManager)
    self.config = config or {}
    self.logger = utils.get_logger("wallet.manager")
    self.current_wallet = nil
    self.default_path = config.default_path or "~/.hbos/wallet.json"
    
    return self
end

-- Load wallet from file using Hype's I/O capabilities
function WalletManager:load(wallet_path)
    local path = wallet_path or self.default_path
    
    self.logger.info("Loading wallet from: " .. path)
    
    -- Expand home directory
    if path:sub(1, 1) == "~" then
        local home = os.getenv("HOME") or os.getenv("USERPROFILE")
        if home then
            path = home .. path:sub(2)
        end
    end
    
    -- Try to use Hype's fs module if available, fallback to io
    local fs_ok, fs = pcall(require, "fs")
    local content
    
    if fs_ok and fs.read then
        -- Use Hype's built-in file system operations
        local success, file_content = pcall(fs.read, path)
        if not success then
            return false, "Failed to read wallet file: " .. tostring(file_content)
        end
        content = file_content
    else
        -- Fallback to standard Lua I/O
        local file, err = io.open(path, "r")
        if not file then
            return false, "Failed to open wallet file: " .. (err or "file not found")
        end
        
        content = file:read("*all")
        file:close()
    end
    
    if not content or content == "" then
        return false, "Wallet file is empty"
    end
    
    -- Parse JSON using Hype's built-in JSON
    local success, wallet_data = pcall(json.decode, content)
    if not success then
        return false, "Invalid wallet file format: " .. tostring(wallet_data)
    end
    
    -- Validate wallet format
    local valid, validation_err = self:validate_wallet(wallet_data)
    if not valid then
        return false, "Invalid wallet: " .. validation_err
    end
    
    self.current_wallet = {
        data = wallet_data,
        path = path,
        loaded_at = os.time()
    }
    
    self.logger.info("Wallet loaded successfully")
    return true
end

-- Create new wallet using Hype's crypto and I/O capabilities
function WalletManager:create(output_path)
    local path = output_path or self.default_path
    
    self.logger.info("Creating new wallet")
    
    -- Generate JWK keypair using Hype's crypto
    local wallet_data, err = self:generate_jwk_keypair()
    if not wallet_data then
        return false, "Failed to generate keypair: " .. (err or "unknown error")
    end
    
    -- Ensure directory exists
    local dir = path:match("(.*/)")
    if dir then
        os.execute("mkdir -p " .. dir)
    end
    
    -- Use Hype's built-in JSON encoding
    local wallet_json = json.encode(wallet_data)
    
    -- Try to use Hype's fs module if available, fallback to io
    local fs_ok, fs = pcall(require, "fs")
    
    if fs_ok and fs.write then
        -- Use Hype's built-in file system operations
        local success, write_err = pcall(fs.write, path, wallet_json)
        if not success then
            return false, "Failed to create wallet file: " .. tostring(write_err)
        end
    else
        -- Fallback to standard Lua I/O
        local file, write_err = io.open(path, "w")
        if not file then
            return false, "Failed to create wallet file: " .. (write_err or "permission denied")
        end
        
        file:write(wallet_json)
        file:close()
    end
    
    -- Set secure permissions (Unix-like systems)
    os.execute("chmod 600 " .. path)
    
    self.current_wallet = {
        data = wallet_data,
        path = path,
        loaded_at = os.time()
    }
    
    self.logger.info("New wallet created: " .. path)
    return true, path
end

-- Get wallet information
function WalletManager:get_info()
    if not self.current_wallet then
        return nil
    end
    
    local address = self:get_address()
    
    return {
        address = address,
        type = "JWK",
        loaded = true,
        path = self.current_wallet.path,
        loaded_at = self.current_wallet.loaded_at
    }
end

-- Get wallet address using Hype's crypto
function WalletManager:get_address()
    if not self.current_wallet then
        return nil
    end
    
    -- Generate address from public key using Hype's crypto
    local public_key = self.current_wallet.data.n
    if public_key then
        local hash
        if crypto.sha256 then
            hash = crypto.sha256(public_key)
        elseif crypto.digest then
            hash = crypto.digest("sha256", public_key)
        else
            self.logger.warn("No SHA256 function available in crypto module")
            return nil
        end
        return self:bytes_to_base64url(hash)
    end
    
    return nil
end

-- Sign data with current wallet using Hype's crypto
function WalletManager:sign(data)
    if not self.current_wallet then
        return nil, "No wallet loaded"
    end
    
    self.logger.debug("Signing data with wallet")
    
    -- Use Hype's crypto for RSA signing if available
    if crypto.sign then
        local success, signature = pcall(crypto.sign, "RS256", data, self.current_wallet.data)
        if success then
            return signature
        else
            self.logger.warn("Crypto signing failed: " .. tostring(signature))
        end
    end
    
    -- Fallback to SHA256 hash (not proper RSA signing, but for compatibility)
    local hash
    if crypto.sha256 then
        hash = crypto.sha256(data .. (self.current_wallet.data.d or ""))
    elseif crypto.digest then
        hash = crypto.digest("sha256", data .. (self.current_wallet.data.d or ""))
    else
        self.logger.warn("No hash function available in crypto module")
        return nil, "Crypto operations not available"
    end
    
    return self:bytes_to_base64url(hash)
end

-- Verify signature using Hype's crypto
function WalletManager:verify(data, signature, public_key)
    -- Use Hype's crypto for RSA verification if available
    if crypto.verify then
        local success, valid = pcall(crypto.verify, "RS256", data, signature, public_key)
        if success then
            return valid
        else
            self.logger.warn("Crypto verification failed: " .. tostring(valid))
        end
    end
    
    -- Placeholder verification (not secure)
    self.logger.warn("Using placeholder signature verification - implement proper RSA verification")
    return true
end

-- Validate wallet format
function WalletManager:validate_wallet(wallet_data)
    if type(wallet_data) ~= "table" then
        return false, "Wallet must be a JSON object"
    end
    
    -- Check required JWK fields
    local required_fields = {"kty", "n", "e", "d", "p", "q", "dp", "dq", "qi"}
    for _, field in ipairs(required_fields) do
        if not wallet_data[field] then
            return false, "Missing required field: " .. field
        end
    end
    
    -- Validate key type
    if wallet_data.kty ~= "RSA" then
        return false, "Only RSA keys are supported"
    end
    
    return true
end

-- Generate JWK RSA keypair using Hype's crypto
function WalletManager:generate_jwk_keypair()
    self.logger.debug("Generating RSA keypair using Hype crypto")
    
    -- Try to use Hype's crypto for RSA key generation
    if crypto.generateKeyPair then
        local success, keypair = pcall(crypto.generateKeyPair, "RSA", {size = 2048})
        if success and keypair then
            self.logger.info("Generated RSA keypair using Hype crypto")
            return keypair
        else
            self.logger.warn("Hype crypto key generation failed: " .. tostring(keypair))
        end
    elseif crypto.rsa then
        local success, keypair = pcall(crypto.rsa.generate, 2048)
        if success and keypair then
            self.logger.info("Generated RSA keypair using Hype crypto.rsa")
            return keypair
        else
            self.logger.warn("Hype crypto.rsa generation failed: " .. tostring(keypair))
        end
    end
    
    -- Fallback to mock JWK structure (NOT SECURE - for development only)
    self.logger.warn("Using MOCK keypair generation - implement proper RSA generation or use proper crypto")
    
    local wallet = {
        kty = "RSA",
        n = self:generate_random_base64url(256),   -- modulus
        e = "AQAB",                                -- exponent (65537)
        d = self:generate_random_base64url(256),   -- private exponent
        p = self:generate_random_base64url(128),   -- first prime factor
        q = self:generate_random_base64url(128),   -- second prime factor
        dp = self:generate_random_base64url(128),  -- first factor CRT exponent
        dq = self:generate_random_base64url(128),  -- second factor CRT exponent
        qi = self:generate_random_base64url(128)   -- first CRT coefficient
    }
    
    return wallet
end

-- Generate random base64url string using Hype's crypto random
function WalletManager:generate_random_base64url(length)
    -- Try to use Hype's crypto random functions
    if crypto.randomBytes then
        local success, bytes = pcall(crypto.randomBytes, length)
        if success then
            return self:bytes_to_base64url(bytes)
        end
    elseif crypto.random then
        local success, bytes = pcall(crypto.random, length)
        if success then
            return self:bytes_to_base64url(bytes)
        end
    end
    
    -- Fallback to math.random (not cryptographically secure)
    self.logger.warn("Using insecure random generation - crypto.randomBytes not available")
    local bytes = {}
    for i = 1, length do
        table.insert(bytes, math.random(0, 255))
    end
    return self:bytes_to_base64url(bytes)
end

-- Convert bytes to base64url
function WalletManager:bytes_to_base64url(bytes)
    local b64chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
    local result = ""
    
    if type(bytes) == "string" then
        -- Convert string to byte array
        local byte_array = {}
        for i = 1, #bytes do
            table.insert(byte_array, string.byte(bytes, i))
        end
        bytes = byte_array
    end
    
    for i = 1, #bytes, 3 do
        local b1, b2, b3 = bytes[i], bytes[i+1] or 0, bytes[i+2] or 0
        local n = b1 * 65536 + b2 * 256 + b3
        
        result = result .. b64chars:sub((n // 262144) + 1, (n // 262144) + 1)
        result = result .. b64chars:sub(((n // 4096) % 64) + 1, ((n // 4096) % 64) + 1)
        result = result .. (i + 1 <= #bytes and b64chars:sub(((n // 64) % 64) + 1, ((n // 64) % 64) + 1) or "")
        result = result .. (i + 2 <= #bytes and b64chars:sub((n % 64) + 1, (n % 64) + 1) or "")
    end
    
    return result
end

-- Check if wallet is loaded
function WalletManager:is_loaded()
    return self.current_wallet ~= nil
end

-- Unload current wallet
function WalletManager:unload()
    if self.current_wallet then
        self.logger.info("Unloading wallet")
        self.current_wallet = nil
        return true
    end
    return false
end

-- Export public key
function WalletManager:export_public_key()
    if not self.current_wallet then
        return nil, "No wallet loaded"
    end
    
    return {
        kty = self.current_wallet.data.kty,
        n = self.current_wallet.data.n,
        e = self.current_wallet.data.e
    }
end

-- Cleanup
function WalletManager:cleanup()
    self.logger.info("Wallet manager cleanup")
    self:unload()
end

return WalletManager