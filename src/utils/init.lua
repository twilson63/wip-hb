-- init.lua - Main entry point for the logging framework and utilities
-- Provides a unified interface for initializing and configuring all logging components

local logger = require('src.utils.logger')
local error_handler = require('src.utils.error_handler')
local debug_utils = require('src.utils.debug')
local timer = require('src.utils.timer')
local formatter = require('src.utils.formatter')

local utils = {}

-- Default configuration
local default_config = {
    log_level = "INFO",
    debug_mode = false,
    enable_colors = true,
    enable_timestamps = true,
    enable_performance_tracking = true,
    enable_memory_tracking = false,
    enable_call_tracing = false,
    max_message_length = 1000,
    buffer_size = 100,
    performance_threshold_ms = 100
}

-- Initialize all logging components with unified configuration
function utils.init(config)
    config = config or {}
    
    -- Merge with defaults
    local final_config = {}
    for k, v in pairs(default_config) do
        final_config[k] = config[k] ~= nil and config[k] or v
    end
    
    -- Override with environment variables
    if os.getenv("HBOS_DEBUG") == "1" then
        final_config.debug_mode = true
        final_config.log_level = "DEBUG"
        final_config.enable_performance_tracking = true
        final_config.enable_memory_tracking = true
    end
    
    if os.getenv("HBOS_LOG_LEVEL") then
        final_config.log_level = string.upper(os.getenv("HBOS_LOG_LEVEL"))
    end
    
    if os.getenv("NO_COLOR") or os.getenv("HBOS_NO_COLOR") then
        final_config.enable_colors = false
    end
    
    -- Initialize logger
    logger.init({
        level = logger.LOG_LEVELS[final_config.log_level] or logger.LOG_LEVELS.INFO,
        debug = final_config.debug_mode,
        colors = final_config.enable_colors,
        timestamps = final_config.enable_timestamps,
        max_length = final_config.max_message_length,
        buffer_size = final_config.buffer_size
    })
    
    -- Initialize debug utilities
    debug_utils.init({
        debug_mode = final_config.debug_mode,
        trace_calls = final_config.enable_call_tracing,
        profile_performance = final_config.enable_performance_tracking,
        log_memory_usage = final_config.enable_memory_tracking,
        performance_threshold_ms = final_config.performance_threshold_ms
    })
    
    logger.info("Logging framework initialized", {
        log_level = final_config.log_level,
        debug_mode = final_config.debug_mode,
        colors = final_config.enable_colors,
        performance_tracking = final_config.enable_performance_tracking
    })
    
    return final_config
end

-- Convenience functions for common operations
function utils.log_http_request(method, url, headers, body)
    logger.log_http_request(method, url, headers, body)
end

function utils.log_http_response(status_code, headers, body, elapsed_time)
    logger.log_http_response(status_code, headers, body, elapsed_time)
end

function utils.log_ans104_signing(process_id, message_type, signature_details)
    logger.log_message_signing(process_id, message_type, signature_details)
end

function utils.start_timer(name)
    logger.start_operation(name)
    return timer.start(name)
end

function utils.stop_timer(name)
    local elapsed = timer.stop(name)
    logger.end_operation(name)
    return elapsed
end

function utils.time_operation(operation_name, func, context)
    logger.start_operation(operation_name)
    local profile_entry = debug_utils.profile_start(operation_name, context)
    
    local success, result = pcall(func)
    
    debug_utils.profile_end(operation_name, success and result or nil, 
                          success and {} or { error = result })
    logger.end_operation(operation_name)
    
    if success then
        return result
    else
        error(result)
    end
end

function utils.safe_execute(func, error_context, recovery_context)
    return error_handler.safe_execute(func, error_context, recovery_context)
end

function utils.create_error(category, error_type, context, original_error)
    return error_handler.create_error(category, error_type, context, original_error)
end

function utils.handle_error(error_obj, recovery_context)
    return error_handler.handle_error(error_obj, recovery_context)
end

function utils.validate_process_id(process_id)
    return error_handler.validate_process_id(process_id)
end

function utils.validate_lua_expression(expression)
    return error_handler.validate_lua_expression(expression)
end

-- Memory tracking convenience functions
function utils.memory_snapshot(label)
    return debug_utils.take_memory_snapshot(label)
end

function utils.compare_memory(label1, label2)
    return debug_utils.compare_memory_snapshots(label1, label2)
end

function utils.log_memory()
    logger.log_memory_usage("manual_check")
end

-- Performance reporting
function utils.get_performance_report()
    return debug_utils.generate_performance_report()
end

function utils.get_timing_stats()
    return timer.get_statistics()
end

-- Debug mode helpers
function utils.is_debug_enabled()
    return debug_utils.is_enabled()
end

function utils.debug_command(command, args)
    return debug_utils.handle_debug_command(command, args)
end

-- Logging level management
function utils.set_log_level(level)
    logger.set_level(level)
end

function utils.is_level_enabled(level)
    return logger.is_level_enabled(level)
end

-- Direct logging functions
function utils.debug(message, context)
    logger.debug(message, context)
end

function utils.info(message, context)
    logger.info(message, context)
end

function utils.warn(message, context)
    logger.warn(message, context)
end

function utils.error(message, context, error_info)
    logger.error(message, context, error_info)
end

-- Cleanup all components
function utils.cleanup()
    utils.info("Shutting down logging framework")
    
    if debug_utils.is_enabled() then
        local report = debug_utils.generate_performance_report()
        if report and report.total_operations > 0 then
            utils.info("Final performance summary", {
                operations = report.total_operations,
                avg_time_ms = math.floor(report.avg_time_ms * 100) / 100,
                slow_operations = #report.slow_operations
            })
        end
    end
    
    debug_utils.cleanup()
    timer.cleanup()
    logger.cleanup()
    error_handler.cleanup()
end

-- Configuration helpers
function utils.get_config()
    return {
        logger = logger.get_config(),
        debug = debug_utils.get_config(),
        timer_precision = timer.get_precision_info(),
        colors_supported = formatter.supports_colors()
    }
end

-- Error categories and levels for external use
utils.ERROR_CATEGORIES = error_handler.ERROR_CATEGORIES
utils.SEVERITY_LEVELS = error_handler.SEVERITY_LEVELS
utils.LOG_LEVELS = logger.LOG_LEVELS

-- Utility functions
utils.format_duration = timer.format_duration
utils.sleep = timer.sleep

-- Export individual modules for advanced usage
utils.logger = logger
utils.error_handler = error_handler
utils.debug_utils = debug_utils
utils.timer = timer
utils.formatter = formatter

return utils