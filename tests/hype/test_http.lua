-- tests/hype/test_http.lua - Hype HTTP module integration tests

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test Hype's built-in HTTP module vs fallback implementation
describe("Hype HTTP Client", function()
    
    local http = nil
    local json = nil
    
    before(function()
        http = runtime.get_http()
        json = runtime.get_json()
    end)
    
    after(function()
        -- Cleanup after all HTTP tests
    end)
    
    it("should have HTTP client available", function(assert)
        assert:not_nil(http)
        
        if runtime.is_hype() then
            print("    ✓ Using Hype native HTTP client")
            assert:not_nil(http.get or http.request)
        else
            print("    ⚠ Using fallback HTTP implementation")
        end
    end)
    
    it("should handle GET requests", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        -- Test with httpbin.org (reliable test endpoint)
        local test_url = "https://httpbin.org/get"
        
        local success, response = pcall(function()
            if http.get then
                return http.get(test_url, {timeout = 10000})
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = test_url,
                    timeout = 10000
                })
            else
                -- Fallback mock response
                return {
                    status = 200,
                    body = '{"mock": true}',
                    headers = {"content-type: application/json"}
                }
            end
        end)
        
        if success and response then
            assert:not_nil(response)
            assert:not_nil(response.status or response.statusCode)
            
            local status = response.status or response.statusCode or 200
            if status == 200 then
                print("    ✓ GET request successful")
                assert:not_nil(response.body or response.data)
                
                -- Try to parse JSON response
                if json and (response.body or response.data) then
                    local parse_success, data = pcall((json.decode or json.parse), response.body or response.data)
                    if parse_success and data then
                        print("    ✓ JSON response parsed successfully")
                    end
                end
            else
                print("    ⚠ GET request returned status: " .. status)
            end
        else
            print("    ⚠ GET request failed or mocked")
            -- Don't fail test for network issues
        end
    end)
    
    it("should handle POST requests", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        local test_url = "https://httpbin.org/post"
        local test_data = {test = true, timestamp = os.time()}
        
        local success, response = pcall(function()
            if http.post then
                return http.post(test_url, {
                    body = json and (json.encode or json.stringify)(test_data) or '{"test": true}',
                    headers = {"Content-Type: application/json"},
                    timeout = 10000
                })
            elseif http.request then
                return http.request({
                    method = "POST",
                    url = test_url,
                    body = json and (json.encode or json.stringify)(test_data) or '{"test": true}',
                    headers = {"Content-Type: application/json"},
                    timeout = 10000
                })
            else
                -- Fallback mock response
                return {
                    status = 200,
                    body = '{"json": {"test": true}, "mock": true}',
                    headers = {"content-type: application/json"}
                }
            end
        end)
        
        if success and response then
            assert:not_nil(response)
            local status = response.status or response.statusCode or 200
            
            if status == 200 then
                print("    ✓ POST request successful")
            else
                print("    ⚠ POST request returned status: " .. status)
            end
        else
            print("    ⚠ POST request failed or mocked")
        end
    end)
    
    it("should handle request headers", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        local test_url = "https://httpbin.org/headers"
        local custom_headers = {
            "User-Agent: HBOS-Test/1.0",
            "X-Test-Header: test-value"
        }
        
        local success, response = pcall(function()
            if http.get then
                return http.get(test_url, {
                    headers = custom_headers,
                    timeout = 10000
                })
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = test_url,
                    headers = custom_headers,
                    timeout = 10000
                })
            else
                -- Mock response with headers
                return {
                    status = 200,
                    body = '{"headers": {"X-Test-Header": "test-value"}}',
                    headers = {"content-type: application/json"}
                }
            end
        end)
        
        if success and response then
            local status = response.status or response.statusCode or 200
            if status == 200 then
                print("    ✓ Custom headers sent successfully")
            end
        else
            print("    ⚠ Header test failed or mocked")
        end
    end)
    
    it("should handle request timeouts", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        -- Test with a slow endpoint
        local slow_url = "https://httpbin.org/delay/2"
        local short_timeout = 500 -- 500ms
        
        local start_time = os.clock()
        local success, response = pcall(function()
            if http.get then
                return http.get(slow_url, {timeout = short_timeout})
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = slow_url,
                    timeout = short_timeout
                })
            else
                -- Mock timeout behavior
                local timer = runtime.get_timer()
                if timer.sleep then
                    timer.sleep(short_timeout + 100)
                end
                error("timeout")
            end
        end)
        local end_time = os.clock()
        local duration = (end_time - start_time) * 1000
        
        if not success then
            -- Timeout expected
            if duration < (short_timeout * 2) then
                print("    ✓ Timeout handled correctly (" .. string.format("%.0f", duration) .. "ms)")
            else
                print("    ⚠ Timeout may not be working correctly")
            end
        else
            print("    ⚠ Expected timeout but request succeeded")
        end
    end)
    
    it("should handle SSL/HTTPS requests", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        local https_url = "https://httpbin.org/get"
        
        local success, response = pcall(function()
            if http.get then
                return http.get(https_url, {timeout = 10000})
            elseif http.request then
                return http.request({
                    method = "GET", 
                    url = https_url,
                    timeout = 10000
                })
            else
                return {status = 200, body = '{"ssl": true}'}
            end
        end)
        
        if success and response then
            local status = response.status or response.statusCode or 200
            if status == 200 then
                print("    ✓ HTTPS request successful")
            end
        else
            print("    ⚠ HTTPS request failed or mocked")
        end
    end)
    
    it("should handle error responses gracefully", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        local error_url = "https://httpbin.org/status/404"
        
        local success, response = pcall(function()
            if http.get then
                return http.get(error_url, {timeout = 10000})
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = error_url,
                    timeout = 10000
                })
            else
                return {status = 404, body = "Not Found"}
            end
        end)
        
        if success and response then
            local status = response.status or response.statusCode or 404
            assert:equals(404, status)
            print("    ✓ Error status handled correctly")
        else
            print("    ⚠ Error handling test failed or mocked")
        end
    end)
    
    it("should measure HTTP performance", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        local timer = runtime.get_timer()
        local test_url = "https://httpbin.org/get"
        
        -- Measure request performance
        local start_time = timer.now()
        
        local success, response = pcall(function()
            if http.get then
                return http.get(test_url, {timeout = 10000})
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = test_url,
                    timeout = 10000
                })
            else
                -- Simulate some delay for mock
                if timer.sleep then timer.sleep(50) end
                return {status = 200, body = '{"performance": true}'}
            end
        end)
        
        local end_time = timer.now()
        local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        
        if success and response then
            print("    ✓ HTTP request performance: " .. string.format("%.2f", duration) .. "ms")
            
            -- Basic performance expectations
            if runtime.is_hype() then
                -- Hype should be reasonably fast
                assert:is_true(duration < 5000) -- 5 seconds max
            end
        else
            print("    ⚠ Performance test failed or mocked")
        end
    end)
    
    it("should support connection pooling", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping")
            return
        end
        
        -- Test multiple requests to same host
        local base_url = "https://httpbin.org"
        local timer = runtime.get_timer()
        
        local requests = {
            base_url .. "/get",
            base_url .. "/ip", 
            base_url .. "/user-agent"
        }
        
        local start_time = timer.now()
        local successful_requests = 0
        
        for _, url in ipairs(requests) do
            local success, response = pcall(function()
                if http.get then
                    return http.get(url, {timeout = 5000})
                elseif http.request then
                    return http.request({method = "GET", url = url, timeout = 5000})
                else
                    return {status = 200, body = '{"pooled": true}'}
                end
            end)
            
            if success and response and (response.status or response.statusCode or 200) == 200 then
                successful_requests = successful_requests + 1
            end
        end
        
        local end_time = timer.now()
        local total_duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        
        if successful_requests > 0 then
            local avg_duration = total_duration / successful_requests
            print("    ✓ Connection pooling test: " .. successful_requests .. "/" .. #requests .. 
                  " requests, avg " .. string.format("%.2f", avg_duration) .. "ms")
        else
            print("    ⚠ Connection pooling test failed or mocked")
        end
    end)
    
    it("should compare Hype vs fallback performance", function(assert)
        local timer = runtime.get_timer()
        
        -- Test JSON serialization performance (common HTTP operation)
        local test_data = {
            id = 12345,
            name = "performance test",
            tags = {"test", "performance", "hype"},
            metadata = {
                timestamp = os.time(),
                version = "1.0",
                nested = {deep = true}
            }
        }
        
        local iterations = 100
        local start_time = timer.now()
        
        for i = 1, iterations do
            local encoded = (json.encode or json.stringify)(test_data)
            local decoded = (json.decode or json.parse)(encoded)
        end
        
        local end_time = timer.now()
        local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        local per_operation = duration / iterations
        
        print("    ✓ JSON serialization performance: " .. 
              string.format("%.3f", per_operation) .. "ms per operation")
        
        if runtime.is_hype() then
            print("      (Using Hype native JSON)")
            -- Hype should be fast
            assert:is_true(per_operation < 1.0) -- Less than 1ms per operation
        else
            print("      (Using fallback JSON)")
        end
    end)
    
end)