-- ao_process.lua
-- Main AO process management module for Hyperbeam AO CLI Client
--
-- This module provides the primary interface for managing AO processes,
-- coordinating discovery, validation, connection, and monitoring.

local discovery = require('ao.discovery')
local detector = require('ao.detector')
local validator = require('ao.validator')
local connection = require('ao.connection')

local ao_process = {}

-- Process status constants
ao_process.STATUS = {
    UNKNOWN = "unknown",
    DISCOVERING = "discovering", 
    VALIDATING = "validating",
    CONNECTING = "connecting",
    CONNECTED = "connected",
    DISCONNECTED = "disconnected",
    ERROR = "error"
}

-- Process type constants  
ao_process.TYPES = {
    HYPER_AOS = "hyper-aos",
    HYPER = "hyper",
    UNKNOWN = "unknown"
}

-- Create new AO process manager instance
function ao_process.new(config)
    local self = {
        config = config or {},
        current_process = nil,
        status = ao_process.STATUS.UNKNOWN,
        connection = nil,
        last_error = nil,
        callbacks = {}
    }
    
    setmetatable(self, { __index = ao_process })
    return self
end

-- Discover and connect to a process by ID or name
function ao_process:connect(identifier, options)
    options = options or {}
    
    self:_set_status(ao_process.STATUS.DISCOVERING)
    self:_notify_callback('status_changed', { status = self.status, message = "Discovering process..." })
    
    -- Step 1: Discover process
    local process_info, err = discovery.discover(identifier, self.config)
    if not process_info then
        self:_handle_error("Discovery failed: " .. (err or "unknown error"))
        return false, self.last_error
    end
    
    self:_notify_callback('process_discovered', { process = process_info })
    
    -- Step 2: Validate process
    self:_set_status(ao_process.STATUS.VALIDATING)
    self:_notify_callback('status_changed', { status = self.status, message = "Validating process..." })
    
    local is_valid, validation_err = validator.validate(process_info, self.config)
    if not is_valid then
        self:_handle_error("Validation failed: " .. (validation_err or "unknown error"))
        return false, self.last_error
    end
    
    -- Step 3: Detect process type and version
    self:_notify_callback('status_changed', { status = self.status, message = "Detecting process type..." })
    
    local type_info, detection_err = detector.detect(process_info, self.config)
    if not type_info then
        self:_handle_error("Type detection failed: " .. (detection_err or "unknown error"))
        return false, self.last_error
    end
    
    -- Merge type information
    for k, v in pairs(type_info) do
        process_info[k] = v
    end
    
    self:_notify_callback('type_detected', { process = process_info })
    
    -- Step 4: Establish connection
    self:_set_status(ao_process.STATUS.CONNECTING)
    self:_notify_callback('status_changed', { status = self.status, message = "Connecting to process..." })
    
    local conn, conn_err = connection.connect(process_info, self.config, options)
    if not conn then
        self:_handle_error("Connection failed: " .. (conn_err or "unknown error"))
        return false, self.last_error
    end
    
    -- Success - store connection info
    self.current_process = process_info
    self.connection = conn
    self:_set_status(ao_process.STATUS.CONNECTED)
    
    self:_notify_callback('connected', { process = process_info, connection = conn })
    self:_notify_callback('status_changed', { 
        status = self.status, 
        message = string.format("Connected to %s (%s v%s)", 
            process_info.id, 
            process_info.type or "unknown", 
            process_info.version or "unknown")
    })
    
    return true, process_info
end

-- Disconnect from current process
function ao_process:disconnect()
    if not self.connection then
        return true
    end
    
    local success = connection.disconnect(self.connection)
    
    if success then
        self:_notify_callback('disconnected', { process = self.current_process })
        self.connection = nil
        self.current_process = nil
        self:_set_status(ao_process.STATUS.DISCONNECTED)
        self:_notify_callback('status_changed', { status = self.status, message = "Disconnected" })
    end
    
    return success
end

-- Get current process information
function ao_process:get_process()
    return self.current_process
end

-- Get connection status
function ao_process:get_status()
    return {
        status = self.status,
        process = self.current_process,
        connected = self.connection ~= nil,
        last_error = self.last_error
    }
end

-- Check if connected to a process
function ao_process:is_connected()
    return self.status == ao_process.STATUS.CONNECTED and self.connection ~= nil
end

-- Monitor connection health
function ao_process:monitor_health()
    if not self:is_connected() then
        return false, "Not connected to any process"
    end
    
    local health_status = connection.check_health(self.connection)
    
    if not health_status.healthy then
        self:_handle_error("Connection health check failed: " .. (health_status.error or "unknown error"))
        return false, self.last_error
    end
    
    return true, health_status
end

-- Send message to connected process
function ao_process:send_message(message)
    if not self:is_connected() then
        return false, "Not connected to any process"
    end
    
    return connection.send_message(self.connection, message)
end

-- List available processes (for interactive selection)
function ao_process:list_processes(filter)
    return discovery.list_processes(filter, self.config)
end

-- Register callback for events
function ao_process:on(event, callback)
    if not self.callbacks[event] then
        self.callbacks[event] = {}
    end
    table.insert(self.callbacks[event], callback)
end

-- Remove callback
function ao_process:off(event, callback)
    if not self.callbacks[event] then
        return
    end
    
    for i, cb in ipairs(self.callbacks[event]) do
        if cb == callback then
            table.remove(self.callbacks[event], i)
            break
        end
    end
end

-- Internal helper methods

function ao_process:_set_status(status)
    self.status = status
    self.last_error = nil -- Clear error on status change
end

function ao_process:_handle_error(error_msg)
    self.last_error = error_msg
    self:_set_status(ao_process.STATUS.ERROR)
    self:_notify_callback('error', { error = error_msg })
    self:_notify_callback('status_changed', { status = self.status, message = error_msg })
end

function ao_process:_notify_callback(event, data)
    if not self.callbacks[event] then
        return
    end
    
    for _, callback in ipairs(self.callbacks[event]) do
        local ok, err = pcall(callback, data)
        if not ok then
            -- Log callback errors but don't fail the operation
            if self.config.debug then
                print("Callback error for event '" .. event .. "': " .. tostring(err))
            end
        end
    end
end

-- Utility function to create formatted status display
function ao_process.format_status(process_info, status)
    local lines = {}
    
    if status == ao_process.STATUS.CONNECTED and process_info then
        table.insert(lines, string.format("✓ Connected to process: %s", process_info.id))
        if process_info.name then
            table.insert(lines, string.format("  Name: %s", process_info.name))
        end
        table.insert(lines, string.format("  Type: %s", process_info.type or "unknown"))
        table.insert(lines, string.format("  Version: %s", process_info.version or "unknown"))
        if process_info.node then
            table.insert(lines, string.format("  Node: %s", process_info.node))
        end
    else
        local status_symbols = {
            [ao_process.STATUS.UNKNOWN] = "?",
            [ao_process.STATUS.DISCOVERING] = "⋯",
            [ao_process.STATUS.VALIDATING] = "⋯",
            [ao_process.STATUS.CONNECTING] = "⋯",
            [ao_process.STATUS.CONNECTED] = "✓",
            [ao_process.STATUS.DISCONNECTED] = "✗",
            [ao_process.STATUS.ERROR] = "✗"
        }
        
        local symbol = status_symbols[status] or "?"
        table.insert(lines, string.format("%s Status: %s", symbol, status))
    end
    
    return table.concat(lines, "\n")
end

return ao_process