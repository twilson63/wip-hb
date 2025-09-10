-- env.lua
-- Environment variable handling for Hyperbeam AO CLI Client
--
-- This module provides utilities for reading and parsing environment
-- variables used by the CLI application. It handles type conversion,
-- validation, and provides fallback behavior for missing variables.

local env = {}

-- Get environment variable with optional default value
-- @param name string - Environment variable name
-- @param default any - Default value if variable is not set
-- @return any - Environment variable value or default
function env.get(name, default)
    local value = os.getenv(name)
    if value == nil or value == "" then
        return default
    end
    return value
end

-- Get boolean environment variable
-- @param name string - Environment variable name
-- @param default boolean - Default value if variable is not set
-- @return boolean - Parsed boolean value
function env.get_boolean(name, default)
    local value = env.get(name)
    if value == nil then
        return default
    end
    
    -- Convert string to boolean
    local lower_value = string.lower(tostring(value))
    if lower_value == "true" or lower_value == "1" or lower_value == "yes" or lower_value == "on" then
        return true
    elseif lower_value == "false" or lower_value == "0" or lower_value == "no" or lower_value == "off" then
        return false
    else
        return default
    end
end

-- Get integer environment variable
-- @param name string - Environment variable name
-- @param default number - Default value if variable is not set
-- @return number - Parsed integer value
function env.get_integer(name, default)
    local value = env.get(name)
    if value == nil then
        return default
    end
    
    local num = tonumber(value)
    if num == nil or math.floor(num) ~= num then
        return default
    end
    
    return math.floor(num)
end

-- Get number environment variable
-- @param name string - Environment variable name
-- @param default number - Default value if variable is not set
-- @return number - Parsed number value
function env.get_number(name, default)
    local value = env.get(name)
    if value == nil then
        return default
    end
    
    local num = tonumber(value)
    if num == nil then
        return default
    end
    
    return num
end

-- Get list environment variable (comma-separated)
-- @param name string - Environment variable name
-- @param default table - Default value if variable is not set
-- @return table - Parsed list of values
function env.get_list(name, default)
    local value = env.get(name)
    if value == nil then
        return default or {}
    end
    
    local list = {}
    for item in string.gmatch(value, "([^,]+)") do
        table.insert(list, string.match(item, "^%s*(.-)%s*$")) -- trim whitespace
    end
    
    return list
end

-- Load configuration from environment variables
-- @param prefix string - Environment variable prefix (optional)
-- @return table - Configuration table with environment values
function env.load_config(prefix)
    prefix = prefix or "HBOS_"
    
    local config = {}
    
    -- Load standard configuration values
    config.url = env.get(prefix .. "URL")
    config.wallet = env.get(prefix .. "WALLET") 
    config.debug = env.get_boolean(prefix .. "DEBUG")
    config.timeout = env.get_integer(prefix .. "TIMEOUT")
    config.max_retries = env.get_integer(prefix .. "MAX_RETRIES")
    config.retry_delay = env.get_number(prefix .. "RETRY_DELAY")
    config.buffer_size = env.get_integer(prefix .. "BUFFER_SIZE")
    
    -- Load additional configuration paths
    config.config_file = env.get(prefix .. "CONFIG")
    
    -- Remove nil values to avoid overriding defaults
    for key, value in pairs(config) do
        if value == nil then
            config[key] = nil
        end
    end
    
    return config
end

-- Check if environment variable exists
-- @param name string - Environment variable name
-- @return boolean - True if variable exists and is non-empty
function env.exists(name)
    local value = os.getenv(name)
    return value ~= nil and value ~= ""
end

-- Get all environment variables with a specific prefix
-- @param prefix string - Environment variable prefix
-- @return table - Map of variable names (without prefix) to values
function env.get_prefixed(prefix)
    local result = {}
    
    -- Note: Lua doesn't provide direct access to all environment variables
    -- This is a placeholder implementation that would need platform-specific code
    -- In a real implementation, you might use io.popen() to call 'env' command
    -- or use a C library binding
    
    -- For now, we'll check common variables manually
    local common_vars = {
        "URL", "WALLET", "DEBUG", "TIMEOUT", "MAX_RETRIES", 
        "RETRY_DELAY", "BUFFER_SIZE", "CONFIG"
    }
    
    for _, var in ipairs(common_vars) do
        local full_name = prefix .. var
        local value = os.getenv(full_name)
        if value ~= nil and value ~= "" then
            result[string.lower(var)] = value
        end
    end
    
    return result
end

-- Expand environment variables in a string
-- @param str string - String potentially containing ${VAR} or $VAR patterns
-- @return string - String with environment variables expanded
function env.expand(str)
    if type(str) ~= "string" then
        return str
    end
    
    -- Handle ${VAR} pattern
    local result = string.gsub(str, "%$%{([%w_]+)%}", function(var)
        return os.getenv(var) or ("${" .. var .. "}")
    end)
    
    -- Handle $VAR pattern (must be followed by non-alphanumeric or end of string)
    result = string.gsub(result, "%$([%w_]+)([^%w_]?)", function(var, suffix)
        local value = os.getenv(var)
        if value then
            return value .. suffix
        else
            return "$" .. var .. suffix
        end
    end)
    
    return result
end

return env