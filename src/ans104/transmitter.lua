-- transmitter.lua
-- Message transmission module for sending ANS104 messages over HTTP
--
-- This module handles the transmission of signed ANS104 messages to
-- Hyperbeam nodes over HTTP with proper error handling, retry logic,
-- and performance tracking.

local http = require('http')
local json = require('json')

local transmitter = {}

-- Initialize message transmitter
-- @param config Configuration object
-- @param debug Debug mode flag
-- @return Transmitter instance
function transmitter.new(config, debug)
    local self = {
        config = config or {},
        debug = debug or false,
        default_timeout = 30000, -- 30 seconds
        max_retries = 6,
        retry_intervals = { 2, 4, 8, 16, 32, 64 }, -- seconds
        default_headers = {
            ["Content-Type"] = "application/octet-stream",
            ["Accept"] = "application/json",
            ["User-Agent"] = "HBOS-CLI/1.0"
        }
    }
    
    -- Override defaults with config
    if config.timeout then
        self.default_timeout = config.timeout
    end
    if config.max_retries then
        self.max_retries = config.max_retries
    end
    if config.retry_intervals then
        self.retry_intervals = config.retry_intervals
    end
    
    setmetatable(self, { __index = transmitter })
    return self
end

-- Send a signed ANS104 message to a Hyperbeam node
-- @param message Signed ANS104 message
-- @param endpoint Target endpoint URL
-- @param options Optional transmission parameters
-- @return Response data or nil, error
function transmitter:send(message, endpoint, options)
    if self.debug then
        print("[DEBUG] Starting message transmission")
        print("  - Endpoint:", endpoint)
    end
    
    -- Validate inputs
    if not message then
        return nil, "Message is required for transmission"
    end
    
    if not endpoint or type(endpoint) ~= 'string' then
        return nil, "Valid endpoint URL is required"
    end
    
    options = options or {}
    
    -- Prepare request
    local request_data, prep_err = self:prepare_request(message, options)
    if not request_data then
        return nil, "Request preparation failed: " .. tostring(prep_err)
    end
    
    -- Validate endpoint
    local valid_endpoint, endpoint_err = self:validate_endpoint(endpoint)
    if not valid_endpoint then
        return nil, "Invalid endpoint: " .. tostring(endpoint_err)
    end
    
    -- Send with retry logic
    local response, send_err = self:send_with_retry(request_data, endpoint, options)
    if not response then
        return nil, "Transmission failed: " .. tostring(send_err)
    end
    
    -- Process response
    local processed_response, process_err = self:process_response(response)
    if not processed_response then
        return nil, "Response processing failed: " .. tostring(process_err)
    end
    
    if self.debug then
        print("[DEBUG] Message transmission completed successfully")
    end
    
    return processed_response, nil
end

-- Prepare HTTP request data from ANS104 message
-- @param message Signed ANS104 message
-- @param options Request options
-- @return Request data or nil, error
function transmitter:prepare_request(message, options)
    -- Convert message to binary format for transmission
    local binary_data, binary_err = self:message_to_binary(message)
    if not binary_data then
        return nil, "Binary conversion failed: " .. tostring(binary_err)
    end
    
    -- Prepare headers
    local headers = {}
    for key, value in pairs(self.default_headers) do
        headers[key] = value
    end
    
    -- Add custom headers
    if options.headers then
        for key, value in pairs(options.headers) do
            headers[key] = value
        end
    end
    
    -- Add ANS104 specific headers
    headers["Content-Length"] = tostring(#binary_data)
    headers["X-Message-Format"] = "ANS104"
    
    -- Add process ID header if available
    if message.process_id then
        headers["X-Process-ID"] = message.process_id
    end
    
    local request_data = {
        method = "POST",
        body = binary_data,
        headers = headers,
        timeout = options.timeout or self.default_timeout
    }
    
    if self.debug then
        print("[DEBUG] Request prepared:")
        print("  - Method:", request_data.method)
        print("  - Body length:", #request_data.body)
        print("  - Headers count:", self:count_table(request_data.headers))
        print("  - Timeout:", request_data.timeout)
    end
    
    return request_data, nil
end

-- Convert ANS104 message to binary format
-- @param message ANS104 message structure
-- @return Binary data or nil, error
function transmitter:message_to_binary(message)
    -- Create ANS104 binary format according to specification
    local binary_parts = {}
    
    -- Signature type (2 bytes)
    local sig_type = message.signature_type or 1
    table.insert(binary_parts, string.pack("<I2", sig_type))
    
    -- Signature length and data
    local signature = message.signature or ""
    local sig_bytes = self:base64_url_decode(signature)
    table.insert(binary_parts, string.pack("<I2", #sig_bytes))
    table.insert(binary_parts, sig_bytes)
    
    -- Owner (public key) length and data
    local owner = message.owner or ""
    local owner_bytes = self:base64_url_decode(owner)
    table.insert(binary_parts, string.pack("<I2", #owner_bytes))
    table.insert(binary_parts, owner_bytes)
    
    -- Target length and data
    local target = message.target or ""
    table.insert(binary_parts, string.pack("<I1", #target))
    if #target > 0 then
        table.insert(binary_parts, target)
    end
    
    -- Anchor length and data
    local anchor = message.anchor or ""
    table.insert(binary_parts, string.pack("<I1", #anchor))
    if #anchor > 0 then
        table.insert(binary_parts, anchor)
    end
    
    -- Tags
    local tags_binary, tags_err = self:encode_tags_binary(message.tags or {})
    if not tags_binary then
        return nil, "Tags encoding failed: " .. tostring(tags_err)
    end
    table.insert(binary_parts, tags_binary)
    
    -- Data
    local data = message.data or ""
    table.insert(binary_parts, data)
    
    local binary_data = table.concat(binary_parts)
    
    if self.debug then
        print("[DEBUG] Message converted to binary format:")
        print("  - Total size:", #binary_data, "bytes")
        print("  - Signature type:", sig_type)
        print("  - Data length:", #data)
    end
    
    return binary_data, nil
end

-- Encode tags to binary format
-- @param tags Array of tag objects
-- @return Binary encoded tags or nil, error
function transmitter:encode_tags_binary(tags)
    local tag_parts = {}
    
    -- Number of tags (2 bytes)
    table.insert(tag_parts, string.pack("<I2", #tags))
    
    -- Each tag
    for _, tag in ipairs(tags) do
        local name = tag.name or ""
        local value = tag.value or ""
        
        -- Tag name length and data
        table.insert(tag_parts, string.pack("<I2", #name))
        table.insert(tag_parts, name)
        
        -- Tag value length and data
        table.insert(tag_parts, string.pack("<I2", #value))
        table.insert(tag_parts, value)
    end
    
    return table.concat(tag_parts), nil
end

-- Validate endpoint URL
-- @param endpoint URL string to validate
-- @return Boolean validity, error message if invalid
function transmitter:validate_endpoint(endpoint)
    if not endpoint or type(endpoint) ~= 'string' then
        return false, "Endpoint must be a non-empty string"
    end
    
    -- Basic URL validation
    if not endpoint:match("^https?://") then
        return false, "Endpoint must use HTTP or HTTPS protocol"
    end
    
    -- Check for valid domain
    if not endpoint:match("://[%w.-]+") then
        return false, "Endpoint must contain a valid domain"
    end
    
    return true, nil
end

-- Send request with retry logic and exponential backoff
-- @param request_data Prepared request data
-- @param endpoint Target endpoint
-- @param options Request options
-- @return Response or nil, error
function transmitter:send_with_retry(request_data, endpoint, options)
    local last_error = nil
    local attempt = 1
    
    while attempt <= self.max_retries do
        if self.debug then
            print("[DEBUG] Transmission attempt", attempt, "of", self.max_retries)
        end
        
        -- Make HTTP request
        local response, err = self:make_http_request(endpoint, request_data)
        
        if response then
            if self.debug then
                print("[DEBUG] Transmission successful on attempt", attempt)
            end
            return response, nil
        end
        
        last_error = err
        
        if self.debug then
            print("[DEBUG] Attempt", attempt, "failed:", tostring(err))
        end
        
        -- Don't retry on certain errors
        if self:is_non_retryable_error(err) then
            if self.debug then
                print("[DEBUG] Non-retryable error, stopping retries")
            end
            break
        end
        
        -- Wait before retry (exponential backoff)
        if attempt < self.max_retries then
            local delay = self.retry_intervals[attempt] or 64
            if self.debug then
                print("[DEBUG] Waiting", delay, "seconds before retry")
            end
            self:sleep(delay)
        end
        
        attempt = attempt + 1
    end
    
    return nil, "All transmission attempts failed. Last error: " .. tostring(last_error)
end

-- Make HTTP request
-- @param url Target URL
-- @param request_data Request configuration
-- @return Response or nil, error
function transmitter:make_http_request(url, request_data)
    local start_time = os.clock()
    
    local success, response = pcall(function()
        return http.request({
            url = url,
            method = request_data.method,
            headers = request_data.headers,
            body = request_data.body,
            timeout = request_data.timeout
        })
    end)
    
    local duration = os.clock() - start_time
    
    if not success then
        if self.debug then
            print("[DEBUG] HTTP request failed after", string.format("%.3f", duration * 1000), "ms:", tostring(response))
        end
        return nil, "HTTP request failed: " .. tostring(response)
    end
    
    if self.debug then
        print("[DEBUG] HTTP request completed in", string.format("%.3f", duration * 1000), "ms")
        print("  - Status:", response.status)
        print("  - Response size:", response.body and #response.body or 0, "bytes")
    end
    
    return response, nil
end

-- Check if error is non-retryable
-- @param error_message Error message to check
-- @return Boolean indicating if error is non-retryable
function transmitter:is_non_retryable_error(error_message)
    local non_retryable_patterns = {
        "400", "401", "403", "404", "422", -- Client errors
        "invalid signature", "malformed request",
        "authentication failed", "permission denied"
    }
    
    local error_str = tostring(error_message):lower()
    for _, pattern in ipairs(non_retryable_patterns) do
        if error_str:find(pattern, 1, true) then
            return true
        end
    end
    
    return false
end

-- Process HTTP response
-- @param response HTTP response object
-- @return Processed response data or nil, error
function transmitter:process_response(response)
    if not response then
        return nil, "Response is nil"
    end
    
    -- Check status code
    if response.status < 200 or response.status >= 300 then
        local error_msg = "HTTP " .. response.status
        if response.body then
            error_msg = error_msg .. ": " .. response.body
        end
        return nil, error_msg
    end
    
    -- Parse JSON response if content type indicates JSON
    local content_type = response.headers and response.headers["content-type"] or ""
    local response_data
    
    if content_type:find("application/json", 1, true) then
        local success, parsed = pcall(json.decode, response.body or "{}")
        if not success then
            return nil, "Invalid JSON in response: " .. tostring(parsed)
        end
        response_data = parsed
    else
        response_data = {
            status = "success",
            data = response.body
        }
    end
    
    -- Extract results.data if present (AO compatibility)
    if response_data.results and response_data.results.data then
        response_data.extracted_data = response_data.results.data
    end
    
    if self.debug then
        print("[DEBUG] Response processed successfully")
        print("  - Status code:", response.status)
        print("  - Content type:", content_type)
        print("  - Has extracted data:", response_data.extracted_data ~= nil)
    end
    
    return response_data, nil
end

-- Utility function to count table entries
-- @param tbl Table to count
-- @return Number of entries
function transmitter:count_table(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

-- Base64 URL decode function
-- @param data Base64 URL encoded string
-- @return Decoded bytes
function transmitter:base64_url_decode(data)
    -- Simple implementation - in real scenario would use crypto module
    local base64_data = data:gsub("-", "+"):gsub("_", "/")
    -- Add padding if needed
    local padding = 4 - (#base64_data % 4)
    if padding ~= 4 then
        base64_data = base64_data .. string.rep("=", padding)
    end
    -- Would use crypto.base64_decode in real implementation
    return base64_data -- Placeholder
end

-- Sleep function for retry delays
-- @param seconds Number of seconds to sleep
function transmitter:sleep(seconds)
    local start_time = os.clock()
    while os.clock() - start_time < seconds do
        -- Busy wait - in real implementation would use proper sleep
    end
end

-- Set debug mode
-- @param enabled Boolean to enable/disable debug mode
function transmitter:set_debug(enabled)
    self.debug = enabled
end

return transmitter