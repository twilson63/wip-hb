-- args_parser.lua
-- Command line argument parsing for Hyperbeam AO CLI Client
--
-- This module handles parsing of command line arguments with support for
-- flags, options, and positional arguments. It provides validation and
-- error reporting for malformed arguments.

local args_parser = {}

-- Argument specification with types and validation
local arg_specs = {
    url = {
        flag = "--url",
        type = "string",
        description = "Hyperbeam node endpoint URL",
        validate = function(value)
            if not value or value == "" then
                return false, "URL cannot be empty"
            end
            return true
        end
    },
    wallet = {
        flag = "--wallet",
        type = "string",
        description = "Path to wallet file containing JWK",
        validate = function(value)
            if not value or value == "" then
                return false, "Wallet path cannot be empty"
            end
            return true
        end
    },
    debug = {
        flag = "--debug",
        type = "boolean",
        description = "Enable debug mode for verbose output"
    },
    timeout = {
        flag = "--timeout",
        type = "number",
        description = "Connection timeout in seconds",
        validate = function(value)
            local num = tonumber(value)
            if not num or num <= 0 then
                return false, "Timeout must be a positive number"
            end
            return true
        end
    },
    help = {
        flag = "--help",
        short = "-h",
        type = "boolean",
        description = "Show help information"
    },
    version = {
        flag = "--version",
        short = "-v",
        type = "boolean",
        description = "Show version information"
    }
}

-- Parse a single argument value based on its type
local function parse_value(spec, raw_value)
    if spec.type == "boolean" then
        return true
    elseif spec.type == "string" then
        return raw_value
    elseif spec.type == "number" then
        return tonumber(raw_value)
    else
        return raw_value
    end
end

-- Find argument specification by flag name
local function find_spec(flag)
    for name, spec in pairs(arg_specs) do
        if spec.flag == flag or spec.short == flag then
            return name, spec
        end
    end
    return nil, nil
end

-- Validate argument value against its specification
local function validate_arg(spec, value)
    if spec.validate then
        return spec.validate(value)
    end
    return true
end

-- Parse command line arguments into structured format
function args_parser.parse(raw_args)
    local parsed = {
        process = nil  -- Positional argument for process ID/name
    }
    local i = 1
    
    while i <= #raw_args do
        local arg = raw_args[i]
        
        -- Check if it's a flag
        if string.sub(arg, 1, 1) == "-" then
            local arg_name, spec = find_spec(arg)
            
            if not arg_name then
                return nil, string.format("Unknown flag: %s", arg)
            end
            
            if spec.type == "boolean" then
                parsed[arg_name] = true
                i = i + 1
            else
                -- Expect a value after the flag
                if i >= #raw_args then
                    return nil, string.format("Flag %s requires a value", arg)
                end
                
                i = i + 1
                local raw_value = raw_args[i]
                
                -- Parse the value according to its type
                local value = parse_value(spec, raw_value)
                if not value and spec.type == "number" then
                    return nil, string.format("Invalid %s value for %s: %s", spec.type, arg, raw_value)
                end
                
                -- Validate the parsed value
                local valid, error_msg = validate_arg(spec, value)
                if not valid then
                    return nil, string.format("Invalid value for %s: %s", arg, error_msg)
                end
                
                parsed[arg_name] = value
                i = i + 1
            end
        else
            -- Positional argument (process ID/name)
            if parsed.process then
                return nil, "Only one process ID/name can be specified"
            end
            parsed.process = arg
            i = i + 1
        end
    end
    
    return parsed, nil
end

-- Get list of all available flags for help generation
function args_parser.get_flags()
    local flags = {}
    
    for name, spec in pairs(arg_specs) do
        local flag_info = {
            name = name,
            flag = spec.flag,
            short = spec.short,
            type = spec.type,
            description = spec.description
        }
        table.insert(flags, flag_info)
    end
    
    -- Sort flags alphabetically for consistent output
    table.sort(flags, function(a, b) return a.name < b.name end)
    
    return flags
end

-- Generate usage string for a specific flag
function args_parser.get_flag_usage(flag_name)
    local spec = arg_specs[flag_name]
    if not spec then
        return nil
    end
    
    local usage = spec.flag
    if spec.short then
        usage = usage .. ", " .. spec.short
    end
    
    if spec.type ~= "boolean" then
        usage = usage .. " <" .. spec.type .. ">"
    end
    
    return usage
end

-- Validate parsed arguments for consistency
function args_parser.validate(parsed_args)
    -- Check for conflicting flags
    if parsed_args.help and (parsed_args.version or parsed_args.process) then
        return false, "Help flag cannot be used with other options"
    end
    
    if parsed_args.version and parsed_args.process then
        return false, "Version flag cannot be used with process argument"
    end
    
    return true, nil
end

-- Get argument specification for external use
function args_parser.get_spec(arg_name)
    return arg_specs[arg_name]
end

return args_parser