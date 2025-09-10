-- connection.lua
-- Process connection management module
--
-- This module handles establishing and managing connections to AO processes,
-- including health monitoring and message handling.

local runtime = require('utils.runtime')
local http = runtime.get_http()
local json = runtime.get_json()

local connection = {}

-- Connection states
connection.STATES = {
    DISCONNECTED = "disconnected",
    CONNECTING = "connecting", 
    CONNECTED = "connected",
    RECONNECTING = "reconnecting",
    ERROR = "error"
}

-- Connection types
connection.TYPES = {
    HTTP = "http",
    WEBSOCKET = "websocket", -- For future implementation
    DIRECT = "direct"        -- For future implementation
}

-- Connect to a process
function connection.connect(process_info, config, options)
    options = options or {}
    config = config or {}
    
    if not process_info or not process_info.id then
        return nil, "Process information is required"
    end
    
    -- Create connection object
    local conn = {
        id = connection._generate_connection_id(),
        process = process_info,
        config = config,
        options = options,
        type = options.connection_type or connection.TYPES.HTTP,
        state = connection.STATES.CONNECTING,
        created_at = os.time(),
        last_activity = os.time(),
        health = {
            status = "unknown",
            last_check = nil,
            consecutive_failures = 0
        },
        stats = {
            messages_sent = 0,
            messages_received = 0,
            bytes_sent = 0,
            bytes_received = 0,
            errors = 0
        },
        endpoints = {}
    }
    
    -- Initialize connection endpoints
    local base_url = process_info.node or config.url or require('config.defaults').url
    conn.endpoints = {
        base = base_url,
        process = base_url .. "/processes/" .. process_info.id,
        eval = base_url .. "/processes/" .. process_info.id .. "/eval",
        message = base_url .. "/processes/" .. process_info.id .. "/message",
        health = base_url .. "/processes/" .. process_info.id .. "/health",
        info = base_url .. "/processes/" .. process_info.id .. "/info"
    }
    
    -- Test initial connection
    local success, err = connection._test_connection(conn)
    if not success then
        return nil, "Failed to establish connection: " .. (err or "unknown error")
    end
    
    conn.state = connection.STATES.CONNECTED
    conn.health.status = "healthy"
    conn.health.last_check = os.time()
    
    -- Start health monitoring if requested
    if options.monitor_health ~= false then
        connection._start_health_monitoring(conn)
    end
    
    return conn, nil
end

-- Disconnect from a process
function connection.disconnect(conn)
    if not conn then
        return false
    end
    
    -- Stop health monitoring
    connection._stop_health_monitoring(conn)
    
    -- Update connection state
    conn.state = connection.STATES.DISCONNECTED
    conn.health.status = "disconnected"
    
    return true
end

-- Send message to connected process
function connection.send_message(conn, message)
    if not conn or conn.state ~= connection.STATES.CONNECTED then
        return false, "Connection is not active"
    end
    
    local response, err = connection._send_http_message(conn, message)
    
    if response then
        conn.stats.messages_sent = conn.stats.messages_sent + 1
        conn.stats.messages_received = conn.stats.messages_received + 1
        conn.last_activity = os.time()
        
        -- Update byte counters (approximate)
        local message_size = string.len(json.encode(message))
        local response_size = string.len(type(response) == "string" and response or json.encode(response))
        conn.stats.bytes_sent = conn.stats.bytes_sent + message_size
        conn.stats.bytes_received = conn.stats.bytes_received + response_size
        
        return response, nil
    else
        conn.stats.errors = conn.stats.errors + 1
        return nil, err
    end
end

-- Evaluate Lua code on the process
function connection.eval(conn, code)
    if not conn or conn.state ~= connection.STATES.CONNECTED then
        return nil, "Connection is not active"
    end
    
    local body = {
        code = code,
        timeout = conn.config.eval_timeout or 30000
    }
    
    local response, err = connection._make_request(conn, "POST", conn.endpoints.eval, body)
    
    if response then
        conn.stats.messages_sent = conn.stats.messages_sent + 1
        conn.stats.messages_received = conn.stats.messages_received + 1
        conn.last_activity = os.time()
        return response, nil
    else
        conn.stats.errors = conn.stats.errors + 1
        return nil, err
    end
end

-- Check connection health
function connection.check_health(conn)
    if not conn then
        return {
            healthy = false,
            error = "No connection"
        }
    end
    
    local health_result = connection._check_connection_health(conn)
    
    -- Update connection health info
    conn.health.last_check = os.time()
    conn.health.status = health_result.healthy and "healthy" or "unhealthy"
    
    if not health_result.healthy then
        conn.health.consecutive_failures = conn.health.consecutive_failures + 1
        
        -- If too many consecutive failures, mark connection as error
        if conn.health.consecutive_failures >= (conn.config.max_health_failures or 3) then
            conn.state = connection.STATES.ERROR
        end
    else
        conn.health.consecutive_failures = 0
        
        -- Restore connection state if it was in error
        if conn.state == connection.STATES.ERROR then
            conn.state = connection.STATES.CONNECTED
        end
    end
    
    return health_result
end

-- Get connection status
function connection.get_status(conn)
    if not conn then
        return nil
    end
    
    return {
        id = conn.id,
        process_id = conn.process.id,
        state = conn.state,
        type = conn.type,
        health = conn.health,
        stats = conn.stats,
        uptime = os.time() - conn.created_at,
        last_activity = conn.last_activity,
        last_activity_age = os.time() - conn.last_activity
    }
end

-- Internal helper functions

function connection._generate_connection_id()
    -- Generate a simple connection ID
    local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"
    local id = ""
    math.randomseed(os.time())
    
    for i = 1, 8 do
        local rand = math.random(#chars)
        id = id .. string.sub(chars, rand, rand)
    end
    
    return "conn_" .. id
end

function connection._test_connection(conn)
    -- Test basic connectivity by getting process info
    local response, err = connection._make_request(conn, "GET", conn.endpoints.info, nil)
    
    if not response then
        return false, err
    end
    
    -- Verify the response contains expected process information
    if not response.id and not response.process_id then
        return false, "Invalid response format from process"
    end
    
    return true, nil
end

function connection._send_http_message(conn, message)
    if not message then
        return nil, "Message is required"
    end
    
    -- Ensure message has required fields
    local formatted_message = {
        action = message.action or "custom",
        data = message.data,
        timestamp = os.time(),
        sender = conn.config.wallet_address or "hbos-client"
    }
    
    -- Add any additional message fields
    for k, v in pairs(message) do
        if k ~= "action" and k ~= "data" and k ~= "timestamp" and k ~= "sender" then
            formatted_message[k] = v
        end
    end
    
    return connection._make_request(conn, "POST", conn.endpoints.message, formatted_message)
end

function connection._make_request(conn, method, url, body)
    local timeout = conn.config.timeout or require('config.defaults').timeout
    
    local headers = {
        ["Content-Type"] = "application/json",
        ["Accept"] = "application/json",
        ["User-Agent"] = "hbos/1.0.0",
        ["X-Connection-ID"] = conn.id
    }
    
    -- Add authentication if available
    if conn.config.auth_token then
        headers["Authorization"] = "Bearer " .. conn.config.auth_token
    end
    
    local options = {
        method = method,
        headers = headers,
        timeout = timeout * 1000,
        body = body and json.encode(body) or nil
    }
    
    local response, err = http.request(url, options)
    
    if not response then
        return nil, err or "Request failed"
    end
    
    if response.status < 200 or response.status >= 300 then
        return nil, string.format("HTTP %d: %s", response.status, response.body or "unknown error")
    end
    
    if response.body and response.body ~= "" then
        local ok, parsed = pcall(json.decode, response.body)
        if ok then
            return parsed, nil
        else
            return response.body, nil
        end
    end
    
    return {}, nil
end

function connection._check_connection_health(conn)
    local health_result = {
        healthy = false,
        timestamp = os.time(),
        checks = {},
        error = nil
    }
    
    -- Check 1: Basic connectivity
    local connectivity_ok, connectivity_err = connection._make_request(conn, "GET", conn.endpoints.health, nil)
    table.insert(health_result.checks, {
        name = "connectivity",
        passed = connectivity_ok ~= nil,
        error = connectivity_err
    })
    
    if not connectivity_ok then
        health_result.error = "Connectivity failed: " .. (connectivity_err or "unknown error")
        return health_result
    end
    
    -- Check 2: Process responsiveness (simple eval)
    local eval_ok, eval_err = connection._make_request(conn, "POST", conn.endpoints.eval, {
        code = "return 'health-check'",
        timeout = 5000
    })
    
    table.insert(health_result.checks, {
        name = "responsiveness", 
        passed = eval_ok ~= nil,
        error = eval_err
    })
    
    -- Health is OK if connectivity works (responsiveness is nice-to-have)
    health_result.healthy = true
    
    if not eval_ok then
        health_result.warning = "Process may be slow to respond: " .. (eval_err or "unknown error")
    end
    
    return health_result
end

-- Health monitoring (basic implementation)
function connection._start_health_monitoring(conn)
    -- In a real implementation, this would use timers or background threads
    -- For now, we'll just mark that monitoring is requested
    conn._health_monitoring_enabled = true
end

function connection._stop_health_monitoring(conn)
    conn._health_monitoring_enabled = false
end

-- Connection pool management (for future use)
local connection_pool = {
    connections = {},
    max_connections = 10
}

function connection.get_pool_status()
    local active_connections = 0
    local healthy_connections = 0
    
    for _, conn in pairs(connection_pool.connections) do
        if conn.state == connection.STATES.CONNECTED then
            active_connections = active_connections + 1
            if conn.health.status == "healthy" then
                healthy_connections = healthy_connections + 1
            end
        end
    end
    
    return {
        total = #connection_pool.connections,
        active = active_connections,
        healthy = healthy_connections,
        max = connection_pool.max_connections
    }
end

-- Utility functions for formatting connection information

function connection.format_status(status)
    if not status then
        return "No connection"
    end
    
    local lines = {}
    
    table.insert(lines, string.format("Connection: %s", status.id))
    table.insert(lines, string.format("Process: %s", status.process_id))
    table.insert(lines, string.format("State: %s", status.state))
    table.insert(lines, string.format("Health: %s", status.health.status))
    
    if status.uptime > 0 then
        table.insert(lines, string.format("Uptime: %ds", status.uptime))
    end
    
    if status.stats.messages_sent > 0 then
        table.insert(lines, string.format("Messages: %d sent, %d received", 
            status.stats.messages_sent, status.stats.messages_received))
    end
    
    if status.stats.errors > 0 then
        table.insert(lines, string.format("Errors: %d", status.stats.errors))
    end
    
    return table.concat(lines, "\n")
end

function connection.format_health(health_result)
    if not health_result then
        return "Health unknown"
    end
    
    local lines = {}
    
    local symbol = health_result.healthy and "✓" or "✗"
    table.insert(lines, string.format("%s Health: %s", symbol, 
        health_result.healthy and "Healthy" or "Unhealthy"))
    
    if health_result.checks then
        for _, check in ipairs(health_result.checks) do
            local check_symbol = check.passed and "✓" or "✗"
            table.insert(lines, string.format("  %s %s", check_symbol, check.name))
            if not check.passed and check.error then
                table.insert(lines, string.format("    %s", check.error))
            end
        end
    end
    
    if health_result.warning then
        table.insert(lines, "⚠ " .. health_result.warning)
    end
    
    if health_result.error then
        table.insert(lines, "✗ " .. health_result.error)
    end
    
    return table.concat(lines, "\n")
end

return connection