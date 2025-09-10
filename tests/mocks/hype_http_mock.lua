-- tests/mocks/hype_http_mock.lua - Mock HTTP client compatible with Hype runtime interface

local mock_http = {}

-- Mock response database
local mock_responses = {
    ["GET:https://httpbin.org/get"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"args": {}, "headers": {"User-Agent": "HBOS-Test"}, "origin": "127.0.0.1", "url": "https://httpbin.org/get"}'
    },
    
    ["GET:https://httpbin.org/ip"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"origin": "127.0.0.1"}'
    },
    
    ["GET:https://httpbin.org/user-agent"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"user-agent": "HBOS-Test/1.0"}'
    },
    
    ["POST:https://httpbin.org/post"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"json": {"test": true}, "form": {}, "files": {}, "data": ""}'
    },
    
    ["GET:https://httpbin.org/headers"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"headers": {"Host": "httpbin.org", "User-Agent": "HBOS-Test/1.0", "X-Test-Header": "test-value"}}'
    },
    
    ["GET:https://httpbin.org/status/404"] = {
        status = 404,
        headers = {"content-type: text/plain"},
        body = "Not Found"
    },
    
    ["GET:https://httpbin.org/delay/2"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"args": {}, "delayed": true}',
        delay = 2000
    },
    
    ["GET:https://hyperbeam.ar.io/health"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"status": "healthy", "version": "1.0.0", "timestamp": ' .. os.time() .. '}'
    },
    
    ["GET:https://hyperbeam.ar.io/info"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"name": "Hyperbeam Node", "version": "1.0.0", "network": "testnet"}'
    },
    
    ["GET:https://hyperbeam.ar.io/metrics"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"requests": 1234, "uptime": 86400, "memory_usage": "512MB"}'
    },
    
    ["GET:https://hyperbeam.ar.io/processes"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"processes": [{"id": "test-process-1", "name": "Test Process"}, {"id": "test-process-2", "name": "Another Process"}]}'
    },
    
    ["POST:https://hyperbeam.ar.io/process/test-process-id/message"] = {
        status = 202,
        headers = {"content-type: application/json"},
        body = '{"id": "message-123", "status": "accepted", "timestamp": ' .. os.time() .. '}'
    },
    
    ["GET:https://hyperbeam.ar.io/process/test-process-id/state"] = {
        status = 200,
        headers = {"content-type: application/json"},
        body = '{"state": {"counter": 42, "name": "Test Process"}, "timestamp": ' .. os.time() .. '}'
    }
}

-- Configuration
local config = {
    simulate_network_delay = true,
    base_delay = 50,           -- Base delay in ms
    random_delay = 100,        -- Additional random delay up to this amount
    failure_rate = 0.02,       -- 2% chance of network failure
    timeout_rate = 0.01,       -- 1% chance of timeout
    connection_pool_size = 10
}

-- Statistics tracking
local stats = {
    requests_made = 0,
    requests_failed = 0,
    requests_timed_out = 0,
    total_response_time = 0,
    connections_created = 0,
    connections_reused = 0
}

-- Utility function to simulate network delay
local function simulate_delay(base_delay)
    if not config.simulate_network_delay then
        return
    end
    
    local delay = (base_delay or config.base_delay) + math.random(0, config.random_delay)
    local start_time = os.clock()
    repeat until os.clock() > start_time + (delay / 1000)
end

-- Utility function to simulate network failures
local function should_fail()
    return math.random() < config.failure_rate
end

-- Utility function to simulate timeouts
local function should_timeout()
    return math.random() < config.timeout_rate
end

-- Parse URL to extract components
local function parse_url(url)
    local protocol, host, path = url:match("^(https?)://([^/]+)(.*)")
    if not protocol then
        protocol, host = url:match("^(https?)://([^/]+)$")
        path = "/"
    end
    
    return {
        protocol = protocol,
        host = host,
        path = path or "/"
    }
end

-- Mock HTTP GET request
function mock_http.get(url, options)
    options = options or {}
    stats.requests_made = stats.requests_made + 1
    
    -- Simulate timeout
    if should_timeout() then
        stats.requests_timed_out = stats.requests_timed_out + 1
        error("Request timeout")
    end
    
    -- Simulate network failure
    if should_fail() then
        stats.requests_failed = stats.requests_failed + 1
        error("Network error: Connection failed")
    end
    
    -- Find mock response
    local key = "GET:" .. url
    local response = mock_responses[key]
    
    if not response then
        -- Generate generic response
        response = {
            status = 200,
            headers = {"content-type: application/json"},
            body = '{"mock": true, "url": "' .. url .. '", "method": "GET"}'
        }
    end
    
    -- Simulate network delay
    local delay = response.delay or nil
    simulate_delay(delay)
    
    return {
        status = response.status,
        statusCode = response.status, -- Alternative field name
        headers = response.headers,
        body = response.body,
        data = response.body -- Alternative field name
    }
end

-- Mock HTTP POST request
function mock_http.post(url, options)
    options = options or {}
    stats.requests_made = stats.requests_made + 1
    
    -- Simulate timeout
    if should_timeout() then
        stats.requests_timed_out = stats.requests_timed_out + 1
        error("Request timeout")
    end
    
    -- Simulate network failure
    if should_fail() then
        stats.requests_failed = stats.requests_failed + 1
        error("Network error: Connection failed")
    end
    
    -- Find mock response
    local key = "POST:" .. url
    local response = mock_responses[key]
    
    if not response then
        -- Generate generic response with echo of request body
        local echo_body = options.body and ('{"received": ' .. options.body .. '}') or '{"received": null}'
        response = {
            status = 201,
            headers = {"content-type: application/json"},
            body = echo_body
        }
    end
    
    -- Simulate network delay
    local delay = response.delay or nil
    simulate_delay(delay)
    
    return {
        status = response.status,
        statusCode = response.status,
        headers = response.headers,
        body = response.body,
        data = response.body
    }
end

-- Mock generic HTTP request
function mock_http.request(options)
    options = options or {}
    stats.requests_made = stats.requests_made + 1
    
    local method = (options.method or "GET"):upper()
    local url = options.url
    
    if not url then
        error("URL is required for HTTP request")
    end
    
    -- Route to specific method handlers
    if method == "GET" then
        return mock_http.get(url, options)
    elseif method == "POST" then
        return mock_http.post(url, options)
    elseif method == "PUT" then
        return mock_http.put(url, options)
    elseif method == "DELETE" then
        return mock_http.delete(url, options)
    else
        -- Generic response for other methods
        simulate_delay()
        return {
            status = 200,
            statusCode = 200,
            headers = {"content-type: application/json"},
            body = '{"mock": true, "method": "' .. method .. '", "url": "' .. url .. '"}',
            data = '{"mock": true, "method": "' .. method .. '", "url": "' .. url .. '"}'
        }
    end
end

-- Mock HTTP PUT request
function mock_http.put(url, options)
    options = options or {}
    stats.requests_made = stats.requests_made + 1
    
    if should_fail() then
        stats.requests_failed = stats.requests_failed + 1
        error("Network error: Connection failed")
    end
    
    simulate_delay()
    
    return {
        status = 200,
        statusCode = 200,
        headers = {"content-type: application/json"},
        body = '{"updated": true, "url": "' .. url .. '"}',
        data = '{"updated": true, "url": "' .. url .. '"}'
    }
end

-- Mock HTTP DELETE request
function mock_http.delete(url, options)
    options = options or {}
    stats.requests_made = stats.requests_made + 1
    
    if should_fail() then
        stats.requests_failed = stats.requests_failed + 1
        error("Network error: Connection failed")
    end
    
    simulate_delay()
    
    return {
        status = 204,
        statusCode = 204,
        headers = {},
        body = "",
        data = ""
    }
end

-- Add custom mock response
function mock_http.add_mock(method, url, response)
    local key = method:upper() .. ":" .. url
    mock_responses[key] = response
end

-- Remove mock response
function mock_http.remove_mock(method, url)
    local key = method:upper() .. ":" .. url
    mock_responses[key] = nil
end

-- Clear all mocks
function mock_http.clear_mocks()
    mock_responses = {}
end

-- Get statistics
function mock_http.get_stats()
    return {
        requests_made = stats.requests_made,
        requests_failed = stats.requests_failed,
        requests_timed_out = stats.requests_timed_out,
        success_rate = stats.requests_made > 0 and (stats.requests_made - stats.requests_failed - stats.requests_timed_out) / stats.requests_made or 0,
        total_response_time = stats.total_response_time,
        average_response_time = stats.requests_made > 0 and stats.total_response_time / stats.requests_made or 0
    }
end

-- Reset statistics
function mock_http.reset_stats()
    stats.requests_made = 0
    stats.requests_failed = 0
    stats.requests_timed_out = 0
    stats.total_response_time = 0
    stats.connections_created = 0
    stats.connections_reused = 0
end

-- Configure mock behavior
function mock_http.configure(new_config)
    for key, value in pairs(new_config) do
        if config[key] ~= nil then
            config[key] = value
        end
    end
end

-- Get current configuration
function mock_http.get_config()
    return config
end

-- Health check for testing
function mock_http.health()
    return {
        status = "healthy",
        mock = true,
        stats = mock_http.get_stats(),
        config = config
    }
end

-- Simulate connection pooling
local connection_pool = {}

function mock_http.get_connection(host)
    if connection_pool[host] then
        stats.connections_reused = stats.connections_reused + 1
        return connection_pool[host]
    end
    
    -- Simulate connection creation delay
    simulate_delay(20)
    
    local connection = {
        host = host,
        created_at = os.time(),
        requests_made = 0
    }
    
    connection_pool[host] = connection
    stats.connections_created = stats.connections_created + 1
    
    return connection
end

-- Batch requests (for performance testing)
function mock_http.batch(requests)
    local results = {}
    
    for i, request in ipairs(requests) do
        local success, response = pcall(mock_http.request, request)
        
        results[i] = {
            success = success,
            response = success and response or nil,
            error = not success and response or nil
        }
    end
    
    return results
end

return mock_http