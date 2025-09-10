-- ans104.lua
-- ANS104 specific configuration for Hyperbeam AO CLI Client
--
-- This module provides configuration settings specific to ANS104
-- message handling, including signing algorithms, validation rules,
-- and performance tuning parameters.

local ans104_config = {}

-- Default ANS104 configuration
ans104_config.defaults = {
    -- Message format settings
    format_version = 2, -- ANS104 format version
    max_message_size = 12 * 1024 * 1024, -- 12MB max message size
    max_tag_count = 128, -- Maximum number of tags
    max_tag_name_length = 1024, -- Maximum tag name length
    max_tag_value_length = 3072, -- Maximum tag value length
    
    -- Signing configuration
    signature_algorithms = {
        rsa_default = "RS256", -- Default RSA algorithm
        ec_default = "ES256", -- Default ECDSA algorithm
        supported_rsa = { "RS256", "RS384", "RS512", "PS256", "PS384", "PS512" },
        supported_ec = { "ES256", "ES384", "ES512" }
    },
    
    -- Validation settings
    timestamp_tolerance = 300000, -- 5 minutes in milliseconds
    require_ao_tags = true, -- Require AO-specific tags
    validate_signatures = true, -- Enable signature validation
    strict_mode = false, -- Strict ANS104 compliance
    
    -- Performance settings
    enable_caching = true, -- Cache validated messages
    cache_size = 1000, -- Maximum cached messages
    cache_ttl = 3600, -- Cache TTL in seconds
    
    -- Retry configuration
    retry_settings = {
        max_attempts = 6,
        base_delay = 2, -- seconds
        max_delay = 64, -- seconds
        exponential_base = 2,
        jitter = true -- Add random jitter to delays
    },
    
    -- Debug and logging
    debug_logging = false,
    log_signatures = false, -- Log signature details (security sensitive)
    log_performance = true, -- Log performance metrics
    log_validation = true, -- Log validation results
    
    -- Plugin integration
    plugin_settings = {
        enable_signing = true,
        enable_validation = true,
        enable_transmission = true,
        auto_retry = true,
        buffer_size = 4096
    }
}

-- Required tags for AO messages
ans104_config.required_ao_tags = {
    { name = "Data-Protocol", value = "ao" },
    { name = "Variant", value = "ao.TN.1" },
    { name = "Type", value = "Message" },
    { name = "Content-Type", value = "text/plain" }
}

-- Message type configurations
ans104_config.message_types = {
    eval = {
        action = "Eval",
        content_type = "text/plain",
        required_tags = {
            { name = "Action", value = "Eval" }
        }
    },
    spawn = {
        action = "Spawn",
        content_type = "application/lua",
        required_tags = {
            { name = "Action", value = "Spawn" },
            { name = "Module", value = "placeholder" }
        }
    },
    message = {
        action = "Message",
        content_type = "application/json",
        required_tags = {
            { name = "Action", value = "Message" }
        }
    }
}

-- Signature type mappings
ans104_config.signature_types = {
    [1] = { name = "RSA-PSS", algorithms = { "RS256", "RS384", "RS512" } },
    [2] = { name = "RSA-PSS-PSS", algorithms = { "PS256", "PS384", "PS512" } },
    [3] = { name = "ECDSA", algorithms = { "ES256", "ES384", "ES512" } }
}

-- Wallet validation rules
ans104_config.wallet_validation = {
    required_fields = {
        rsa = { "kty", "n", "e", "d", "p", "q", "dp", "dq", "qi" },
        ec = { "kty", "crv", "x", "y", "d" }
    },
    supported_curves = { "P-256", "P-384", "P-521" },
    key_size_limits = {
        rsa_min = 2048,
        rsa_max = 4096,
        ec_min = 256,
        ec_max = 521
    }
}

-- Error codes and messages
ans104_config.error_codes = {
    INVALID_FORMAT = "ANS104_001",
    INVALID_SIGNATURE = "ANS104_002",
    INVALID_WALLET = "ANS104_003",
    VALIDATION_FAILED = "ANS104_004",
    TRANSMISSION_FAILED = "ANS104_005",
    TIMEOUT_EXCEEDED = "ANS104_006",
    UNSUPPORTED_ALGORITHM = "ANS104_007",
    INVALID_TAG = "ANS104_008",
    MESSAGE_TOO_LARGE = "ANS104_009",
    INVALID_TIMESTAMP = "ANS104_010"
}

-- Performance thresholds and warnings
ans104_config.performance = {
    warning_thresholds = {
        message_creation = 0.100, -- 100ms
        signing = 0.500, -- 500ms
        transmission = 5.000, -- 5 seconds
        validation = 0.050 -- 50ms
    },
    
    metrics_collection = {
        enabled = true,
        sample_rate = 1.0, -- Collect 100% of metrics
        aggregation_window = 300, -- 5 minutes
        retention_days = 7
    }
}

-- Environment-specific overrides
ans104_config.environments = {
    development = {
        debug_logging = true,
        log_signatures = true,
        strict_mode = false,
        validate_signatures = true,
        cache_size = 100
    },
    
    production = {
        debug_logging = false,
        log_signatures = false,
        strict_mode = true,
        validate_signatures = true,
        cache_size = 5000
    },
    
    testing = {
        debug_logging = true,
        log_signatures = false,
        strict_mode = true,
        validate_signatures = false, -- For faster testing
        cache_size = 50
    }
}

-- Load configuration based on environment
-- @param environment Environment name (development, production, testing)
-- @param custom_overrides Optional custom configuration overrides
-- @return Merged configuration
function ans104_config.load(environment, custom_overrides)
    local config = {}
    
    -- Start with defaults
    for key, value in pairs(ans104_config.defaults) do
        config[key] = value
    end
    
    -- Apply environment-specific settings
    environment = environment or "development"
    local env_config = ans104_config.environments[environment]
    if env_config then
        for key, value in pairs(env_config) do
            config[key] = value
        end
    end
    
    -- Apply custom overrides
    if custom_overrides then
        for key, value in pairs(custom_overrides) do
            config[key] = value
        end
    end
    
    return config
end

-- Validate configuration
-- @param config Configuration to validate
-- @return Boolean validity, error message if invalid
function ans104_config.validate(config)
    if not config then
        return false, "Configuration is required"
    end
    
    -- Validate format version
    if config.format_version and config.format_version ~= 2 then
        return false, "Only ANS104 format version 2 is supported"
    end
    
    -- Validate size limits
    if config.max_message_size and config.max_message_size <= 0 then
        return false, "Max message size must be positive"
    end
    
    if config.max_tag_count and config.max_tag_count <= 0 then
        return false, "Max tag count must be positive"
    end
    
    -- Validate retry settings
    if config.retry_settings then
        local retry = config.retry_settings
        if retry.max_attempts and retry.max_attempts <= 0 then
            return false, "Max retry attempts must be positive"
        end
        
        if retry.base_delay and retry.base_delay <= 0 then
            return false, "Base delay must be positive"
        end
    end
    
    return true, nil
end

-- Get configuration for specific message type
-- @param message_type Type of message (eval, spawn, message)
-- @param base_config Base configuration
-- @return Message-specific configuration
function ans104_config.for_message_type(message_type, base_config)
    local config = {}
    
    -- Copy base configuration
    if base_config then
        for key, value in pairs(base_config) do
            config[key] = value
        end
    end
    
    -- Add message type specific settings
    local type_config = ans104_config.message_types[message_type]
    if type_config then
        config.message_type = message_type
        config.default_action = type_config.action
        config.default_content_type = type_config.content_type
        config.required_tags = type_config.required_tags
    end
    
    return config
end

-- Create configuration for CLI usage
-- @param cli_args CLI arguments
-- @param env_vars Environment variables
-- @return CLI-optimized configuration
function ans104_config.from_cli(cli_args, env_vars)
    local environment = "development"
    if env_vars.HBOS_ENV then
        environment = env_vars.HBOS_ENV
    end
    
    local config = ans104_config.load(environment)
    
    -- Override with CLI arguments
    if cli_args.debug then
        config.debug_logging = true
        config.log_performance = true
        config.log_validation = true
    end
    
    if cli_args.timeout then
        config.timeout = cli_args.timeout * 1000 -- Convert to milliseconds
    end
    
    if cli_args.retries then
        config.retry_settings.max_attempts = cli_args.retries
    end
    
    -- Environment variable overrides
    if env_vars.HBOS_DEBUG then
        config.debug_logging = env_vars.HBOS_DEBUG == "true"
    end
    
    if env_vars.HBOS_STRICT then
        config.strict_mode = env_vars.HBOS_STRICT == "true"
    end
    
    return config
end

return ans104_config