-- config.lua
-- Main configuration management for Hyperbeam AO CLI Client
--
-- This module orchestrates the configuration loading process, merging
-- values from CLI arguments, environment variables, configuration files,
-- and defaults according to the specified priority order.

local defaults = require("config.defaults")
local env = require("config.env")
local args = require("config.args")
local validator = require("config.validator")

local config = {}

-- Configuration state
local _current_config = nil
local _config_loaded = false

-- Load and merge configuration from all sources
-- @param argv table - Command-line arguments (optional, defaults to global arg)
-- @return table - Complete configuration
-- @return ValidationResult - Validation results
function config.load(argv)
    -- Parse command-line arguments
    local parsed_args = args.parse(argv)
    
    -- Check for help or version requests first (before any validation)
    if args.is_help_requested(parsed_args) then
        local help_text = args.generate_help(defaults)
        return { help_requested = true, help_text = help_text }, validator.ValidationResult:new(true)
    end
    
    if args.is_version_requested(parsed_args) then
        local version_text = defaults.name .. " v" .. defaults.version
        return { version_requested = true, version_text = version_text }, validator.ValidationResult:new(true)
    end
    
    -- Start with defaults
    local merged_config = config._deep_copy(defaults)
    
    -- Load configuration file if specified in args or defaults
    local cli_config = args.to_config(parsed_args)
    local config_file = cli_config.config_file or config._find_config_file(defaults.config_paths)
    
    if config_file then
        local file_config, file_error = config._load_config_file(config_file)
        if file_config then
            merged_config = config._merge(merged_config, file_config)
        elseif file_error then
            -- Don't fail on missing config file, just warn
            merged_config._config_file_error = file_error
        end
    end
    
    -- Merge environment variables (higher priority than config file)
    local env_config = env.load_config(defaults.env_prefix)
    merged_config = config._merge(merged_config, env_config)
    
    -- Merge CLI arguments (highest priority)
    merged_config = config._merge(merged_config, cli_config)
    
    -- Expand environment variables in string values
    merged_config = config._expand_variables(merged_config)
    
    -- Skip validation if help or version was requested
    local validation_result
    if merged_config.help_requested or merged_config.version_requested then
        validation_result = validator.ValidationResult:new(true)
    else
        -- Validate the final configuration
        validation_result = validator.validate_config(merged_config, defaults)
    end
    
    -- Store the current configuration
    _current_config = merged_config
    _config_loaded = true
    
    return merged_config, validation_result
end

-- Get current configuration (must call load() first)
-- @return table - Current configuration
function config.get()
    if not _config_loaded then
        error("Configuration not loaded. Call config.load() first.")
    end
    return _current_config
end

-- Get a specific configuration value
-- @param key string - Configuration key (supports dot notation like "retry.delay")
-- @param default_value any - Default value if key not found
-- @return any - Configuration value
function config.get_value(key, default_value)
    local cfg = config.get()
    
    -- Support dot notation for nested keys
    local keys = {}
    for k in string.gmatch(key, "[^%.]+") do
        table.insert(keys, k)
    end
    
    local value = cfg
    for _, k in ipairs(keys) do
        if type(value) == "table" and value[k] ~= nil then
            value = value[k]
        else
            return default_value
        end
    end
    
    return value
end

-- Check if configuration is loaded
-- @return boolean - True if configuration has been loaded
function config.is_loaded()
    return _config_loaded
end

-- Reload configuration
-- @param argv table - Command-line arguments (optional)
-- @return table - Complete configuration
-- @return ValidationResult - Validation results
function config.reload(argv)
    _config_loaded = false
    _current_config = nil
    return config.load(argv)
end

-- Create configuration summary for display
-- @param cfg table - Configuration to summarize (optional, uses current if not provided)
-- @return string - Formatted configuration summary
function config.summary(cfg)
    cfg = cfg or config.get()
    
    local lines = {
        "Configuration Summary:",
        "---------------------"
    }
    
    -- Core settings
    table.insert(lines, "Endpoint:     " .. (cfg.url or "not set"))
    table.insert(lines, "Wallet:       " .. (cfg.wallet or "not set"))
    table.insert(lines, "Debug mode:   " .. tostring(cfg.debug or false))
    
    -- Network settings
    if cfg.timeout then
        table.insert(lines, "Timeout:      " .. cfg.timeout .. "s")
    end
    if cfg.max_retries then
        table.insert(lines, "Max retries:  " .. cfg.max_retries)
    end
    if cfg.retry_delay then
        table.insert(lines, "Retry delay:  " .. cfg.retry_delay .. "s")
    end
    
    -- Other settings
    if cfg.buffer_size then
        table.insert(lines, "Buffer size:  " .. cfg.buffer_size .. " bytes")
    end
    
    -- Configuration sources
    table.insert(lines, "")
    table.insert(lines, "Sources checked:")
    table.insert(lines, "  • Command-line arguments")
    table.insert(lines, "  • Environment variables (HBOS_*)")
    if cfg.config_file then
        table.insert(lines, "  • Configuration file: " .. cfg.config_file)
    else
        table.insert(lines, "  • No configuration file found")
    end
    table.insert(lines, "  • Built-in defaults")
    
    return table.concat(lines, "\n")
end

-- Find first existing configuration file from list of paths
-- @param paths table - List of configuration file paths to check
-- @return string|nil - Path to first existing config file
function config._find_config_file(paths)
    for _, path in ipairs(paths) do
        local expanded = env.expand(path)
        local file = io.open(expanded, "r")
        if file then
            file:close()
            return expanded
        end
    end
    return nil
end

-- Load configuration from Lua file
-- @param file_path string - Path to configuration file
-- @return table|nil - Configuration table
-- @return string|nil - Error message if loading failed
function config._load_config_file(file_path)
    local expanded_path = env.expand(file_path)
    
    -- Check if file exists
    local file = io.open(expanded_path, "r")
    if not file then
        return nil, "Configuration file not found: " .. expanded_path
    end
    file:close()
    
    -- Load and execute the Lua configuration file
    local chunk, load_error = loadfile(expanded_path)
    if not chunk then
        return nil, "Failed to load configuration file: " .. (load_error or "unknown error")
    end
    
    -- Execute the configuration file in a safe environment
    local success, result = pcall(chunk)
    if not success then
        return nil, "Error executing configuration file: " .. (result or "unknown error")
    end
    
    -- Configuration file should return a table
    if type(result) ~= "table" then
        return nil, "Configuration file must return a table"
    end
    
    return result, nil
end

-- Deep copy a table
-- @param orig table - Original table to copy
-- @return table - Deep copy of the original table
function config._deep_copy(orig)
    local copy
    if type(orig) == "table" then
        copy = {}
        for key, value in pairs(orig) do
            copy[key] = config._deep_copy(value)
        end
    else
        copy = orig
    end
    return copy
end

-- Merge two configuration tables (source overwrites target for non-nil values)
-- @param target table - Target configuration table
-- @param source table - Source configuration table  
-- @return table - Merged configuration table
function config._merge(target, source)
    if type(target) ~= "table" then
        target = {}
    end
    
    if type(source) ~= "table" then
        return target
    end
    
    local result = config._deep_copy(target)
    
    for key, value in pairs(source) do
        if value ~= nil then
            if type(value) == "table" and type(result[key]) == "table" then
                result[key] = config._merge(result[key], value)
            else
                result[key] = value
            end
        end
    end
    
    return result
end

-- Expand environment variables in configuration values
-- @param cfg table - Configuration table
-- @return table - Configuration with expanded variables
function config._expand_variables(cfg)
    local expanded = {}
    
    for key, value in pairs(cfg) do
        if type(value) == "string" then
            expanded[key] = env.expand(value)
        elseif type(value) == "table" then
            expanded[key] = config._expand_variables(value)
        else
            expanded[key] = value
        end
    end
    
    return expanded
end

-- Export configuration to a file
-- @param file_path string - Path to write configuration file
-- @param cfg table - Configuration to export (optional, uses current)
-- @return boolean - True if export succeeded
-- @return string - Error message if export failed
function config.export(file_path, cfg)
    cfg = cfg or config.get()
    
    local file = io.open(file_path, "w")
    if not file then
        return false, "Cannot write to file: " .. file_path
    end
    
    -- Write configuration as Lua table
    file:write("-- Hyperbeam AO CLI Configuration\n")
    file:write("-- Generated on " .. os.date() .. "\n\n")
    file:write("return ")
    file:write(config._serialize_table(cfg, 0))
    file:write("\n")
    
    file:close()
    return true, nil
end

-- Serialize a table to Lua code
-- @param tbl table - Table to serialize
-- @param indent number - Current indentation level
-- @return string - Serialized table as Lua code
function config._serialize_table(tbl, indent)
    if type(tbl) ~= "table" then
        return config._serialize_value(tbl)
    end
    
    local lines = { "{" }
    local indent_str = string.rep("  ", indent + 1)
    
    for key, value in pairs(tbl) do
        local key_str = type(key) == "string" and string.match(key, "^[%a_][%w_]*$") 
                           and key or ("[" .. config._serialize_value(key) .. "]")
        local value_str = type(value) == "table" 
                             and config._serialize_table(value, indent + 1) 
                             or config._serialize_value(value)
        table.insert(lines, indent_str .. key_str .. " = " .. value_str .. ",")
    end
    
    table.insert(lines, string.rep("  ", indent) .. "}")
    return table.concat(lines, "\n")
end

-- Serialize a single value to Lua code
-- @param value any - Value to serialize
-- @return string - Serialized value
function config._serialize_value(value)
    if type(value) == "string" then
        return string.format("%q", value)
    elseif type(value) == "number" then
        return tostring(value)
    elseif type(value) == "boolean" then
        return tostring(value)
    elseif value == nil then
        return "nil"
    else
        return "nil -- unsupported type: " .. type(value)
    end
end

return config