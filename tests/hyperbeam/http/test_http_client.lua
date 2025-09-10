--[[
HTTP Client Test Suite
Comprehensive tests for the Hyperbeam HTTP client modules.
]]--

local client = require('hyperbeam.http.client')
local json_handler = require('hyperbeam.http.modules.json_handler')
local retry = require('hyperbeam.http.modules.retry')
local connection_pool = require('hyperbeam.http.modules.connection_pool')
local request_builder = require('hyperbeam.http.modules.request_builder')
local response_parser = require('hyperbeam.http.modules.response_parser')

-- Simple test framework
local test = {}
local test_results = {
    total = 0,
    passed = 0,
    failed = 0,
    failures = {}
}

function test.assert(condition, message)
    test_results.total = test_results.total + 1
    if condition then
        test_results.passed = test_results.passed + 1
        print("✓ " .. (message or "Assertion passed"))
    else
        test_results.failed = test_results.failed + 1
        local failure = message or "Assertion failed"
        table.insert(test_results.failures, failure)
        print("✗ " .. failure)
    end
end

function test.assert_equals(actual, expected, message)
    local condition = actual == expected
    local full_message = message or string.format("Expected %s, got %s", tostring(expected), tostring(actual))
    test.assert(condition, full_message)
end

function test.assert_not_nil(value, message)
    test.assert(value ~= nil, message or "Value should not be nil")
end

function test.assert_nil(value, message)
    test.assert(value == nil, message or "Value should be nil")
end

function test.run_test(name, test_function)
    print("\n--- Running Test: " .. name .. " ---")
    local success, error_msg = pcall(test_function)
    if not success then
        test.assert(false, "Test threw error: " .. tostring(error_msg))
    end
end

function test.print_summary()
    print("\n" .. string.rep("=", 50))
    print("TEST SUMMARY")
    print(string.rep("=", 50))
    print(string.format("Total: %d, Passed: %d, Failed: %d", 
          test_results.total, test_results.passed, test_results.failed))
    
    if test_results.failed > 0 then
        print("\nFailures:")
        for i, failure in ipairs(test_results.failures) do
            print(string.format("%d. %s", i, failure))
        end
    end
    
    local success_rate = test_results.total > 0 and (test_results.passed / test_results.total) or 0
    print(string.format("\nSuccess Rate: %.1f%%", success_rate * 100))
end

-- Test JSON Handler
function test_json_handler()
    -- Test encoding
    local data = { name = "test", value = 123, array = {1, 2, 3} }
    local json_str = json_handler.encode(data)
    test.assert_not_nil(json_str, "JSON encoding should succeed")
    
    -- Test decoding
    local decoded = json_handler.decode(json_str)
    test.assert_not_nil(decoded, "JSON decoding should succeed")
    test.assert_equals(decoded.name, "test", "Decoded name should match")
    test.assert_equals(decoded.value, 123, "Decoded value should match")
    
    -- Test validation
    local valid, _ = json_handler.validate('{"test": true}')
    test.assert(valid, "Valid JSON should pass validation")
    
    local invalid, _ = json_handler.validate('{invalid json}')
    test.assert(not invalid, "Invalid JSON should fail validation")
    
    -- Test serialization check
    test.assert(json_handler.is_serializable("string"), "String should be serializable")
    test.assert(json_handler.is_serializable(123), "Number should be serializable")
    test.assert(json_handler.is_serializable({a = 1}), "Table should be serializable")
    test.assert(not json_handler.is_serializable(function() end), "Function should not be serializable")
end

-- Test Retry Handler
function test_retry_handler()
    local retry_handler = retry.new({
        max_attempts = 3,
        base_delay = 0.1,
        jitter = false
    })
    
    -- Test successful operation (no retry needed)
    local success_count = 0
    local result = retry_handler:execute(function()
        success_count = success_count + 1
        return "success"
    end)
    
    test.assert(result.success, "Successful operation should not need retry")
    test.assert_equals(result.attempts, 1, "Should only attempt once")
    test.assert_equals(success_count, 1, "Operation should be called once")
    
    -- Test operation that fails then succeeds
    local attempt_count = 0
    local result2 = retry_handler:execute(function()
        attempt_count = attempt_count + 1
        if attempt_count < 2 then
            error("Temporary failure")
        end
        return "delayed success"
    end)
    
    test.assert(result2.success, "Eventually successful operation should succeed")
    test.assert_equals(result2.attempts, 2, "Should attempt twice")
    
    -- Test operation that always fails
    local fail_count = 0
    local result3 = retry_handler:execute(function()
        fail_count = fail_count + 1
        error("Always fails")
    end)
    
    test.assert(not result3.success, "Always failing operation should fail")
    test.assert_equals(result3.attempts, 3, "Should attempt max times")
    test.assert_equals(fail_count, 3, "Should call operation max times")
end

-- Test Connection Pool
function test_connection_pool()
    local pool = connection_pool.new({
        max_connections = 5,
        max_connections_per_host = 2
    })
    
    -- Test getting connections
    local conn1, err1 = pool:get_connection("https://example.com/test")
    test.assert_not_nil(conn1, "Should get connection")
    test.assert_nil(err1, "Should not have error")
    
    local conn2, err2 = pool:get_connection("https://example.com/test")
    test.assert_not_nil(conn2, "Should get second connection")
    
    -- Test connection limit
    local conn3, err3 = pool:get_connection("https://example.com/test")
    test.assert_nil(conn3, "Should not exceed per-host limit")
    test.assert_not_nil(err3, "Should have error message")
    
    -- Test releasing connections
    pool:release_connection("https://example.com/test", conn1, true)
    
    local conn4, err4 = pool:get_connection("https://example.com/test")
    test.assert_not_nil(conn4, "Should reuse released connection")
    
    -- Test statistics
    local stats = pool:get_stats()
    test.assert(stats.total_connections >= 0, "Should have valid connection count")
    test.assert(stats.counters.created >= 0, "Should track created connections")
    
    -- Cleanup
    pool:close_all()
end

-- Test Request Builder
function test_request_builder()
    -- Test basic GET request
    local request = request_builder.build("GET", "https://example.com/test", {
        headers = { ["x-custom"] = "value" }
    })
    
    test.assert_equals(request.method, "GET", "Method should be GET")
    test.assert_equals(request.host, "example.com", "Host should be extracted")
    test.assert_equals(request.path, "/test", "Path should be extracted")
    test.assert_equals(request.port, 443, "HTTPS port should be 443")
    test.assert_not_nil(request.headers["x-custom"], "Custom headers should be included")
    
    -- Test POST with body
    local post_request = request_builder.build("POST", "https://api.example.com/", {
        body = '{"test": true}',
        headers = { ["content-type"] = "application/json" }
    })
    
    test.assert_equals(post_request.method, "POST", "Method should be POST")
    test.assert_not_nil(post_request.body, "Body should be present")
    test.assert_not_nil(post_request.headers["content-length"], "Content-Length should be set")
    
    -- Test JSON request building
    local json_request = request_builder.build_json_request("POST", "https://api.test.com/data", 
                                                           {name = "test"})
    
    test.assert_equals(json_request.headers["content-type"], "application/json", "Content-Type should be JSON")
    test.assert_not_nil(json_request.body, "JSON body should be present")
    
    -- Test form request building
    local form_request = request_builder.build_form_request("POST", "https://forms.test.com/", 
                                                           {field1 = "value1", field2 = "value2"})
    
    test.assert_equals(form_request.headers["content-type"], "application/x-www-form-urlencoded", 
                      "Content-Type should be form-encoded")
    test.assert(string.find(form_request.body, "field1=value1"), "Form data should be encoded")
    
    -- Test URL parsing
    local url_parts = request_builder._parse_url("https://user:pass@example.com:8080/path?query=1#fragment")
    test.assert_equals(url_parts.scheme, "https", "Scheme should be parsed")
    test.assert_equals(url_parts.host, "example.com", "Host should be parsed")
    test.assert_equals(url_parts.port, 8080, "Port should be parsed")
    test.assert_equals(url_parts.path, "/path", "Path should be parsed")
end

-- Test Response Parser
function test_response_parser()
    -- Test basic response parsing
    local raw_response = "HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nContent-Length: 13\r\n\r\n{\"test\": true}"
    local response = response_parser.parse(raw_response)
    
    test.assert_not_nil(response, "Response should be parsed")
    test.assert_equals(response.status, 200, "Status should be 200")
    test.assert_equals(response.headers["content-type"], "application/json", "Content-Type header should be parsed")
    test.assert_not_nil(response.json, "JSON should be parsed")
    test.assert_equals(response.json.test, true, "JSON content should be correct")
    
    -- Test error response
    local error_response = response_parser.parse("HTTP/1.1 404 Not Found\r\nContent-Length: 9\r\n\r\nNot Found")
    test.assert_equals(error_response.status, 404, "Error status should be parsed")
    test.assert_equals(error_response.body, "Not Found", "Error body should be parsed")
    
    -- Test response helpers
    test.assert(response_parser.is_success(response), "200 should be success")
    test.assert(not response_parser.is_success(error_response), "404 should not be success")
    test.assert(response_parser.is_client_error(error_response), "404 should be client error")
    
    -- Test status text
    test.assert_equals(response_parser.get_status_text(200), "OK", "Should get correct status text")
    test.assert_equals(response_parser.get_status_text(404), "Not Found", "Should get correct error text")
end

-- Test HTTP Client Integration
function test_http_client_integration()
    -- Test client creation
    local http_client = client.new({
        timeout = 10,
        max_retries = 2,
        debug = false
    })
    
    test.assert_not_nil(http_client, "HTTP client should be created")
    
    -- Test configuration templates
    local dev_client = client.new(client.CONFIG_TEMPLATES.DEVELOPMENT)
    test.assert_not_nil(dev_client, "Development client should be created")
    test.assert(dev_client.config.debug, "Development config should have debug enabled")
    
    local prod_client = client.new(client.CONFIG_TEMPLATES.PRODUCTION)
    test.assert_not_nil(prod_client, "Production client should be created")
    test.assert(not prod_client.config.debug, "Production config should have debug disabled")
    
    -- Test auth helper functions
    local bearer_auth = client.create_auth_bearer("test-token")
    test.assert_equals(bearer_auth.type, "bearer", "Bearer auth should have correct type")
    test.assert_equals(bearer_auth.token, "test-token", "Bearer auth should have correct token")
    
    local apikey_auth = client.create_auth_apikey("test-key")
    test.assert_equals(apikey_auth.type, "apikey", "API key auth should have correct type")
    test.assert_equals(apikey_auth.key, "test-key", "API key auth should have correct key")
    
    -- Test version info
    local version_info = client.version()
    test.assert_not_nil(version_info.version, "Should have version")
    test.assert_not_nil(version_info.features, "Should have features list")
    
    -- Cleanup
    http_client:close()
    dev_client:close()
    prod_client:close()
end

-- Test AO Response Parsing
function test_ao_response_parsing()
    -- Test successful AO response
    local mock_response = {
        success = true,
        status = 200,
        json = {
            result = {
                data = "Hello from AO!"
            }
        }
    }
    
    local parsed = client.parse_ao_response(mock_response)
    test.assert(parsed.success, "AO response should be parsed successfully")
    test.assert_equals(parsed.data, "Hello from AO!", "AO data should be extracted")
    
    -- Test failed response
    local failed_response = {
        success = false,
        error = "Network timeout",
        status = 0
    }
    
    local parsed_error = client.parse_ao_response(failed_response)
    test.assert(not parsed_error.success, "Failed response should not be successful")
    test.assert_equals(parsed_error.error, "Network timeout", "Error message should be preserved")
    
    -- Test response with different data structure
    local alt_response = {
        success = true,
        status = 200,
        json = {
            data = "Direct data"
        }
    }
    
    local parsed_alt = client.parse_ao_response(alt_response)
    test.assert_equals(parsed_alt.data, "Direct data", "Alternative data structure should work")
end

-- Run all tests
function run_all_tests()
    print("Starting HTTP Client Test Suite...")
    print("=" .. string.rep("=", 49))
    
    test.run_test("JSON Handler", test_json_handler)
    test.run_test("Retry Handler", test_retry_handler)
    test.run_test("Connection Pool", test_connection_pool)
    test.run_test("Request Builder", test_request_builder)
    test.run_test("Response Parser", test_response_parser)
    test.run_test("HTTP Client Integration", test_http_client_integration)
    test.run_test("AO Response Parsing", test_ao_response_parsing)
    
    test.print_summary()
    
    return test_results.failed == 0
end

-- Export test functions
return {
    run_all = run_all_tests,
    json_handler = test_json_handler,
    retry_handler = test_retry_handler,
    connection_pool = test_connection_pool,
    request_builder = test_request_builder,
    response_parser = test_response_parser,
    http_client_integration = test_http_client_integration,
    ao_response_parsing = test_ao_response_parsing
}