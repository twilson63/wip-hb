-- debug.lua - Debug mode specific functionality for Hyperbeam AO CLI Client
-- Provides detailed debugging capabilities, performance profiling, and system inspection

local logger = require('src.utils.logger')
local timer = require('src.utils.timer')
local formatter = require('src.utils.formatter')

local debug_utils = {}

-- Debug configuration
local debug_config = {
    enabled = false,
    trace_calls = false,
    profile_performance = false,
    log_memory_usage = false,
    capture_stack_traces = false,
    max_trace_depth = 10,
    performance_threshold_ms = 100
}

-- Call tracing state
local call_stack = {}
local call_depth = 0

-- Performance profiling data
local performance_data = {}

-- Memory snapshots
local memory_snapshots = {}

-- Initialize debug mode
function debug_utils.init(config)
    config = config or {}
    
    debug_config.enabled = config.debug_mode or (os.getenv("HBOS_DEBUG") == "1")
    debug_config.trace_calls = config.trace_calls or false
    debug_config.profile_performance = config.profile_performance or debug_config.enabled
    debug_config.log_memory_usage = config.log_memory_usage or debug_config.enabled
    debug_config.capture_stack_traces = config.capture_stack_traces or false
    debug_config.max_trace_depth = config.max_trace_depth or 10
    debug_config.performance_threshold_ms = config.performance_threshold_ms or 100
    
    if debug_config.enabled then
        logger.debug("Debug mode initialized", debug_config)
        debug_utils.log_system_info()
        debug_utils.take_memory_snapshot("init")
    end
end

-- System information logging
function debug_utils.log_system_info()
    if not debug_config.enabled then return end
    
    local system_info = {
        lua_version = _VERSION,
        platform = os.getenv("OS") or "unknown",
        working_directory = os.getenv("PWD") or "unknown",
        user = os.getenv("USER") or "unknown",
        memory_kb = collectgarbage("count"),
        timestamp = os.time()
    }
    
    -- Try to get more system details if available
    local uname_output = io.popen("uname -a 2>/dev/null"):read("*line")
    if uname_output then
        system_info.system_details = uname_output
    end
    
    logger.debug("System information", system_info)
end

-- Function call tracing
function debug_utils.trace_function_call(func_name, args)
    if not debug_config.enabled or not debug_config.trace_calls then return end
    
    call_depth = call_depth + 1
    
    if call_depth <= debug_config.max_trace_depth then
        local trace_entry = {
            function_name = func_name,
            arguments = args or {},
            depth = call_depth,
            timestamp = os.time(),
            memory_before = collectgarbage("count")
        }
        
        table.insert(call_stack, trace_entry)
        
        local indent = string.rep("  ", call_depth - 1)
        logger.debug(string.format("%s→ %s", indent, func_name), {
            args = args,
            depth = call_depth
        })
        
        return trace_entry
    end
end

function debug_utils.trace_function_return(trace_entry, result, error_info)
    if not debug_config.enabled or not debug_config.trace_calls or not trace_entry then return end
    
    local indent = string.rep("  ", trace_entry.depth - 1)
    local memory_after = collectgarbage("count")
    local memory_delta = memory_after - trace_entry.memory_before
    
    logger.debug(string.format("%s← %s", indent, trace_entry.function_name), {
        result = result,
        error_info = error_info,
        memory_delta_kb = memory_delta,
        depth = trace_entry.depth
    })
    
    call_depth = call_depth - 1
    
    -- Remove from call stack
    for i = #call_stack, 1, -1 do
        if call_stack[i] == trace_entry then
            table.remove(call_stack, i)
            break
        end
    end
end

-- Performance profiling
function debug_utils.profile_start(operation_name, context)
    if not debug_config.enabled or not debug_config.profile_performance then return end
    
    local profile_entry = {
        operation = operation_name,
        context = context or {},
        start_time = timer.get_current_time_ms(),
        start_memory = collectgarbage("count"),
        stack_trace = debug_config.capture_stack_traces and debug.traceback() or nil
    }
    
    performance_data[operation_name] = profile_entry
    timer.start(operation_name)
    
    logger.debug("Profile started", {
        operation = operation_name,
        context = context
    })
    
    return profile_entry
end

function debug_utils.profile_end(operation_name, result, metadata)
    if not debug_config.enabled or not debug_config.profile_performance then return end
    
    local profile_entry = performance_data[operation_name]
    if not profile_entry then
        logger.warn("Profile end called without start", { operation = operation_name })
        return
    end
    
    local elapsed_ms = timer.stop(operation_name)
    local end_memory = collectgarbage("count")
    local memory_delta = end_memory - profile_entry.start_memory
    
    profile_entry.end_time = timer.get_current_time_ms()
    profile_entry.elapsed_ms = elapsed_ms
    profile_entry.end_memory = end_memory
    profile_entry.memory_delta = memory_delta
    profile_entry.result = result
    profile_entry.metadata = metadata or {}
    
    local log_context = {
        operation = operation_name,
        elapsed_ms = elapsed_ms,
        memory_delta_kb = memory_delta,
        result_type = type(result)
    }
    
    -- Add metadata to log context
    for k, v in pairs(metadata or {}) do
        log_context[k] = v
    end
    
    -- Log performance warnings for slow operations
    if elapsed_ms > debug_config.performance_threshold_ms then
        logger.warn("Slow operation detected", log_context)
    else
        logger.debug("Profile completed", log_context)
    end
    
    return profile_entry
end

-- Memory tracking
function debug_utils.take_memory_snapshot(label)
    if not debug_config.enabled or not debug_config.log_memory_usage then return end
    
    -- Force garbage collection for accurate reading
    collectgarbage("collect")
    
    local snapshot = {
        label = label,
        timestamp = os.time(),
        memory_kb = collectgarbage("count"),
        gc_count = collectgarbage("count")
    }
    
    memory_snapshots[label] = snapshot
    
    logger.debug("Memory snapshot", snapshot)
    
    return snapshot
end

function debug_utils.compare_memory_snapshots(label1, label2)
    if not debug_config.enabled then return end
    
    local snap1 = memory_snapshots[label1]
    local snap2 = memory_snapshots[label2]
    
    if not snap1 or not snap2 then
        logger.warn("Memory snapshot comparison failed", {
            label1 = label1,
            label2 = label2,
            snap1_exists = snap1 ~= nil,
            snap2_exists = snap2 ~= nil
        })
        return
    end
    
    local memory_diff = snap2.memory_kb - snap1.memory_kb
    local time_diff = snap2.timestamp - snap1.timestamp
    
    logger.debug("Memory comparison", {
        from_label = label1,
        to_label = label2,
        memory_delta_kb = memory_diff,
        time_delta_s = time_diff,
        memory_delta_mb = math.floor(memory_diff / 1024 * 100) / 100
    })
    
    return {
        memory_delta_kb = memory_diff,
        time_delta_s = time_diff
    }
end

-- HTTP request/response debugging
function debug_utils.log_http_details(type, details)
    if not debug_config.enabled then return end
    
    if type == "request" then
        logger.debug("HTTP Request Details", {
            method = details.method,
            url = details.url,
            headers = details.headers or {},
            body_type = type(details.body),
            body_length = details.body and #tostring(details.body) or 0,
            body_preview = details.body and string.sub(tostring(details.body), 1, 200) or nil,
            timestamp = os.time()
        })
    elseif type == "response" then
        logger.debug("HTTP Response Details", {
            status_code = details.status_code,
            status_text = details.status_text,
            headers = details.headers or {},
            body_type = type(details.body),
            body_length = details.body and #tostring(details.body) or 0,
            body_preview = details.body and string.sub(tostring(details.body), 1, 200) or nil,
            elapsed_ms = details.elapsed_ms,
            timestamp = os.time()
        })
    end
end

-- ANS104 message debugging
function debug_utils.log_ans104_details(operation_type, details)
    if not debug_config.enabled then return end
    
    if operation_type == "signing" then
        logger.debug("ANS104 Message Signing", {
            process_id = details.process_id,
            message_type = details.message_type,
            data_length = details.data and #tostring(details.data) or 0,
            wallet_algorithm = details.wallet_algorithm,
            signature_length = details.signature and #details.signature or 0,
            timestamp = os.time()
        })
    elseif operation_type == "creation" then
        logger.debug("ANS104 Message Creation", {
            process_id = details.process_id,
            tags = details.tags or {},
            data_preview = details.data and string.sub(tostring(details.data), 1, 100) or nil,
            timestamp = os.time()
        })
    end
end

-- Stack trace utilities
function debug_utils.capture_stack_trace(skip_levels)
    if not debug_config.enabled or not debug_config.capture_stack_traces then return nil end
    
    skip_levels = skip_levels or 2
    return debug.traceback("", skip_levels)
end

function debug_utils.log_stack_trace(message, skip_levels)
    if not debug_config.enabled or not debug_config.capture_stack_traces then return end
    
    local trace = debug_utils.capture_stack_trace((skip_levels or 0) + 3)
    logger.debug(message or "Stack trace", { stack_trace = trace })
end

-- Performance reporting
function debug_utils.generate_performance_report()
    if not debug_config.enabled then return nil end
    
    local report = {
        timestamp = os.time(),
        total_operations = 0,
        avg_time_ms = 0,
        slow_operations = {},
        memory_usage = {
            current_kb = collectgarbage("count"),
            snapshots = memory_snapshots
        },
        call_stack_depth = call_depth
    }
    
    local total_time = 0
    local slow_threshold = debug_config.performance_threshold_ms
    
    for operation, data in pairs(performance_data) do
        if data.elapsed_ms then
            report.total_operations = report.total_operations + 1
            total_time = total_time + data.elapsed_ms
            
            if data.elapsed_ms > slow_threshold then
                table.insert(report.slow_operations, {
                    operation = operation,
                    elapsed_ms = data.elapsed_ms,
                    memory_delta = data.memory_delta
                })
            end
        end
    end
    
    if report.total_operations > 0 then
        report.avg_time_ms = total_time / report.total_operations
    end
    
    -- Sort slow operations by time
    table.sort(report.slow_operations, function(a, b)
        return a.elapsed_ms > b.elapsed_ms
    end)
    
    return report
end

-- Debug command handlers
function debug_utils.handle_debug_command(command, args)
    if not debug_config.enabled then
        print("Debug mode is not enabled")
        return
    end
    
    if command == "memory" then
        local current_kb = collectgarbage("count")
        print(formatter.format_debug_info("Memory Usage", {
            current_kb = current_kb,
            current_mb = math.floor(current_kb / 1024 * 100) / 100
        }))
        
    elseif command == "performance" then
        local report = debug_utils.generate_performance_report()
        print(formatter.format_debug_info("Performance Report", report))
        
    elseif command == "stack" then
        debug_utils.log_stack_trace("Current stack trace")
        
    elseif command == "gc" then
        local before = collectgarbage("count")
        collectgarbage("collect")
        local after = collectgarbage("count")
        
        print(formatter.format_debug_info("Garbage Collection", {
            before_kb = before,
            after_kb = after,
            freed_kb = before - after
        }))
        
    else
        print("Unknown debug command: " .. tostring(command))
        print("Available commands: memory, performance, stack, gc")
    end
end

-- Configuration getters
function debug_utils.is_enabled()
    return debug_config.enabled
end

function debug_utils.get_config()
    return debug_config
end

-- Cleanup function
function debug_utils.cleanup()
    if debug_config.enabled then
        logger.debug("Debug cleanup initiated")
        debug_utils.take_memory_snapshot("cleanup")
        
        -- Generate final performance report
        local report = debug_utils.generate_performance_report()
        if report and report.total_operations > 0 then
            logger.info("Final performance report", {
                total_operations = report.total_operations,
                avg_time_ms = report.avg_time_ms,
                slow_operations_count = #report.slow_operations
            })
        end
    end
    
    -- Clear debug state
    call_stack = {}
    call_depth = 0
    performance_data = {}
    memory_snapshots = {}
end

return debug_utils