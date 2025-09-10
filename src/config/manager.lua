--[[
Configuration Manager
Handles loading and managing HBOS configuration using Hype runtime
]]

-- Try to use Hype's built-in modules with fallbacks
local json, http, crypto
local json_success, json_mod = pcall(require, "json")
local http_success, http_mod = pcall(require, "http") 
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
        error("JSON module not available - install Hype runtime or provide fallback JSON implementation")
    end
end

if http_success then
    http = http_mod
end

if crypto_success then 
    crypto = crypto_mod
end

local utils = require("utils.logger")

local ConfigManager = {}

-- Default configuration
local DEFAULT_CONFIG = {
    hyperbeam = {
        default_node = "https://hyperbeam.ar.io",
        timeout = 30000,
        max_retries = 3
    },
    ao = {
        default_scheduler = "TZ69Q3pAWPG39jB3LY8mO-jIDVV9L3clHMD88TGP-4s",
        message_timeout = 30000
    },
    wallet = {
        default_path = "~/.hbos/wallet.json"
    },
    cli = {
        history_size = 1000,
        auto_connect = false
    },
    logging = {
        level = "INFO",
        enable_debug = false
    }
}

-- Configuration file paths to check
local CONFIG_PATHS = {
    "./hbos.toml",
    "./config/hbos.toml", 
    "~/.hbos/config.toml",
    "~/.config/hbos/config.toml"
}

-- Load configuration
function ConfigManager.load()
    local logger = utils.get_logger("config.manager")
    local config = {}
    
    -- Start with default configuration
    for k, v in pairs(DEFAULT_CONFIG) do
        config[k] = {}
        if type(v) == "table" then
            for k2, v2 in pairs(v) do
                config[k][k2] = v2
            end
        else
            config[k] = v
        end
    end
    
    -- Try to load configuration from file
    local config_file = ConfigManager.find_config_file()
    if config_file then
        logger.info("Loading configuration from: " .. config_file)
        local file_config = ConfigManager.load_config_file(config_file)
        if file_config then
            config = ConfigManager.merge_config(config, file_config)
        end
    else
        logger.info("No configuration file found, using defaults")
    end
    
    -- Override with environment variables
    config = ConfigManager.apply_env_overrides(config)
    
    logger.debug("Configuration loaded successfully")
    return config
end

-- Find configuration file
function ConfigManager.find_config_file()
    for _, path in ipairs(CONFIG_PATHS) do
        local expanded_path = ConfigManager.expand_path(path)
        local file = io.open(expanded_path, "r")
        if file then
            file:close()
            return expanded_path
        end
    end
    return nil
end

-- Load configuration from file using Hype's I/O capabilities
function ConfigManager.load_config_file(path)
    local logger = utils.get_logger("config.manager")
    
    -- Try to use Hype's fs module if available, fallback to io
    local fs_ok, fs = pcall(require, "fs")
    local content
    
    if fs_ok and fs.read then
        -- Use Hype's built-in file system operations
        local success, file_content = pcall(fs.read, path)
        if not success then
            logger.error("Failed to read config file using Hype fs: " .. tostring(file_content))
            return nil
        end
        content = file_content
    else
        -- Fallback to standard Lua I/O
        local file, err = io.open(path, "r")
        if not file then
            logger.error("Failed to open config file: " .. (err or "unknown error"))
            return nil
        end
        
        content = file:read("*all")
        file:close()
    end
    
    if not content or content == "" then
        logger.warn("Configuration file is empty")
        return {}
    end
    
    -- Use Hype's built-in JSON parsing
    local success, config = pcall(json.decode, content)
    if not success then
        logger.error("Failed to parse configuration file: " .. tostring(config))
        return nil
    end
    
    return config
end

-- Merge configurations
function ConfigManager.merge_config(base, override)
    local result = {}
    
    -- Copy base config
    for k, v in pairs(base) do
        if type(v) == "table" then
            result[k] = {}
            for k2, v2 in pairs(v) do
                result[k][k2] = v2
            end
        else
            result[k] = v
        end
    end
    
    -- Apply overrides
    for k, v in pairs(override) do
        if type(v) == "table" and type(result[k]) == "table" then
            for k2, v2 in pairs(v) do
                result[k][k2] = v2
            end
        else
            result[k] = v
        end
    end
    
    return result
end

-- Apply environment variable overrides
function ConfigManager.apply_env_overrides(config)
    -- Hyperbeam settings
    if os.getenv("HBOS_HYPERBEAM_NODE") then
        config.hyperbeam.default_node = os.getenv("HBOS_HYPERBEAM_NODE")
    end
    
    if os.getenv("HBOS_HYPERBEAM_TIMEOUT") then
        local timeout = tonumber(os.getenv("HBOS_HYPERBEAM_TIMEOUT"))
        if timeout then
            config.hyperbeam.timeout = timeout
        end
    end
    
    -- AO settings
    if os.getenv("HBOS_AO_SCHEDULER") then
        config.ao.default_scheduler = os.getenv("HBOS_AO_SCHEDULER")
    end
    
    -- Wallet settings
    if os.getenv("HBOS_WALLET_PATH") then
        config.wallet.default_path = os.getenv("HBOS_WALLET_PATH")
    end
    
    -- Logging settings
    if os.getenv("HBOS_LOG_LEVEL") then
        config.logging.level = os.getenv("HBOS_LOG_LEVEL")
    end
    
    if os.getenv("HBOS_DEBUG") then
        config.logging.enable_debug = os.getenv("HBOS_DEBUG") == "1"
    end
    
    return config
end

-- Expand path (handle ~ and environment variables)
function ConfigManager.expand_path(path)
    -- Expand home directory
    if path:sub(1, 1) == "~" then
        local home = os.getenv("HOME") or os.getenv("USERPROFILE")
        if home then
            path = home .. path:sub(2)
        end
    end
    
    -- Expand environment variables
    path = path:gsub("%$([%w_]+)", function(var)
        return os.getenv(var) or ("$" .. var)
    end)
    
    return path
end

-- Save configuration to file using Hype's I/O capabilities
function ConfigManager.save(config, path)
    local logger = utils.get_logger("config.manager")
    
    if not path then
        path = ConfigManager.expand_path("~/.hbos/config.json")
    end
    
    -- Ensure directory exists
    local dir = path:match("(.*/)")
    if dir then
        os.execute("mkdir -p " .. dir)
    end
    
    -- Use Hype's built-in JSON encoding
    local json_str = json.encode(config)
    
    -- Try to use Hype's fs module if available, fallback to io
    local fs_ok, fs = pcall(require, "fs")
    
    if fs_ok and fs.write then
        -- Use Hype's built-in file system operations
        local success, err = pcall(fs.write, path, json_str)
        if not success then
            logger.error("Failed to save config file using Hype fs: " .. tostring(err))
            return false
        end
    else
        -- Fallback to standard Lua I/O
        local file, err = io.open(path, "w")
        if not file then
            logger.error("Failed to save config file: " .. (err or "unknown error"))
            return false
        end
        
        file:write(json_str)
        file:close()
    end
    
    logger.info("Configuration saved to: " .. path)
    return true
end

-- Get configuration value by path
function ConfigManager.get_value(config, path)
    local parts = {}
    for part in path:gmatch("[^%.]+") do
        table.insert(parts, part)
    end
    
    local current = config
    for _, part in ipairs(parts) do
        if type(current) == "table" and current[part] then
            current = current[part]
        else
            return nil
        end
    end
    
    return current
end

-- Set configuration value by path
function ConfigManager.set_value(config, path, value)
    local parts = {}
    for part in path:gmatch("[^%.]+") do
        table.insert(parts, part)
    end
    
    local current = config
    for i = 1, #parts - 1 do
        local part = parts[i]
        if type(current[part]) ~= "table" then
            current[part] = {}
        end
        current = current[part]
    end
    
    current[parts[#parts]] = value
end

return ConfigManager