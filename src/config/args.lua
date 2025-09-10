-- args.lua
-- CLI argument parsing for Hyperbeam AO CLI Client
--
-- This module provides utilities for parsing command-line arguments,
-- handling flags, options, and positional arguments. It supports
-- both short (-f) and long (--flag) option formats with validation.

local args = {}

-- Parse command-line arguments
-- @param argv table - Array of command-line arguments
-- @return table - Parsed arguments with flags, options, and positional args
function args.parse(argv)
    argv = argv or arg or {}
    
    local parsed = {
        flags = {},      -- Boolean flags (--debug, -d)
        options = {},    -- Key-value options (--url=value, --url value)
        positional = {}, -- Positional arguments
        raw = argv       -- Original arguments for reference
    }
    
    local i = 1
    while i <= #argv do
        local current = argv[i]
        
        if string.match(current, "^%-%-") then
            -- Long option (--option or --option=value)
            i = args._parse_long_option(argv, i, parsed)
        elseif string.match(current, "^%-") and current ~= "-" then
            -- Short option (-o or -ovalue)
            i = args._parse_short_option(argv, i, parsed)
        else
            -- Positional argument
            table.insert(parsed.positional, current)
            i = i + 1
        end
    end
    
    return parsed
end

-- Parse long option (--option or --option=value)
-- @param argv table - Command-line arguments
-- @param index number - Current index in argv
-- @param parsed table - Parsed arguments table to populate
-- @return number - Next index to process
function args._parse_long_option(argv, index, parsed)
    local current = argv[index]
    local option_name, option_value = string.match(current, "^%-%-([^=]+)=(.*)$")
    
    if option_name then
        -- Format: --option=value
        parsed.options[option_name] = option_value
        return index + 1
    else
        -- Format: --option [value]
        option_name = string.match(current, "^%-%-(.+)$")
        if not option_name then
            error("Invalid long option format: " .. current)
        end
        
        -- Check if next argument is a value or another option
        local next_arg = argv[index + 1]
        if next_arg and not string.match(next_arg, "^%-") then
            -- Next argument is the value
            parsed.options[option_name] = next_arg
            return index + 2
        else
            -- No value, treat as boolean flag
            parsed.flags[option_name] = true
            return index + 1
        end
    end
end

-- Parse short option (-o or -ovalue)
-- @param argv table - Command-line arguments
-- @param index number - Current index in argv
-- @param parsed table - Parsed arguments table to populate
-- @return number - Next index to process
function args._parse_short_option(argv, index, parsed)
    local current = argv[index]
    local options_string = string.match(current, "^%-(.+)$")
    
    if not options_string then
        error("Invalid short option format: " .. current)
    end
    
    -- Handle bundled short options like -abc
    local i = 1
    while i <= #options_string do
        local option_char = string.sub(options_string, i, i)
        
        if i == #options_string then
            -- Last option, check if next argument is a value
            local next_arg = argv[index + 1]
            if next_arg and not string.match(next_arg, "^%-") then
                -- Next argument is the value
                parsed.options[option_char] = next_arg
                return index + 2
            else
                -- No value, treat as boolean flag
                parsed.flags[option_char] = true
                return index + 1
            end
        else
            -- Not the last option in bundle, treat as flag
            parsed.flags[option_char] = true
        end
        
        i = i + 1
    end
    
    return index + 1
end

-- Create configuration from parsed arguments
-- @param parsed table - Parsed arguments from args.parse()
-- @return table - Configuration table
function args.to_config(parsed)
    local config = {}
    
    -- Map long options to configuration keys
    local option_mapping = {
        ["url"] = "url",
        ["wallet"] = "wallet", 
        ["debug"] = "debug",
        ["timeout"] = "timeout",
        ["config"] = "config_file",
        ["max-retries"] = "max_retries",
        ["retry-delay"] = "retry_delay",
        ["buffer-size"] = "buffer_size",
        ["help"] = "help_requested",
        ["version"] = "version_requested"
    }
    
    -- Map short options to configuration keys
    local short_option_mapping = {
        ["u"] = "url",
        ["w"] = "wallet",
        ["d"] = "debug",
        ["c"] = "config_file",
        ["t"] = "timeout",
        ["h"] = "help_requested",
        ["v"] = "version_requested"
    }
    
    -- Process long options
    for option, value in pairs(parsed.options) do
        local config_key = option_mapping[option]
        if config_key then
            config[config_key] = value
        end
    end
    
    -- Process short options
    for option, value in pairs(parsed.options) do
        local config_key = short_option_mapping[option]
        if config_key and config[config_key] == nil then
            config[config_key] = value
        end
    end
    
    -- Process flags (both long and short)
    for flag, _ in pairs(parsed.flags) do
        local config_key = option_mapping[flag] or short_option_mapping[flag]
        if config_key then
            config[config_key] = true
        end
    end
    
    -- Convert string values to appropriate types
    config = args._convert_types(config)
    
    -- Store positional arguments
    config.positional = parsed.positional
    
    return config
end

-- Convert string values to appropriate types
-- @param config table - Configuration with string values
-- @return table - Configuration with converted types
function args._convert_types(config)
    local converted = {}
    
    for key, value in pairs(config) do
        if key == "debug" then
            -- Boolean conversion
            if type(value) == "string" then
                local lower = string.lower(value)
                converted[key] = lower == "true" or lower == "1" or lower == "yes"
            else
                converted[key] = value
            end
        elseif key == "timeout" or key == "max_retries" or key == "buffer_size" then
            -- Integer conversion
            if type(value) == "string" then
                local num = tonumber(value)
                converted[key] = num and math.floor(num) or value
            else
                converted[key] = value
            end
        elseif key == "retry_delay" then
            -- Number conversion
            if type(value) == "string" then
                converted[key] = tonumber(value) or value
            else
                converted[key] = value
            end
        else
            -- Keep as string
            converted[key] = value
        end
    end
    
    return converted
end

-- Generate help text for command-line options
-- @param defaults table - Default configuration values
-- @return string - Formatted help text
function args.generate_help(defaults)
    local help_lines = {
        "Usage: hbos [OPTIONS] [COMMAND] [ARGS...]",
        "",
        "Options:",
        "  -u, --url URL           " .. (defaults.help.url or "Hyperbeam node endpoint URL"),
        "  -w, --wallet PATH       " .. (defaults.help.wallet or "Path to wallet file"),
        "  -d, --debug             " .. (defaults.help.debug or "Enable debug mode"),
        "  -t, --timeout SECONDS   " .. (defaults.help.timeout or "Connection timeout"),
        "  -c, --config PATH       " .. (defaults.help.config or "Configuration file path"),
        "      --max-retries N     Maximum number of retry attempts",
        "      --retry-delay N     Delay between retries in seconds",
        "      --buffer-size N     Message buffer size in bytes",
        "  -h, --help              Show this help message",
        "  -v, --version           Show version information",
        "",
        "Environment Variables:",
        "  HBOS_URL               Same as --url",
        "  HBOS_WALLET            Same as --wallet",
        "  HBOS_DEBUG             Same as --debug",
        "  HBOS_TIMEOUT           Same as --timeout",
        "",
        "Configuration priority (highest to lowest):",
        "  1. Command-line flags",
        "  2. Environment variables", 
        "  3. Configuration file",
        "  4. Built-in defaults"
    }
    
    return table.concat(help_lines, "\n")
end

-- Check if help was requested
-- @param parsed table - Parsed arguments
-- @return boolean - True if help was requested
function args.is_help_requested(parsed)
    return parsed.flags.help or parsed.flags.h or 
           parsed.options.help ~= nil or parsed.options.h ~= nil
end

-- Check if version was requested
-- @param parsed table - Parsed arguments
-- @return boolean - True if version was requested
function args.is_version_requested(parsed)
    return parsed.flags.version or parsed.flags.v or
           parsed.options.version ~= nil or parsed.options.v ~= nil
end

return args