--[[
Basic HTTP Client Usage Examples
Demonstrates common patterns for Hyperbeam node communication.
]]--

local client = require('hyperbeam.http.client')

-- Example 1: Basic client setup
local function example_basic_client()
    print("=== Basic Client Setup ===")
    
    -- Create client with default configuration
    local http_client = client.new()
    
    -- Or create with custom configuration
    local custom_client = client.new({
        timeout = 20,
        max_retries = 3,
        debug = true
    })
    
    print("Clients created successfully")
    
    -- Remember to close clients when done
    http_client:close()
    custom_client:close()
end

-- Example 2: Simple GET request
local function example_get_request()
    print("=== GET Request Example ===")
    
    local http_client = client.new()
    
    local response = http_client:get("https://httpbin.org/get", {
        timeout = 10
    })
    
    if response.success then
        print("Status:", response.status)
        print("Response time:", response.response_time, "seconds")
        if response.json then
            print("JSON data received")
        end
    else
        print("Request failed:", response.error)
    end
    
    http_client:close()
end

-- Example 3: POST JSON request
local function example_post_json()
    print("=== POST JSON Example ===")
    
    local http_client = client.new()
    
    local data = {
        name = "HBOS Test",
        version = "1.0",
        timestamp = os.time()
    }
    
    local response = http_client:post_json("https://httpbin.org/post", data, {
        timeout = 15
    })
    
    if response.success then
        print("Status:", response.status)
        print("Data sent successfully")
        
        -- Parse the echoed data
        if response.json and response.json.json then
            print("Echoed name:", response.json.json.name)
        end
    else
        print("Request failed:", response.error)
    end
    
    http_client:close()
end

-- Example 4: Hyperbeam node communication
local function example_hyperbeam_communication()
    print("=== Hyperbeam Communication Example ===")
    
    local http_client = client.new({
        debug = true
    })
    
    local endpoint = "https://forward.computer"
    
    -- Test connection
    print("Testing connection to:", endpoint)
    local test_result = client.test_connection(endpoint)
    
    if test_result.success then
        print("Connection test passed!")
        
        -- Get node information
        local node_info = client.get_node_info(http_client, endpoint)
        if node_info.success then
            print("Node info retrieved successfully")
        end
        
    else
        print("Connection test failed")
        for _, test in ipairs(test_result.tests) do
            if not test.success then
                print("Failed:", test.name, "-", test.error)
            end
        end
    end
    
    http_client:close()
end

-- Example 5: AO process interaction
local function example_ao_process()
    print("=== AO Process Example ===")
    
    local http_client = client.new()
    local endpoint = "https://forward.computer"
    local process_id = "your-process-id-here"
    
    -- Send Lua expression for evaluation
    local expression = "return 'Hello from AO process!'"
    
    local response = client.eval_lua(http_client, endpoint, process_id, expression, {
        timeout = 20,
        auth = client.create_auth_bearer("your-token-here")
    })
    
    if response.success then
        local result = client.parse_ao_response(response)
        if result.success then
            print("AO Response:", result.data)
        else
            print("Failed to parse AO response:", result.error)
        end
    else
        print("AO request failed:", response.error)
    end
    
    http_client:close()
end

-- Example 6: Batch requests
local function example_batch_requests()
    print("=== Batch Requests Example ===")
    
    local http_client = client.new()
    
    local requests = {
        {
            method = "GET",
            url = "https://httpbin.org/get",
            options = { timeout = 5 }
        },
        {
            method = "POST",
            url = "https://httpbin.org/post",
            json = { test = "batch request" },
            options = { timeout = 5 }
        }
    }
    
    local results = client.batch_requests(http_client, requests)
    
    for i, result in ipairs(results) do
        print(string.format("Request %d: %s (%.3fs)", 
              i, 
              result.success and "Success" or "Failed", 
              result.batch_time))
    end
    
    http_client:close()
end

-- Example 7: Error handling and retry
local function example_error_handling()
    print("=== Error Handling Example ===")
    
    local http_client = client.new({
        max_retries = 3,
        debug = true
    })
    
    -- This will fail and demonstrate retry logic
    local response = http_client:get("https://httpbin.org/status/500", {
        timeout = 5
    })
    
    print("Response status:", response.status)
    print("Success:", response.success)
    if response.error then
        print("Error:", response.error)
    end
    
    -- Get client statistics
    local stats = http_client:get_stats()
    print("\nClient Statistics:")
    print("Total requests:", stats.requests.total)
    print("Failed requests:", stats.requests.failed)
    print("Success rate:", string.format("%.2f%%", stats.requests.success_rate * 100))
    print("Average response time:", string.format("%.3fs", stats.performance.avg_response_time))
    
    http_client:close()
end

-- Example 8: Performance monitoring
local function example_performance_monitoring()
    print("=== Performance Monitoring Example ===")
    
    local http_client = client.new()
    
    -- Perform several requests
    local urls = {
        "https://httpbin.org/get",
        "https://httpbin.org/headers",
        "https://httpbin.org/user-agent"
    }
    
    for _, url in ipairs(urls) do
        local response = http_client:get(url, { timeout = 10 })
        print(string.format("Request to %s: %s (%.3fs)", 
              url, 
              response.success and "OK" or "FAILED",
              response.response_time or 0))
    end
    
    -- Get comprehensive statistics
    local stats = http_client:get_stats()
    
    print("\n=== Performance Summary ===")
    print("Requests sent:", stats.requests.total)
    print("Success rate:", string.format("%.1f%%", stats.requests.success_rate * 100))
    print("Data sent:", stats.data_transfer.bytes_sent, "bytes")
    print("Data received:", stats.data_transfer.bytes_received, "bytes")
    print("Average response time:", string.format("%.3fs", stats.performance.avg_response_time))
    print("Connection pool efficiency:", string.format("%.1f%%", stats.connections.efficiency.reuse_rate * 100))
    
    http_client:close()
end

-- Run all examples
local function run_all_examples()
    local examples = {
        { name = "Basic Client", func = example_basic_client },
        { name = "GET Request", func = example_get_request },
        { name = "POST JSON", func = example_post_json },
        { name = "Hyperbeam Communication", func = example_hyperbeam_communication },
        { name = "AO Process", func = example_ao_process },
        { name = "Batch Requests", func = example_batch_requests },
        { name = "Error Handling", func = example_error_handling },
        { name = "Performance Monitoring", func = example_performance_monitoring }
    }
    
    for _, example in ipairs(examples) do
        print("\n" .. string.rep("=", 60))
        print("Running example:", example.name)
        print(string.rep("=", 60))
        
        local success, error_msg = pcall(example.func)
        if not success then
            print("Example failed:", error_msg)
        end
        
        -- Brief pause between examples
        os.execute("sleep 1")
    end
end

-- Export examples
return {
    basic_client = example_basic_client,
    get_request = example_get_request,
    post_json = example_post_json,
    hyperbeam_communication = example_hyperbeam_communication,
    ao_process = example_ao_process,
    batch_requests = example_batch_requests,
    error_handling = example_error_handling,
    performance_monitoring = example_performance_monitoring,
    run_all = run_all_examples
}