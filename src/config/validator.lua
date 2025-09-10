-- validator.lua
-- Configuration validation for Hyperbeam AO CLI Client
--
-- This module provides comprehensive validation for configuration values,
-- including URL format validation, file path checks, and type validation.
-- It provides detailed error messages to help users fix configuration issues.

local validator = {}

-- Validation result structure
local ValidationResult = {}
ValidationResult.__index = ValidationResult

function ValidationResult:new(valid, errors, warnings)
    return setmetatable({
        valid = valid or false,
        errors = errors or {},
        warnings = warnings or {}
    }, self)
end

function ValidationResult:is_valid()
    return self.valid and #self.errors == 0
end

function ValidationResult:add_error(message)
    table.insert(self.errors, message)
    self.valid = false
end

function ValidationResult:add_warning(message)
    table.insert(self.warnings, message)
end

function ValidationResult:get_messages()
    local messages = {}
    
    if #self.errors > 0 then
        table.insert(messages, "Errors:")
        for _, error in ipairs(self.errors) do
            table.insert(messages, "  • " .. error)
        end
    end
    
    if #self.warnings > 0 then
        if #messages > 0 then
            table.insert(messages, "")
        end
        table.insert(messages, "Warnings:")
        for _, warning in ipairs(self.warnings) do
            table.insert(messages, "  • " .. warning)
        end
    end
    
    return table.concat(messages, "\n")
end

-- Validate complete configuration
-- @param config table - Configuration to validate
-- @param defaults table - Default values for reference
-- @return ValidationResult - Validation results
function validator.validate_config(config, defaults)
    local result = ValidationResult:new(true)
    
    -- Validate URL
    if config.url then
        local url_result = validator.validate_url(config.url)
        if not url_result:is_valid() then
            for _, error in ipairs(url_result.errors) do
                result:add_error("URL: " .. error)
            end
        end
        for _, warning in ipairs(url_result.warnings) do
            result:add_warning("URL: " .. warning)
        end
    end
    
    -- Validate wallet path
    if config.wallet then
        local wallet_result = validator.validate_wallet_path(config.wallet)
        if not wallet_result:is_valid() then
            for _, error in ipairs(wallet_result.errors) do
                result:add_error("Wallet: " .. error)
            end
        end
        for _, warning in ipairs(wallet_result.warnings) do
            result:add_warning("Wallet: " .. warning)
        end
    end
    
    -- Validate numeric values
    if config.timeout then
        local timeout_result = validator.validate_timeout(config.timeout)
        if not timeout_result:is_valid() then
            for _, error in ipairs(timeout_result.errors) do
                result:add_error("Timeout: " .. error)
            end
        end
    end
    
    if config.max_retries then
        local retries_result = validator.validate_max_retries(config.max_retries)
        if not retries_result:is_valid() then
            for _, error in ipairs(retries_result.errors) do
                result:add_error("Max retries: " .. error)
            end
        end
    end
    
    if config.retry_delay then
        local delay_result = validator.validate_retry_delay(config.retry_delay)
        if not delay_result:is_valid() then
            for _, error in ipairs(delay_result.errors) do
                result:add_error("Retry delay: " .. error)
            end
        end
    end
    
    if config.buffer_size then
        local buffer_result = validator.validate_buffer_size(config.buffer_size)
        if not buffer_result:is_valid() then
            for _, error in ipairs(buffer_result.errors) do
                result:add_error("Buffer size: " .. error)
            end
        end
    end
    
    -- Validate configuration file path if specified
    if config.config_file then
        local config_result = validator.validate_config_file(config.config_file)
        if not config_result:is_valid() then
            for _, error in ipairs(config_result.errors) do
                result:add_error("Config file: " .. error)
            end
        end
    end
    
    return result
end

-- Validate URL format
-- @param url string - URL to validate
-- @return ValidationResult - Validation results
function validator.validate_url(url)
    local result = ValidationResult:new(true)
    
    if type(url) ~= "string" then
        result:add_error("must be a string")
        return result
    end
    
    if url == "" then
        result:add_error("cannot be empty")
        return result
    end
    
    -- Basic URL pattern matching
    local scheme, host, port, path = string.match(url, "^(https?)://([^:/]+):?(%d*)(.*)$")
    
    if not scheme then
        result:add_error("invalid URL format (expected http:// or https://)")
        return result
    end
    
    -- Validate scheme
    if scheme ~= "http" and scheme ~= "https" then
        result:add_error("invalid scheme '" .. scheme .. "' (must be http or https)")
    end
    
    -- Warn about http
    if scheme == "http" then
        result:add_warning("using insecure HTTP connection (consider HTTPS)")
    end
    
    -- Validate host
    if host == "" then
        result:add_error("hostname cannot be empty")
    elseif not string.match(host, "^[%w%.%-]+$") then
        result:add_error("invalid hostname format")
    end
    
    -- Validate port if present
    if port ~= "" then
        local port_num = tonumber(port)
        if not port_num or port_num < 1 or port_num > 65535 then
            result:add_error("invalid port number (must be 1-65535)")
        end
    end
    
    -- Validate path format
    if path ~= "" and not string.match(path, "^/") then
        result:add_error("path must start with '/'")
    end
    
    return result
end

-- Validate wallet file path
-- @param wallet_path string - Path to wallet file
-- @return ValidationResult - Validation results
function validator.validate_wallet_path(wallet_path)
    local result = ValidationResult:new(true)
    
    if type(wallet_path) ~= "string" then
        result:add_error("must be a string")
        return result
    end
    
    if wallet_path == "" then
        result:add_error("cannot be empty")
        return result
    end
    
    -- Expand tilde in path
    local expanded_path = validator._expand_path(wallet_path)
    
    -- Check file extension
    local extension = string.match(expanded_path, "%.([^%.]+)$")
    if not extension then
        result:add_warning("no file extension (expected .json or .jwk)")
    elseif extension ~= "json" and extension ~= "jwk" then
        result:add_warning("unusual file extension '" .. extension .. "' (expected .json or .jwk)")
    end
    
    -- Check if file exists (basic check)
    local file = io.open(expanded_path, "r")
    if not file then
        result:add_error("file does not exist or is not readable: " .. expanded_path)
    else
        file:close()
        
        -- Try to validate JSON structure
        local json_result = validator._validate_wallet_json(expanded_path)
        if not json_result:is_valid() then
            for _, error in ipairs(json_result.errors) do
                result:add_error(error)
            end
        end
    end
    
    return result
end

-- Validate timeout value
-- @param timeout any - Timeout value to validate
-- @return ValidationResult - Validation results
function validator.validate_timeout(timeout)
    local result = ValidationResult:new(true)
    
    local timeout_num = tonumber(timeout)
    if not timeout_num then
        result:add_error("must be a number")
        return result
    end
    
    if timeout_num < 1 then
        result:add_error("must be at least 1 second")
    elseif timeout_num > 300 then
        result:add_warning("very long timeout (" .. timeout_num .. "s), consider reducing")
    end
    
    return result
end

-- Validate max retries value
-- @param max_retries any - Max retries value to validate
-- @return ValidationResult - Validation results
function validator.validate_max_retries(max_retries)
    local result = ValidationResult:new(true)
    
    local retries_num = tonumber(max_retries)
    if not retries_num then
        result:add_error("must be a number")
        return result
    end
    
    if retries_num < 0 then
        result:add_error("cannot be negative")
    elseif retries_num > 10 then
        result:add_warning("very high retry count (" .. retries_num .. "), may cause long delays")
    end
    
    return result
end

-- Validate retry delay value
-- @param retry_delay any - Retry delay value to validate  
-- @return ValidationResult - Validation results
function validator.validate_retry_delay(retry_delay)
    local result = ValidationResult:new(true)
    
    local delay_num = tonumber(retry_delay)
    if not delay_num then
        result:add_error("must be a number")
        return result
    end
    
    if delay_num < 0 then
        result:add_error("cannot be negative")
    elseif delay_num > 60 then
        result:add_warning("very long retry delay (" .. delay_num .. "s)")
    end
    
    return result
end

-- Validate buffer size value
-- @param buffer_size any - Buffer size value to validate
-- @return ValidationResult - Validation results
function validator.validate_buffer_size(buffer_size)
    local result = ValidationResult:new(true)
    
    local size_num = tonumber(buffer_size)
    if not size_num then
        result:add_error("must be a number")
        return result
    end
    
    if size_num < 1024 then
        result:add_error("must be at least 1024 bytes")
    elseif size_num > 1048576 then  -- 1MB
        result:add_warning("very large buffer size (" .. size_num .. " bytes)")
    end
    
    return result
end

-- Validate configuration file path
-- @param config_path string - Path to configuration file
-- @return ValidationResult - Validation results
function validator.validate_config_file(config_path)
    local result = ValidationResult:new(true)
    
    if type(config_path) ~= "string" then
        result:add_error("must be a string")
        return result
    end
    
    if config_path == "" then
        result:add_error("cannot be empty")
        return result
    end
    
    local expanded_path = validator._expand_path(config_path)
    
    -- Check file extension
    local extension = string.match(expanded_path, "%.([^%.]+)$")
    if extension and extension ~= "lua" then
        result:add_warning("unusual config file extension '" .. extension .. "' (expected .lua)")
    end
    
    -- Check if file exists
    local file = io.open(expanded_path, "r")
    if not file then
        result:add_error("file does not exist or is not readable: " .. expanded_path)
    else
        file:close()
    end
    
    return result
end

-- Cross-platform path expansion
-- @param path string - Path to expand
-- @return string - Expanded path
function validator._expand_path(path)
    if string.sub(path, 1, 1) == "~" then
        local home = os.getenv("HOME") or os.getenv("USERPROFILE")
        if home then
            return home .. string.sub(path, 2)
        end
    end
    return path
end

-- Validate wallet JSON structure
-- @param wallet_path string - Path to wallet file
-- @return ValidationResult - Validation results  
function validator._validate_wallet_json(wallet_path)
    local result = ValidationResult:new(true)
    
    local file = io.open(wallet_path, "r")
    if not file then
        result:add_error("cannot read wallet file")
        return result
    end
    
    local content = file:read("*a")
    file:close()
    
    -- Basic JSON validation (very simple)
    if not string.match(content, "^%s*{.*}%s*$") then
        result:add_error("wallet file does not appear to be valid JSON")
        return result
    end
    
    -- Check for required JWK fields (basic check)
    if not string.find(content, '"kty"') then
        result:add_warning("wallet file may not be a valid JWK (missing 'kty' field)")
    end
    
    return result
end

-- Export ValidationResult for external use
validator.ValidationResult = ValidationResult

return validator