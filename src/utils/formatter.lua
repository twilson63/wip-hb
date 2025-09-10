-- formatter.lua - Log message formatting and output utilities for Hyperbeam AO CLI Client
-- Provides consistent formatting for logs, errors, and debug output with color support

local formatter = {}

-- ANSI color codes
local colors = {
    reset = "\27[0m",
    bright = "\27[1m",
    dim = "\27[2m",
    
    -- Foreground colors
    black = "\27[30m",
    red = "\27[31m",
    green = "\27[32m",
    yellow = "\27[33m",
    blue = "\27[34m",
    magenta = "\27[35m",
    cyan = "\27[36m",
    white = "\27[37m",
    
    -- Bright foreground colors
    bright_black = "\27[90m",
    bright_red = "\27[91m",
    bright_green = "\27[92m",
    bright_yellow = "\27[93m",
    bright_blue = "\27[94m",
    bright_magenta = "\27[95m",
    bright_cyan = "\27[96m",
    bright_white = "\27[97m"
}

-- Level-specific color mappings
local level_colors = {
    DEBUG = colors.cyan,
    INFO = colors.green,
    WARN = colors.yellow,
    ERROR = colors.red
}

-- Platform detection for color support
local function supports_colors()
    local term = os.getenv("TERM")
    local colorterm = os.getenv("COLORTERM")
    
    -- Check if we're in a terminal that supports colors
    if not term then return false end
    if term:match("color") then return true end
    if colorterm and colorterm:match("truecolor") then return true end
    
    -- Common terminals that support colors
    local color_terms = {
        "xterm", "xterm-256color", "screen", "tmux", "konsole", "gnome"
    }
    
    for _, color_term in ipairs(color_terms) do
        if term:find(color_term) then return true end
    end
    
    return false
end

-- Format timestamp
local function format_timestamp(timestamp, format_type)
    format_type = format_type or "full"
    
    if format_type == "full" then
        return os.date("%Y-%m-%d %H:%M:%S", timestamp)
    elseif format_type == "time" then
        return os.date("%H:%M:%S", timestamp)
    elseif format_type == "iso" then
        return os.date("%Y-%m-%dT%H:%M:%S", timestamp)
    else
        return tostring(timestamp)
    end
end

-- Format context data
local function format_context(context, max_depth)
    max_depth = max_depth or 3
    
    if not context or type(context) ~= "table" then
        return tostring(context or "")
    end
    
    local function format_value(value, depth)
        depth = depth or 0
        
        if depth > max_depth then
            return "..."
        end
        
        local value_type = type(value)
        
        if value_type == "string" then
            return string.format('"%s"', value)
        elseif value_type == "number" or value_type == "boolean" then
            return tostring(value)
        elseif value_type == "table" then
            local parts = {}
            local count = 0
            
            for k, v in pairs(value) do
                count = count + 1
                if count > 10 then -- Limit table size in output
                    table.insert(parts, "...")
                    break
                end
                
                local key_str = type(k) == "string" and k or "[" .. tostring(k) .. "]"
                local value_str = format_value(v, depth + 1)
                table.insert(parts, key_str .. "=" .. value_str)
            end
            
            return "{" .. table.concat(parts, ", ") .. "}"
        else
            return tostring(value)
        end
    end
    
    return format_value(context)
end

-- Apply colors to text
local function colorize(text, color_code, enable_colors)
    if enable_colors and supports_colors() then
        return color_code .. text .. colors.reset
    else
        return text
    end
end

-- Format log entry
function formatter.format_log_entry(entry, config)
    config = config or {}
    
    local parts = {}
    
    -- Timestamp
    if config.enable_timestamps then
        local timestamp = format_timestamp(entry.timestamp, "time")
        local timestamp_colored = colorize(timestamp, colors.dim, config.enable_colors)
        table.insert(parts, timestamp_colored)
    end
    
    -- Log level
    local level_color = level_colors[entry.level_name] or colors.white
    local level_formatted = string.format("[%5s]", entry.level_name)
    local level_colored = colorize(level_formatted, level_color, config.enable_colors)
    table.insert(parts, level_colored)
    
    -- Operation context (for performance tracking)
    if entry.operation then
        local operation_info = entry.operation
        if entry.elapsed_time then
            operation_info = operation_info .. " (" .. entry.elapsed_time .. "ms)"
        end
        local operation_colored = colorize("[" .. operation_info .. "]", colors.magenta, config.enable_colors)
        table.insert(parts, operation_colored)
    end
    
    -- Main message
    local message = entry.message
    if config.max_message_length and #message > config.max_message_length then
        message = string.sub(message, 1, config.max_message_length - 3) .. "..."
    end
    table.insert(parts, message)
    
    -- Context information
    if entry.context and next(entry.context) then
        local context_str = format_context(entry.context)
        local context_colored = colorize(context_str, colors.dim, config.enable_colors)
        table.insert(parts, context_colored)
    end
    
    -- Memory usage (in debug mode)
    if entry.memory_usage and config.debug_mode then
        local memory_str = string.format("[mem: %dKB]", entry.memory_usage)
        local memory_colored = colorize(memory_str, colors.bright_black, config.enable_colors)
        table.insert(parts, memory_colored)
    end
    
    -- Error information
    if entry.error_info then
        local error_str = "Error: " .. tostring(entry.error_info)
        local error_colored = colorize(error_str, colors.red, config.enable_colors)
        table.insert(parts, error_colored)
    end
    
    return table.concat(parts, " ") .. "\n"
end

-- Format error messages for user display
function formatter.format_error_message(error_obj)
    local lines = {}
    
    -- Header
    local header = string.format("❌ %s Error", error_obj.category or "Unknown")
    local header_colored = colorize(header, colors.bright_red, true)
    table.insert(lines, header_colored)
    table.insert(lines, "")
    
    -- Main error message
    local message_colored = colorize("   " .. error_obj.message, colors.red, true)
    table.insert(lines, message_colored)
    
    -- Suggestion
    if error_obj.suggestion then
        table.insert(lines, "")
        local suggestion_header = colorize("💡 Suggestion:", colors.yellow, true)
        table.insert(lines, suggestion_header)
        local suggestion_colored = colorize("   " .. error_obj.suggestion, colors.white, true)
        table.insert(lines, suggestion_colored)
    end
    
    -- Additional details
    if error_obj.details then
        table.insert(lines, "")
        local details_header = colorize("📋 Details:", colors.cyan, true)
        table.insert(lines, details_header)
        
        if type(error_obj.details) == "table" then
            for _, detail in ipairs(error_obj.details) do
                table.insert(lines, "   " .. detail)
            end
        else
            table.insert(lines, "   " .. tostring(error_obj.details))
        end
    end
    
    -- Error ID for tracking
    if error_obj.id then
        table.insert(lines, "")
        local id_str = string.format("Error ID: %s", error_obj.id)
        local id_colored = colorize(id_str, colors.dim, true)
        table.insert(lines, id_colored)
    end
    
    table.insert(lines, "")
    return table.concat(lines, "\n")
end

-- Format debug information
function formatter.format_debug_info(title, data)
    local lines = {}
    
    -- Title
    local title_colored = colorize("🔍 " .. title, colors.bright_cyan, true)
    table.insert(lines, title_colored)
    table.insert(lines, string.rep("-", #title + 2))
    
    -- Format data
    if type(data) == "table" then
        for key, value in pairs(data) do
            local key_str = colorize(tostring(key) .. ":", colors.cyan, true)
            local value_str = format_context(value, 2)
            table.insert(lines, string.format("  %s %s", key_str, value_str))
        end
    else
        table.insert(lines, "  " .. tostring(data))
    end
    
    table.insert(lines, "")
    return table.concat(lines, "\n")
end

-- Format performance timing information
function formatter.format_timing_info(operation, elapsed_ms, context)
    local parts = {}
    
    -- Operation name
    local op_colored = colorize(operation, colors.magenta, true)
    table.insert(parts, "⏱️  " .. op_colored)
    
    -- Timing
    local timing_color = colors.green
    if elapsed_ms > 1000 then
        timing_color = colors.red
    elseif elapsed_ms > 500 then
        timing_color = colors.yellow
    end
    
    local timing_str = string.format("%.2fms", elapsed_ms)
    local timing_colored = colorize(timing_str, timing_color, true)
    table.insert(parts, timing_colored)
    
    -- Context
    if context and next(context) then
        local context_str = format_context(context, 1)
        table.insert(parts, colorize(context_str, colors.dim, true))
    end
    
    return table.concat(parts, " ") .. "\n"
end

-- Format HTTP request/response for debugging
function formatter.format_http_log(type, details)
    local lines = {}
    
    if type == "request" then
        local method_colored = colorize(details.method or "GET", colors.blue, true)
        local url_colored = colorize(details.url or "unknown", colors.cyan, true)
        table.insert(lines, string.format("🌐 HTTP Request: %s %s", method_colored, url_colored))
        
        if details.headers and next(details.headers) then
            table.insert(lines, "   Headers: " .. format_context(details.headers, 1))
        end
        
        if details.body_length and details.body_length > 0 then
            table.insert(lines, string.format("   Body: %d bytes", details.body_length))
        end
        
    elseif type == "response" then
        local status_color = colors.green
        if details.status_code and details.status_code >= 400 then
            status_color = details.status_code >= 500 and colors.red or colors.yellow
        end
        
        local status_colored = colorize(tostring(details.status_code or "unknown"), status_color, true)
        table.insert(lines, string.format("📡 HTTP Response: %s", status_colored))
        
        if details.elapsed_ms then
            local timing_colored = colorize(string.format("%.2fms", details.elapsed_ms), colors.magenta, true)
            table.insert(lines, "   Duration: " .. timing_colored)
        end
        
        if details.body_length and details.body_length > 0 then
            table.insert(lines, string.format("   Body: %d bytes", details.body_length))
        end
    end
    
    return table.concat(lines, "\n") .. "\n"
end

-- Substitute variables in template strings
function formatter.substitute_variables(template, variables)
    if not template or not variables then return template end
    
    return template:gsub("{([^}]+)}", function(key)
        return tostring(variables[key] or "{" .. key .. "}")
    end)
end

-- Format table for pretty printing
function formatter.format_table(tbl, indent_level)
    indent_level = indent_level or 0
    local indent = string.rep("  ", indent_level)
    
    if type(tbl) ~= "table" then
        return tostring(tbl)
    end
    
    local lines = {}
    table.insert(lines, "{")
    
    for key, value in pairs(tbl) do
        local key_str = type(key) == "string" and key or "[" .. tostring(key) .. "]"
        local value_str
        
        if type(value) == "table" then
            value_str = formatter.format_table(value, indent_level + 1)
        else
            value_str = tostring(value)
        end
        
        table.insert(lines, string.format("%s  %s = %s,", indent, key_str, value_str))
    end
    
    table.insert(lines, indent .. "}")
    
    return table.concat(lines, "\n")
end

-- Format progress indicators
function formatter.format_progress(current, total, message)
    local percentage = math.floor((current / total) * 100)
    local bar_length = 20
    local filled = math.floor((current / total) * bar_length)
    local empty = bar_length - filled
    
    local bar = colorize(string.rep("█", filled), colors.green, true) ..
                colorize(string.rep("░", empty), colors.dim, true)
    
    local progress_text = string.format("[%s] %d%% (%d/%d)", bar, percentage, current, total)
    
    if message then
        progress_text = progress_text .. " " .. message
    end
    
    return progress_text
end

-- Utility functions
function formatter.truncate_string(str, max_length)
    if not str or #str <= max_length then
        return str
    end
    
    return string.sub(str, 1, max_length - 3) .. "..."
end

function formatter.pad_string(str, length, char)
    char = char or " "
    local padding = length - #str
    
    if padding <= 0 then
        return str
    end
    
    return str .. string.rep(char, padding)
end

-- Check if colors are supported
function formatter.supports_colors()
    return supports_colors()
end

-- Get available colors
function formatter.get_colors()
    return colors
end

return formatter