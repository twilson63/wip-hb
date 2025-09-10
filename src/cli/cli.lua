-- cli.lua
-- Main CLI entry point and orchestration for Hyperbeam AO CLI Client
--
-- This module serves as the primary entry point for the hbos CLI application.
-- It coordinates between argument parsing, configuration initialization, and
-- the various subsystems (HTTP, wallet, ANS104, AO) to provide a seamless
-- user experience.

local args_parser = require('cli.args_parser')
local interactive = require('cli.interactive')
local help = require('cli.help')
local version = require('cli.version')
local config = require('config.defaults')

local cli = {}

-- Initialize logging system based on debug mode
local function init_logging(debug_mode)
    if debug_mode then
        print("[DEBUG] Debug logging enabled")
        print("[DEBUG] Timing information will be displayed for all operations")
    end
end

-- Initialize configuration system with precedence handling
local function init_config(args)
    local final_config = {
        url = args.url or os.getenv("HBOS_URL") or config.url,
        wallet = args.wallet or os.getenv("HBOS_WALLET") or config.wallet,
        debug = args.debug or false,
        timeout = args.timeout or config.timeout,
        max_retries = config.max_retries,
        retry_delay = config.retry_delay
    }
    
    if final_config.debug then
        print("[DEBUG] Configuration initialized:")
        print("[DEBUG]   URL: " .. final_config.url)
        print("[DEBUG]   Wallet: " .. final_config.wallet)
        print("[DEBUG]   Timeout: " .. final_config.timeout .. "s")
    end
    
    return final_config
end

-- Expand tilde (~) in file paths to user home directory
local function expand_path(path)
    if not path then return nil end
    
    if string.sub(path, 1, 1) == "~" then
        local home = os.getenv("HOME") or os.getenv("USERPROFILE")
        if home then
            return home .. string.sub(path, 2)
        end
    end
    return path
end

-- Validate wallet file exists and is readable
local function validate_wallet(wallet_path)
    local expanded_path = expand_path(wallet_path)
    if not expanded_path then
        return false, "Wallet path is invalid"
    end
    
    local file = io.open(expanded_path, "r")
    if not file then
        return false, string.format([[
Wallet file not found at: %s

To create a wallet file, you can:
1. Generate a JWK key pair using an online tool
2. Save the private key as JSON in JWK format
3. Ensure the file has appropriate permissions (600)

Example wallet file structure:
{
  "kty": "RSA",
  "n": "...",
  "e": "AQAB",
  "d": "...",
  "p": "...",
  "q": "...",
  "dp": "...",
  "dq": "...",
  "qi": "..."
}]], expanded_path)
    end
    
    file:close()
    return true, expanded_path
end

-- Validate URL format and scheme
local function validate_url(url)
    if not url then
        return false, "URL cannot be empty"
    end
    
    -- Check for valid scheme
    local scheme = string.match(url, "^(%w+)://")
    if not scheme then
        return false, "URL must include a valid scheme (http:// or https://)"
    end
    
    local valid_scheme = false
    for _, valid in ipairs(config.valid_schemes) do
        if scheme == valid then
            valid_scheme = true
            break
        end
    end
    
    if not valid_scheme then
        return false, "URL scheme must be http:// or https://"
    end
    
    return true, url
end

-- Display startup banner with configuration info
local function display_startup_banner(final_config, process_target)
    print(string.format("=== %s v%s ===", config.name, config.version))
    print(string.format("Hyperbeam Endpoint: %s", final_config.url))
    print(string.format("Wallet: %s", final_config.wallet))
    
    if process_target then
        print(string.format("Target Process: %s", process_target))
    else
        print("Mode: Interactive process selection")
    end
    
    print()
end

-- Main CLI orchestration function
function cli.run(raw_args)
    local start_time = os.clock()
    
    -- Parse command line arguments
    local args, parse_error = args_parser.parse(raw_args or {})
    if parse_error then
        print("Error: " .. parse_error)
        print()
        help.show_usage()
        return 1
    end
    
    -- Handle special flags
    if args.help then
        help.show_help()
        return 0
    end
    
    if args.version then
        version.show_version()
        return 0
    end
    
    -- Initialize configuration
    local final_config = init_config(args)
    
    -- Initialize logging
    init_logging(final_config.debug)
    
    -- Validate configuration
    local url_valid, url_error = validate_url(final_config.url)
    if not url_valid then
        print("Error: " .. url_error)
        return 1
    end
    
    local wallet_valid, wallet_error = validate_wallet(final_config.wallet)
    if not wallet_valid then
        print("Error: " .. wallet_error)
        return 1
    end
    
    final_config.wallet = wallet_error -- Actually the validated path
    
    -- Display startup information
    display_startup_banner(final_config, args.process)
    
    if final_config.debug then
        local init_time = os.clock() - start_time
        print(string.format("[DEBUG] Initialization completed in %.3f seconds", init_time))
    end
    
    -- Initialize subsystems (placeholder for actual implementations)
    if final_config.debug then
        print("[DEBUG] Loading HTTP client...")
        print("[DEBUG] Loading wallet system...")
        print("[DEBUG] Loading ANS104 plugin...")
        print("[DEBUG] Loading AO process manager...")
    end
    
    -- TODO: Initialize HTTP client
    -- TODO: Load and validate wallet
    -- TODO: Initialize ANS104 plugin
    -- TODO: Initialize AO process manager
    
    -- Enter interactive mode or execute direct command
    if args.process then
        -- Direct process connection mode
        print(string.format("Connecting to process: %s", args.process))
        
        -- TODO: Discover and validate process
        -- TODO: Connect to AO process
        -- TODO: Enter REPL mode for specific process
        
        print("Direct connection mode not yet implemented")
        return 1
    else
        -- Interactive process selection mode
        print("Starting interactive mode...")
        local result = interactive.start(final_config)
        
        if final_config.debug then
            local total_time = os.clock() - start_time
            print(string.format("[DEBUG] Total execution time: %.3f seconds", total_time))
        end
        
        return result
    end
end

-- Error handling wrapper
function cli.safe_run(raw_args)
    local ok, result = pcall(cli.run, raw_args)
    
    if not ok then
        print("Fatal error occurred:")
        print(result)
        print()
        print("Please check your configuration and try again.")
        print("Use --debug for more detailed error information.")
        return 2
    end
    
    return result or 0
end

return cli