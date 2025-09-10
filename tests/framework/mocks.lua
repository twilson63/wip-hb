--[[
Mock System for Test Framework
Comprehensive mocking system for external dependencies and system interactions
]]

local MockSystem = {}

-- Mock state tracking
local mocks = {}
local original_functions = {}
local call_history = {}
local expectations = {}

-- Mock configuration
local config = {
    strict_mode = true,
    auto_restore = true,
    track_calls = true
}

-- Initialize mock system
function MockSystem.init(test_config)
    test_config = test_config or {}
    for k, v in pairs(test_config) do
        if config[k] ~= nil then
            config[k] = v
        end
    end
end

-- Create a mock function
function MockSystem.mock(name, implementation)
    local mock_func = implementation or function(...) end
    
    -- Wrap with call tracking
    if config.track_calls then
        local original_impl = mock_func
        mock_func = function(...)
            local call_info = {
                name = name,
                args = {...},
                timestamp = os.clock()
            }
            
            if not call_history[name] then
                call_history[name] = {}
            end
            table.insert(call_history[name], call_info)
            
            return original_impl(...)
        end
    end
    
    mocks[name] = mock_func
    return mock_func
end

-- Mock HTTP client
function MockSystem.mock_http_client()
    local http_mock = {}
    
    -- Default responses
    local responses = {
        ["/process/.*"] = {
            status = 200,
            body = '{"result": "success", "data": {"message": "Process response"}}',
            headers = {"Content-Type: application/json"}
        },
        ["/process/.*/messages"] = {
            status = 200,
            body = '{"messages": []}',
            headers = {"Content-Type: application/json"}
        }
    }
    
    function http_mock.new(options)
        return {
            request = MockSystem.mock("http.request", function(self, method, url, options)
                options = options or {}
                
                -- Find matching response
                for pattern, response in pairs(responses) do
                    if url:match(pattern) then
                        return {
                            status_code = response.status,
                            body = response.body,
                            headers = response.headers or {},
                            success = response.status < 400
                        }
                    end
                end
                
                -- Default response
                return {
                    status_code = 404,
                    body = '{"error": "Not found"}',
                    headers = {"Content-Type: application/json"},
                    success = false
                }
            end),
            
            get = function(self, url, options)
                return self:request("GET", url, options)
            end,
            
            post = function(self, url, options)
                return self:request("POST", url, options)
            end,
            
            put = function(self, url, options)
                return self:request("PUT", url, options)
            end,
            
            delete = function(self, url, options)
                return self:request("DELETE", url, options)
            end
        }
    end
    
    -- Set response for specific pattern
    function http_mock.set_response(pattern, response)
        responses[pattern] = response
    end
    
    -- Clear all responses
    function http_mock.clear_responses()
        responses = {}
    end
    
    return http_mock
end

-- Mock file system operations
function MockSystem.mock_filesystem()
    local fs_mock = {}
    local virtual_files = {}
    
    -- Mock file operations
    fs_mock.files = virtual_files
    
    function fs_mock.create_file(path, content)
        virtual_files[path] = {
            content = content,
            exists = true,
            readable = true,
            writable = true,
            created_at = os.time(),
            modified_at = os.time()
        }
    end
    
    function fs_mock.delete_file(path)
        virtual_files[path] = nil
    end
    
    function fs_mock.file_exists(path)
        return virtual_files[path] and virtual_files[path].exists
    end
    
    -- Mock io.open
    local original_io_open = io.open
    io.open = MockSystem.mock("io.open", function(path, mode)
        mode = mode or "r"
        
        if virtual_files[path] then
            local file_mock = {
                read = function(self, format)
                    if format == "*all" or format == "*a" then
                        return virtual_files[path].content
                    elseif format == "*line" or format == "*l" then
                        local content = virtual_files[path].content
                        local newline_pos = content:find('\n')
                        if newline_pos then
                            return content:sub(1, newline_pos - 1)
                        else
                            return content
                        end
                    end
                    return virtual_files[path].content
                end,
                
                write = function(self, data)
                    if virtual_files[path].writable then
                        virtual_files[path].content = (virtual_files[path].content or "") .. data
                        virtual_files[path].modified_at = os.time()
                        return true
                    end
                    return false
                end,
                
                close = function(self)
                    return true
                end,
                
                flush = function(self)
                    return true
                end
            }
            return file_mock
        end
        
        return nil, "File not found: " .. path
    end)
    
    return fs_mock
end

-- Mock crypto operations
function MockSystem.mock_crypto()
    local crypto_mock = {}
    
    -- Mock JWK wallet
    local test_wallet = {
        kty = "RSA",
        n = "test_n_value",
        e = "AQAB",
        d = "test_private_key",
        p = "test_p",
        q = "test_q",
        dp = "test_dp",
        dq = "test_dq",
        qi = "test_qi"
    }
    
    crypto_mock.generate_test_wallet = function()
        return test_wallet
    end
    
    crypto_mock.sign_data = MockSystem.mock("crypto.sign", function(data, wallet)
        -- Return fake signature
        return "fake_signature_" .. string.len(data) .. "_bytes"
    end)
    
    crypto_mock.verify_signature = MockSystem.mock("crypto.verify", function(data, signature, wallet)
        -- Simple verification based on expected signature format
        local expected = "fake_signature_" .. string.len(data) .. "_bytes"
        return signature == expected
    end)
    
    crypto_mock.hash_sha256 = MockSystem.mock("crypto.sha256", function(data)
        -- Simple hash simulation
        return "sha256_" .. string.len(data) .. "_" .. data:sub(1, 8)
    end)
    
    return crypto_mock
end

-- Mock AO process
function MockSystem.mock_ao_process()
    local ao_mock = {}
    
    local test_processes = {
        ["test_process_123"] = {
            id = "test_process_123",
            type = "aos",
            version = "1.0.0",
            status = "active",
            last_message_id = "msg_456"
        }
    }
    
    function ao_mock.new(config)
        return {
            connect = MockSystem.mock("ao_process.connect", function(self, process_id)
                if test_processes[process_id] then
                    return true, test_processes[process_id]
                else
                    return false, "Process not found: " .. process_id
                end
            end),
            
            disconnect = MockSystem.mock("ao_process.disconnect", function(self)
                return true
            end),
            
            send_message = MockSystem.mock("ao_process.send_message", function(self, message)
                return {
                    id = "msg_" .. math.random(1000, 9999),
                    timestamp = os.time(),
                    response = "Message processed successfully",
                    data = message.data
                }
            end),
            
            get_messages = MockSystem.mock("ao_process.get_messages", function(self, options)
                options = options or {}
                return {
                    messages = {},
                    cursor = "cursor_123"
                }
            end),
            
            get_status = MockSystem.mock("ao_process.get_status", function(self)
                return {
                    connected = true,
                    process = test_processes["test_process_123"]
                }
            end)
        }
    end
    
    -- Add test process
    function ao_mock.add_test_process(id, process_data)
        test_processes[id] = process_data
    end
    
    return ao_mock
end

-- Mock Hyperbeam node
function MockSystem.mock_hyperbeam_node()
    local hyperbeam_mock = {}
    
    local node_responses = {
        ["/info"] = {
            version = "1.0.0",
            network = "test",
            node_id = "test_node_123"
        },
        ["/processes"] = {
            processes = {
                "test_process_123",
                "test_process_456"
            }
        }
    }
    
    function hyperbeam_mock.set_response(endpoint, response)
        node_responses[endpoint] = response
    end
    
    function hyperbeam_mock.get_response(endpoint)
        return node_responses[endpoint] or {error = "Not found"}
    end
    
    return hyperbeam_mock
end

-- Restore original functions
function MockSystem.restore_all()
    -- Restore io.open if mocked
    if mocks["io.open"] and original_functions["io.open"] then
        io.open = original_functions["io.open"]
    end
    
    -- Clear all mocks
    mocks = {}
    call_history = {}
    expectations = {}
end

-- Get call history for a mock
function MockSystem.get_calls(mock_name)
    return call_history[mock_name] or {}
end

-- Check if mock was called
function MockSystem.was_called(mock_name)
    return call_history[mock_name] and #call_history[mock_name] > 0
end

-- Check call count
function MockSystem.call_count(mock_name)
    return call_history[mock_name] and #call_history[mock_name] or 0
end

-- Verify expectations
function MockSystem.verify_expectations()
    local failures = {}
    
    for name, expectation in pairs(expectations) do
        local actual_calls = MockSystem.call_count(name)
        if expectation.times and actual_calls ~= expectation.times then
            table.insert(failures, string.format(
                "Expected %s to be called %d times, but was called %d times",
                name, expectation.times, actual_calls
            ))
        end
    end
    
    return #failures == 0, failures
end

-- Set expectation
function MockSystem.expect(mock_name, expectation)
    expectations[mock_name] = expectation
end

-- Clear call history
function MockSystem.clear_history()
    call_history = {}
end

return MockSystem