--[[
JSON Encoding and Decoding Handler
Provides robust JSON handling with error handling and validation.
]]--

local json_handler = {}

-- Check if we have a JSON library available
local json_lib = nil

-- Try to find available JSON libraries
local function find_json_library()
    local libraries_to_try = {
        'cjson',          -- LuaCJSON (fastest)
        'json',           -- lua-json
        'dkjson',         -- dkjson (pure Lua)
        'rapidjson',      -- lua-rapidjson
        'hype.json'       -- Hype runtime JSON if available
    }
    
    for _, lib_name in ipairs(libraries_to_try) do
        local success, lib = pcall(require, lib_name)
        if success and lib then
            return lib, lib_name
        end
    end
    
    return nil, nil
end

-- Initialize JSON library
json_lib, json_lib_name = find_json_library()

-- Fallback pure Lua JSON implementation (simple but functional)
local function fallback_json_encode(obj)
    local obj_type = type(obj)
    
    if obj == nil then
        return "null"
    elseif obj_type == "boolean" then
        return obj and "true" or "false"
    elseif obj_type == "number" then
        if obj == math.huge then
            return "null"  -- Infinity not supported in JSON
        elseif obj == -math.huge then
            return "null"  -- -Infinity not supported in JSON
        elseif obj ~= obj then
            return "null"  -- NaN not supported in JSON
        end
        return tostring(obj)
    elseif obj_type == "string" then
        return '"' .. obj:gsub('\\', '\\\\')
                          :gsub('"', '\\"')
                          :gsub('\n', '\\n')
                          :gsub('\r', '\\r')
                          :gsub('\t', '\\t') .. '"'
    elseif obj_type == "table" then
        -- Check if it's an array
        local is_array = true
        local max_index = 0
        local count = 0
        
        for k, v in pairs(obj) do
            count = count + 1
            if type(k) == "number" and k > 0 and k == math.floor(k) then
                max_index = math.max(max_index, k)
            else
                is_array = false
                break
            end
        end
        
        if is_array and count == max_index then
            -- Array
            local parts = {}
            for i = 1, max_index do
                table.insert(parts, fallback_json_encode(obj[i]))
            end
            return "[" .. table.concat(parts, ",") .. "]"
        else
            -- Object
            local parts = {}
            for k, v in pairs(obj) do
                if type(k) == "string" then
                    table.insert(parts, fallback_json_encode(k) .. ":" .. fallback_json_encode(v))
                end
            end
            return "{" .. table.concat(parts, ",") .. "}"
        end
    else
        error("Cannot encode " .. obj_type .. " to JSON")
    end
end

local function fallback_json_decode(json_str)
    -- Simple JSON parser for basic objects and arrays
    json_str = json_str:match("^%s*(.-)%s*$") -- trim whitespace
    
    -- Check for obviously invalid JSON patterns
    if json_str:match("^{[^}]*[^:].*}$") and not json_str:match('".+".*:') then
        error("Invalid JSON: missing quotes or colons in object")
    end
    
    if json_str == "null" then
        return nil
    elseif json_str == "true" then
        return true
    elseif json_str == "false" then
        return false
    elseif json_str:match("^%-?%d+%.?%d*$") then
        return tonumber(json_str)
    elseif json_str:match('^".*"$') then
        return json_str:sub(2, -2):gsub('\\"', '"')
                                   :gsub('\\\\', '\\')
                                   :gsub('\\n', '\n')
                                   :gsub('\\r', '\r')
                                   :gsub('\\t', '\t')
    elseif json_str:match("^%{.*%}$") then
        -- Simple object parsing
        local result = {}
        local content = json_str:sub(2, -2) -- remove braces
        
        -- Very basic key-value parsing
        for key, value in content:gmatch('"([^"]+)"%s*:%s*([^,}]+)') do
            if value == "true" then
                result[key] = true
            elseif value == "false" then
                result[key] = false
            elseif value == "null" then
                result[key] = nil
            elseif value:match("^%-?%d+%.?%d*$") then
                result[key] = tonumber(value)
            elseif value:match('^".*"$') then
                result[key] = value:sub(2, -2)
            else
                result[key] = value
            end
        end
        return result
    elseif json_str:match("^%[.*%]$") then
        -- Simple array parsing
        local result = {}
        local content = json_str:sub(2, -2) -- remove brackets
        
        for value in content:gmatch("[^,]+") do
            value = value:match("^%s*(.-)%s*$") -- trim
            if value == "true" then
                table.insert(result, true)
            elseif value == "false" then
                table.insert(result, false)
            elseif value == "null" then
                table.insert(result, nil)
            elseif value:match("^%-?%d+%.?%d*$") then
                table.insert(result, tonumber(value))
            elseif value:match('^".*"$') then
                table.insert(result, value:sub(2, -2))
            else
                table.insert(result, value)
            end
        end
        return result
    else
        error("Fallback JSON decoder cannot parse: " .. json_str)
    end
end

-- Encode Lua table/value to JSON string
function json_handler.encode(obj)
    if not obj then
        return nil, "Cannot encode nil value"
    end
    
    local success, result = pcall(function()
        if json_lib then
            -- Use available JSON library
            if json_lib_name == 'cjson' then
                return json_lib.encode(obj)
            elseif json_lib_name == 'dkjson' then
                return json_lib.encode(obj)
            elseif json_lib_name == 'json' then
                return json_lib.encode(obj)
            elseif json_lib_name == 'rapidjson' then
                return json_lib.encode(obj)
            elseif json_lib_name == 'hype.json' then
                return json_lib.stringify(obj)
            else
                -- Generic interface
                if json_lib.encode then
                    return json_lib.encode(obj)
                elseif json_lib.stringify then
                    return json_lib.stringify(obj)
                end
            end
        end
        
        -- Fallback to pure Lua implementation
        return fallback_json_encode(obj)
    end)
    
    if success then
        return result
    else
        return nil, "JSON encoding failed: " .. tostring(result)
    end
end

-- Decode JSON string to Lua table/value
function json_handler.decode(json_str)
    if not json_str or json_str == "" then
        return nil, "Cannot decode empty JSON string"
    end
    
    local success, result = pcall(function()
        if json_lib then
            -- Use available JSON library
            if json_lib_name == 'cjson' then
                return json_lib.decode(json_str)
            elseif json_lib_name == 'dkjson' then
                return json_lib.decode(json_str)
            elseif json_lib_name == 'json' then
                return json_lib.decode(json_str)
            elseif json_lib_name == 'rapidjson' then
                return json_lib.decode(json_str)
            elseif json_lib_name == 'hype.json' then
                return json_lib.parse(json_str)
            else
                -- Generic interface
                if json_lib.decode then
                    return json_lib.decode(json_str)
                elseif json_lib.parse then
                    return json_lib.parse(json_str)
                end
            end
        end
        
        -- Fallback to pure Lua implementation
        return fallback_json_decode(json_str)
    end)
    
    if success then
        return result
    else
        return nil, "JSON decoding failed: " .. tostring(result)
    end
end

-- Validate JSON string
function json_handler.validate(json_str)
    local success, result = pcall(json_handler.decode, json_str)
    if success and result ~= nil then
        return true, result
    elseif success and json_str == "null" then
        return true, nil
    else
        return false, result or "Invalid JSON"
    end
end

-- Pretty print JSON (with indentation)
function json_handler.pretty_encode(obj, indent)
    indent = indent or 2
    
    if json_lib_name == 'cjson' then
        -- cjson doesn't support pretty printing directly
        local encoded = json_lib.encode(obj)
        return json_handler._format_json(encoded, indent)
    elseif json_lib_name == 'dkjson' then
        return json_lib.encode(obj, { indent = true })
    else
        -- Use our own pretty formatter
        local encoded = json_handler.encode(obj)
        if encoded then
            return json_handler._format_json(encoded, indent)
        end
        return nil
    end
end

-- Format JSON string with indentation (helper function)
function json_handler._format_json(json_str, indent)
    indent = indent or 2
    local result = ""
    local depth = 0
    local in_string = false
    local escape_next = false
    
    local function add_indent()
        return string.rep(" ", depth * indent)
    end
    
    local i = 1
    while i <= #json_str do
        local char = json_str:sub(i, i)
        
        if escape_next then
            result = result .. char
            escape_next = false
        elseif char == '\\' and in_string then
            result = result .. char
            escape_next = true
        elseif char == '"' then
            result = result .. char
            in_string = not in_string
        elseif not in_string then
            if char == '{' or char == '[' then
                result = result .. char .. "\n"
                depth = depth + 1
                result = result .. add_indent()
            elseif char == '}' or char == ']' then
                result = result .. "\n"
                depth = depth - 1
                result = result .. add_indent() .. char
            elseif char == ',' then
                result = result .. char .. "\n" .. add_indent()
            elseif char == ':' then
                result = result .. char .. " "
            elseif char == ' ' or char == '\t' or char == '\n' or char == '\r' then
                -- Skip whitespace
            else
                result = result .. char
            end
        else
            result = result .. char
        end
        
        i = i + 1
    end
    
    return result
end

-- Check if value is JSON serializable
function json_handler.is_serializable(obj)
    local obj_type = type(obj)
    
    if obj == nil or obj_type == "boolean" or obj_type == "number" or obj_type == "string" then
        return true
    elseif obj_type == "table" then
        for k, v in pairs(obj) do
            if not json_handler.is_serializable(k) or not json_handler.is_serializable(v) then
                return false
            end
        end
        return true
    else
        return false
    end
end

-- Safe encode - removes non-serializable values
function json_handler.safe_encode(obj)
    local function make_safe(value)
        local value_type = type(value)
        
        if value == nil or value_type == "boolean" or value_type == "string" then
            return value
        elseif value_type == "number" then
            if value == math.huge or value == -math.huge or value ~= value then
                return nil  -- Convert infinity/NaN to null
            end
            return value
        elseif value_type == "table" then
            local safe_table = {}
            for k, v in pairs(value) do
                local safe_key = make_safe(k)
                local safe_value = make_safe(v)
                if safe_key ~= nil and type(safe_key) == "string" then
                    safe_table[safe_key] = safe_value
                elseif safe_key ~= nil and type(safe_key) == "number" then
                    safe_table[safe_key] = safe_value
                end
            end
            return safe_table
        else
            return nil  -- Remove functions, threads, etc.
        end
    end
    
    local safe_obj = make_safe(obj)
    return json_handler.encode(safe_obj)
end

-- Get information about the JSON library being used
function json_handler.get_library_info()
    if json_lib then
        local version = "unknown"
        if json_lib._VERSION then
            version = json_lib._VERSION
        elseif json_lib.version then
            version = json_lib.version
        end
        
        return {
            name = json_lib_name,
            version = version,
            available = true
        }
    else
        return {
            name = "fallback",
            version = "1.0",
            available = false,
            warning = "Using basic fallback JSON implementation - install a proper JSON library for better performance"
        }
    end
end

-- Benchmark JSON operations
function json_handler.benchmark(iterations, test_data)
    iterations = iterations or 1000
    test_data = test_data or {
        name = "test",
        value = 123,
        array = {1, 2, 3, 4, 5},
        nested = {
            a = "hello",
            b = {
                c = true,
                d = nil
            }
        }
    }
    
    local encode_start = os.clock()
    for i = 1, iterations do
        local encoded = json_handler.encode(test_data)
    end
    local encode_time = os.clock() - encode_start
    
    local test_json = json_handler.encode(test_data)
    local decode_start = os.clock()
    for i = 1, iterations do
        local decoded = json_handler.decode(test_json)
    end
    local decode_time = os.clock() - decode_start
    
    return {
        iterations = iterations,
        encode_time = encode_time,
        decode_time = decode_time,
        encode_ops_per_sec = iterations / encode_time,
        decode_ops_per_sec = iterations / decode_time,
        library = json_handler.get_library_info()
    }
end

return json_handler