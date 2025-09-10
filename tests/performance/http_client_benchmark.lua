--[[
Performance Tests for HTTP Client
Benchmarks and performance validation for HTTP operations
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local http_client = require('src.hyperbeam.http.client')

local suite = TestFramework.suite("HTTP Client Performance")

describe("HTTP Request Performance", function()
    local mock_http, client
    
    setup(function()
        mock_http = mock.mock_http_client()
        client = mock_http.new({
            timeout = 5000,
            max_retries = 1  -- Reduce retries for performance testing
        })
        
        -- Set up fast mock responses
        mock_http.set_response("/.*", {
            status = 200,
            body = '{"success": true, "data": "benchmark response"}',
            headers = {"Content-Type: application/json"}
        })
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should handle single requests efficiently", function()
        local benchmark_result = test.benchmark("Single HTTP GET", function()
            client:get("https://example.com/test")
        end, 100)
        
        assert.less_than(benchmark_result.avg_time, 0.001)  -- < 1ms average
        assert.less_than(benchmark_result.max_time, 0.005)  -- < 5ms max
        
        print(string.format("Single request - Avg: %.3fms, Max: %.3fms", 
            benchmark_result.avg_time * 1000,
            benchmark_result.max_time * 1000))
    end)
    
    it("should handle concurrent requests efficiently", function()
        local start_time = os.clock()
        local responses = {}
        
        -- Simulate concurrent requests
        for i = 1, 10 do
            local response = client:get("https://example.com/concurrent/" .. i)
            table.insert(responses, response)
        end
        
        local total_time = os.clock() - start_time
        
        assert.equal(#responses, 10)
        assert.less_than(total_time, 0.1)  -- All requests within 100ms
        
        print(string.format("10 concurrent requests completed in %.3fms", 
            total_time * 1000))
    end)
    
    it("should handle large response bodies efficiently", function()
        -- Mock large response
        local large_body = string.rep('{"data": "large response body"}\n', 1000)
        mock_http.set_response("/large", {
            status = 200,
            body = large_body,
            headers = {"Content-Type: application/json"}
        })
        
        local benchmark_result = test.benchmark("Large response", function()
            local response = client:get("https://example.com/large")
            assert.greater_than(#response.body, 10000)  -- Verify large body
        end, 50)
        
        assert.less_than(benchmark_result.avg_time, 0.01)  -- < 10ms average
        
        print(string.format("Large response (%.1fKB) - Avg: %.3fms", 
            #large_body / 1024,
            benchmark_result.avg_time * 1000))
    end)
    
    it("should handle JSON parsing efficiently", function()
        local complex_json = require('utils.json').encode({
            processes = {},
            metadata = {
                timestamp = os.time(),
                version = "1.0.0"
            }
        })
        
        -- Fill with test data
        for i = 1, 100 do
            table.insert(complex_json.processes, {
                id = "process_" .. i,
                type = "aos",
                version = "1.0." .. i,
                active = i % 2 == 0
            })
        end
        
        mock_http.set_response("/json", {
            status = 200,
            body = require('utils.json').encode(complex_json),
            headers = {"Content-Type: application/json"}
        })
        
        local benchmark_result = test.benchmark("JSON parsing", function()
            local response = client:get("https://example.com/json")
            local parsed = http_client.parse_json_response(response)
            assert.equal(#parsed.processes, 100)
        end, 100)
        
        assert.less_than(benchmark_result.avg_time, 0.005)  -- < 5ms average
        
        print(string.format("JSON parsing - Avg: %.3fms", 
            benchmark_result.avg_time * 1000))
    end)
end)

describe("Connection Pool Performance", function()
    it("should reuse connections efficiently", function()
        local pool = http_client.create_connection_pool({
            max_connections = 5,
            max_idle_time = 30
        })
        
        local benchmark_result = test.benchmark("Connection reuse", function()
            local conn = pool:get_connection("example.com", 443)
            pool:release_connection(conn)
        end, 1000)
        
        assert.less_than(benchmark_result.avg_time, 0.0001)  -- < 0.1ms average
        
        print(string.format("Connection pool - Avg: %.4fms", 
            benchmark_result.avg_time * 1000))
    end)
    
    it("should handle connection pool contention", function()
        local pool = http_client.create_connection_pool({
            max_connections = 2  -- Limited pool
        })
        
        local start_time = os.clock()
        local connections = {}
        
        -- Get all available connections
        for i = 1, 2 do
            local conn = pool:get_connection("example.com", 443)
            table.insert(connections, conn)
        end
        
        -- Try to get third connection (should handle gracefully)
        local success = pcall(function()
            pool:get_connection("example.com", 443)
        end)
        
        local contention_time = os.clock() - start_time
        
        -- Release connections
        for _, conn in ipairs(connections) do
            pool:release_connection(conn)
        end
        
        assert.less_than(contention_time, 0.01)  -- < 10ms to handle contention
        
        print(string.format("Pool contention handled in %.3fms", 
            contention_time * 1000))
    end)
end)

describe("Retry Logic Performance", function()
    local retry_count
    
    setup(function()
        retry_count = 0
    end)
    
    it("should implement efficient retry backoff", function()
        local failing_client = {
            request = function(self, method, url, options)
                retry_count = retry_count + 1
                if retry_count < 3 then
                    return {status_code = 500, success = false}
                else
                    return {status_code = 200, success = true}
                end
            end
        }
        
        local start_time = os.clock()
        
        local response = http_client.with_retry(failing_client, function()
            return failing_client:request("GET", "https://example.com/retry")
        end, {
            max_retries = 3,
            initial_delay = 0.001,  -- 1ms
            backoff_multiplier = 2
        })
        
        local total_time = os.clock() - start_time
        
        assert.is_true(response.success)
        assert.equal(retry_count, 3)
        
        -- Should complete within reasonable time despite retries
        assert.less_than(total_time, 0.1)  -- < 100ms total
        
        print(string.format("Retry logic - Total time: %.3fms, Attempts: %d", 
            total_time * 1000, retry_count))
    end)
    
    it("should fail fast when appropriate", function()
        retry_count = 0
        
        local always_failing = {
            request = function()
                retry_count = retry_count + 1
                return {status_code = 400, success = false}  -- Client error, don't retry
            end
        }
        
        local start_time = os.clock()
        
        local response = http_client.with_retry(always_failing, function()
            return always_failing:request("GET", "https://example.com/bad-request")
        end, {max_retries = 3})
        
        local fail_fast_time = os.clock() - start_time
        
        assert.is_false(response.success)
        assert.equal(retry_count, 1)  -- Should not retry 4xx errors
        assert.less_than(fail_fast_time, 0.01)  -- < 10ms to fail fast
        
        print(string.format("Fail fast - Time: %.3fms", 
            fail_fast_time * 1000))
    end)
end)

describe("Memory Usage Performance", function()
    it("should maintain stable memory usage", function()
        local initial_memory = test.memory_usage()
        
        -- Perform many HTTP operations
        local mock_http = mock.mock_http_client()
        local client = mock_http.new()
        
        for i = 1, 1000 do
            client:get("https://example.com/memory-test/" .. i)
        end
        
        -- Force garbage collection
        collectgarbage("collect")
        local final_memory = test.memory_usage()
        
        local memory_increase = final_memory - initial_memory
        
        -- Memory increase should be reasonable
        assert.less_than(memory_increase, 1000)  -- < 1MB increase
        
        print(string.format("Memory usage - Initial: %.1fKB, Final: %.1fKB, Increase: %.1fKB", 
            initial_memory, final_memory, memory_increase))
        
        mock.restore_all()
    end)
    
    it("should clean up resources properly", function()
        local initial_memory = test.memory_usage()
        
        -- Create and destroy many clients
        for i = 1, 100 do
            local client = http_client.new({timeout = 1000})
            -- Use client briefly
            pcall(function() client:get("https://example.com/cleanup") end)
            -- Client should be garbage collected when out of scope
        end
        
        collectgarbage("collect")
        local final_memory = test.memory_usage()
        
        local memory_increase = final_memory - initial_memory
        
        -- Should not accumulate significant memory
        assert.less_than(memory_increase, 500)  # < 500KB increase
        
        print(string.format("Resource cleanup - Memory increase: %.1fKB", 
            memory_increase))
    end)
end)

describe("AO Process Communication Performance", function()
    local mock_http, client
    
    setup(function()
        mock_http = mock.mock_http_client()
        client = mock_http.new()
        
        mock_http.set_response("/process/.*", {
            status = 200,
            body = '{"message_id": "msg_benchmark", "result": "success"}',
            headers = {"Content-Type: application/json"}
        })
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should send AO messages efficiently", function()
        local benchmark_result = test.benchmark("AO message send", function()
            http_client.send_ao_message(
                client,
                "https://hyperbeam.example.com",
                "process_123",
                {
                    action = "eval",
                    data = "return math.random()"
                }
            )
        end, 100)
        
        assert.less_than(benchmark_result.avg_time, 0.002)  -- < 2ms average
        
        print(string.format("AO message send - Avg: %.3fms", 
            benchmark_result.avg_time * 1000))
    end)
    
    it("should handle message bursts efficiently", function()
        local start_time = os.clock()
        
        -- Send burst of messages
        for i = 1, 50 do
            http_client.send_ao_message(
                client,
                "https://hyperbeam.example.com",
                "process_123",
                {
                    action = "eval",
                    data = "return " .. i
                }
            )
        end
        
        local burst_time = os.clock() - start_time
        
        assert.less_than(burst_time, 0.5)  -- < 500ms for 50 messages
        
        print(string.format("50 message burst - Total: %.3fms (%.3fms per message)", 
            burst_time * 1000, 
            (burst_time * 1000) / 50))
    end)
end)

describe("Performance Thresholds", function()
    it("should meet response time requirements", function()
        local mock_http = mock.mock_http_client()
        local client = mock_http.new()
        
        -- Test critical path operations
        local operations = {
            {name = "GET request", threshold = 5}, -- 5ms
            {name = "POST with JSON", threshold = 8}, -- 8ms
            {name = "Process discovery", threshold = 10} -- 10ms
        }
        
        for _, op in ipairs(operations) do
            local benchmark = test.benchmark(op.name, function()
                if op.name == "GET request" then
                    client:get("https://example.com/benchmark")
                elseif op.name == "POST with JSON" then
                    client:post("https://example.com/benchmark", {
                        body = '{"test": "data"}',
                        headers = {"Content-Type: application/json"}
                    })
                else
                    http_client.discover_processes(client, "https://example.com")
                end
            end, 50)
            
            local avg_ms = benchmark.avg_time * 1000
            
            print(string.format("%s - Avg: %.3fms (threshold: %dms)", 
                op.name, avg_ms, op.threshold))
            
            assert.less_than(avg_ms, op.threshold, 
                string.format("%s exceeds performance threshold", op.name))
        end
        
        mock.restore_all()
    end)
end)

return suite