--[[
Hyperbeam HTTP Client Main Module
Production-ready HTTP client for Hyperbeam node communication.
]]--

local http_client = require('hyperbeam.http.modules.http_client')
local json_handler = require('hyperbeam.http.modules.json_handler')

-- Default configuration for Hyperbeam communication
local HYPERBEAM_CONFIG = {
    timeout = 30,
    connect_timeout = 10,
    max_retries = 6,
    debug = false,
    ssl_verify = true,
    user_agent = "HBOS-Hyperbeam-Client/1.0",
    keep_alive = true,
    max_connections = 20,
    max_connections_per_host = 10
}

local client = {}

-- Create new Hyperbeam HTTP client
function client.new(config)
    config = config or {}
    
    -- Merge with Hyperbeam defaults
    for k, v in pairs(HYPERBEAM_CONFIG) do
        if config[k] == nil then
            config[k] = v
        end
    end
    
    return http_client.new(config)
end

-- Create client with debug enabled
function client.debug(config)
    config = config or {}
    config.debug = true
    return client.new(config)
end

-- Send AO process message to Hyperbeam node
function client.send_ao_message(hyperbeam_client, endpoint, process_id, message, options)
    options = options or {}
    
    local url = endpoint .. "/process/" .. process_id
    local payload = {
        message = message,
        timestamp = os.time() * 1000 -- milliseconds
    }
    
    -- Add wallet signature if provided
    if options.wallet then
        payload.wallet = options.wallet
    end
    
    local request_options = {
        headers = {
            ['content-type'] = 'application/json',
            ['x-hyperbeam-version'] = '1.0'
        },
        timeout = options.timeout or 30
    }
    
    -- Add authentication headers if provided
    if options.auth then
        if options.auth.type == "bearer" then
            request_options.headers['authorization'] = 'Bearer ' .. options.auth.token
        elseif options.auth.type == "apikey" then
            request_options.headers['x-api-key'] = options.auth.key
        end
    end
    
    return hyperbeam_client:post_json(url, payload, request_options)
end

-- Get AO process information
function client.get_process_info(hyperbeam_client, endpoint, process_id, options)
    options = options or {}
    
    local url = endpoint .. "/process/" .. process_id
    
    local request_options = {
        headers = {
            ['x-hyperbeam-version'] = '1.0'
        },
        timeout = options.timeout or 15
    }
    
    return hyperbeam_client:get_json(url, request_options)
end

-- Get AO process messages
function client.get_process_messages(hyperbeam_client, endpoint, process_id, options)
    options = options or {}
    
    local url = endpoint .. "/process/" .. process_id .. "/messages"
    
    -- Add query parameters
    local params = {}
    if options.limit then
        params.limit = options.limit
    end
    if options.offset then
        params.offset = options.offset
    end
    if options.since then
        params.since = options.since
    end
    
    if next(params) then
        local query_parts = {}
        for key, value in pairs(params) do
            table.insert(query_parts, key .. "=" .. tostring(value))
        end
        url = url .. "?" .. table.concat(query_parts, "&")
    end
    
    local request_options = {
        headers = {
            ['x-hyperbeam-version'] = '1.0'
        },
        timeout = options.timeout or 20
    }
    
    return hyperbeam_client:get_json(url, request_options)
end

-- Health check for Hyperbeam node
function client.health_check(hyperbeam_client, endpoint, options)
    options = options or {}
    
    local url = endpoint .. "/health"
    
    local request_options = {
        timeout = options.timeout or 5
    }
    
    return hyperbeam_client:get(url, request_options)
end

-- Get node information
function client.get_node_info(hyperbeam_client, endpoint, options)
    options = options or {}
    
    local url = endpoint .. "/info"
    
    local request_options = {
        timeout = options.timeout or 10
    }
    
    return hyperbeam_client:get_json(url, request_options)
end

-- Send Lua expression for evaluation
function client.eval_lua(hyperbeam_client, endpoint, process_id, expression, options)
    options = options or {}
    
    local message = {
        type = "eval",
        expression = expression,
        timestamp = os.time() * 1000
    }
    
    return client.send_ao_message(hyperbeam_client, endpoint, process_id, message, options)
end

-- Load and send Lua file
function client.load_lua_file(hyperbeam_client, endpoint, process_id, file_content, options)
    options = options or {}
    
    local message = {
        type = "load",
        content = file_content,
        timestamp = os.time() * 1000
    }
    
    return client.send_ao_message(hyperbeam_client, endpoint, process_id, message, options)
end

-- Batch operations
function client.batch_requests(hyperbeam_client, requests)
    local results = {}
    
    for i, request in ipairs(requests) do
        local start_time = os.clock()
        
        local result
        if request.method == "GET" then
            result = hyperbeam_client:get(request.url, request.options)
        elseif request.method == "POST" then
            if request.json then
                result = hyperbeam_client:post_json(request.url, request.json, request.options)
            else
                result = hyperbeam_client:post(request.url, request.options)
            end
        else
            result = {
                success = false,
                error = "Unsupported method: " .. request.method,
                status = 0
            }
        end
        
        result.batch_index = i
        result.batch_time = os.clock() - start_time
        
        table.insert(results, result)
    end
    
    return results
end

-- Utility functions
function client.create_auth_bearer(token)
    return {
        type = "bearer",
        token = token
    }
end

function client.create_auth_apikey(key, header)
    return {
        type = "apikey",
        key = key,
        header = header or "x-api-key"
    }
end

-- Parse Hyperbeam response for AO data
function client.parse_ao_response(response)
    if not response.success then
        return {
            success = false,
            error = response.error,
            status = response.status
        }
    end
    
    if not response.json then
        return {
            success = false,
            error = "Response is not valid JSON",
            status = response.status,
            raw_body = response.body
        }
    end
    
    -- Extract result data based on Hyperbeam response format
    local result_data = nil
    if response.json.result and response.json.result.data then
        result_data = response.json.result.data
    elseif response.json.data then
        result_data = response.json.data
    elseif response.json.output then
        result_data = response.json.output
    else
        result_data = response.json
    end
    
    return {
        success = true,
        data = result_data,
        status = response.status,
        response_time = response.response_time,
        raw_response = response.json
    }
end

-- Connection testing utility
function client.test_connection(endpoint, options)
    options = options or {}
    
    local test_client = client.new({
        timeout = options.timeout or 10,
        debug = options.debug or false
    })
    
    local tests = {}
    
    -- Test basic connectivity
    table.insert(tests, {
        name = "Basic Connectivity",
        test = function()
            return client.health_check(test_client, endpoint, { timeout = 5 })
        end
    })
    
    -- Test node info
    table.insert(tests, {
        name = "Node Information",
        test = function()
            return client.get_node_info(test_client, endpoint, { timeout = 5 })
        end
    })
    
    -- Run tests
    local results = {}
    for _, test in ipairs(tests) do
        local start_time = os.clock()
        local success, result = pcall(test.test)
        local duration = os.clock() - start_time
        
        table.insert(results, {
            name = test.name,
            success = success and result.success,
            duration = duration,
            error = not success and result or (not result.success and result.error),
            status = success and result.status or 0
        })
    end
    
    test_client:close()
    
    local overall_success = true
    for _, result in ipairs(results) do
        if not result.success then
            overall_success = false
            break
        end
    end
    
    return {
        success = overall_success,
        endpoint = endpoint,
        tests = results,
        summary = {
            total = #results,
            passed = overall_success and #results or 0,
            failed = overall_success and 0 or 1
        }
    }
end

-- Export configuration templates
client.CONFIG_TEMPLATES = {
    DEVELOPMENT = {
        timeout = 10,
        max_retries = 3,
        debug = true,
        ssl_verify = false  -- For local development
    },
    
    PRODUCTION = {
        timeout = 30,
        max_retries = 6,
        debug = false,
        ssl_verify = true
    },
    
    FAST = {
        timeout = 5,
        max_retries = 2,
        debug = false
    },
    
    RELIABLE = {
        timeout = 60,
        max_retries = 10,
        debug = false
    }
}

-- Get library version and information
function client.version()
    return {
        version = "1.0.0",
        name = "HBOS Hyperbeam HTTP Client",
        json_library = json_handler.get_library_info(),
        features = {
            "HTTPS Support",
            "Connection Pooling", 
            "Retry with Exponential Backoff",
            "JSON Handling",
            "Request/Response Logging",
            "Performance Metrics",
            "AO Process Communication",
            "Batch Operations"
        }
    }
end

return client