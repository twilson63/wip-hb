--[[
Simple JSON Parser for JWK Files
A minimal JSON parser that handles the specific requirements of JWK format
]]--

local json = {}

-- Decode a JSON string value
local function decode_string(str, pos)
    local start = pos + 1  -- Skip opening quote
    local result = {}
    local i = start
    
    while i <= #str do
        local char = str:sub(i, i)
        
        if char == '"' then
            -- End of string
            return table.concat(result), i + 1
        elseif char == '\\' then
            -- Escape sequence
            i = i + 1
            local escape_char = str:sub(i, i)
            if escape_char == 'n' then
                table.insert(result, '\n')
            elseif escape_char == 't' then
                table.insert(result, '\t')
            elseif escape_char == 'r' then
                table.insert(result, '\r')
            elseif escape_char == '\\' then
                table.insert(result, '\\')
            elseif escape_char == '"' then
                table.insert(result, '"')
            elseif escape_char == '/' then
                table.insert(result, '/')
            else
                table.insert(result, escape_char)
            end
        else
            table.insert(result, char)
        end
        
        i = i + 1
    end
    
    error("Unterminated string")
end

-- Skip whitespace
local function skip_whitespace(str, pos)
    while pos <= #str do
        local char = str:sub(pos, pos)
        if char == ' ' or char == '\t' or char == '\n' or char == '\r' then
            pos = pos + 1
        else
            break
        end
    end
    return pos
end

-- Decode a JSON number
local function decode_number(str, pos)
    local start = pos
    local has_dot = false
    local has_e = false
    
    -- Handle negative sign
    if str:sub(pos, pos) == '-' then
        pos = pos + 1
    end
    
    -- Parse digits
    while pos <= #str do
        local char = str:sub(pos, pos)
        
        if char >= '0' and char <= '9' then
            pos = pos + 1
        elseif char == '.' and not has_dot and not has_e then
            has_dot = true
            pos = pos + 1
        elseif (char == 'e' or char == 'E') and not has_e then
            has_e = true
            pos = pos + 1
            -- Handle optional + or - after e
            if pos <= #str then
                local next_char = str:sub(pos, pos)
                if next_char == '+' or next_char == '-' then
                    pos = pos + 1
                end
            end
        else
            break
        end
    end
    
    local num_str = str:sub(start, pos - 1)
    local num = tonumber(num_str)
    if not num then
        error("Invalid number: " .. num_str)
    end
    
    return num, pos
end

-- Forward declaration
local decode_value

-- Decode a JSON array
local function decode_array(str, pos)
    local result = {}
    pos = pos + 1  -- Skip opening bracket
    pos = skip_whitespace(str, pos)
    
    -- Handle empty array
    if pos <= #str and str:sub(pos, pos) == ']' then
        return result, pos + 1
    end
    
    while pos <= #str do
        local value, new_pos = decode_value(str, pos)
        table.insert(result, value)
        pos = skip_whitespace(str, new_pos)
        
        if pos <= #str then
            local char = str:sub(pos, pos)
            if char == ']' then
                return result, pos + 1
            elseif char == ',' then
                pos = skip_whitespace(str, pos + 1)
            else
                error("Expected ',' or ']' in array")
            end
        else
            error("Unterminated array")
        end
    end
    
    error("Unterminated array")
end

-- Decode a JSON object
local function decode_object(str, pos)
    local result = {}
    pos = pos + 1  -- Skip opening brace
    pos = skip_whitespace(str, pos)
    
    -- Handle empty object
    if pos <= #str and str:sub(pos, pos) == '}' then
        return result, pos + 1
    end
    
    while pos <= #str do
        -- Parse key
        pos = skip_whitespace(str, pos)
        if pos > #str or str:sub(pos, pos) ~= '"' then
            error("Expected string key in object")
        end
        
        local key, new_pos = decode_string(str, pos)
        pos = skip_whitespace(str, new_pos)
        
        -- Expect colon
        if pos > #str or str:sub(pos, pos) ~= ':' then
            error("Expected ':' after object key")
        end
        pos = skip_whitespace(str, pos + 1)
        
        -- Parse value
        local value, value_pos = decode_value(str, pos)
        result[key] = value
        pos = skip_whitespace(str, value_pos)
        
        if pos <= #str then
            local char = str:sub(pos, pos)
            if char == '}' then
                return result, pos + 1
            elseif char == ',' then
                pos = skip_whitespace(str, pos + 1)
            else
                error("Expected ',' or '}' in object")
            end
        else
            error("Unterminated object")
        end
    end
    
    error("Unterminated object")
end

-- Decode any JSON value
decode_value = function(str, pos)
    pos = skip_whitespace(str, pos)
    
    if pos > #str then
        error("Unexpected end of JSON")
    end
    
    local char = str:sub(pos, pos)
    
    if char == '"' then
        return decode_string(str, pos)
    elseif char == '{' then
        return decode_object(str, pos)
    elseif char == '[' then
        return decode_array(str, pos)
    elseif char == 't' then
        -- Check for 'true'
        if str:sub(pos, pos + 3) == 'true' then
            return true, pos + 4
        else
            error("Invalid literal starting with 't'")
        end
    elseif char == 'f' then
        -- Check for 'false'
        if str:sub(pos, pos + 4) == 'false' then
            return false, pos + 5
        else
            error("Invalid literal starting with 'f'")
        end
    elseif char == 'n' then
        -- Check for 'null'
        if str:sub(pos, pos + 3) == 'null' then
            return nil, pos + 4
        else
            error("Invalid literal starting with 'n'")
        end
    elseif char == '-' or (char >= '0' and char <= '9') then
        return decode_number(str, pos)
    else
        error("Unexpected character: " .. char)
    end
end

-- Main decode function
function json.decode(str)
    if type(str) ~= "string" then
        return nil, "JSON input must be a string"
    end
    
    str = str:gsub("^%s+", ""):gsub("%s+$", "")  -- Trim whitespace
    
    if #str == 0 then
        return nil, "Empty JSON string"
    end
    
    local success, result = pcall(function()
        local value, pos = decode_value(str, 1)
        pos = skip_whitespace(str, pos)
        
        if pos <= #str then
            error("Extra characters after JSON")
        end
        
        return value
    end)
    
    if not success then
        return nil, "JSON parse error: " .. result
    end
    
    return result
end

-- Simple encode function for basic types
function json.encode(value)
    local function encode_string(s)
        s = s:gsub('\\', '\\\\')
        s = s:gsub('"', '\\"')
        s = s:gsub('\n', '\\n')
        s = s:gsub('\t', '\\t')
        s = s:gsub('\r', '\\r')
        return '"' .. s .. '"'
    end
    
    local function encode_value(v)
        local t = type(v)
        
        if t == "string" then
            return encode_string(v)
        elseif t == "number" then
            return tostring(v)
        elseif t == "boolean" then
            return v and "true" or "false"
        elseif v == nil then
            return "null"
        elseif t == "table" then
            -- Check if it's an array
            local is_array = true
            local max_index = 0
            local count = 0
            
            for k, _ in pairs(v) do
                count = count + 1
                if type(k) ~= "number" or k < 1 or k ~= math.floor(k) then
                    is_array = false
                    break
                end
                max_index = math.max(max_index, k)
            end
            
            if is_array and count == max_index then
                -- Encode as array
                local parts = {}
                for i = 1, max_index do
                    table.insert(parts, encode_value(v[i]))
                end
                return "[" .. table.concat(parts, ",") .. "]"
            else
                -- Encode as object
                local parts = {}
                for k, val in pairs(v) do
                    if type(k) == "string" then
                        table.insert(parts, encode_string(k) .. ":" .. encode_value(val))
                    end
                end
                return "{" .. table.concat(parts, ",") .. "}"
            end
        else
            error("Cannot encode type: " .. t)
        end
    end
    
    local success, result = pcall(encode_value, value)
    if not success then
        return nil, result
    end
    
    return result
end

return json