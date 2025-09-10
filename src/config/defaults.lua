-- defaults.lua
-- Default configuration values for Hyperbeam AO CLI Client
--
-- This module provides the default values used when no CLI flags or
-- environment variables are specified. These values serve as fallbacks
-- to ensure the application can function with minimal configuration.

local defaults = {}

-- Default Hyperbeam node endpoint
-- Primary endpoint for Hyperbeam node communication
defaults.url = "https://forward.computer"

-- Default wallet file path
-- Cross-platform path handling for wallet file location
defaults.wallet = "~/hbos.json"

-- Default debug mode setting
-- Controls verbosity of logging and error messages
defaults.debug = false

-- Connection timeout in seconds
-- Maximum time to wait for Hyperbeam node connections
defaults.timeout = 30

-- Retry configuration
-- Number of retry attempts for failed operations
defaults.max_retries = 3

-- Retry delay in seconds
-- Initial delay between retry attempts (uses exponential backoff)
defaults.retry_delay = 1

-- Buffer size for message processing
-- Size of internal buffers for message handling
defaults.buffer_size = 4096

-- Supported wallet file extensions
-- List of valid wallet file extensions
defaults.wallet_extensions = { ".json", ".jwk" }

-- Valid URL schemes
-- List of supported URL schemes for endpoint validation
defaults.valid_schemes = { "https", "http" }

-- Configuration file locations
-- Ordered list of configuration file paths to check
defaults.config_paths = {
    "~/.hbos/config.lua",
    "~/.config/hbos/config.lua",
    "./hbos.config.lua",
    "./config.lua"
}

-- Environment variable prefix
-- Prefix used for environment variable names
defaults.env_prefix = "HBOS_"

-- Help text templates
defaults.help = {
    url = "Hyperbeam node endpoint URL (default: " .. defaults.url .. ")",
    wallet = "Path to wallet file containing JWK (default: " .. defaults.wallet .. ")",
    debug = "Enable debug mode for verbose output (default: " .. tostring(defaults.debug) .. ")",
    timeout = "Connection timeout in seconds (default: " .. defaults.timeout .. ")",
    config = "Path to configuration file"
}

-- Version information
defaults.version = "1.0.0"
defaults.name = "Hyperbeam AO CLI Client"

return defaults