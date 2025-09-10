-- logger.lua - Main logging system for Hyperbeam AO CLI Client using Hype runtime
-- Provides multi-level logging with timestamps, context, and performance tracking

-- Try to use Hype's built-in JSON with fallback
local json
local json_success, json_mod = pcall(require, 'json')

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
        -- Minimal JSON implementation for fallback
        json = {
            encode = function(obj) return tostring(obj) end,
            decode = function(str) return str end
        }
    end
end

-- Try to load Hype's time module for high-precision timing
local time_module = nil
local time_available = false

local success, time_mod = pcall(require, 'time')
if success then
    time_module = time_mod
    time_available = true
end

-- Lazy load dependencies to avoid circular references
local formatter = nil

local function get_formatter()
    if not formatter then
        formatter = require('src.utils.formatter')
    end
    return formatter
end

local logger = {}

-- Log levels
logger.LOG_LEVELS = {
    DEBUG = 1,
    INFO = 2,
    WARN = 3,
    ERROR = 4
}

-- Level names for display
logger.LEVEL_NAMES = {
    [1] = "DEBUG",
    [2] = "INFO",
    [3] = "WARN",
    [4] = "ERROR"
}

-- Default configuration
local config = {
    level = logger.LOG_LEVELS.INFO,
    debug_mode = false,
    enable_colors = true,
    enable_timestamps = true,
    max_message_length = 1000,
    buffer_size = 100
}

-- Message buffer for memory-efficient logging
local message_buffer = {}
local buffer_index = 1

-- Performance tracking context
local perf_context = {}

-- Initialize logger with configuration
function logger.init(opts)
    opts = opts or {}
    
    -- Set log level from environment or options
    if os.getenv("HBOS_LOG_LEVEL") then
        local env_level = string.upper(os.getenv("HBOS_LOG_LEVEL"))
        config.level = logger.LOG_LEVELS[env_level] or logger.LOG_LEVELS.INFO
    elseif opts.level then
        config.level = opts.level
    end
    
    -- Enable debug mode if requested
    config.debug_mode = opts.debug or (os.getenv("HBOS_DEBUG") == "1")
    if config.debug_mode then
        config.level = logger.LOG_LEVELS.DEBUG
    end
    
    -- Configure output options
    config.enable_colors = opts.colors ~= false
    config.enable_timestamps = opts.timestamps ~= false
    config.max_message_length = opts.max_length or config.max_message_length
    config.buffer_size = opts.buffer_size or config.buffer_size
    
    -- Initialize performance tracking
    perf_context = {}
    
    logger.debug("Logger initialized", {
        level = logger.LEVEL_NAMES[config.level],
        debug_mode = config.debug_mode,
        colors = config.enable_colors,
        timestamps = config.enable_timestamps
    })
end

-- Get current configuration
function logger.get_config()
    return config
end

-- Core logging function using Hype's capabilities
local function log_message(level, message, context, error_info)
    -- Check if message should be logged based on level
    if level < config.level then
        return
    end
    
    -- Use high-precision timing if available
    local timestamp = time_available and time_module.now() or os.time()
    
    -- Prepare log entry
    local entry = {
        timestamp = timestamp,
        level = level,
        level_name = logger.LEVEL_NAMES[level],
        message = message,
        context = context or {},
        error_info = error_info,
        memory_usage = logger.get_memory_usage()
    }
    
    -- Add performance timing if available
    if perf_context.current_operation then
        entry.operation = perf_context.current_operation
        if time_available and time_module.now then
            entry.elapsed_time = time_module.now() - (perf_context.start_time or timestamp)
        end
    end
    
    -- Format and output message
    local formatter_obj = get_formatter()
    local formatted
    if formatter_obj then
        formatted = formatter_obj.format_log_entry(entry, config)
    else
        -- Enhanced fallback formatting using Hype's JSON for context
        local time_str = time_available and 
            string.format("%.3f", timestamp) or 
            os.date("%H:%M:%S", timestamp)
        
        local context_str = ""
        if context and next(context) then
            local success, json_context = pcall(json.encode, context)
            if success then
                context_str = " " .. json_context
            end
        end
        
        formatted = string.format("[%s] [%s] %s%s\n", time_str, entry.level_name, message, context_str)
    end
    
    io.write(formatted)
    io.flush()
    
    -- Store in buffer for memory efficiency
    message_buffer[buffer_index] = entry
    buffer_index = (buffer_index % config.buffer_size) + 1
end

-- Public logging functions
function logger.debug(message, context)
    log_message(logger.LOG_LEVELS.DEBUG, message, context)
end

function logger.info(message, context)
    log_message(logger.LOG_LEVELS.INFO, message, context)
end

function logger.warn(message, context)
    log_message(logger.LOG_LEVELS.WARN, message, context)
end

function logger.error(message, context, error_info)
    log_message(logger.LOG_LEVELS.ERROR, message, context, error_info)
end

-- Performance tracking functions using Hype's time module
function logger.start_operation(operation_name)
    if not config.debug_mode then
        return
    end
    
    perf_context.current_operation = operation_name
    perf_context.start_time = time_available and time_module.now() or os.clock()
    
    logger.debug("Operation started", { operation = operation_name })
end

function logger.end_operation(operation_name)
    if not config.debug_mode then
        return
    end
    
    local elapsed = nil
    if perf_context.start_time then
        local end_time = time_available and time_module.now() or os.clock()
        elapsed = (end_time - perf_context.start_time) * (time_available and 1000 or 1000) -- Convert to ms
    end
    
    logger.debug("Operation completed", { 
        operation = operation_name or perf_context.current_operation,
        elapsed_ms = elapsed
    })
    
    if perf_context.current_operation == (operation_name or perf_context.current_operation) then
        perf_context.current_operation = nil
        perf_context.start_time = nil
    end
end

-- HTTP request/response logging for debug mode
function logger.log_http_request(method, url, headers, body)
    if not config.debug_mode then
        return
    end
    
    logger.debug("HTTP Request", {
        method = method,
        url = url,
        headers = headers or {},
        body_length = body and #body or 0,
        body_preview = body and string.sub(body, 1, 200) or nil
    })
end

function logger.log_http_response(status_code, headers, body, elapsed_time)
    if not config.debug_mode then
        return
    end
    
    logger.debug("HTTP Response", {
        status_code = status_code,
        headers = headers or {},
        body_length = body and #body or 0,
        body_preview = body and string.sub(body, 1, 200) or nil,
        elapsed_ms = elapsed_time
    })
end

-- Message signing logging for debug mode
function logger.log_message_signing(process_id, message_type, signature_details)
    if not config.debug_mode then
        return
    end
    
    logger.debug("Message signing", {
        process_id = process_id,
        message_type = message_type,
        signature_algorithm = signature_details.algorithm,
        signature_length = signature_details.signature and #signature_details.signature or 0,
        wallet_type = signature_details.wallet_type
    })
end

-- Memory usage tracking
function logger.get_memory_usage()
    -- Lua's collectgarbage("count") returns KB used
    return math.floor(collectgarbage("count"))
end

function logger.log_memory_usage(context)
    if not config.debug_mode then
        return
    end
    
    local memory_kb = logger.get_memory_usage()
    logger.debug("Memory usage", {
        context = context,
        memory_kb = memory_kb,
        memory_mb = math.floor(memory_kb / 1024 * 100) / 100
    })
end

-- Buffer management
function logger.get_recent_logs(count)
    count = count or 10
    local logs = {}
    local start_index = math.max(1, buffer_index - count)
    
    for i = start_index, buffer_index - 1 do
        local idx = ((i - 1) % config.buffer_size) + 1
        if message_buffer[idx] then
            table.insert(logs, message_buffer[idx])
        end
    end
    
    return logs
end

function logger.clear_buffer()
    message_buffer = {}
    buffer_index = 1
end

-- Utility functions
function logger.set_level(level)
    if type(level) == "string" then
        level = logger.LOG_LEVELS[string.upper(level)]
    end
    
    if level and logger.LEVEL_NAMES[level] then
        config.level = level
        logger.info("Log level changed", { level = logger.LEVEL_NAMES[level] })
    else
        logger.warn("Invalid log level", { requested_level = level })
    end
end

function logger.is_debug_enabled()
    return config.debug_mode
end

function logger.is_level_enabled(level)
    return level >= config.level
end

-- Cleanup function
function logger.cleanup()
    logger.debug("Logger cleanup initiated")
    
    -- Clear performance tracking
    perf_context = {}
    
    -- Clear message buffer
    logger.clear_buffer()
    
    -- Force garbage collection
    collectgarbage("collect")
end

return logger