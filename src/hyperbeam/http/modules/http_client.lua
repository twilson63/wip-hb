--[[
HTTP Client for Hyperbeam Node Communication
Provides HTTPS communication with comprehensive features for production use.
Uses Hype's built-in HTTP module when available for optimal performance.
]]--

-- Try to use Hype's built-in HTTP module first
local hype_http = nil
local hype_json = nil
local use_hype_http = false

local http_success, http_module = pcall(require, 'http')
local json_success, json_module = pcall(require, 'json')

if http_success and json_success then
    hype_http = http_module
    hype_json = json_module
    use_hype_http = true
end

-- Fallback to custom modules if Hype modules not available
local json_handler = require('hyperbeam.http.modules.json_handler')
local retry = require('hyperbeam.http.modules.retry')
local connection_pool = require('hyperbeam.http.modules.connection_pool')
local request_builder = require('hyperbeam.http.modules.request_builder')
local response_parser = require('hyperbeam.http.modules.response_parser')

local http_client = {}

-- Default configuration
local DEFAULT_CONFIG = {
    timeout = 30,           -- seconds
    connect_timeout = 10,   -- seconds
    max_retries = 6,
    debug = false,
    ssl_verify = true,
    ssl_ca_path = nil,
    user_agent = "HBOS-HTTP-Client/1.0",
    keep_alive = true,
    max_connections = 10,
    max_connections_per_host = 5
}

-- Create new HTTP client instance
function http_client.new(config)
    config = config or {}
    
    -- Merge with defaults
    for k, v in pairs(DEFAULT_CONFIG) do
        if config[k] == nil then
            config[k] = v
        end
    end
    
    local client = {
        config = config,
        use_hype_http = use_hype_http,
        stats = {
            requests_sent = 0,
            requests_failed = 0,
            bytes_sent = 0,
            bytes_received = 0,
            avg_response_time = 0,
            connection_errors = 0,
            timeout_errors = 0
        }
    }
    
    if use_hype_http and config.debug then
        print("[DEBUG] HTTP Client: Using Hype's built-in HTTP module")
    end
    
    -- Initialize connection pool (only if not using Hype HTTP)
    if not use_hype_http then
        client.pool = connection_pool.new({
            max_connections = config.max_connections,
            max_connections_per_host = config.max_connections_per_host,
            keep_alive = config.keep_alive,
            timeout = config.timeout
        })
    end
    
    -- Initialize retry handler
    client.retry_handler = retry.new({
        max_attempts = config.max_retries,
        base_delay = 2,
        max_delay = 64,
        jitter = true
    })
    
    setmetatable(client, { __index = http_client })
    return client
end

-- Log debug messages
function http_client:_debug_log(message, data)
    if not self.config.debug then
        return
    end
    
    local timestamp = os.date("%Y-%m-%d %H:%M:%S")
    local log_entry = string.format("[%s] HTTP_CLIENT: %s", timestamp, message)
    
    if data then
        log_entry = log_entry .. "\n" .. json_handler.encode(data)
    end
    
    print(log_entry)
end

-- Update statistics
function http_client:_update_stats(success, response_time, bytes_sent, bytes_received)
    self.stats.requests_sent = self.stats.requests_sent + 1
    
    if not success then
        self.stats.requests_failed = self.stats.requests_failed + 1
    end
    
    if bytes_sent then
        self.stats.bytes_sent = self.stats.bytes_sent + bytes_sent
    end
    
    if bytes_received then
        self.stats.bytes_received = self.stats.bytes_received + bytes_received
    end
    
    if response_time then
        local total_time = self.stats.avg_response_time * (self.stats.requests_sent - 1)
        self.stats.avg_response_time = (total_time + response_time) / self.stats.requests_sent
    end
end

-- Perform HTTP request using Hype's built-in HTTP module
function http_client:_hype_request(method, url, options)
    options = options or {}
    local start_time = os.clock()
    
    self:_debug_log("Hype HTTP request", {
        method = method,
        url = url,
        headers = options.headers,
        body_length = options.body and #options.body or 0
    })
    
    local hype_options = {
        headers = options.headers or {},
        timeout = (options.timeout or self.config.timeout) * 1000 -- Convert to milliseconds
    }
    
    -- Use Hype's HTTP methods
    local response, err
    if method == "GET" then
        response, err = hype_http.get(url, hype_options)
    elseif method == "POST" then
        response, err = hype_http.post(url, options.body or "", hype_options)
    elseif method == "PUT" then
        response, err = hype_http.put(url, options.body or "", hype_options)
    elseif method == "DELETE" then
        response, err = hype_http.delete(url, hype_options)
    else
        response, err = nil, "Unsupported HTTP method: " .. method
    end
    
    local response_time = os.clock() - start_time
    
    if not response then
        self:_update_stats(false, response_time)
        return {
            success = false,
            error = err or "Unknown error",
            status = 0,
            headers = {},
            body = nil,
            response_time = response_time
        }
    end
    
    -- Normalize response format
    local normalized_response = {
        success = response.status >= 200 and response.status < 300,
        status = response.status,
        headers = response.headers or {},
        body = response.body or "",
        response_time = response_time,
        bytes_sent = options.body and #options.body or 0,
        bytes_received = response.body and #response.body or 0
    }
    
    self:_update_stats(normalized_response.success, response_time, 
                      normalized_response.bytes_sent, normalized_response.bytes_received)
    
    self:_debug_log("Hype HTTP response", {
        status = normalized_response.status,
        success = normalized_response.success,
        response_time = response_time,
        bytes_received = normalized_response.bytes_received
    })
    
    return normalized_response
end

-- Perform HTTP request with retry logic (fallback implementation)
function http_client:_perform_request(method, url, options)
    local start_time = os.clock()
    
    return self.retry_handler:execute(function()
        return self:_single_request(method, url, options)
    end, function(err, attempt)
        self:_debug_log("Request attempt failed", {
            attempt = attempt,
            error = err,
            url = url,
            method = method
        })
        
        -- Classify error type for statistics
        if string.find(err, "timeout") then
            self.stats.timeout_errors = self.stats.timeout_errors + 1
        elseif string.find(err, "connection") then
            self.stats.connection_errors = self.stats.connection_errors + 1
        end
        
        return true -- Continue retrying
    end):catch(function(err)
        local response_time = os.clock() - start_time
        self:_update_stats(false, response_time)
        
        return {
            success = false,
            error = err,
            status = 0,
            headers = {},
            body = nil,
            response_time = response_time
        }
    end)
end

-- Perform single HTTP request
function http_client:_single_request(method, url, options)
    options = options or {}
    
    self:_debug_log("Preparing request", {
        method = method,
        url = url,
        headers = options.headers,
        body_length = options.body and #options.body or 0
    })
    
    -- Build request
    local request = request_builder.build(method, url, {
        headers = options.headers or {},
        body = options.body,
        timeout = options.timeout or self.config.timeout,
        ssl_verify = self.config.ssl_verify,
        ssl_ca_path = self.config.ssl_ca_path,
        user_agent = self.config.user_agent
    })
    
    -- Get connection from pool
    local conn, err = self.pool:get_connection(url)
    if not conn then
        error("Connection pool error: " .. (err or "unknown"))
    end
    
    -- Send request
    local start_time = os.clock()
    local raw_response, request_err = conn:send_request(request)
    local response_time = os.clock() - start_time
    
    if not raw_response then
        self.pool:release_connection(url, conn, false) -- Mark as failed
        error("Request failed: " .. (request_err or "unknown error"))
    end
    
    -- Parse response
    local response, parse_err = response_parser.parse(raw_response)
    if not response then
        self.pool:release_connection(url, conn, false) -- Mark as failed
        error("Response parsing failed: " .. (parse_err or "unknown error"))
    end
    
    -- Calculate data sizes
    local bytes_sent = request.body and #request.body or 0
    local bytes_received = response.body and #response.body or 0
    
    -- Update statistics
    local success = response.status >= 200 and response.status < 300
    self:_update_stats(success, response_time, bytes_sent, bytes_received)
    
    -- Return connection to pool
    local keep_alive = response.headers['connection'] ~= 'close' and self.config.keep_alive
    self.pool:release_connection(url, conn, keep_alive)
    
    -- Add metadata to response
    response.success = success
    response.response_time = response_time
    response.bytes_sent = bytes_sent
    response.bytes_received = bytes_received
    
    self:_debug_log("Request completed", {
        status = response.status,
        response_time = response_time,
        bytes_sent = bytes_sent,
        bytes_received = bytes_received,
        success = success
    })
    
    return response
end

-- GET request
function http_client:get(url, options)
    if self.use_hype_http then
        return self:_hype_request("GET", url, options)
    else
        return self:_perform_request("GET", url, options)
    end
end

-- POST request
function http_client:post(url, options)
    if self.use_hype_http then
        return self:_hype_request("POST", url, options)
    else
        return self:_perform_request("POST", url, options)
    end
end

-- PUT request
function http_client:put(url, options)
    if self.use_hype_http then
        return self:_hype_request("PUT", url, options)
    else
        return self:_perform_request("PUT", url, options)
    end
end

-- DELETE request
function http_client:delete(url, options)
    if self.use_hype_http then
        return self:_hype_request("DELETE", url, options)
    else
        return self:_perform_request("DELETE", url, options)
    end
end

-- PATCH request
function http_client:patch(url, options)
    return self:_perform_request("PATCH", url, options)
end

-- HEAD request
function http_client:head(url, options)
    return self:_perform_request("HEAD", url, options)
end

-- POST JSON request
function http_client:post_json(url, data, options)
    options = options or {}
    options.headers = options.headers or {}
    options.headers['content-type'] = 'application/json'
    
    -- Use appropriate JSON encoder
    local json_body, err
    if self.use_hype_http and hype_json then
        json_body, err = pcall(hype_json.encode, data)
        if not json_body then
            json_body = nil
        end
    else
        json_body, err = json_handler.encode(data)
    end
    
    if not json_body then
        return {
            success = false,
            error = "JSON encoding failed: " .. (err or "unknown"),
            status = 0,
            headers = {},
            body = nil
        }
    end
    
    options.body = json_body
    return self:post(url, options)
end

-- GET JSON request (parses response as JSON)
function http_client:get_json(url, options)
    local response = self:get(url, options)
    
    if response.success and response.body then
        -- Use appropriate JSON decoder
        local json_data, err
        if self.use_hype_http and hype_json then
            local success, result = pcall(hype_json.decode, response.body)
            if success then
                json_data = result
            else
                err = result
            end
        else
            json_data, err = json_handler.decode(response.body)
        end
        
        if json_data then
            response.json = json_data
        else
            response.json_error = err
        end
    end
    
    return response
end

-- Get client statistics
function http_client:get_stats()
    local pool_stats = self.pool:get_stats()
    
    return {
        requests = {
            total = self.stats.requests_sent,
            failed = self.stats.requests_failed,
            success_rate = self.stats.requests_sent > 0 and 
                          (self.stats.requests_sent - self.stats.requests_failed) / self.stats.requests_sent or 0
        },
        data_transfer = {
            bytes_sent = self.stats.bytes_sent,
            bytes_received = self.stats.bytes_received
        },
        performance = {
            avg_response_time = self.stats.avg_response_time,
            timeout_errors = self.stats.timeout_errors,
            connection_errors = self.stats.connection_errors
        },
        connections = pool_stats
    }
end

-- Reset statistics
function http_client:reset_stats()
    self.stats = {
        requests_sent = 0,
        requests_failed = 0,
        bytes_sent = 0,
        bytes_received = 0,
        avg_response_time = 0,
        connection_errors = 0,
        timeout_errors = 0
    }
    self.pool:reset_stats()
end

-- Close all connections
function http_client:close()
    if not self.use_hype_http and self.pool then
        self.pool:close_all()
    end
    -- Hype HTTP connections are managed automatically
end

-- Health check
function http_client:health_check(url)
    url = url or "https://httpbin.org/status/200"
    
    local start_time = os.clock()
    local response = self:get(url, { timeout = 5 })
    local total_time = os.clock() - start_time
    
    return {
        healthy = response.success,
        response_time = total_time,
        status = response.status,
        error = response.error
    }
end

return http_client