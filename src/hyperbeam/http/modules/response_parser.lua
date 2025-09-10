--[[
HTTP Response Parser
Parses HTTP responses and extracts headers, body, and metadata.
]]--

local json_handler = require('hyperbeam.http.modules.json_handler')
local response_parser = {}

-- Parse HTTP response
function response_parser.parse(raw_response)
    if not raw_response then
        return nil, "No response data to parse"
    end
    
    -- Handle different response formats
    local response_text
    if type(raw_response) == "string" then
        response_text = raw_response
    elseif type(raw_response) == "table" and raw_response.data then
        response_text = raw_response.data
    elseif type(raw_response) == "table" then
        -- Response is already parsed
        return response_parser._normalize_parsed_response(raw_response)
    else
        return nil, "Invalid response format"
    end
    
    -- Split headers and body
    local headers_end = response_text:find("\r\n\r\n") or response_text:find("\n\n")
    if not headers_end then
        return nil, "Invalid HTTP response: no header/body separator found"
    end
    
    local headers_text = response_text:sub(1, headers_end - 1)
    local body = response_text:sub(headers_end + (response_text:find("\r\n\r\n") and 4 or 2))
    
    -- Parse status line
    local status_line = headers_text:match("^([^\r\n]+)")
    if not status_line then
        return nil, "Invalid HTTP response: no status line"
    end
    
    local protocol, status_code, reason_phrase = status_line:match("^(%S+)%s+(%d+)%s*(.*)$")
    if not protocol or not status_code then
        return nil, "Invalid status line: " .. status_line
    end
    
    status_code = tonumber(status_code)
    
    -- Parse headers
    local headers = {}
    local header_lines = headers_text:match("\r?\n(.*)$") or ""
    
    for line in header_lines:gmatch("([^\r\n]+)") do
        local name, value = line:match("^([^:]+):%s*(.*)$")
        if name and value then
            headers[name:lower()] = value
        end
    end
    
    -- Handle chunked encoding
    if headers['transfer-encoding'] == 'chunked' then
        body = response_parser._decode_chunked(body)
    end
    
    -- Handle compression
    if headers['content-encoding'] then
        body = response_parser._decompress_body(body, headers['content-encoding'])
    end
    
    -- Create response object
    local response = {
        status = status_code,
        status_text = reason_phrase,
        protocol = protocol,
        headers = headers,
        body = body,
        length = #body
    }
    
    -- Add parsed JSON if content is JSON
    if response_parser._is_json_content(headers['content-type']) then
        local json_data, err = json_handler.decode(body)
        if json_data then
            response.json = json_data
        else
            response.json_error = err
        end
    end
    
    -- Add convenience methods
    response.is_success = function() return status_code >= 200 and status_code < 300 end
    response.is_redirect = function() return status_code >= 300 and status_code < 400 end
    response.is_client_error = function() return status_code >= 400 and status_code < 500 end
    response.is_server_error = function() return status_code >= 500 and status_code < 600 end
    
    return response
end

-- Normalize already parsed response
function response_parser._normalize_parsed_response(response)
    -- Ensure required fields exist
    response.status = response.status or response.statusCode or 200
    response.headers = response.headers or {}
    response.body = response.body or response.data or ""
    response.length = #(response.body or "")
    
    -- Normalize header names to lowercase
    local normalized_headers = {}
    for key, value in pairs(response.headers) do
        normalized_headers[key:lower()] = value
    end
    response.headers = normalized_headers
    
    -- Add JSON parsing if appropriate
    if response_parser._is_json_content(response.headers['content-type']) and not response.json then
        local json_data, err = json_handler.decode(response.body)
        if json_data then
            response.json = json_data
        else
            response.json_error = err
        end
    end
    
    return response
end

-- Check if content type indicates JSON
function response_parser._is_json_content(content_type)
    if not content_type then
        return false
    end
    
    content_type = content_type:lower()
    return content_type:find("application/json") or
           content_type:find("application/.*json") or
           content_type:find("text/json")
end

-- Decode chunked transfer encoding
function response_parser._decode_chunked(body)
    local decoded = ""
    local pos = 1
    
    while pos <= #body do
        -- Find chunk size line
        local line_end = body:find("\r\n", pos) or body:find("\n", pos)
        if not line_end then
            break
        end
        
        local chunk_size_str = body:sub(pos, line_end - 1)
        local chunk_size = tonumber(chunk_size_str, 16)
        
        if not chunk_size then
            break
        end
        
        if chunk_size == 0 then
            -- Last chunk
            break
        end
        
        -- Move to chunk data
        pos = line_end + (body:sub(line_end, line_end + 1) == "\r\n" and 2 or 1)
        
        -- Extract chunk data
        local chunk_data = body:sub(pos, pos + chunk_size - 1)
        decoded = decoded .. chunk_data
        
        -- Move past chunk data and trailing CRLF
        pos = pos + chunk_size
        if body:sub(pos, pos + 1) == "\r\n" then
            pos = pos + 2
        elseif body:sub(pos, pos) == "\n" then
            pos = pos + 1
        end
    end
    
    return decoded
end

-- Decompress response body
function response_parser._decompress_body(body, encoding)
    encoding = encoding:lower()
    
    if encoding == "gzip" then
        return response_parser._decompress_gzip(body)
    elseif encoding == "deflate" then
        return response_parser._decompress_deflate(body)
    elseif encoding == "br" then
        return response_parser._decompress_brotli(body)
    else
        -- Unknown encoding, return as-is
        return body
    end
end

-- Decompress GZIP (basic implementation)
function response_parser._decompress_gzip(data)
    -- This would require a proper GZIP library
    -- For now, return the data as-is and log a warning
    if not _G.gzip_warning_shown then
        print("Warning: GZIP decompression not implemented - install lua-zlib or similar")
        _G.gzip_warning_shown = true
    end
    return data
end

-- Decompress DEFLATE (basic implementation)
function response_parser._decompress_deflate(data)
    -- This would require a proper DEFLATE library
    if not _G.deflate_warning_shown then
        print("Warning: DEFLATE decompression not implemented - install lua-zlib or similar")
        _G.deflate_warning_shown = true
    end
    return data
end

-- Decompress Brotli (basic implementation)
function response_parser._decompress_brotli(data)
    -- This would require a Brotli library
    if not _G.brotli_warning_shown then
        print("Warning: Brotli decompression not implemented - install lua-brotli or similar")
        _G.brotli_warning_shown = true
    end
    return data
end

-- Extract cookies from response
function response_parser.extract_cookies(response)
    local cookies = {}
    
    -- Look for Set-Cookie headers
    for key, value in pairs(response.headers) do
        if key:lower() == "set-cookie" then
            local cookie = response_parser._parse_cookie(value)
            if cookie then
                table.insert(cookies, cookie)
            end
        end
    end
    
    return cookies
end

-- Parse a single cookie
function response_parser._parse_cookie(cookie_header)
    local cookie = {}
    
    -- Split by semicolon
    local parts = {}
    for part in cookie_header:gmatch("([^;]+)") do
        table.insert(parts, part:match("^%s*(.-)%s*$")) -- trim whitespace
    end
    
    if #parts == 0 then
        return nil
    end
    
    -- First part is name=value
    local name, value = parts[1]:match("^([^=]+)=(.*)$")
    if not name then
        return nil
    end
    
    cookie.name = name
    cookie.value = value
    
    -- Parse attributes
    for i = 2, #parts do
        local part = parts[i]
        local attr_name, attr_value = part:match("^([^=]+)=(.*)$")
        
        if attr_name then
            attr_name = attr_name:lower()
            if attr_name == "expires" then
                cookie.expires = attr_value
            elseif attr_name == "max-age" then
                cookie.max_age = tonumber(attr_value)
            elseif attr_name == "domain" then
                cookie.domain = attr_value
            elseif attr_name == "path" then
                cookie.path = attr_value
            elseif attr_name == "samesite" then
                cookie.same_site = attr_value
            end
        else
            -- Boolean attributes
            part = part:lower()
            if part == "secure" then
                cookie.secure = true
            elseif part == "httponly" then
                cookie.http_only = true
            end
        end
    end
    
    return cookie
end

-- Get response metadata
function response_parser.get_metadata(response)
    local metadata = {
        content_length = tonumber(response.headers['content-length']),
        content_type = response.headers['content-type'],
        server = response.headers['server'],
        date = response.headers['date'],
        etag = response.headers['etag'],
        last_modified = response.headers['last-modified'],
        cache_control = response.headers['cache-control'],
        expires = response.headers['expires'],
        location = response.headers['location'], -- For redirects
        content_encoding = response.headers['content-encoding'],
        transfer_encoding = response.headers['transfer-encoding']
    }
    
    -- Parse content type
    if metadata.content_type then
        local main_type, sub_type, charset = metadata.content_type:match("^([^/]+)/([^;]+).*charset=([^;%s]+)")
        if not main_type then
            main_type, sub_type = metadata.content_type:match("^([^/]+)/([^;%s]+)")
        end
        
        metadata.content_type_parts = {
            main = main_type,
            sub = sub_type,
            charset = charset
        }
    end
    
    -- Parse cache directives
    if metadata.cache_control then
        metadata.cache_directives = {}
        for directive in metadata.cache_control:gmatch("([^,%s]+)") do
            local key, value = directive:match("^([^=]+)=(.+)$")
            if key then
                metadata.cache_directives[key] = value
            else
                metadata.cache_directives[directive] = true
            end
        end
    end
    
    return metadata
end

-- Check if response indicates success
function response_parser.is_success(response)
    return response.status >= 200 and response.status < 300
end

-- Check if response is a redirect
function response_parser.is_redirect(response)
    return response.status >= 300 and response.status < 400
end

-- Check if response indicates client error
function response_parser.is_client_error(response)
    return response.status >= 400 and response.status < 500
end

-- Check if response indicates server error
function response_parser.is_server_error(response)
    return response.status >= 500 and response.status < 600
end

-- Get response size in bytes
function response_parser.get_response_size(response)
    local size = 0
    
    -- Status line
    size = size + #response.protocol + #tostring(response.status) + #(response.status_text or "") + 4
    
    -- Headers
    for key, value in pairs(response.headers) do
        size = size + #key + #value + 4 -- ": " + CRLF
    end
    
    -- Empty line between headers and body
    size = size + 2
    
    -- Body
    if response.body then
        size = size + #response.body
    end
    
    return size
end

-- Response to string (for debugging)
function response_parser.to_string(response)
    local lines = {}
    
    -- Status line
    table.insert(lines, string.format("%s %d %s", 
                 response.protocol or "HTTP/1.1", 
                 response.status, 
                 response.status_text or ""))
    
    -- Headers
    for key, value in pairs(response.headers) do
        table.insert(lines, string.format("%s: %s", key, value))
    end
    
    -- Empty line
    table.insert(lines, "")
    
    -- Body (truncate if too long)
    if response.body then
        local body = response.body
        if #body > 1000 then
            body = body:sub(1, 1000) .. "\n... (truncated)"
        end
        table.insert(lines, body)
    end
    
    return table.concat(lines, "\r\n")
end

-- Get status text from status code
function response_parser.get_status_text(status_code)
    local status_texts = {
        [100] = "Continue",
        [101] = "Switching Protocols",
        [200] = "OK",
        [201] = "Created",
        [202] = "Accepted",
        [204] = "No Content",
        [301] = "Moved Permanently",
        [302] = "Found",
        [304] = "Not Modified",
        [400] = "Bad Request",
        [401] = "Unauthorized",
        [403] = "Forbidden",
        [404] = "Not Found",
        [405] = "Method Not Allowed",
        [408] = "Request Timeout",
        [429] = "Too Many Requests",
        [500] = "Internal Server Error",
        [502] = "Bad Gateway",
        [503] = "Service Unavailable",
        [504] = "Gateway Timeout"
    }
    
    return status_texts[status_code] or "Unknown"
end

return response_parser