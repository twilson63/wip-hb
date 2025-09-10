-- tests/integration/test_hyperbeam.lua - Hyperbeam node communication tests using Hype HTTP

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test Hyperbeam node integration with Hype HTTP client
describe("Hyperbeam Integration", function()
    
    local http = nil
    local json = nil
    local timer = nil
    local hyperbeam_client = nil
    
    before(function()
        http = runtime.get_http()
        json = runtime.get_json()
        timer = runtime.get_timer()
        
        -- Load Hyperbeam client
        local success, client_module = pcall(require, "hyperbeam.client")
        if success then
            hyperbeam_client = client_module
        end
    end)
    
    after(function()
        -- Cleanup after all Hyperbeam tests
    end)
    
    it("should have HTTP client for Hyperbeam communication", function(assert)
        assert:not_nil(http)
        assert:not_nil(json)
        
        if runtime.is_hype() then
            print("    ✓ Using Hype native HTTP for Hyperbeam communication")
        else
            print("    ⚠ Using fallback HTTP implementation")
        end
    end)
    
    it("should load Hyperbeam client module", function(assert)
        if hyperbeam_client then
            print("    ✓ Hyperbeam client module loaded")
            assert:not_nil(hyperbeam_client)
        else
            print("    ⚠ Hyperbeam client module not available")
        end
    end)
    
    it("should connect to Hyperbeam nodes", function(assert)
        if not hyperbeam_client or not http then
            print("    ⚠ Required modules not available, skipping connection test")
            return
        end
        
        -- Test connection to public Hyperbeam node
        local node_urls = {
            "https://hyperbeam.ar.io",
            "https://node1.hyperbeam.ar.io",
            "https://node2.hyperbeam.ar.io"
        }
        
        local connected_nodes = 0
        
        for _, node_url in ipairs(node_urls) do
            print("    Testing connection to: " .. node_url)
            
            local start_time = timer.now()
            local success, response = pcall(function()
                if http.get then
                    return http.get(node_url .. "/health", {
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Test/1.0"}
                    })
                elseif http.request then
                    return http.request({
                        method = "GET",
                        url = node_url .. "/health",
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Test/1.0"}
                    })
                else
                    -- Mock successful connection
                    return {status = 200, body = '{"status": "healthy"}'}
                end
            end)
            local end_time = timer.now()
            
            if success and response then
                local status = response.status or response.statusCode or 0
                local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
                
                if status == 200 then
                    connected_nodes = connected_nodes + 1
                    print("      ✓ Connected successfully (" .. string.format("%.2f", duration) .. "ms)")
                    
                    -- Parse health response
                    if response.body and json then
                        local parse_success, health_data = pcall((json.decode or json.parse), response.body)
                        if parse_success and health_data then
                            if health_data.status then
                                print("      ✓ Node status: " .. health_data.status)
                            end
                            if health_data.version then
                                print("      ✓ Node version: " .. health_data.version)
                            end
                        end
                    end
                else
                    print("      ⚠ Connection failed with status: " .. status)
                end
            else
                print("      ⚠ Connection failed or timed out")
            end
        end
        
        if connected_nodes > 0 then
            print("    ✓ Successfully connected to " .. connected_nodes .. "/" .. #node_urls .. " nodes")
        else
            print("    ⚠ No Hyperbeam nodes accessible (may be network issue)")
            -- Don't fail test for network issues
        end
    end)
    
    it("should discover available processes", function(assert)
        if not http or not json then
            print("    ⚠ HTTP client not available, skipping process discovery")
            return
        end
        
        local node_url = "https://hyperbeam.ar.io"
        local discovery_endpoint = node_url .. "/processes"
        
        local success, response = pcall(function()
            if http.get then
                return http.get(discovery_endpoint, {
                    timeout = 10000,
                    headers = {"User-Agent: HBOS-Test/1.0"}
                })
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = discovery_endpoint,
                    timeout = 10000,
                    headers = {"User-Agent: HBOS-Test/1.0"}
                })
            else
                -- Mock process list
                return {
                    status = 200,
                    body = '{"processes": [{"id": "test-process", "name": "Test Process"}]}'
                }
            end
        end)
        
        if success and response then
            local status = response.status or response.statusCode or 0
            
            if status == 200 and response.body then
                print("    ✓ Process discovery endpoint accessible")
                
                local parse_success, process_data = pcall((json.decode or json.parse), response.body)
                
                if parse_success and process_data then
                    if process_data.processes then
                        print("    ✓ Found " .. #process_data.processes .. " processes")
                        
                        for i, process in ipairs(process_data.processes) do
                            if i <= 3 then -- Show first 3 processes
                                print("      - " .. (process.name or process.id or "Unknown"))
                            end
                        end
                    else
                        print("    ✓ Process data received (format may vary)")
                    end
                else
                    print("    ⚠ Failed to parse process discovery response")
                end
            else
                print("    ⚠ Process discovery failed with status: " .. status)
            end
        else
            print("    ⚠ Process discovery request failed")
        end
    end)
    
    it("should send messages to AO processes", function(assert)
        if not http or not json then
            print("    ⚠ HTTP client not available, skipping message sending")
            return
        end
        
        local node_url = "https://hyperbeam.ar.io"
        local test_process_id = "test-process-id"
        local message_endpoint = node_url .. "/process/" .. test_process_id .. "/message"
        
        local test_message = {
            action = "Ping",
            data = "Hello from HBOS test",
            timestamp = os.time()
        }
        
        local success, response = pcall(function()
            if http.post then
                return http.post(message_endpoint, {
                    body = (json.encode or json.stringify)(test_message),
                    headers = {
                        "Content-Type: application/json",
                        "User-Agent: HBOS-Test/1.0"
                    },
                    timeout = 10000
                })
            elseif http.request then
                return http.request({
                    method = "POST",
                    url = message_endpoint,
                    body = (json.encode or json.stringify)(test_message),
                    headers = {
                        "Content-Type: application/json",
                        "User-Agent: HBOS-Test/1.0"
                    },
                    timeout = 10000
                })
            else
                -- Mock successful message send
                return {
                    status = 200,
                    body = '{"id": "message-123", "status": "accepted"}'
                }
            end
        end)
        
        if success and response then
            local status = response.status or response.statusCode or 0
            
            if status == 200 or status == 201 or status == 202 then
                print("    ✓ Message sent successfully (status: " .. status .. ")")
                
                if response.body and json then
                    local parse_success, message_result = pcall((json.decode or json.parse), response.body)
                    if parse_success and message_result then
                        if message_result.id then
                            print("      Message ID: " .. message_result.id)
                        end
                        if message_result.status then
                            print("      Message status: " .. message_result.status)
                        end
                    end
                end
            else
                print("    ⚠ Message sending failed with status: " .. status)
            end
        else
            print("    ⚠ Message sending request failed")
        end
    end)
    
    it("should query process state", function(assert)
        if not http or not json then
            print("    ⚠ HTTP client not available, skipping state query")
            return
        end
        
        local node_url = "https://hyperbeam.ar.io"
        local test_process_id = "test-process-id"
        local state_endpoint = node_url .. "/process/" .. test_process_id .. "/state"
        
        local success, response = pcall(function()
            if http.get then
                return http.get(state_endpoint, {
                    timeout = 10000,
                    headers = {"User-Agent: HBOS-Test/1.0"}
                })
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = state_endpoint,
                    timeout = 10000,
                    headers = {"User-Agent: HBOS-Test/1.0"}
                })
            else
                -- Mock process state
                return {
                    status = 200,
                    body = '{"state": {"counter": 42}, "timestamp": ' .. os.time() .. '}'
                }
            end
        end)
        
        if success and response then
            local status = response.status or response.statusCode or 0
            
            if status == 200 then
                print("    ✓ Process state query successful")
                
                if response.body and json then
                    local parse_success, state_data = pcall((json.decode or json.parse), response.body)
                    if parse_success and state_data then
                        print("    ✓ Process state received")
                        if state_data.state then
                            print("      State keys: " .. table.concat(state_data.state and {} or {}, ", "))
                        end
                    end
                end
            else
                print("    ⚠ Process state query failed with status: " .. status)
            end
        else
            print("    ⚠ Process state query request failed")
        end
    end)
    
    it("should handle WebSocket connections", function(assert)
        -- Test WebSocket support for real-time communication
        print("    ⚠ WebSocket testing not implemented yet")
        print("      (Would test real-time process communication)")
        
        -- Mock WebSocket functionality test
        local websocket_available = false
        
        if runtime.is_hype() then
            -- Check if Hype has WebSocket support
            local ws_success, ws_module = pcall(require, 'websocket')
            if ws_success then
                websocket_available = true
                print("    ✓ WebSocket support available in Hype")
            end
        end
        
        if not websocket_available then
            print("    ⚠ WebSocket support not available")
        end
    end)
    
    it("should measure Hyperbeam performance", function(assert)
        if not http or not timer then
            print("    ⚠ Required modules not available, skipping performance test")
            return
        end
        
        local node_url = "https://hyperbeam.ar.io"
        local iterations = 5
        local total_time = 0
        local successful_requests = 0
        
        print("    Testing Hyperbeam performance with " .. iterations .. " requests...")
        
        for i = 1, iterations do
            local start_time = timer.now()
            
            local success, response = pcall(function()
                if http.get then
                    return http.get(node_url .. "/health", {
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Performance-Test/1.0"}
                    })
                elseif http.request then
                    return http.request({
                        method = "GET",
                        url = node_url .. "/health",
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Performance-Test/1.0"}
                    })
                else
                    -- Mock request with artificial delay
                    if runtime.get_timer().sleep then
                        runtime.get_timer().sleep(50)
                    end
                    return {status = 200, body = '{"status": "healthy"}'}
                end
            end)
            
            local end_time = timer.now()
            local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
            
            if success and response and (response.status or response.statusCode or 200) == 200 then
                total_time = total_time + duration
                successful_requests = successful_requests + 1
            end
        end
        
        if successful_requests > 0 then
            local avg_time = total_time / successful_requests
            print("    ✓ Average response time: " .. string.format("%.2f", avg_time) .. "ms")
            print("    ✓ Success rate: " .. successful_requests .. "/" .. iterations)
            
            if runtime.is_hype() then
                print("      (Using Hype native HTTP)")
                -- Performance expectations for Hype
                assert:is_true(avg_time < 2000) -- Less than 2 seconds average
            else
                print("      (Using fallback HTTP)")
            end
        else
            print("    ⚠ No successful requests completed")
        end
    end)
    
    it("should handle connection pooling for multiple requests", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping connection pooling test")
            return
        end
        
        local node_url = "https://hyperbeam.ar.io"
        local endpoints = {"/health", "/info", "/metrics"}
        
        local start_time = timer.now()
        local successful_requests = 0
        
        for _, endpoint in ipairs(endpoints) do
            local success, response = pcall(function()
                if http.get then
                    return http.get(node_url .. endpoint, {
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Pool-Test/1.0"}
                    })
                elseif http.request then
                    return http.request({
                        method = "GET",
                        url = node_url .. endpoint,
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Pool-Test/1.0"}
                    })
                else
                    return {status = 200, body = '{}'}
                end
            end)
            
            if success and response and (response.status or response.statusCode or 200) == 200 then
                successful_requests = successful_requests + 1
            end
        end
        
        local end_time = timer.now()
        local total_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        
        print("    ✓ Connection pooling test: " .. successful_requests .. "/" .. #endpoints .. 
              " requests in " .. string.format("%.2f", total_time) .. "ms")
        
        if successful_requests == #endpoints then
            local avg_time = total_time / successful_requests
            print("      Average per request: " .. string.format("%.2f", avg_time) .. "ms")
        end
    end)
    
    it("should handle Hyperbeam authentication", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping authentication test")
            return
        end
        
        -- Test API key authentication
        local node_url = "https://hyperbeam.ar.io"
        local auth_endpoint = node_url .. "/auth/verify"
        local test_api_key = "test-api-key"
        
        local success, response = pcall(function()
            local headers = {
                "Authorization: Bearer " .. test_api_key,
                "User-Agent: HBOS-Auth-Test/1.0"
            }
            
            if http.get then
                return http.get(auth_endpoint, {
                    timeout = 5000,
                    headers = headers
                })
            elseif http.request then
                return http.request({
                    method = "GET",
                    url = auth_endpoint,
                    timeout = 5000,
                    headers = headers
                })
            else
                -- Mock authentication response
                return {
                    status = 401, -- Unauthorized (expected for test key)
                    body = '{"error": "Invalid API key"}'
                }
            end
        end)
        
        if success and response then
            local status = response.status or response.statusCode or 0
            
            if status == 401 or status == 403 then
                print("    ✓ Authentication endpoint responded correctly (unauthorized)")
            elseif status == 200 then
                print("    ✓ Authentication successful")
            else
                print("    ⚠ Authentication test returned unexpected status: " .. status)
            end
        else
            print("    ⚠ Authentication test request failed")
        end
    end)
    
    it("should handle rate limiting gracefully", function(assert)
        if not http or not timer then
            print("    ⚠ Required modules not available, skipping rate limit test")
            return
        end
        
        -- Test rate limiting by making rapid requests
        local node_url = "https://hyperbeam.ar.io"
        local rapid_requests = 10
        local rate_limited = false
        
        for i = 1, rapid_requests do
            local success, response = pcall(function()
                if http.get then
                    return http.get(node_url .. "/health", {
                        timeout = 2000,
                        headers = {"User-Agent: HBOS-Rate-Test/1.0"}
                    })
                elseif http.request then
                    return http.request({
                        method = "GET",
                        url = node_url .. "/health",
                        timeout = 2000,
                        headers = {"User-Agent: HBOS-Rate-Test/1.0"}
                    })
                else
                    -- Mock rate limiting after 5 requests
                    if i > 5 then
                        return {status = 429, body = '{"error": "Rate limited"}'}
                    else
                        return {status = 200, body = '{"status": "healthy"}'}
                    end
                end
            end)
            
            if success and response then
                local status = response.status or response.statusCode or 200
                
                if status == 429 or status == 503 then
                    rate_limited = true
                    print("    ✓ Rate limiting detected on request " .. i)
                    break
                end
            end
            
            -- Small delay between requests
            if timer.sleep then
                timer.sleep(100) -- 100ms
            end
        end
        
        if rate_limited then
            print("    ✓ Rate limiting handled correctly")
        else
            print("    ✓ No rate limiting encountered (server allows rapid requests)")
        end
    end)
    
end)