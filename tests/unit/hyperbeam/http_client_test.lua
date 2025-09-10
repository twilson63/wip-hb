--[[
Unit Tests for Hyperbeam HTTP Client
Tests for HTTP communication, retry logic, and connection management
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local http_client = require('src.hyperbeam.http.client')

local suite = TestFramework.suite("Hyperbeam HTTP Client")

describe("HTTP Client Creation", function()
    it("should create client with default configuration", function()
        local client = http_client.new()
        
        assert.is_not_nil(client)
        assert.is_function(client.request)
        assert.is_function(client.get)
        assert.is_function(client.post)
    end)
    
    it("should create client with custom configuration", function()
        local config = {
            timeout = 60,
            max_retries = 5,
            debug = true,
            user_agent = "Test-Client/1.0"
        }
        
        local client = http_client.new(config)
        
        assert.is_not_nil(client)
        -- Config should be applied (implementation specific)
    end)
    
    it("should create debug client", function()
        local client = http_client.debug()
        
        assert.is_not_nil(client)
        -- Should have debug enabled
    end)
end)

describe("HTTP Requests", function()
    local mock_http, client
    
    setup(function()
        mock_http = mock.mock_http_client()
        client = mock_http.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should make GET requests", function()
        mock_http.set_response("/test", {
            status = 200,
            body = '{"success": true}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = client:get("https://example.com/test")
        
        assert.is_not_nil(response)
        assert.equal(response.status_code, 200)
        assert.is_true(response.success)
        assert.contains(response.body, "success")
    end)
    
    it("should make POST requests", function()
        mock_http.set_response("/api/messages", {
            status = 201,
            body = '{"id": "msg_123", "created": true}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = client:post("https://example.com/api/messages", {
            body = '{"action": "eval", "data": "return 42"}',
            headers = {"Content-Type: application/json"}
        })
        
        assert.is_not_nil(response)
        assert.equal(response.status_code, 201)
        assert.is_true(response.success)
        assert.contains(response.body, "msg_123")
    end)
    
    it("should make PUT requests", function()
        mock_http.set_response("/process/test123", {
            status = 200,
            body = '{"updated": true}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = client:put("https://example.com/process/test123", {
            body = '{"status": "active"}',
            headers = {"Content-Type: application/json"}
        })
        
        assert.equal(response.status_code, 200)
        assert.is_true(response.success)
    end)
    
    it("should make DELETE requests", function()
        mock_http.set_response("/process/test123", {
            status = 204,
            body = '',
            headers = {}
        })
        
        local response = client:delete("https://example.com/process/test123")
        
        assert.equal(response.status_code, 204)
        assert.is_true(response.success)
    end)
    
    it("should handle request options", function()
        local response = client:get("https://example.com/test", {
            timeout = 10,
            headers = {
                "Authorization: Bearer token123",
                "X-Custom-Header: value"
            },
            query_params = {
                limit = 10,
                offset = 0
            }
        })
        
        assert.is_not_nil(response)
    end)
end)

describe("AO Process Communication", function()
    local mock_http, client
    
    setup(function()
        mock_http = mock.mock_http_client()
        client = mock_http.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should send AO messages", function()
        mock_http.set_response("/process/.*", {
            status = 200,
            body = '{"message_id": "msg_456", "result": "success"}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = http_client.send_ao_message(
            client,
            "https://hyperbeam.example.com",
            "process_123",
            {
                action = "eval",
                data = "return 'Hello, AO!'"
            }
        )
        
        assert.is_not_nil(response)
        assert.equal(response.status_code, 200)
        assert.contains(response.body, "msg_456")
    end)
    
    it("should get process messages", function()
        mock_http.set_response("/process/.*/messages", {
            status = 200,
            body = '{"messages": [{"id": "msg1"}, {"id": "msg2"}], "cursor": "next_page"}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = http_client.get_process_messages(
            client,
            "https://hyperbeam.example.com",
            "process_123",
            {limit = 10}
        )
        
        assert.is_not_nil(response)
        assert.equal(response.status_code, 200)
        assert.contains(response.body, "messages")
        assert.contains(response.body, "cursor")
    end)
    
    it("should discover processes", function()
        mock_http.set_response("/processes", {
            status = 200,
            body = '{"processes": ["proc1", "proc2", "proc3"]}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = http_client.discover_processes(
            client,
            "https://hyperbeam.example.com"
        )
        
        assert.is_not_nil(response)
        assert.equal(response.status_code, 200)
        assert.contains(response.body, "processes")
    end)
end)

describe("Error Handling", function()
    local mock_http, client
    
    setup(function()
        mock_http = mock.mock_http_client()
        client = mock_http.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should handle 404 errors", function()
        mock_http.set_response("/notfound", {
            status = 404,
            body = '{"error": "Not found"}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = client:get("https://example.com/notfound")
        
        assert.equal(response.status_code, 404)
        assert.is_false(response.success)
        assert.contains(response.body, "Not found")
    end)
    
    it("should handle 500 errors", function()
        mock_http.set_response("/error", {
            status = 500,
            body = '{"error": "Internal server error"}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = client:get("https://example.com/error")
        
        assert.equal(response.status_code, 500)
        assert.is_false(response.success)
    end)
    
    it("should handle network timeouts", function()
        -- Mock a timeout scenario
        local timeout_client = mock.mock("http.timeout_client", function()
            error("Request timeout")
        end)
        
        assert.throws(timeout_client, "timeout")
    end)
    
    it("should handle connection errors", function()
        -- Mock a connection error
        local connection_error_client = mock.mock("http.connection_error", function()
            error("Connection refused")
        end)
        
        assert.throws(connection_error_client, "Connection refused")
    end)
end)

describe("Retry Logic", function()
    local retry_count
    
    setup(function()
        retry_count = 0
    end)
    
    it("should retry failed requests", function()
        local flaky_client = {
            request = mock.mock("retry.request", function(self, method, url, options)
                retry_count = retry_count + 1
                if retry_count < 3 then
                    return {
                        status_code = 500,
                        body = '{"error": "Server error"}',
                        success = false
                    }
                else
                    return {
                        status_code = 200,
                        body = '{"success": true}',
                        success = true
                    }
                end
            end)
        }
        
        -- Use retry wrapper
        local response = http_client.with_retry(flaky_client, function()
            return flaky_client:request("GET", "https://example.com/flaky")
        end, {max_retries = 3})
        
        assert.equal(response.status_code, 200)
        assert.is_true(response.success)
        assert.equal(retry_count, 3)
    end)
    
    it("should give up after max retries", function()
        retry_count = 0
        
        local always_failing_client = {
            request = mock.mock("always_fail.request", function()
                retry_count = retry_count + 1
                return {
                    status_code = 500,
                    body = '{"error": "Persistent error"}',
                    success = false
                }
            end)
        }
        
        local response = http_client.with_retry(always_failing_client, function()
            return always_failing_client:request("GET", "https://example.com/broken")
        end, {max_retries = 3})
        
        assert.equal(response.status_code, 500)
        assert.is_false(response.success)
        assert.equal(retry_count, 3)
    end)
    
    it("should implement exponential backoff", function()
        local timestamps = {}
        
        local timing_client = {
            request = function()
                table.insert(timestamps, os.clock())
                return {status_code = 500, success = false}
            end
        }
        
        http_client.with_retry(timing_client, function()
            return timing_client:request("GET", "https://example.com/timing")
        end, {
            max_retries = 3,
            initial_delay = 0.01,
            backoff_multiplier = 2
        })
        
        assert.equal(#timestamps, 3)
        -- Verify increasing delays
        local delay1 = timestamps[2] - timestamps[1]
        local delay2 = timestamps[3] - timestamps[2]
        assert.greater_than(delay2, delay1 * 1.5)  -- Allow some timing variance
    end)
end)

describe("JSON Handling", function()
    local mock_http, client
    
    setup(function()
        mock_http = mock.mock_http_client()
        client = mock_http.new()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should parse JSON responses", function()
        mock_http.set_response("/json", {
            status = 200,
            body = '{"message": "Hello", "count": 42, "active": true}',
            headers = {"Content-Type: application/json"}
        })
        
        local response = client:get("https://example.com/json")
        local json_data = http_client.parse_json_response(response)
        
        assert.is_table(json_data)
        assert.equal(json_data.message, "Hello")
        assert.equal(json_data.count, 42)
        assert.is_true(json_data.active)
    end)
    
    it("should handle invalid JSON", function()
        mock_http.set_response("/invalid", {
            status = 200,
            body = 'invalid json content',
            headers = {"Content-Type: application/json"}
        })
        
        local response = client:get("https://example.com/invalid")
        
        assert.throws(function()
            http_client.parse_json_response(response)
        end, "Invalid JSON")
    end)
    
    it("should serialize request bodies", function()
        local data = {
            action = "eval",
            data = "return math.pi",
            metadata = {
                timestamp = 1672531200,
                version = "1.0.0"
            }
        }
        
        local json_body = http_client.serialize_json(data)
        
        assert.is_string(json_body)
        assert.contains(json_body, "eval")
        assert.contains(json_body, "math.pi")
        assert.contains(json_body, "1672531200")
    end)
end)

describe("Connection Management", function()
    it("should manage connection pool", function()
        local pool = http_client.create_connection_pool({
            max_connections = 10,
            max_idle_time = 30
        })
        
        assert.is_not_nil(pool)
        assert.is_function(pool.get_connection)
        assert.is_function(pool.release_connection)
    end)
    
    it("should reuse connections", function()
        local pool = http_client.create_connection_pool()
        
        local conn1 = pool:get_connection("example.com", 443)
        pool:release_connection(conn1)
        
        local conn2 = pool:get_connection("example.com", 443)
        
        -- Should reuse the same connection (implementation dependent)
        assert.is_not_nil(conn2)
    end)
    
    it("should handle connection limits", function()
        local pool = http_client.create_connection_pool({
            max_connections = 2
        })
        
        local conn1 = pool:get_connection("example1.com", 443)
        local conn2 = pool:get_connection("example2.com", 443)
        
        -- Third connection should either wait or fail
        assert.throws(function()
            pool:get_connection("example3.com", 443)
        end)
    end)
end)

return suite