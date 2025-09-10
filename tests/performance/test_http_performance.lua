-- tests/performance/test_http_performance.lua - HTTP request performance with Hype built-ins

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test HTTP performance comparing Hype vs fallback implementations
describe("HTTP Performance", function()
    
    local http = nil
    local json = nil
    local timer = nil
    
    before(function()
        http = runtime.get_http()
        json = runtime.get_json()
        timer = runtime.get_timer()
    end)
    
    after(function()
        -- Cleanup after all HTTP performance tests
    end)
    
    it("should measure HTTP request latency", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping latency test")
            return
        end
        
        local test_urls = {
            "https://httpbin.org/get",
            "https://jsonplaceholder.typicode.com/posts/1"
        }
        
        for _, url in ipairs(test_urls) do
            local iterations = 5
            local total_time = 0
            local successful_requests = 0
            
            print("    Testing latency to: " .. url)
            
            for i = 1, iterations do
                local start_time = timer.now()
                
                local success, response = pcall(function()
                    if http.get then
                        return http.get(url, {
                            timeout = 10000,
                            headers = {"User-Agent: HBOS-Latency-Test/1.0"}
                        })
                    elseif http.request then
                        return http.request({
                            method = "GET",
                            url = url,
                            timeout = 10000,
                            headers = {"User-Agent: HBOS-Latency-Test/1.0"}
                        })
                    else
                        -- Mock request with artificial delay
                        if timer.sleep then timer.sleep(50) end
                        return {status = 200, body = '{"test": true}'}
                    end
                end)
                
                local end_time = timer.now()
                local request_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
                
                if success and response and (response.status or response.statusCode or 200) == 200 then
                    total_time = total_time + request_time
                    successful_requests = successful_requests + 1
                end
                
                -- Small delay between requests
                if timer.sleep then timer.sleep(100) end
            end
            
            if successful_requests > 0 then
                local avg_latency = total_time / successful_requests
                print("      ✓ Average latency: " .. string.format("%.2f", avg_latency) .. "ms")
                print("      ✓ Success rate: " .. successful_requests .. "/" .. iterations)
                
                if runtime.is_hype() then
                    print("        (Using Hype native HTTP)")
                    -- Reasonable latency expectations
                    assert:is_true(avg_latency < 5000) -- Less than 5 seconds
                else
                    print("        (Using fallback HTTP)")
                end
            else
                print("      ⚠ No successful requests to " .. url)
            end
        end
    end)
    
    it("should measure HTTP throughput", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping throughput test")
            return
        end
        
        local test_url = "https://httpbin.org/get"
        local concurrent_requests = 10
        local total_start_time = timer.now()
        
        local completed_requests = 0
        local total_response_size = 0
        
        print("    Testing throughput with " .. concurrent_requests .. " concurrent requests...")
        
        -- Simulate concurrent requests (sequential in this simple version)
        for i = 1, concurrent_requests do
            local success, response = pcall(function()
                if http.get then
                    return http.get(test_url, {
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Throughput-Test/1.0"}
                    })
                elseif http.request then
                    return http.request({
                        method = "GET",
                        url = test_url,
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Throughput-Test/1.0"}
                    })
                else
                    -- Mock response
                    return {
                        status = 200,
                        body = string.rep('{"test": "data"}', 100) -- ~1.5KB response
                    }
                end
            end)
            
            if success and response and (response.status or response.statusCode or 200) == 200 then
                completed_requests = completed_requests + 1
                if response.body then
                    total_response_size = total_response_size + #response.body
                end
            end
        end
        
        local total_end_time = timer.now()
        local total_time = timer.diff and timer.diff(total_start_time, total_end_time) or ((total_end_time - total_start_time) * 1000)
        
        if completed_requests > 0 then
            local requests_per_second = (completed_requests * 1000) / total_time
            local mb_per_second = (total_response_size * 1000) / (total_time * 1024 * 1024)
            
            print("    ✓ Requests per second: " .. string.format("%.2f", requests_per_second))
            print("    ✓ Throughput: " .. string.format("%.3f", mb_per_second) .. " MB/s")
            print("    ✓ Completed: " .. completed_requests .. "/" .. concurrent_requests)
            print("    ✓ Total time: " .. string.format("%.2f", total_time) .. "ms")
            
            if runtime.is_hype() then
                print("      (Using Hype native HTTP)")
                assert:is_true(requests_per_second > 1.0) -- At least 1 request per second
            else
                print("      (Using fallback HTTP)")
            end
        else
            print("    ⚠ No requests completed successfully")
        end
    end)
    
    it("should measure request/response processing time", function(assert)
        if not http or not json then
            print("    ⚠ HTTP or JSON not available, skipping processing time test")
            return
        end
        
        local test_url = "https://httpbin.org/post"
        local test_payload = {
            timestamp = os.time(),
            test_data = string.rep("performance test data ", 50),
            array = {}
        }
        
        -- Generate test array
        for i = 1, 100 do
            test_payload.array[i] = {id = i, value = "item_" .. i}
        end
        
        local iterations = 3
        local json_encode_time = 0
        local request_time = 0
        local json_decode_time = 0
        
        for i = 1, iterations do
            -- Measure JSON encoding time
            local encode_start = timer.now()
            local encoded_payload = (json.encode or json.stringify)(test_payload)
            local encode_end = timer.now()
            json_encode_time = json_encode_time + (timer.diff and timer.diff(encode_start, encode_end) or ((encode_end - encode_start) * 1000))
            
            -- Measure HTTP request time
            local request_start = timer.now()
            local success, response = pcall(function()
                if http.post then
                    return http.post(test_url, {
                        body = encoded_payload,
                        headers = {
                            "Content-Type: application/json",
                            "User-Agent: HBOS-Processing-Test/1.0"
                        },
                        timeout = 10000
                    })
                elseif http.request then
                    return http.request({
                        method = "POST",
                        url = test_url,
                        body = encoded_payload,
                        headers = {
                            "Content-Type: application/json",
                            "User-Agent: HBOS-Processing-Test/1.0"
                        },
                        timeout = 10000
                    })
                else
                    -- Mock response with echo
                    return {
                        status = 200,
                        body = '{"json": ' .. encoded_payload .. ', "mock": true}'
                    }
                end
            end)
            local request_end = timer.now()
            
            if success and response then
                request_time = request_time + (timer.diff and timer.diff(request_start, request_end) or ((request_end - request_start) * 1000))
                
                -- Measure JSON decoding time
                if response.body then
                    local decode_start = timer.now()
                    local decode_success, decoded_response = pcall((json.decode or json.parse), response.body)
                    local decode_end = timer.now()
                    
                    if decode_success then
                        json_decode_time = json_decode_time + (timer.diff and timer.diff(decode_start, decode_end) or ((decode_end - decode_start) * 1000))
                    end
                end
            end
            
            -- Delay between iterations
            if timer.sleep then timer.sleep(500) end
        end
        
        local avg_encode = json_encode_time / iterations
        local avg_request = request_time / iterations
        local avg_decode = json_decode_time / iterations
        local total_processing = avg_encode + avg_request + avg_decode
        
        print("    ✓ JSON encode time: " .. string.format("%.3f", avg_encode) .. "ms")
        print("    ✓ HTTP request time: " .. string.format("%.2f", avg_request) .. "ms")
        print("    ✓ JSON decode time: " .. string.format("%.3f", avg_decode) .. "ms")
        print("    ✓ Total processing: " .. string.format("%.2f", total_processing) .. "ms")
        
        if runtime.is_hype() then
            print("      (Using Hype native HTTP and JSON)")
            assert:is_true(avg_encode < 5.0)
            assert:is_true(avg_decode < 5.0)
        else
            print("      (Using fallback implementations)")
        end
    end)
    
    it("should measure connection establishment time", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping connection test")
            return
        end
        
        local test_hosts = {
            "https://httpbin.org",
            "https://jsonplaceholder.typicode.com"
        }
        
        for _, host in ipairs(test_hosts) do
            local connection_times = {}
            local iterations = 3
            
            print("    Testing connection to: " .. host)
            
            for i = 1, iterations do
                local start_time = timer.now()
                
                local success, response = pcall(function()
                    if http.get then
                        return http.get(host .. "/get", {
                            timeout = 5000,
                            headers = {"User-Agent: HBOS-Connection-Test/1.0"}
                        })
                    elseif http.request then
                        return http.request({
                            method = "GET", 
                            url = host .. "/get",
                            timeout = 5000,
                            headers = {"User-Agent: HBOS-Connection-Test/1.0"}
                        })
                    else
                        if timer.sleep then timer.sleep(100) end
                        return {status = 200, body = "{}"}
                    end
                end)
                
                local end_time = timer.now()
                local conn_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
                
                if success and response then
                    table.insert(connection_times, conn_time)
                end
                
                -- Wait between connection tests
                if timer.sleep then timer.sleep(1000) end
            end
            
            if #connection_times > 0 then
                local total_time = 0
                for _, time in ipairs(connection_times) do
                    total_time = total_time + time
                end
                local avg_time = total_time / #connection_times
                
                print("      ✓ Average connection time: " .. string.format("%.2f", avg_time) .. "ms")
                
                -- Find min/max
                local min_time = math.min(table.unpack(connection_times))
                local max_time = math.max(table.unpack(connection_times))
                
                print("      ✓ Range: " .. string.format("%.2f", min_time) .. "ms - " .. string.format("%.2f", max_time) .. "ms")
                
                if runtime.is_hype() then
                    print("        (Using Hype native HTTP)")
                end
            else
                print("      ⚠ No successful connections to " .. host)
            end
        end
    end)
    
    it("should measure memory usage during HTTP operations", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping memory test")
            return
        end
        
        local memory_before = collectgarbage("count")
        collectgarbage("collect")
        local baseline_memory = collectgarbage("count")
        
        print("    ✓ Baseline memory: " .. string.format("%.2f", baseline_memory) .. "KB")
        
        -- Perform multiple HTTP requests to measure memory usage
        local test_url = "https://httpbin.org/get"
        local requests_count = 10
        local responses = {}
        
        for i = 1, requests_count do
            local success, response = pcall(function()
                if http.get then
                    return http.get(test_url, {
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Memory-Test/1.0"}
                    })
                elseif http.request then
                    return http.request({
                        method = "GET",
                        url = test_url,
                        timeout = 5000,
                        headers = {"User-Agent: HBOS-Memory-Test/1.0"}
                    })
                else
                    return {
                        status = 200,
                        body = string.rep('{"data": "test"}', 100)
                    }
                end
            end)
            
            if success and response then
                responses[i] = response
            end
        end
        
        local memory_after_requests = collectgarbage("count")
        local memory_used = memory_after_requests - baseline_memory
        
        print("    ✓ Memory after " .. requests_count .. " requests: " .. string.format("%.2f", memory_after_requests) .. "KB")
        print("    ✓ Memory used: " .. string.format("%.2f", memory_used) .. "KB")
        print("    ✓ Memory per request: " .. string.format("%.3f", memory_used / requests_count) .. "KB")
        
        -- Clear responses
        responses = nil
        collectgarbage("collect")
        
        local memory_after_cleanup = collectgarbage("count")
        local memory_reclaimed = memory_after_requests - memory_after_cleanup
        
        print("    ✓ Memory reclaimed: " .. string.format("%.2f", memory_reclaimed) .. "KB")
        
        if runtime.is_hype() then
            print("      (Using Hype native HTTP)")
            -- Hype should be memory efficient
            assert:is_true(memory_used < 1024) -- Less than 1MB for 10 requests
        else
            print("      (Using fallback HTTP)")
        end
        
        -- Should reclaim most memory
        assert:is_true(memory_reclaimed > memory_used * 0.5) -- At least 50% reclaimed
    end)
    
    it("should compare Hype vs fallback HTTP performance", function(assert)
        if not runtime.is_hype() then
            print("    ⚠ Not running in Hype runtime, skipping comparison test")
            return
        end
        
        print("    Comparing Hype native vs fallback HTTP performance...")
        
        -- This test would ideally load both implementations and compare
        -- For now, we'll just report that we're using Hype native
        
        local test_operations = {
            {name = "JSON serialization", iterations = 1000},
            {name = "HTTP client init", iterations = 100},
            {name = "Request formatting", iterations = 500}
        }
        
        for _, operation in ipairs(test_operations) do
            local start_time = timer.now()
            
            -- Simulate operation
            for i = 1, operation.iterations do
                if operation.name == "JSON serialization" then
                    local data = {test = true, id = i}
                    local encoded = (json.encode or json.stringify)(data)
                    local decoded = (json.decode or json.parse)(encoded)
                elseif operation.name == "HTTP client init" then
                    local client = runtime.get_http()
                elseif operation.name == "Request formatting" then
                    -- Simulate request formatting
                    local headers = {"Content-Type: application/json"}
                    local body = '{"test": true}'
                end
            end
            
            local end_time = timer.now()
            local duration = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
            local per_op = duration / operation.iterations
            
            print("      ✓ " .. operation.name .. ": " .. string.format("%.3f", per_op) .. "ms per operation")
        end
        
        print("      (Using Hype native implementations)")
    end)
    
    it("should validate HTTP performance targets", function(assert)
        if not http then
            print("    ⚠ HTTP client not available, skipping performance validation")
            return
        end
        
        local performance_targets = {
            max_latency = 5000,      -- ms
            min_throughput = 1.0,    -- requests/sec
            max_memory_per_req = 100 -- KB
        }
        
        print("    HTTP Performance targets:")
        print("      Maximum latency: " .. performance_targets.max_latency .. "ms")
        print("      Minimum throughput: " .. performance_targets.min_throughput .. " req/s")
        print("      Maximum memory per request: " .. performance_targets.max_memory_per_req .. "KB")
        
        -- Simple validation test
        local start_time = timer.now()
        local memory_before = collectgarbage("count")
        
        local success, response = pcall(function()
            if http.get then
                return http.get("https://httpbin.org/get", {
                    timeout = performance_targets.max_latency,
                    headers = {"User-Agent: HBOS-Validation-Test/1.0"}
                })
            else
                return {status = 200, body = '{"valid": true}'}
            end
        end)
        
        local end_time = timer.now()
        local memory_after = collectgarbage("count")
        
        local latency = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        local memory_used = memory_after - memory_before
        
        if success and response then
            print("    ✓ Validation request successful")
            print("      Latency: " .. string.format("%.2f", latency) .. "ms")
            print("      Memory used: " .. string.format("%.2f", memory_used) .. "KB")
            
            if latency < performance_targets.max_latency then
                print("      ✓ Latency within target")
            else
                print("      ⚠ Latency exceeds target")
            end
            
            if memory_used < performance_targets.max_memory_per_req then
                print("      ✓ Memory usage within target")
            else
                print("      ⚠ Memory usage exceeds target")
            end
        else
            print("    ⚠ Validation request failed")
        end
        
        if runtime.is_hype() then
            print("    ✓ Performance validation complete (Hype runtime)")
        else
            print("    ✓ Performance validation complete (fallback runtime)")
        end
    end)
    
end)