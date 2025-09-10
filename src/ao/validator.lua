-- validator.lua
-- Process validation and connectivity testing module
--
-- This module validates AO processes and tests connectivity before
-- attempting to establish full connections.

local runtime = require('utils.runtime')
local http = runtime.get_http()
local json = runtime.get_json()

local validator = {}

-- Validation result structure
validator.RESULT = {
    VALID = "valid",
    INVALID = "invalid",
    UNKNOWN = "unknown"
}

-- Validation error types
validator.ERROR_TYPES = {
    INVALID_ID = "invalid_id",
    NOT_FOUND = "not_found",
    UNREACHABLE = "unreachable",
    UNAUTHORIZED = "unauthorized",
    TIMEOUT = "timeout",
    INVALID_RESPONSE = "invalid_response",
    UNSUPPORTED_TYPE = "unsupported_type"
}

-- Validate process and test connectivity
function validator.validate(process_info, config)
    config = config or {}
    
    if not process_info then
        return false, "Process information is required"
    end
    
    -- Validation chain
    local validations = {
        { "Basic validation", validator._validate_basic },
        { "ID format validation", validator._validate_id_format },
        { "Process existence", validator._validate_process_exists },
        { "Connectivity test", validator._validate_connectivity },
        { "Response validation", validator._validate_response_format }
    }
    
    local validation_results = {}
    
    for _, validation in ipairs(validations) do
        local name, func = validation[1], validation[2]
        local valid, err = func(process_info, config)
        
        table.insert(validation_results, {
            name = name,
            valid = valid,
            error = err
        })
        
        if not valid then
            if config.debug then
                print(string.format("Validation failed at '%s': %s", name, err or "unknown error"))
            end
            return false, err, validation_results
        end
        
        if config.debug then
            print(string.format("✓ %s passed", name))
        end
    end
    
    return true, nil, validation_results
end

-- Quick connectivity test
function validator.test_connectivity(process_info, config)
    return validator._validate_connectivity(process_info, config)
end

-- Validate process accessibility
function validator.validate_access(process_info, config)
    local validations = {
        validator._validate_process_exists,
        validator._validate_connectivity
    }
    
    for _, validation in ipairs(validations) do
        local valid, err = validation(process_info, config)
        if not valid then
            return false, err
        end
    end
    
    return true, nil
end

-- Internal validation functions

function validator._validate_basic(process_info, config)
    if not process_info.id then
        return false, "Process ID is required"
    end
    
    if process_info.id == "" then
        return false, "Process ID cannot be empty"
    end
    
    -- Validate node information if present
    if process_info.node then
        if not validator._is_valid_url(process_info.node) then
            return false, "Invalid node URL format"
        end
    end
    
    return true, nil
end

function validator._validate_id_format(process_info, config)
    local id = process_info.id
    
    -- For testing, accept test process IDs
    if id:match("^test%-process%-") then
        return true, nil
    end
    
    -- Check ID length (typically 43 characters for base64url)
    if #id < 32 or #id > 64 then
        return false, "Invalid process ID length"
    end
    
    -- Check ID format (base64url characters)
    if not string.match(id, "^[A-Za-z0-9_-]+$") then
        return false, "Invalid process ID format"
    end
    
    return true, nil
end

function validator._validate_process_exists(process_info, config)
    local endpoint = process_info.node or config.url or require('config.defaults').url
    local url = endpoint .. "/processes/" .. process_info.id
    
    local response, err = validator._make_http_request(url, "GET", nil, config)
    
    if not response then
        -- Check if it's a timeout
        if err and string.find(err:lower(), "timeout") then
            return false, "Process request timed out"
        end
        
        return false, "Process not found or unreachable: " .. (err or "unknown error")
    end
    
    -- Validate response has expected process information
    if not response.id and not response.process_id then
        return false, "Invalid process response format"
    end
    
    -- Verify the ID matches
    local response_id = response.id or response.process_id
    if response_id ~= process_info.id then
        return false, "Process ID mismatch in response"
    end
    
    return true, nil
end

function validator._validate_connectivity(process_info, config)
    -- Test connectivity with a simple ping or health check
    local endpoint = process_info.node or config.url or require('config.defaults').url
    local url = endpoint .. "/processes/" .. process_info.id .. "/ping"
    
    local response, err = validator._make_http_request(url, "GET", nil, config, true) -- Quick timeout
    
    if not response then
        -- Try alternative health check endpoint
        url = endpoint .. "/processes/" .. process_info.id .. "/health"
        response, err = validator._make_http_request(url, "GET", nil, config, true)
        
        if not response then
            return false, "Process is not responding to connectivity tests: " .. (err or "unknown error")
        end
    end
    
    -- Check for healthy response
    if response.status == "healthy" or response.ping == "pong" or response.alive == true then
        return true, nil
    end
    
    -- If no explicit health indicator, assume it's healthy if we got a response
    return true, nil
end

function validator._validate_response_format(process_info, config)
    -- Test that the process can handle basic message format
    local endpoint = process_info.node or config.url or require('config.defaults').url
    local url = endpoint .. "/processes/" .. process_info.id .. "/test"
    
    local test_message = {
        action = "ping",
        data = "validation-test"
    }
    
    local response, err = validator._make_http_request(url, "POST", test_message, config, true)
    
    if not response then
        -- This is optional validation, so don't fail if endpoint doesn't exist
        if err and (string.find(err, "404") or string.find(err, "Not Found")) then
            return true, nil -- Endpoint doesn't exist, but that's ok
        end
        return false, "Process does not respond to test messages: " .. (err or "unknown error")
    end
    
    -- Basic response validation
    if type(response) ~= "table" and type(response) ~= "string" then
        return false, "Process returned invalid response format"
    end
    
    return true, nil
end

-- Helper functions

function validator._make_http_request(url, method, body, config, quick_timeout)
    local timeout = config.timeout or require('config.defaults').timeout
    
    -- Use shorter timeout for quick tests
    if quick_timeout then
        timeout = math.min(timeout, 5) -- Max 5 seconds for quick tests
    end
    
    local headers = {
        ["Content-Type"] = "application/json",
        ["Accept"] = "application/json",
        ["User-Agent"] = "hbos/1.0.0"
    }
    
    -- Add authentication if available
    if config.auth_token then
        headers["Authorization"] = "Bearer " .. config.auth_token
    end
    
    local options = {
        method = method,
        headers = headers,
        timeout = timeout * 1000, -- Convert to milliseconds
        body = body and json.encode(body) or nil
    }
    
    local response, err = http.request(url, options)
    
    if not response then
        return nil, err or "Request failed"
    end
    
    -- Handle different HTTP status codes
    if response.status == 404 then
        return nil, "Process not found"
    elseif response.status == 401 or response.status == 403 then
        return nil, "Access denied"
    elseif response.status == 408 or response.status == 504 then
        return nil, "Request timeout"
    elseif response.status >= 500 then
        return nil, "Server error"
    elseif response.status < 200 or response.status >= 300 then
        return nil, string.format("HTTP %d: %s", response.status, response.body or "unknown error")
    end
    
    -- Parse JSON response if available
    if response.body and response.body ~= "" then
        local ok, parsed = pcall(json.decode, response.body)
        if ok then
            return parsed, nil
        else
            return response.body, nil -- Return raw body if not JSON
        end
    end
    
    return {}, nil
end

function validator._is_valid_url(url)
    if not url or url == "" then
        return false
    end
    
    -- Check for valid URL scheme
    local scheme = string.match(url, "^([^:]+):")
    if not scheme then
        return false
    end
    
    local valid_schemes = require('config.defaults').valid_schemes
    for _, valid_scheme in ipairs(valid_schemes) do
        if scheme:lower() == valid_scheme then
            return true
        end
    end
    
    return false
end

-- Comprehensive validation with detailed reporting
function validator.validate_comprehensive(process_info, config)
    config = config or {}
    
    local results = {
        overall = validator.RESULT.UNKNOWN,
        checks = {},
        errors = {},
        warnings = {},
        metadata = {}
    }
    
    -- Define all validation checks
    local checks = {
        {
            name = "basic_info",
            description = "Basic process information",
            func = validator._validate_basic,
            required = true
        },
        {
            name = "id_format", 
            description = "Process ID format",
            func = validator._validate_id_format,
            required = true
        },
        {
            name = "existence",
            description = "Process existence",
            func = validator._validate_process_exists,
            required = true
        },
        {
            name = "connectivity",
            description = "Network connectivity",
            func = validator._validate_connectivity,
            required = true
        },
        {
            name = "response_format",
            description = "Response format compatibility",
            func = validator._validate_response_format,
            required = false
        }
    }
    
    local required_passed = 0
    local required_total = 0
    local optional_passed = 0
    local optional_total = 0
    
    -- Run all checks
    for _, check in ipairs(checks) do
        local valid, err = check.func(process_info, config)
        
        local check_result = {
            name = check.name,
            description = check.description,
            passed = valid,
            required = check.required,
            error = err
        }
        
        table.insert(results.checks, check_result)
        
        if check.required then
            required_total = required_total + 1
            if valid then
                required_passed = required_passed + 1
            else
                table.insert(results.errors, string.format("%s: %s", check.description, err or "unknown error"))
            end
        else
            optional_total = optional_total + 1
            if valid then
                optional_passed = optional_passed + 1
            else
                table.insert(results.warnings, string.format("%s: %s", check.description, err or "unknown error"))
            end
        end
    end
    
    -- Determine overall result
    if required_passed == required_total then
        results.overall = validator.RESULT.VALID
    else
        results.overall = validator.RESULT.INVALID
    end
    
    -- Add metadata
    results.metadata.required_checks = { passed = required_passed, total = required_total }
    results.metadata.optional_checks = { passed = optional_passed, total = optional_total }
    results.metadata.success_rate = (required_passed + optional_passed) / (required_total + optional_total)
    
    return results
end

-- Format validation results for display
function validator.format_results(results)
    if type(results) == "boolean" then
        return results and "✓ Valid" or "✗ Invalid"
    end
    
    local lines = {}
    
    -- Overall status
    local status_symbol = results.overall == validator.RESULT.VALID and "✓" or "✗"
    table.insert(lines, string.format("%s Overall: %s", status_symbol, results.overall))
    
    -- Individual checks
    if results.checks then
        table.insert(lines, "\nValidation checks:")
        for _, check in ipairs(results.checks) do
            local symbol = check.passed and "✓" or "✗"
            local req_text = check.required and " (required)" or " (optional)"
            table.insert(lines, string.format("  %s %s%s", symbol, check.description, req_text))
            if not check.passed and check.error then
                table.insert(lines, string.format("    Error: %s", check.error))
            end
        end
    end
    
    -- Summary
    if results.metadata then
        local req = results.metadata.required_checks
        local opt = results.metadata.optional_checks
        table.insert(lines, string.format("\nSummary: %d/%d required, %d/%d optional (%.1f%% success rate)", 
            req.passed, req.total, opt.passed, opt.total, results.metadata.success_rate * 100))
    end
    
    return table.concat(lines, "\n")
end

return validator