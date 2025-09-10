-- discovery.lua
-- Process discovery module for finding AO processes by ID or name
--
-- This module handles discovering AO processes through various methods:
-- - Direct process ID lookup
-- - Process name resolution
-- - Process listing and filtering

local runtime = require('utils.runtime')
local http = runtime.get_http()
local json = runtime.get_json()

local discovery = {}

-- Cache for discovered processes (TTL-based)
local process_cache = {
    entries = {},
    ttl = 300 -- 5 minutes
}

-- Discover a process by ID or name
function discovery.discover(identifier, config)
    config = config or {}
    
    if not identifier or identifier == "" then
        return nil, "Process identifier is required"
    end
    
    -- Check cache first
    local cached = discovery._get_cached(identifier)
    if cached then
        return cached, nil
    end
    
    -- Try to discover by ID first (if it looks like an ID)
    if discovery._is_process_id(identifier) then
        local process, err = discovery._discover_by_id(identifier, config)
        if process then
            discovery._cache_process(identifier, process)
            return process, nil
        end
        
        -- If ID lookup failed, don't try name lookup
        return nil, err or "Process not found"
    end
    
    -- Try to discover by name
    local process, err = discovery._discover_by_name(identifier, config)
    if process then
        discovery._cache_process(identifier, process)
        return process, nil
    end
    
    return nil, err or "Process not found"
end

-- List available processes with optional filtering
function discovery.list_processes(filter, config)
    config = config or {}
    filter = filter or {}
    
    local endpoint = config.url or require('config.defaults').url
    local url = endpoint .. "/processes"
    
    -- Add query parameters for filtering
    local params = {}
    if filter.type then
        table.insert(params, "type=" .. filter.type)
    end
    if filter.owner then
        table.insert(params, "owner=" .. filter.owner)
    end
    if filter.limit then
        table.insert(params, "limit=" .. filter.limit)
    end
    
    if #params > 0 then
        url = url .. "?" .. table.concat(params, "&")
    end
    
    local response, err = discovery._make_http_request(url, "GET", nil, config)
    if not response then
        return nil, "Failed to fetch process list: " .. (err or "unknown error")
    end
    
    if not response.processes then
        return {}, nil
    end
    
    -- Enhance process entries with additional metadata
    local processes = {}
    for _, proc in ipairs(response.processes) do
        local enhanced = discovery._enhance_process_info(proc)
        table.insert(processes, enhanced)
    end
    
    return processes, nil
end

-- Clear process cache
function discovery.clear_cache()
    process_cache.entries = {}
end

-- Internal helper functions

function discovery._discover_by_id(process_id, config)
    local endpoint = config.url or require('config.defaults').url
    local url = endpoint .. "/processes/" .. process_id
    
    local response, err = discovery._make_http_request(url, "GET", nil, config)
    if not response then
        return nil, "Failed to fetch process: " .. (err or "unknown error")
    end
    
    return discovery._enhance_process_info(response), nil
end

function discovery._discover_by_name(process_name, config)
    local processes, err = discovery.list_processes({ name = process_name }, config)
    if not processes then
        return nil, err
    end
    
    -- Find exact name match
    for _, proc in ipairs(processes) do
        if proc.name == process_name then
            return proc, nil
        end
    end
    
    -- Find partial name match
    for _, proc in ipairs(processes) do
        if proc.name and string.find(proc.name:lower(), process_name:lower(), 1, true) then
            return proc, nil
        end
    end
    
    return nil, "No process found with name: " .. process_name
end

function discovery._is_process_id(identifier)
    -- Process IDs are typically 43-character base64url strings
    if #identifier == 43 then
        return string.match(identifier, "^[A-Za-z0-9_-]+$") ~= nil
    end
    
    -- Also accept longer process IDs (up to 64 characters)
    if #identifier >= 40 and #identifier <= 64 then
        return string.match(identifier, "^[A-Za-z0-9_-]+$") ~= nil
    end
    
    -- For testing, also accept our test process ID format
    if identifier:match("^test%-process%-") then
        return true
    end
    
    return false
end

function discovery._enhance_process_info(proc)
    local enhanced = {}
    
    -- Copy all existing fields
    for k, v in pairs(proc) do
        enhanced[k] = v
    end
    
    -- Add missing fields with defaults
    enhanced.id = enhanced.id or enhanced.process_id
    enhanced.name = enhanced.name or enhanced.process_name
    enhanced.owner = enhanced.owner or enhanced.process_owner
    enhanced.node = enhanced.node or enhanced.hyperbeam_node
    enhanced.created = enhanced.created or enhanced.created_at
    enhanced.updated = enhanced.updated or enhanced.updated_at
    
    -- Add computed fields
    enhanced.age = discovery._calculate_age(enhanced.created)
    enhanced.display_name = enhanced.name or enhanced.id
    
    return enhanced
end

function discovery._calculate_age(created_timestamp)
    if not created_timestamp then
        return "unknown"
    end
    
    local now = os.time()
    local created = tonumber(created_timestamp) or now
    local diff = now - created
    
    if diff < 60 then
        return diff .. "s"
    elseif diff < 3600 then
        return math.floor(diff / 60) .. "m"
    elseif diff < 86400 then
        return math.floor(diff / 3600) .. "h"
    else
        return math.floor(diff / 86400) .. "d"
    end
end

function discovery._make_http_request(url, method, body, config)
    local timeout = config.timeout or require('config.defaults').timeout
    local max_retries = config.max_retries or require('config.defaults').max_retries
    local retry_delay = config.retry_delay or require('config.defaults').retry_delay
    
    local headers = {
        ["Content-Type"] = "application/json",
        ["Accept"] = "application/json",
        ["User-Agent"] = "hbos/1.0.0"
    }
    
    -- Add authentication if available
    if config.auth_token then
        headers["Authorization"] = "Bearer " .. config.auth_token
    end
    
    local options = {
        method = method,
        headers = headers,
        timeout = timeout * 1000, -- Convert to milliseconds
        body = body and json.encode(body) or nil
    }
    
    local last_error = nil
    
    -- Retry logic with exponential backoff
    for attempt = 1, max_retries do
        local response, err = http.request(url, options)
        
        if response then
            if response.status >= 200 and response.status < 300 then
                local ok, parsed = pcall(json.decode, response.body)
                if ok then
                    return parsed, nil
                else
                    return nil, "Invalid JSON response"
                end
            else
                last_error = string.format("HTTP %d: %s", response.status, response.body or "unknown error")
                
                -- Don't retry on client errors (4xx)
                if response.status >= 400 and response.status < 500 then
                    break
                end
            end
        else
            last_error = err or "Request failed"
        end
        
        -- Wait before retry (exponential backoff)
        if attempt < max_retries then
            local delay = retry_delay * (2 ^ (attempt - 1))
            if config.debug then
                print(string.format("Request failed (attempt %d/%d), retrying in %ds: %s", 
                    attempt, max_retries, delay, last_error))
            end
            
            -- Simple sleep implementation (may vary by Hype runtime)
            local start = os.clock()
            while os.clock() - start < delay do
                -- Busy wait (consider using a proper sleep function if available)
            end
        end
    end
    
    return nil, last_error
end

-- Cache management functions

function discovery._get_cached(identifier)
    local entry = process_cache.entries[identifier]
    if not entry then
        return nil
    end
    
    -- Check if entry is expired
    if os.time() - entry.timestamp > process_cache.ttl then
        process_cache.entries[identifier] = nil
        return nil
    end
    
    return entry.data
end

function discovery._cache_process(identifier, process)
    process_cache.entries[identifier] = {
        data = process,
        timestamp = os.time()
    }
end

-- Interactive process selection helper
function discovery.interactive_select(config)
    print("Discovering available processes...")
    
    local processes, err = discovery.list_processes({}, config)
    if not processes then
        return nil, "Failed to discover processes: " .. (err or "unknown error")
    end
    
    if #processes == 0 then
        return nil, "No processes found"
    end
    
    -- Display processes
    print("\nAvailable processes:")
    print("ID\tName\t\tType\t\tAge\tOwner")
    print("--\t----\t\t----\t\t---\t-----")
    
    for i, proc in ipairs(processes) do
        local id_short = string.sub(proc.id, 1, 8) .. "..."
        local name = proc.name or "unnamed"
        local type_str = proc.type or "unknown"
        local age = proc.age or "?"
        local owner_short = proc.owner and (string.sub(proc.owner, 1, 8) .. "...") or "unknown"
        
        print(string.format("%d.\t%s\t%s\t\t%s\t\t%s\t%s", 
            i, id_short, name, type_str, age, owner_short))
    end
    
    -- Get user selection
    print("\nEnter process number (1-" .. #processes .. ") or process ID/name:")
    local input = io.read()
    
    if not input then
        return nil, "No input provided"
    end
    
    input = input:trim()
    
    -- Try to parse as number
    local num = tonumber(input)
    if num and num >= 1 and num <= #processes then
        return processes[num], nil
    end
    
    -- Try to discover by input as ID/name
    return discovery.discover(input, config)
end

-- String trim utility (if not available globally)
if not string.trim then
    string.trim = function(s)
        return string.match(s, "^%s*(.-)%s*$")
    end
end

return discovery