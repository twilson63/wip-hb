--[[
HTTP Request Builder
Constructs HTTP requests with proper headers, authentication, and formatting.
]]--

local json_handler = require('hyperbeam.http.modules.json_handler')
local request_builder = {}

-- Default headers
local DEFAULT_HEADERS = {
    ['user-agent'] = 'HBOS-HTTP-Client/1.0',
    ['accept'] = '*/*',
    ['connection'] = 'keep-alive'
}

-- Build HTTP request
function request_builder.build(method, url, options)
    options = options or {}
    
    local request = {
        method = string.upper(method),
        url = url,
        headers = {},
        body = options.body,
        timeout = options.timeout,
        ssl_verify = options.ssl_verify,
        ssl_ca_path = options.ssl_ca_path
    }
    
    -- Parse URL components
    local url_parts = request_builder._parse_url(url)
    request.scheme = url_parts.scheme
    request.host = url_parts.host
    request.port = url_parts.port
    request.path = url_parts.path
    request.query = url_parts.query
    request.fragment = url_parts.fragment
    
    -- Set default headers
    for key, value in pairs(DEFAULT_HEADERS) do
        request.headers[key] = value
    end
    
    -- Override with custom user agent if provided
    if options.user_agent then
        request.headers['user-agent'] = options.user_agent
    end
    
    -- Add custom headers
    if options.headers then
        for key, value in pairs(options.headers) do
            request.headers[string.lower(key)] = value
        end
    end
    
    -- Set host header
    if request.port and request.port ~= 80 and request.port ~= 443 then
        request.headers['host'] = request.host .. ':' .. request.port
    else
        request.headers['host'] = request.host
    end
    
    -- Handle request body
    if request.body then
        request.headers['content-length'] = tostring(#request.body)
        
        -- Set content-type if not already set and body looks like JSON
        if not request.headers['content-type'] then
            if request_builder._is_json_body(request.body) then
                request.headers['content-type'] = 'application/json'
            else
                request.headers['content-type'] = 'application/octet-stream'
            end
        end
    else
        request.headers['content-length'] = '0'
    end
    
    -- Add authentication
    request_builder._add_authentication(request, options)
    
    -- Validate request
    local validation_error = request_builder._validate_request(request)
    if validation_error then
        error("Invalid request: " .. validation_error)
    end
    
    return request
end

-- Parse URL into components
function request_builder._parse_url(url)
    local parts = {}
    
    -- Extract scheme
    parts.scheme, url = url:match("^([^:]+)://(.*)$")
    if not parts.scheme then
        error("Invalid URL: missing scheme")
    end
    
    -- Extract authority (host:port)
    local authority, path_with_query = url:match("^([^/]*)(.*)$")
    path_with_query = path_with_query or ""
    
    -- Extract host and port
    if authority:find("@") then
        -- Skip user info for now
        authority = authority:match("@(.*)$")
    end
    
    if authority:find(":") then
        parts.host, parts.port = authority:match("^([^:]+):(%d+)$")
        parts.port = tonumber(parts.port)
    else
        parts.host = authority
        -- Set default ports
        if parts.scheme == "https" then
            parts.port = 443
        elseif parts.scheme == "http" then
            parts.port = 80
        end
    end
    
    -- Extract path, query, and fragment
    local path_and_query, fragment = path_with_query:match("^([^#]*)(#.*)?$")
    path_and_query = path_and_query or path_with_query or ""
    
    if path_and_query:find("?") then
        parts.path, parts.query = path_and_query:match("^([^?]*)%?(.*)$")
    else
        parts.path = path_and_query
    end
    
    -- Default path only if empty
    if not parts.path or parts.path == "" then
        parts.path = "/"
    end
    
    parts.fragment = fragment and fragment:sub(2) or nil
    
    return parts
end

-- Check if body looks like JSON
function request_builder._is_json_body(body)
    if not body or type(body) ~= "string" then
        return false
    end
    
    body = body:match("^%s*(.-)%s*$") -- trim whitespace
    return (body:sub(1, 1) == "{" and body:sub(-1) == "}") or
           (body:sub(1, 1) == "[" and body:sub(-1) == "]")
end

-- Add authentication headers
function request_builder._add_authentication(request, options)
    if options.auth then
        local auth = options.auth
        
        if auth.type == "basic" and auth.username and auth.password then
            local credentials = auth.username .. ":" .. auth.password
            local encoded = request_builder._base64_encode(credentials)
            request.headers['authorization'] = 'Basic ' .. encoded
            
        elseif auth.type == "bearer" and auth.token then
            request.headers['authorization'] = 'Bearer ' .. auth.token
            
        elseif auth.type == "apikey" and auth.key then
            if auth.header then
                request.headers[auth.header] = auth.key
            else
                request.headers['x-api-key'] = auth.key
            end
            
        elseif auth.type == "custom" and auth.header and auth.value then
            request.headers[auth.header] = auth.value
        end
    end
end

-- Base64 encoding (simple implementation)
function request_builder._base64_encode(data)
    local chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    local result = ""
    
    for i = 1, #data, 3 do
        local a, b, c = data:byte(i, i + 2)
        b = b or 0
        c = c or 0
        
        local v = a * 0x10000 + b * 0x100 + c
        
        result = result .. chars:sub(math.floor(v / 0x3ffff) + 1, math.floor(v / 0x3ffff) + 1)
        result = result .. chars:sub(math.floor(v / 0xfff) % 0x40 + 1, math.floor(v / 0xfff) % 0x40 + 1)
        result = result .. (i + 1 <= #data and chars:sub(math.floor(v / 0x3f) % 0x40 + 1, math.floor(v / 0x3f) % 0x40 + 1) or '=')
        result = result .. (i + 2 <= #data and chars:sub(v % 0x40 + 1, v % 0x40 + 1) or '=')
    end
    
    return result
end

-- Validate request
function request_builder._validate_request(request)
    if not request.method then
        return "Missing HTTP method"
    end
    
    if not request.url then
        return "Missing URL"
    end
    
    if not request.host then
        return "Missing host"
    end
    
    -- Validate method
    local valid_methods = {
        GET = true, POST = true, PUT = true, DELETE = true,
        PATCH = true, HEAD = true, OPTIONS = true, TRACE = true
    }
    
    if not valid_methods[request.method] then
        return "Invalid HTTP method: " .. request.method
    end
    
    -- Validate headers
    for key, value in pairs(request.headers) do
        if type(key) ~= "string" or type(value) ~= "string" then
            return "Invalid header: key and value must be strings"
        end
        
        -- Check for invalid characters in header names
        if key:find("[\r\n\0]") then
            return "Invalid characters in header name: " .. key
        end
        
        -- Check for invalid characters in header values
        if value:find("[\r\n\0]") then
            return "Invalid characters in header value for " .. key
        end
    end
    
    return nil -- No errors
end

-- Build form-encoded body
function request_builder.build_form_body(data)
    local parts = {}
    
    for key, value in pairs(data) do
        local encoded_key = request_builder._url_encode(tostring(key))
        local encoded_value = request_builder._url_encode(tostring(value))
        table.insert(parts, encoded_key .. "=" .. encoded_value)
    end
    
    return table.concat(parts, "&")
end

-- URL encoding
function request_builder._url_encode(str)
    str = string.gsub(str, "\n", "\r\n")
    str = string.gsub(str, "([^%w%-%.%_%~ ])", function(c)
        return string.format("%%%02X", string.byte(c))
    end)
    str = string.gsub(str, " ", "+")
    return str
end

-- Build multipart body
function request_builder.build_multipart_body(data, boundary)
    boundary = boundary or "----HBOSFormBoundary" .. tostring(os.time()) .. tostring(math.random(1000, 9999))
    
    local parts = {}
    
    for key, value in pairs(data) do
        table.insert(parts, "--" .. boundary)
        
        if type(value) == "table" and value.filename then
            -- File field
            table.insert(parts, string.format('Content-Disposition: form-data; name="%s"; filename="%s"', 
                         key, value.filename))
            table.insert(parts, "Content-Type: " .. (value.content_type or "application/octet-stream"))
            table.insert(parts, "")
            table.insert(parts, value.content or "")
        else
            -- Regular field
            table.insert(parts, string.format('Content-Disposition: form-data; name="%s"', key))
            table.insert(parts, "")
            table.insert(parts, tostring(value))
        end
    end
    
    table.insert(parts, "--" .. boundary .. "--")
    table.insert(parts, "")
    
    local body = table.concat(parts, "\r\n")
    local content_type = "multipart/form-data; boundary=" .. boundary
    
    return body, content_type
end

-- Build query string
function request_builder.build_query_string(params)
    local parts = {}
    
    for key, value in pairs(params) do
        local encoded_key = request_builder._url_encode(tostring(key))
        local encoded_value = request_builder._url_encode(tostring(value))
        table.insert(parts, encoded_key .. "=" .. encoded_value)
    end
    
    return table.concat(parts, "&")
end

-- Add query parameters to URL
function request_builder.add_query_params(url, params)
    if not params or next(params) == nil then
        return url
    end
    
    local query_string = request_builder.build_query_string(params)
    local separator = url:find("?") and "&" or "?"
    
    return url .. separator .. query_string
end

-- Build JSON request
function request_builder.build_json_request(method, url, data, options)
    options = options or {}
    
    if data then
        local json_body, err = json_handler.encode(data)
        if not json_body then
            error("Failed to encode JSON body: " .. (err or "unknown error"))
        end
        
        options.body = json_body
        options.headers = options.headers or {}
        options.headers['content-type'] = 'application/json'
    end
    
    return request_builder.build(method, url, options)
end

-- Build form request
function request_builder.build_form_request(method, url, data, options)
    options = options or {}
    
    if data then
        options.body = request_builder.build_form_body(data)
        options.headers = options.headers or {}
        options.headers['content-type'] = 'application/x-www-form-urlencoded'
    end
    
    return request_builder.build(method, url, options)
end

-- Clone request (for retries)
function request_builder.clone_request(request)
    local cloned = {}
    
    for key, value in pairs(request) do
        if type(value) == "table" then
            cloned[key] = {}
            for k, v in pairs(value) do
                cloned[key][k] = v
            end
        else
            cloned[key] = value
        end
    end
    
    return cloned
end

-- Get request size in bytes
function request_builder.get_request_size(request)
    local size = 0
    
    -- Method and path
    size = size + #request.method + #request.path + 12 -- HTTP/1.1 + spaces + CRLF
    
    -- Headers
    for key, value in pairs(request.headers) do
        size = size + #key + #value + 4 -- ": " + CRLF
    end
    
    -- Empty line between headers and body
    size = size + 2
    
    -- Body
    if request.body then
        size = size + #request.body
    end
    
    return size
end

-- Request to string (for debugging)
function request_builder.to_string(request)
    local lines = {}
    
    -- Request line
    local query_part = request.query and ("?" .. request.query) or ""
    table.insert(lines, string.format("%s %s%s HTTP/1.1", 
                 request.method, request.path, query_part))
    
    -- Headers
    for key, value in pairs(request.headers) do
        table.insert(lines, string.format("%s: %s", key, value))
    end
    
    -- Empty line
    table.insert(lines, "")
    
    -- Body
    if request.body then
        table.insert(lines, request.body)
    end
    
    return table.concat(lines, "\r\n")
end

return request_builder