-- http_mock.lua
-- Mock HTTP client for testing when Hype runtime is not available

local http_mock = {}

-- Mock HTTP request function
function http_mock.request(url, options)
    -- Return a mock response for testing
    print(string.format("[MOCK HTTP] %s %s", options.method or "GET", url))
    
    -- Simulate different responses based on URL patterns
    if url:match("/processes/[^/]+/info$") then
        -- Process info request (specific endpoint)
        return {
            status = 200,
            body = '{"id":"test-process-123","name":"test-process","type":"hyper-aos","version":"1.0.0"}'
        }
    elseif url:match("/processes/[^/]+$") then
        -- Process info request (general)
        return {
            status = 200,
            body = '{"id":"test-process-123","name":"test-process","type":"hyper-aos","version":"1.0.0"}'
        }
    elseif url:match("/processes$") then
        -- Process list request
        return {
            status = 200,
            body = '{"processes":[{"id":"test-process-123","name":"test-process","type":"hyper-aos"}]}'
        }
    elseif url:match("/eval$") then
        -- Eval request
        return {
            status = 200,
            body = '"eval-result"'
        }
    elseif url:match("/health$") or url:match("/ping$") then
        -- Health check
        return {
            status = 200,
            body = '{"status":"healthy","ping":"pong"}'
        }
    else
        -- Default success response
        return {
            status = 200,
            body = '{"success":true}'
        }
    end
end

return http_mock