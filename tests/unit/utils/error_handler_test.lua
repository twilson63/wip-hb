--[[
Unit Tests for Error Handler
Tests for error handling, recovery, and user-friendly error messages
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local error_handler = require('src.utils.error_handler')

local suite = TestFramework.suite("Error Handler")

describe("Error Classification", function()
    it("should classify network errors", function()
        local err = error_handler.classify_error("Connection timeout")
        
        assert.equal(err.type, "network")
        assert.equal(err.category, "timeout")
        assert.is_true(err.recoverable)
        assert.is_not_nil(err.user_message)
    end)
    
    it("should classify file system errors", function()
        local err = error_handler.classify_error("Permission denied")
        
        assert.equal(err.type, "filesystem")
        assert.equal(err.category, "permission")
        assert.is_false(err.recoverable)
        assert.contains(err.user_message, "permission")
    end)
    
    it("should classify configuration errors", function()
        local err = error_handler.classify_error("Invalid URL format")
        
        assert.equal(err.type, "configuration")
        assert.equal(err.category, "validation")
        assert.is_false(err.recoverable)
        assert.contains(err.user_message, "configuration")
    end)
    
    it("should classify crypto errors", function()
        local err = error_handler.classify_error("Invalid key format")
        
        assert.equal(err.type, "crypto")
        assert.equal(err.category, "validation")
        assert.is_false(err.recoverable)
        assert.contains(err.user_message, "wallet")
    end)
    
    it("should classify unknown errors", function()
        local err = error_handler.classify_error("Unknown error occurred")
        
        assert.equal(err.type, "unknown")
        assert.equal(err.category, "unknown")
        assert.is_false(err.recoverable)
        assert.contains(err.user_message, "unexpected")
    end)
end)

describe("Error Handling", function()
    local captured_output = {}
    
    setup(function()
        _G.original_print = print
        print = function(...)
            table.insert(captured_output, table.concat({...}, "\t"))
        end
    end)
    
    teardown(function()
        print = _G.original_print
    end)
    
    before_each(function()
        captured_output = {}
    end)
    
    it("should handle and format errors", function()
        local function failing_operation()
            error("Connection refused")
        end
        
        local success = error_handler.handle(failing_operation, {
            context = "HTTP request",
            operation = "connect_to_server"
        })
        
        assert.is_false(success)
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "HTTP request")
        assert.contains(captured_output[1], "Connection refused")
    end)
    
    it("should provide user-friendly error messages", function()
        local err = error_handler.create_user_error("network", "timeout", {
            url = "https://example.com",
            timeout = 30
        })
        
        assert.is_string(err.message)
        assert.contains(err.message, "connection")
        assert.contains(err.message, "timeout")
        assert.is_not_nil(err.suggestions)
        assert.greater_than(#err.suggestions, 0)
    end)
    
    it("should suggest recovery actions", function()
        local suggestions = error_handler.get_recovery_suggestions("network", "timeout")
        
        assert.is_table(suggestions)
        assert.greater_than(#suggestions, 0)
        assert.contains(suggestions[1], "retry")
    end)
    
    it("should include context in error messages", function()
        error_handler.handle_with_context("File not found: wallet.json", {
            operation = "load_wallet",
            component = "wallet_manager",
            user_action = "loading wallet configuration"
        })
        
        assert.equal(#captured_output, 1)
        assert.contains(captured_output[1], "wallet_manager")
        assert.contains(captured_output[1], "loading wallet configuration")
    end)
end)

describe("Error Recovery", function()
    it("should implement retry logic for recoverable errors", function()
        local attempt_count = 0
        local function flaky_operation()
            attempt_count = attempt_count + 1
            if attempt_count < 3 then
                error("Temporary failure")
            end
            return "success"
        end
        
        local result, err = error_handler.with_retry(flaky_operation, {
            max_attempts = 3,
            delay = 0.01
        })
        
        assert.equal(result, "success")
        assert.is_nil(err)
        assert.equal(attempt_count, 3)
    end)
    
    it("should give up after max retry attempts", function()
        local attempt_count = 0
        local function always_failing()
            attempt_count = attempt_count + 1
            error("Permanent failure")
        end
        
        local result, err = error_handler.with_retry(always_failing, {
            max_attempts = 3,
            delay = 0.01
        })
        
        assert.is_nil(result)
        assert.is_not_nil(err)
        assert.equal(attempt_count, 3)
        assert.contains(err, "Permanent failure")
    end)
    
    it("should implement exponential backoff", function()
        local timestamps = {}
        local function failing_with_timing()
            table.insert(timestamps, os.clock())
            error("Retry needed")
        end
        
        error_handler.with_retry(failing_with_timing, {
            max_attempts = 3,
            delay = 0.01,
            backoff_multiplier = 2
        })
        
        assert.equal(#timestamps, 3)
        -- Verify increasing delays (approximate due to timing variations)
        local delay1 = timestamps[2] - timestamps[1]
        local delay2 = timestamps[3] - timestamps[2]
        assert.greater_than(delay2, delay1)
    end)
    
    it("should handle circuit breaker pattern", function()
        local breaker = error_handler.create_circuit_breaker({
            failure_threshold = 3,
            recovery_timeout = 0.1
        })
        
        -- Trigger failures to open circuit
        for i = 1, 3 do
            local success, result = breaker:execute(function()
                error("Service unavailable")
            end)
            assert.is_false(success)
        end
        
        -- Circuit should be open now
        assert.equal(breaker:get_state(), "open")
        
        -- Subsequent calls should fail fast
        local start_time = os.clock()
        local success, result = breaker:execute(function()
            return "should not execute"
        end)
        local call_duration = os.clock() - start_time
        
        assert.is_false(success)
        assert.less_than(call_duration, 0.01)  -- Fail fast
    end)
end)

describe("Error Reporting", function()
    it("should generate error reports", function()
        local report = error_handler.generate_report("test_error", {
            stack_trace = "test stack trace",
            context = {operation = "test_op"},
            user_input = "test command"
        })
        
        assert.is_table(report)
        assert.is_string(report.error_id)
        assert.equal(report.error_message, "test_error")
        assert.equal(report.context.operation, "test_op")
        assert.is_not_nil(report.timestamp)
        assert.is_not_nil(report.environment_info)
    end)
    
    it("should sanitize sensitive data in reports", function()
        local report = error_handler.generate_report("auth_error", {
            context = {
                password = "secret123",
                api_key = "key_abc123",
                safe_data = "public_info"
            }
        })
        
        assert.not_contains(report.context.password, "secret123")
        assert.not_contains(report.context.api_key, "key_abc123")
        assert.equal(report.context.safe_data, "public_info")
        assert.contains(report.context.password, "[REDACTED]")
    end)
    
    it("should collect environment information", function()
        local env_info = error_handler.collect_environment_info()
        
        assert.is_table(env_info)
        assert.is_not_nil(env_info.lua_version)
        assert.is_not_nil(env_info.os_type)
        assert.is_not_nil(env_info.memory_usage)
    end)
end)

describe("Error Validation", function()
    it("should validate error objects", function()
        local valid_error = {
            type = "network",
            category = "timeout",
            message = "Connection timeout",
            recoverable = true
        }
        
        assert.is_true(error_handler.is_valid_error(valid_error))
    end)
    
    it("should reject invalid error objects", function()
        local invalid_error = {
            type = "invalid_type",
            message = "Test error"
            -- Missing required fields
        }
        
        assert.is_false(error_handler.is_valid_error(invalid_error))
    end)
    
    it("should normalize error messages", function()
        local normalized = error_handler.normalize_error("  Error: Connection Failed  \n")
        
        assert.equal(normalized, "Connection Failed")
    end)
    
    it("should extract error codes", function()
        local code = error_handler.extract_error_code("HTTP 404: Not Found")
        
        assert.equal(code, "404")
    end)
end)

return suite