--[[
Test Utilities
Helper functions and utilities for test development
]]

local TestUtilities = {}

-- JSON utilities
function TestUtilities.deep_copy(original)
    if type(original) ~= 'table' then
        return original
    end
    
    local copy = {}
    for key, value in pairs(original) do
        copy[TestUtilities.deep_copy(key)] = TestUtilities.deep_copy(value)
    end
    
    return setmetatable(copy, getmetatable(original))
end

function TestUtilities.deep_equal(a, b)
    if type(a) ~= type(b) then
        return false
    end
    
    if type(a) ~= 'table' then
        return a == b
    end
    
    -- Check all keys in a exist in b with same values
    for key, value in pairs(a) do
        if not TestUtilities.deep_equal(value, b[key]) then
            return false
        end
    end
    
    -- Check all keys in b exist in a
    for key in pairs(b) do
        if a[key] == nil then
            return false
        end
    end
    
    return true
end

-- Table utilities
function TestUtilities.table_size(t)
    local count = 0
    for _ in pairs(t) do
        count = count + 1
    end
    return count
end

function TestUtilities.table_keys(t)
    local keys = {}
    for key in pairs(t) do
        table.insert(keys, key)
    end
    return keys
end

function TestUtilities.table_values(t)
    local values = {}
    for _, value in pairs(t) do
        table.insert(values, value)
    end
    return values
end

function TestUtilities.array_contains(array, value)
    for _, item in ipairs(array) do
        if TestUtilities.deep_equal(item, value) then
            return true
        end
    end
    return false
end

-- String utilities
function TestUtilities.starts_with(str, prefix)
    return str:sub(1, #prefix) == prefix
end

function TestUtilities.ends_with(str, suffix)
    return str:sub(-#suffix) == suffix
end

function TestUtilities.split(str, delimiter)
    local result = {}
    local pattern = "([^" .. delimiter .. "]+)"
    for match in str:gmatch(pattern) do
        table.insert(result, match)
    end
    return result
end

-- File utilities
function TestUtilities.create_temp_file(content)
    local temp_name = os.tmpname()
    local file = io.open(temp_name, "w")
    if file then
        file:write(content)
        file:close()
        return temp_name
    end
    return nil
end

function TestUtilities.read_file(path)
    local file = io.open(path, "r")
    if not file then
        return nil, "File not found: " .. path
    end
    
    local content = file:read("*all")
    file:close()
    return content
end

function TestUtilities.file_exists(path)
    local file = io.open(path, "r")
    if file then
        file:close()
        return true
    end
    return false
end

-- Time utilities
function TestUtilities.sleep(seconds)
    local start = os.clock()
    while os.clock() - start < seconds do
        -- Busy wait
    end
end

function TestUtilities.measure_time(func)
    local start = os.clock()
    local result = func()
    local duration = os.clock() - start
    return result, duration
end

-- Random data generators
function TestUtilities.random_string(length)
    local chars = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
    local result = ""
    
    math.randomseed(os.time())
    for i = 1, length do
        local index = math.random(1, #chars)
        result = result .. chars:sub(index, index)
    end
    
    return result
end

function TestUtilities.random_number(min, max)
    math.randomseed(os.time())
    return math.random(min, max)
end

function TestUtilities.random_boolean()
    math.randomseed(os.time())
    return math.random() < 0.5
end

-- Test data generators
function TestUtilities.generate_test_wallet()
    return {
        kty = "RSA",
        n = TestUtilities.random_string(64),
        e = "AQAB",
        d = TestUtilities.random_string(64),
        p = TestUtilities.random_string(32),
        q = TestUtilities.random_string(32),
        dp = TestUtilities.random_string(32),
        dq = TestUtilities.random_string(32),
        qi = TestUtilities.random_string(32)
    }
end

function TestUtilities.generate_test_process_id()
    return "test_process_" .. TestUtilities.random_string(8)
end

function TestUtilities.generate_test_message()
    return {
        id = "msg_" .. TestUtilities.random_string(8),
        action = "eval",
        data = "return 'Hello, World!'",
        timestamp = os.time(),
        sender = "test_sender_" .. TestUtilities.random_string(6)
    }
end

function TestUtilities.generate_test_config()
    return {
        url = "https://test-hyperbeam.example.com",
        wallet = "test-wallet.json",
        debug = false,
        timeout = 30,
        max_retries = 3,
        retry_delay = 1000
    }
end

-- Error simulation
function TestUtilities.simulate_network_error()
    error("Network error: Connection timeout")
end

function TestUtilities.simulate_file_error()
    error("File error: Permission denied")
end

function TestUtilities.simulate_crypto_error()
    error("Crypto error: Invalid key format")
end

-- Timing and performance
function TestUtilities.benchmark(name, func, iterations)
    iterations = iterations or 1000
    
    local times = {}
    local total_time = 0
    
    print(string.format("Benchmarking %s (%d iterations)...", name, iterations))
    
    for i = 1, iterations do
        local start = os.clock()
        func()
        local duration = os.clock() - start
        table.insert(times, duration)
        total_time = total_time + duration
    end
    
    -- Calculate statistics
    table.sort(times)
    local min_time = times[1]
    local max_time = times[#times]
    local avg_time = total_time / iterations
    local median_time = times[math.ceil(#times / 2)]
    
    return {
        name = name,
        iterations = iterations,
        total_time = total_time,
        min_time = min_time,
        max_time = max_time,
        avg_time = avg_time,
        median_time = median_time,
        times = times
    }
end

function TestUtilities.memory_usage()
    collectgarbage("collect")
    return collectgarbage("count")
end

-- Validation utilities
function TestUtilities.is_valid_json(str)
    local ok, result = pcall(function()
        local json = require("json")
        return json.decode(str)
    end)
    return ok, result
end

function TestUtilities.is_valid_url(url)
    local pattern = "^https?://[%w%-%.]+[%w%-]%.[%w%-%.]*[%w%-]/?.*$"
    return string.match(url, pattern) ~= nil
end

function TestUtilities.is_valid_process_id(id)
    -- AO process IDs are typically 43-character base64url strings
    local pattern = "^[A-Za-z0-9_-]+$"
    return string.match(id, pattern) ~= nil and #id >= 8
end

-- Test fixtures
TestUtilities.fixtures = {
    valid_wallet = {
        kty = "RSA",
        n = "xjlzKz6-Cz4KFpFb_eMSBhc9XZPM6_p9JgKoK3QGY3XlDxl8jqwW3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3",
        e = "AQAB",
        d = "example_private_key_data",
        p = "example_p",
        q = "example_q", 
        dp = "example_dp",
        dq = "example_dq",
        qi = "example_qi"
    },
    
    invalid_wallet = {
        kty = "RSA",
        n = "invalid_n_value"
        -- Missing required fields
    },
    
    valid_config = {
        url = "https://hyperbeam.example.com",
        wallet = "test-wallet.json",
        debug = false,
        timeout = 30000,
        max_retries = 3,
        retry_delay = 1000
    },
    
    test_process_response = {
        id = "test_process_12345678",
        type = "aos",
        version = "1.0.0",
        status = "active",
        owner = "test_owner_address"
    },
    
    test_message_response = {
        id = "msg_87654321",
        timestamp = 1672531200,
        action = "eval",
        result = "Hello, World!",
        data = "return 'Hello, World!'"
    }
}

return TestUtilities