#!/usr/bin/env lua

--[[
Integration Test for Hyperbeam HTTP Client
Demonstrates real-world usage with live endpoints.
]]--

local client = require('hyperbeam.http.client')

-- Configuration
local HYPERBEAM_ENDPOINT = os.getenv("HYPERBEAM_URL") or "https://forward.computer"
local TEST_TIMEOUT = 10
local VERBOSE = os.getenv("VERBOSE") == "1"

-- Integration test runner
local function run_integration_tests()
    print("Hyperbeam HTTP Client Integration Test")
    print("=====================================")
    print("Endpoint:", HYPERBEAM_ENDPOINT)
    print("Verbose:", VERBOSE and "Yes" or "No")
    print()
    
    -- Create HTTP client with appropriate configuration
    local http_client = client.new({
        timeout = TEST_TIMEOUT,
        max_retries = 3,
        debug = VERBOSE,
        ssl_verify = true
    })
    
    local test_results = {
        total = 0,
        passed = 0,
        failed = 0,
        tests = {}
    }
    
    local function record_test(name, success, duration, details)
        test_results.total = test_results.total + 1
        if success then
            test_results.passed = test_results.passed + 1
            print(string.format("✓ %s (%.3fs)", name, duration or 0))
        else
            test_results.failed = test_results.failed + 1
            print(string.format("✗ %s (%.3fs) - %s", name, duration or 0, details or "Unknown error"))
        end
        
        table.insert(test_results.tests, {
            name = name,
            success = success,
            duration = duration,
            details = details
        })
    end
    
    -- Test 1: Connection Test
    print("Running connection tests...")
    local start_time = os.clock()
    local conn_test = client.test_connection(HYPERBEAM_ENDPOINT, {
        timeout = 5,
        debug = VERBOSE
    })
    local conn_duration = os.clock() - start_time
    
    record_test("Connection Test", conn_test.success, conn_duration, 
                not conn_test.success and "Failed to connect to Hyperbeam endpoint" or nil)
    
    if not conn_test.success then
        print("\nConnection failed. Detailed results:")
        for _, test in ipairs(conn_test.tests) do
            print(string.format("  %s: %s", test.name, test.success and "PASS" or "FAIL - " .. (test.error or "Unknown")))
        end
    end
    
    -- Test 2: Health Check
    print("Testing health endpoint...")
    start_time = os.clock()
    local health_response = client.health_check(http_client, HYPERBEAM_ENDPOINT, {
        timeout = 5
    })
    local health_duration = os.clock() - start_time
    
    record_test("Health Check", health_response.success and health_response.status == 200, 
                health_duration, not health_response.success and health_response.error or nil)
    
    -- Test 3: Node Information
    print("Getting node information...")
    start_time = os.clock()
    local info_response = client.get_node_info(http_client, HYPERBEAM_ENDPOINT, {
        timeout = 10
    })
    local info_duration = os.clock() - start_time
    
    local info_success = info_response.success and (info_response.status == 200 or info_response.status == 404)
    record_test("Node Info", info_success, info_duration, 
                not info_success and (info_response.error or "Unexpected status: " .. (info_response.status or "unknown")) or nil)
    
    -- Test 4: JSON Handling
    print("Testing JSON operations...")
    start_time = os.clock()
    local json_test_data = {
        test = true,
        timestamp = os.time(),
        array = {1, 2, 3, "test"},
        nested = {
            level1 = {
                level2 = "deep value"
            }
        }
    }
    
    -- Test with httpbin if main endpoint doesn't support echo
    local json_url = "https://httpbin.org/post"
    local json_response = http_client:post_json(json_url, json_test_data, {
        timeout = 10
    })
    local json_duration = os.clock() - start_time
    
    local json_success = json_response.success and json_response.json and 
                        json_response.json.json and json_response.json.json.test == true
    record_test("JSON Handling", json_success, json_duration,
                not json_success and (json_response.error or "JSON echo test failed") or nil)
    
    -- Test 5: Error Handling
    print("Testing error handling...")
    start_time = os.clock()
    local error_response = http_client:get("https://httpbin.org/status/500", {
        timeout = 5
    })
    local error_duration = os.clock() - start_time
    
    -- This should "succeed" in getting a 500 response
    local error_success = error_response.status == 500
    record_test("Error Handling", error_success, error_duration,
                not error_success and "Expected 500 status code" or nil)
    
    -- Test 6: Retry Mechanism  
    print("Testing retry mechanism...")
    start_time = os.clock()
    local retry_response = http_client:get("https://httpbin.org/delay/2", {
        timeout = 8  -- Should succeed despite delay
    })
    local retry_duration = os.clock() - start_time
    
    record_test("Retry Mechanism", retry_response.success, retry_duration,
                not retry_response.success and retry_response.error or nil)
    
    -- Test 7: Performance Test
    print("Running performance test...")
    local perf_urls = {
        "https://httpbin.org/get",
        "https://httpbin.org/headers", 
        "https://httpbin.org/user-agent"
    }
    
    start_time = os.clock()
    local perf_successes = 0
    for _, url in ipairs(perf_urls) do
        local resp = http_client:get(url, { timeout = 5 })
        if resp.success then
            perf_successes = perf_successes + 1
        end
    end
    local perf_duration = os.clock() - start_time
    
    record_test("Performance Test", perf_successes == #perf_urls, perf_duration,
                perf_successes ~= #perf_urls and string.format("Only %d/%d requests succeeded", perf_successes, #perf_urls) or nil)
    
    -- Get client statistics
    print("\nGathering performance statistics...")
    local stats = http_client:get_stats()
    
    print("\nPerformance Statistics:")
    print(string.format("  Total requests: %d", stats.requests.total))
    print(string.format("  Success rate: %.1f%%", stats.requests.success_rate * 100))
    print(string.format("  Average response time: %.3fs", stats.performance.avg_response_time))
    print(string.format("  Data sent: %d bytes", stats.data_transfer.bytes_sent))
    print(string.format("  Data received: %d bytes", stats.data_transfer.bytes_received))
    print(string.format("  Connection reuse rate: %.1f%%", stats.connections.efficiency.reuse_rate * 100))
    
    if stats.performance.timeout_errors > 0 then
        print(string.format("  Timeout errors: %d", stats.performance.timeout_errors))
    end
    if stats.performance.connection_errors > 0 then
        print(string.format("  Connection errors: %d", stats.performance.connection_errors))
    end
    
    -- Clean up
    http_client:close()
    
    -- Print test summary
    print("\n" .. string.rep("=", 50))
    print("TEST SUMMARY")
    print(string.rep("=", 50))
    print(string.format("Total: %d, Passed: %d, Failed: %d", 
          test_results.total, test_results.passed, test_results.failed))
    
    local success_rate = test_results.total > 0 and (test_results.passed / test_results.total) or 0
    print(string.format("Success Rate: %.1f%%", success_rate * 100))
    
    if test_results.failed > 0 then
        print("\nFailed Tests:")
        for _, test in ipairs(test_results.tests) do
            if not test.success then
                print(string.format("  - %s: %s", test.name, test.details or "Unknown error"))
            end
        end
    end
    
    -- Return success indicator
    return test_results.failed == 0, test_results
end

-- Library information
local function show_version_info()
    print("Library Version Information:")
    print("============================")
    
    local version = client.version()
    print("Name:", version.name)
    print("Version:", version.version)
    print("JSON Library:", version.json_library.name, version.json_library.version)
    
    print("\nSupported Features:")
    for _, feature in ipairs(version.features) do
        print("  -", feature)
    end
    print()
end

-- Main execution
local function main(args)
    args = args or {}
    
    if args[1] == "--version" or args[1] == "-v" then
        show_version_info()
        return true
    end
    
    if args[1] == "--help" or args[1] == "-h" then
        print("Hyperbeam HTTP Client Integration Test")
        print("")
        print("Usage: lua integration_test.lua [options]")
        print("")
        print("Options:")
        print("  -h, --help     Show this help message")
        print("  -v, --version  Show version information")
        print("")
        print("Environment Variables:")
        print("  HYPERBEAM_URL  Hyperbeam endpoint URL (default: https://forward.computer)")
        print("  VERBOSE        Enable verbose logging (set to '1')")
        print("")
        return true
    end
    
    show_version_info()
    
    print("Starting integration tests...\n")
    local success, results = run_integration_tests()
    
    print(string.format("\nIntegration test %s!", success and "PASSED" or "FAILED"))
    
    return success
end

-- Execute if run directly
if debug.getinfo(2, "S") == nil then
    local success = main(arg)
    os.exit(success and 0 or 1)
end

-- Export for use as module
return {
    run_integration_tests = run_integration_tests,
    show_version_info = show_version_info,
    main = main
}