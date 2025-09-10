-- test_integration.lua
-- Comprehensive test suite for ANS104 integration
--
-- This test suite covers all aspects of the ANS104 plugin integration
-- including unit tests, integration tests, and performance tests.

local test_framework = {}

-- Mock dependencies for testing
local mock_crypto = {
    random_bytes = function(size) return string.rep("a", size) end,
    base64_url_encode = function(data) return "mock_encoded_" .. #data end,
    base64_url_decode = function(data) return data:gsub("mock_encoded_", "") end,
    sign_rsa = function(data, wallet, alg) return "mock_rsa_signature" end,
    sign_ecdsa = function(data, wallet, alg) return "mock_ecdsa_signature" end,
    verify_rsa = function(data, sig, key, alg) return true end,
    verify_ecdsa = function(data, sig, key, alg) return true end
}

local mock_http = {
    request = function(options)
        return {
            status = 200,
            headers = { ["content-type"] = "application/json" },
            body = '{"status": "success", "results": {"data": "mock_response"}}'
        }
    end
}

local mock_json = {
    encode = function(data) return "mock_json_" .. tostring(data) end,
    decode = function(data) 
        if data == '{"status": "success", "results": {"data": "mock_response"}}' then
            return { status = "success", results = { data = "mock_response" } }
        end
        return { kty = "RSA", n = "mock_n", e = "mock_e", d = "mock_d", p = "mock_p", q = "mock_q", dp = "mock_dp", dq = "mock_dq", qi = "mock_qi" }
    end
}

-- Test utilities
function test_framework.assert_equal(actual, expected, message)
    if actual ~= expected then
        error(string.format("Assertion failed: %s\nExpected: %s\nActual: %s", 
            message or "values should be equal", tostring(expected), tostring(actual)))
    end
end

function test_framework.assert_not_nil(value, message)
    if value == nil then
        error(message or "Value should not be nil")
    end
end

function test_framework.assert_nil(value, message)
    if value ~= nil then
        error(message or "Value should be nil")
    end
end

function test_framework.assert_true(value, message)
    if not value then
        error(message or "Value should be true")
    end
end

function test_framework.assert_false(value, message)
    if value then
        error(message or "Value should be false")
    end
end

-- Mock setup for testing
local function setup_mocks()
    package.loaded['crypto'] = mock_crypto
    package.loaded['http'] = mock_http
    package.loaded['json'] = mock_json
end

-- Test message builder module
function test_framework.test_message_builder()
    print("Testing message_builder module...")
    
    setup_mocks()
    local message_builder = require('ans104.message_builder')
    
    -- Test initialization
    local builder = message_builder.new({ debug = true }, true)
    test_framework.assert_not_nil(builder, "Builder should be initialized")
    
    -- Test message building
    local message, err = builder:build("return 'test'", {
        process_id = "test-process",
        action = "Eval"
    })
    
    test_framework.assert_not_nil(message, "Message should be created")
    test_framework.assert_nil(err, "No error should occur")
    test_framework.assert_equal(message.format, 2, "Format should be 2")
    test_framework.assert_not_nil(message.id, "Message should have ID")
    test_framework.assert_not_nil(message.timestamp, "Message should have timestamp")
    
    -- Test validation
    local valid, validation_err = builder:validate_structure(message)
    test_framework.assert_true(valid, "Message structure should be valid")
    test_framework.assert_nil(validation_err, "No validation error should occur")
    
    print("✓ message_builder tests passed")
end

-- Test signer module
function test_framework.test_signer()
    print("Testing signer module...")
    
    setup_mocks()
    local signer = require('ans104.signer')
    
    -- Test initialization
    local sign = signer.new({ debug = true }, true)
    test_framework.assert_not_nil(sign, "Signer should be initialized")
    
    -- Test wallet parsing
    local wallet_data = {
        kty = "RSA",
        n = "mock_n", e = "mock_e", d = "mock_d",
        p = "mock_p", q = "mock_q", dp = "mock_dp", dq = "mock_dq", qi = "mock_qi"
    }
    
    local parsed_wallet, parse_err = sign:parse_wallet(wallet_data)
    test_framework.assert_not_nil(parsed_wallet, "Wallet should be parsed")
    test_framework.assert_nil(parse_err, "No parsing error should occur")
    
    -- Test wallet validation
    local valid, validation_err = sign:validate_wallet(parsed_wallet)
    test_framework.assert_true(valid, "Wallet should be valid")
    test_framework.assert_nil(validation_err, "No validation error should occur")
    
    -- Test message signing
    local message = {
        format = 2,
        id = "test-id",
        timestamp = os.time() * 1000,
        tags = { { name = "Action", value = "Eval" } },
        data = "return 'test'"
    }
    
    local signed_message, sign_err = sign:sign(message, wallet_data)
    test_framework.assert_not_nil(signed_message, "Message should be signed")
    test_framework.assert_nil(sign_err, "No signing error should occur")
    test_framework.assert_not_nil(signed_message.signature, "Signed message should have signature")
    test_framework.assert_not_nil(signed_message.owner, "Signed message should have owner")
    
    print("✓ signer tests passed")
end

-- Test transmitter module
function test_framework.test_transmitter()
    print("Testing transmitter module...")
    
    setup_mocks()
    local transmitter = require('ans104.transmitter')
    
    -- Test initialization
    local trans = transmitter.new({ debug = true }, true)
    test_framework.assert_not_nil(trans, "Transmitter should be initialized")
    
    -- Test endpoint validation
    local valid, err = trans:validate_endpoint("https://forward.computer")
    test_framework.assert_true(valid, "Valid endpoint should pass validation")
    test_framework.assert_nil(err, "No validation error for valid endpoint")
    
    local invalid, invalid_err = trans:validate_endpoint("invalid-url")
    test_framework.assert_false(invalid, "Invalid endpoint should fail validation")
    test_framework.assert_not_nil(invalid_err, "Validation error should be returned")
    
    -- Test message transmission
    local message = {
        format = 2,
        signature = "mock_signature",
        owner = "mock_owner",
        signature_type = 1,
        tags = { { name = "Action", value = "Eval" } },
        data = "return 'test'"
    }
    
    local response, send_err = trans:send(message, "https://forward.computer", {})
    test_framework.assert_not_nil(response, "Response should be received")
    test_framework.assert_nil(send_err, "No transmission error should occur")
    
    print("✓ transmitter tests passed")
end

-- Test validator module
function test_framework.test_validator()
    print("Testing validator module...")
    
    setup_mocks()
    local validator = require('ans104.validator')
    
    -- Test initialization
    local val = validator.new({ debug = true }, true)
    test_framework.assert_not_nil(val, "Validator should be initialized")
    
    -- Test message validation
    local valid_message = {
        format = 2,
        id = "test-id",
        timestamp = os.time() * 1000,
        tags = {
            { name = "Data-Protocol", value = "ao" },
            { name = "Variant", value = "ao.TN.1" },
            { name = "Action", value = "Eval" }
        },
        data = "return 'test'"
    }
    
    local valid, err = val:validate(valid_message)
    test_framework.assert_true(valid, "Valid message should pass validation")
    test_framework.assert_nil(err, "No validation error should occur")
    
    -- Test invalid message
    local invalid_message = {
        format = 1, -- Invalid format
        id = "test-id",
        timestamp = os.time() * 1000,
        tags = {},
        data = "return 'test'"
    }
    
    local invalid, invalid_err = val:validate(invalid_message)
    test_framework.assert_false(invalid, "Invalid message should fail validation")
    test_framework.assert_not_nil(invalid_err, "Validation error should be returned")
    
    print("✓ validator tests passed")
end

-- Test main ANS104 module
function test_framework.test_ans104_main()
    print("Testing main ans104 module...")
    
    setup_mocks()
    
    -- Mock hype module
    package.loaded['hype'] = {
        plugin = function(name, config)
            return { version = "1.0.0" }
        end
    }
    
    local ans104 = require('ans104.ans104')
    
    -- Test initialization
    local client = ans104.new({ debug = true })
    test_framework.assert_not_nil(client, "ANS104 client should be initialized")
    
    -- Test plugin info
    local plugin_info = client:get_plugin_info()
    test_framework.assert_equal(plugin_info.status, "initialized", "Plugin should be initialized")
    
    -- Test performance metrics
    local metrics = client:get_performance_metrics()
    test_framework.assert_not_nil(metrics, "Performance metrics should be available")
    test_framework.assert_not_nil(metrics.total_time, "Total time metric should exist")
    
    print("✓ ans104 main module tests passed")
end

-- Test integration module
function test_framework.test_integration()
    print("Testing integration module...")
    
    setup_mocks()
    
    -- Mock file operations
    local original_io_open = io.open
    io.open = function(filename, mode)
        if filename:match("wallet") then
            return {
                read = function() return '{"kty":"RSA","n":"mock","e":"mock","d":"mock","p":"mock","q":"mock","dp":"mock","dq":"mock","qi":"mock"}' end,
                close = function() end
            }
        end
        return original_io_open(filename, mode)
    end
    
    local integration = require('ans104.init')
    
    -- Test initialization
    local client = integration.init({ debug = true })
    test_framework.assert_not_nil(client, "Integration client should be initialized")
    
    -- Test wallet loading
    local wallet, err = integration.load_wallet("~/test_wallet.json")
    test_framework.assert_not_nil(wallet, "Wallet should be loaded")
    test_framework.assert_nil(err, "No wallet loading error should occur")
    
    -- Test health check
    local health = integration.health_check({
        wallet_path = "~/test_wallet.json",
        endpoint = "https://forward.computer"
    })
    test_framework.assert_not_nil(health, "Health check should return results")
    
    -- Restore original io.open
    io.open = original_io_open
    
    print("✓ integration tests passed")
end

-- Test configuration module
function test_framework.test_configuration()
    print("Testing configuration module...")
    
    local ans104_config = require('config.ans104')
    
    -- Test default configuration loading
    local config = ans104_config.load("development")
    test_framework.assert_not_nil(config, "Configuration should be loaded")
    test_framework.assert_equal(config.format_version, 2, "Format version should be 2")
    test_framework.assert_true(config.debug_logging, "Debug logging should be enabled in development")
    
    -- Test configuration validation
    local valid, err = ans104_config.validate(config)
    test_framework.assert_true(valid, "Configuration should be valid")
    test_framework.assert_nil(err, "No validation error should occur")
    
    -- Test message type configuration
    local eval_config = ans104_config.for_message_type("eval", config)
    test_framework.assert_equal(eval_config.message_type, "eval", "Message type should be set")
    test_framework.assert_equal(eval_config.default_action, "Eval", "Default action should be Eval")
    
    print("✓ configuration tests passed")
end

-- Performance tests
function test_framework.test_performance()
    print("Testing performance characteristics...")
    
    setup_mocks()
    
    local ans104 = require('ans104.ans104')
    local client = ans104.new({ debug = false })
    
    -- Test message creation performance
    local start_time = os.clock()
    local iterations = 100
    
    for i = 1, iterations do
        local wallet_data = {
            kty = "RSA",
            n = "mock_n", e = "mock_e", d = "mock_d",
            p = "mock_p", q = "mock_q", dp = "mock_dp", dq = "mock_dq", qi = "mock_qi"
        }
        
        local message, err = client:create_message("return " .. i, wallet_data)
        test_framework.assert_not_nil(message, "Message creation should succeed")
    end
    
    local elapsed = os.clock() - start_time
    local avg_time = (elapsed / iterations) * 1000 -- Convert to milliseconds
    
    print(string.format("✓ Performance test: %d iterations in %.3f seconds (avg: %.3f ms per operation)", 
        iterations, elapsed, avg_time))
    
    -- Performance should be reasonable (less than 10ms per operation in mock environment)
    test_framework.assert_true(avg_time < 10, "Average operation time should be reasonable")
end

-- Integration test with error scenarios
function test_framework.test_error_scenarios()
    print("Testing error scenarios...")
    
    setup_mocks()
    
    local ans104 = require('ans104.ans104')
    local client = ans104.new({ debug = true })
    
    -- Test invalid payload
    local message, err = client:create_message(nil, { kty = "RSA" })
    test_framework.assert_nil(message, "Message creation should fail with nil payload")
    test_framework.assert_not_nil(err, "Error should be returned")
    
    -- Test invalid wallet
    local message2, err2 = client:create_message("return 'test'", nil)
    test_framework.assert_nil(message2, "Message creation should fail with nil wallet")
    test_framework.assert_not_nil(err2, "Error should be returned")
    
    -- Test invalid endpoint
    local transmitter = require('ans104.transmitter')
    local trans = transmitter.new()
    
    local valid, endpoint_err = trans:validate_endpoint("invalid-url")
    test_framework.assert_false(valid, "Invalid endpoint should fail validation")
    test_framework.assert_not_nil(endpoint_err, "Endpoint validation error should be returned")
    
    print("✓ error scenario tests passed")
end

-- Main test runner
function test_framework.run_all_tests()
    print("Running ANS104 Integration Test Suite")
    print("====================================")
    print()
    
    local tests = {
        test_framework.test_message_builder,
        test_framework.test_signer,
        test_framework.test_transmitter,
        test_framework.test_validator,
        test_framework.test_ans104_main,
        test_framework.test_integration,
        test_framework.test_configuration,
        test_framework.test_performance,
        test_framework.test_error_scenarios
    }
    
    local passed = 0
    local failed = 0
    
    for i, test in ipairs(tests) do
        local success, error_msg = pcall(test)
        if success then
            passed = passed + 1
        else
            failed = failed + 1
            print("✗ Test failed:", error_msg)
        end
    end
    
    print()
    print("Test Results:")
    print("  Passed:", passed)
    print("  Failed:", failed)
    print("  Total:", passed + failed)
    
    if failed == 0 then
        print("🎉 All tests passed!")
        return true
    else
        print("❌ Some tests failed!")
        return false
    end
end

-- Export test framework
return test_framework

-- Run tests if this file is executed directly
if arg and arg[0] and arg[0]:match("test_integration%.lua$") then
    test_framework.run_all_tests()
end