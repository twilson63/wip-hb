--[[
Hyperbeam Client
HTTP client for communicating with Hyperbeam nodes using Hype runtime
]]

-- Try to use Hype's built-in modules with fallbacks
local http, json, crypto
local http_success, http_mod = pcall(require, "http")
local json_success, json_mod = pcall(require, "json")
local crypto_success, crypto_mod = pcall(require, "crypto")

-- Use Hype modules if available, otherwise try fallbacks
if http_success then
    http = http_mod
else
    -- Try multiple fallback paths for HTTP
    local fallback_paths = {"utils.http_mock", "src.utils.http_mock"}
    local fallback_found = false
    
    for _, path in ipairs(fallback_paths) do
        local fallback_success, fallback_http = pcall(require, path)
        if fallback_success then
            http = fallback_http
            fallback_found = true
            break
        end
    end
    
    if not fallback_found then
        error("HTTP module not available - run with Hype runtime or provide fallback implementation")
    end
end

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
        error("JSON module not available - run with Hype runtime or provide fallback implementation")
    end
end

if crypto_success then
    crypto = crypto_mod
end

local utils = require("utils.logger")

local HyperbeamClient = {}
HyperbeamClient.__index = HyperbeamClient

-- Default configuration
local DEFAULT_CONFIG = {
    base_url = "https://hyperbeam.ar.io",
    timeout = 30000,
    max_retries = 3,
    retry_delay = 1000
}

-- Create new Hyperbeam client
function HyperbeamClient.new(config)
    local self = setmetatable({}, HyperbeamClient)
    self.config = {}
    
    -- Merge configuration
    for k, v in pairs(DEFAULT_CONFIG) do
        self.config[k] = v
    end
    for k, v in pairs(config or {}) do
        self.config[k] = v
    end
    
    self.logger = utils.get_logger("hyperbeam.client")
    self.base_url = self.config.base_url
    
    return self
end

-- Make HTTP request with retry logic using Hype's built-in HTTP
function HyperbeamClient:request(method, path, data, headers)
    local url = self.base_url .. path
    local request_headers = headers or {}
    
    -- Set default headers
    request_headers["User-Agent"] = "HBOS/0.1.0"
    request_headers["Accept"] = "application/json"
    
    if data and method ~= "GET" then
        request_headers["Content-Type"] = "application/json"
    end
    
    local retries = 0
    while retries <= self.config.max_retries do
        self.logger.debug(string.format("HTTP %s %s (attempt %d)", method, url, retries + 1))
        
        -- Use Hype's built-in HTTP methods
        local response, err
        if method == "GET" then
            response, err = http.get(url, {
                headers = request_headers,
                timeout = self.config.timeout
            })
        elseif method == "POST" then
            response, err = http.post(url, data and json.encode(data) or "", {
                headers = request_headers,
                timeout = self.config.timeout
            })
        elseif method == "PUT" then
            response, err = http.put(url, data and json.encode(data) or "", {
                headers = request_headers,
                timeout = self.config.timeout
            })
        elseif method == "DELETE" then
            response, err = http.delete(url, {
                headers = request_headers,
                timeout = self.config.timeout
            })
        else
            return nil, "Unsupported HTTP method: " .. method
        end
        
        if response then
            if response.status >= 200 and response.status < 300 then
                return self:parse_response(response)
            elseif response.status >= 400 and response.status < 500 then
                -- Client error, don't retry
                return nil, string.format("HTTP %d: %s", response.status, response.body or "")
            end
        end
        
        -- Server error or network error, retry
        retries = retries + 1
        if retries <= self.config.max_retries then
            self.logger.warn(string.format("Request failed, retrying in %dms", self.config.retry_delay))
            self:sleep(self.config.retry_delay)
        end
    end
    
    return nil, "Request failed after " .. self.config.max_retries .. " retries"
end

-- Parse HTTP response using Hype's built-in JSON
function HyperbeamClient:parse_response(response)
    local content_type = (response.headers and response.headers["content-type"]) or ""
    
    if content_type:match("application/json") then
        local success, data = pcall(json.decode, response.body or "")
        if success then
            return data
        else
            self.logger.warn("Failed to parse JSON response")
            return response.body
        end
    end
    
    return response.body or ""
end

-- Get node information
function HyperbeamClient:get_node_info()
    return self:request("GET", "/info")
end

-- Get node status
function HyperbeamClient:get_status()
    return self:request("GET", "/status")
end

-- Send message to AO process via Hyperbeam
function HyperbeamClient:send_ao_message(process_id, message, options)
    local data = {
        process = process_id,
        message = message,
        options = options or {}
    }
    
    return self:request("POST", "/ao/message", data)
end

-- Evaluate expression in AO process
function HyperbeamClient:evaluate_ao_expression(process_id, expression, options)
    local data = {
        process = process_id,
        expression = expression,
        options = options or {}
    }
    
    return self:request("POST", "/ao/eval", data)
end

-- Get AO process information
function HyperbeamClient:get_ao_process_info(process_id)
    return self:request("GET", "/ao/process/" .. process_id)
end

-- List available AO processes
function HyperbeamClient:list_ao_processes(filter)
    local path = "/ao/processes"
    if filter then
        path = path .. "?" .. self:build_query_string(filter)
    end
    
    return self:request("GET", path)
end

-- Build query string from table
function HyperbeamClient:build_query_string(params)
    local parts = {}
    for key, value in pairs(params) do
        table.insert(parts, key .. "=" .. tostring(value))
    end
    return table.concat(parts, "&")
end

-- Sleep utility using Hype's built-in time capabilities
function HyperbeamClient:sleep(ms)
    -- Try to use Hype's time module
    local time_ok, time = pcall(require, "time")
    if time_ok and time.sleep then
        time.sleep(ms)
    else
        -- Fallback for non-Hype environments
        local start = os.clock()
        while (os.clock() - start) * 1000 < ms do
            -- Busy wait
        end
    end
end

-- Cleanup client
function HyperbeamClient:cleanup()
    self.logger.info("Hyperbeam client cleanup")
end

return HyperbeamClient