--[[
Test Fixtures and Mock Data
Comprehensive test data for all testing scenarios
]]

local test_data = {}

-- Wallet Test Data
test_data.wallets = {
    valid_rsa_2048 = {
        kty = "RSA",
        n = "xjlzKz6-Cz4KFpFb_eMSBhc9XZPM6_p9JgKoK3QGY3XlDxl8jqwW3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3mF5x6Q4_-9K7C5nZ_F2h8vG9xN1cP6Vb8wT3mF5x6Q4",
        e = "AQAB",
        d = "example_private_exponent_data_here_for_testing_purposes_only_do_not_use_in_production_environments_this_is_mock_data",
        p = "example_prime_p_factor_for_testing_only",
        q = "example_prime_q_factor_for_testing_only", 
        dp = "example_dp_for_testing",
        dq = "example_dq_for_testing",
        qi = "example_qi_for_testing"
    },
    
    valid_rsa_4096 = {
        kty = "RSA",
        n = "much_longer_modulus_for_4096_bit_key_testing_purposes_only_this_would_be_much_longer_in_real_implementation_with_proper_base64url_encoding_of_actual_cryptographic_key_material_but_for_testing_we_use_this_placeholder_data_to_verify_our_key_handling_logic_works_correctly_across_different_key_sizes_and_formats_without_requiring_actual_cryptographic_operations_during_unit_testing_phases",
        e = "AQAB",
        d = "corresponding_private_exponent_for_4096_bit_testing",
        p = "larger_prime_p_for_4096_bit_testing",
        q = "larger_prime_q_for_4096_bit_testing",
        dp = "larger_dp_for_4096_bit_testing", 
        dq = "larger_dq_for_4096_bit_testing",
        qi = "larger_qi_for_4096_bit_testing"
    },
    
    invalid_missing_private = {
        kty = "RSA",
        n = "public_modulus_only",
        e = "AQAB"
        -- Missing private key components
    },
    
    invalid_wrong_type = {
        kty = "EC",  -- Elliptic Curve not supported
        crv = "P-256",
        x = "example_x_coordinate",
        y = "example_y_coordinate"
    },
    
    malformed_json = '{"kty":"RSA","n":"incomplete_json"',
    
    empty_wallet = {},
    
    corrupted_wallet = {
        kty = "RSA",
        n = "corrupted_modulus_with_invalid_base64_characters_!@#$%^&*()",
        e = "AQAB",
        d = "corrupted_private_key_data"
    }
}

-- Configuration Test Data
test_data.configs = {
    valid_full = {
        url = "https://test-hyperbeam.example.com",
        wallet = "/test/fixtures/wallet.json",
        debug = false,
        timeout = 30000,
        max_retries = 3,
        retry_delay = 1000,
        log_level = "info",
        connection_pool_size = 10
    },
    
    valid_minimal = {
        url = "https://hyperbeam.example.com",
        wallet = "wallet.json"
    },
    
    invalid_missing_url = {
        wallet = "wallet.json",
        debug = true
    },
    
    invalid_malformed_url = {
        url = "not-a-valid-url",
        wallet = "wallet.json"
    },
    
    invalid_negative_timeout = {
        url = "https://example.com",
        wallet = "wallet.json",
        timeout = -1000
    },
    
    config_file_lua = [[
return {
    url = "https://config-file.example.com",
    wallet = "/config/wallet.json",
    debug = true,
    timeout = 45000,
    max_retries = 5,
    custom_setting = "from_file"
}
]],
    
    config_file_toml = [[
url = "https://toml-config.example.com"
wallet = "/toml/wallet.json"
debug = false
timeout = 25000

[advanced]
connection_pool_size = 20
keep_alive = true
]]
}

-- HTTP Response Test Data
test_data.http_responses = {
    successful_process_connection = {
        status_code = 200,
        headers = {
            ["Content-Type"] = "application/json",
            ["X-Process-Version"] = "1.0.0"
        },
        body = [[{
            "id": "test_process_12345678901234567890123456789012",
            "type": "aos",
            "version": "1.0.0",
            "status": "active",
            "owner": "test_owner_address_1234567890abcdef",
            "created": 1672531200,
            "last_message": "msg_87654321",
            "message_count": 42
        }]]
    },
    
    process_discovery_response = {
        status_code = 200,
        headers = {"Content-Type: application/json"},
        body = [[{
            "processes": [
                {
                    "id": "process_1234567890abcdef1234567890abcdef",
                    "type": "aos",
                    "version": "1.0.0",
                    "status": "active",
                    "name": "Test Process Alpha"
                },
                {
                    "id": "process_abcdef1234567890abcdef1234567890",
                    "type": "aos", 
                    "version": "1.0.1",
                    "status": "active",
                    "name": "Test Process Beta"
                },
                {
                    "id": "process_567890abcdef1234567890abcdef1234",
                    "type": "lua",
                    "version": "0.9.5",
                    "status": "idle",
                    "name": "Legacy Test Process"
                }
            ],
            "total": 3,
            "cursor": "next_page_token_12345"
        }]]
    },
    
    message_send_success = {
        status_code = 201,
        headers = {"Content-Type: application/json"},
        body = [[{
            "message_id": "msg_9876543210fedcba9876543210fedcba",
            "timestamp": 1672531200,
            "status": "pending",
            "process_id": "test_process_12345678901234567890123456789012"
        }]]
    },
    
    message_evaluation_result = {
        status_code = 200,
        headers = {"Content-Type: application/json"},
        body = [[{
            "result": {
                "output": "Hello, World!",
                "data": "Hello, World!",
                "type": "string"
            },
            "messages": [
                {
                    "id": "msg_result_123",
                    "action": "eval",
                    "data": "return 'Hello, World!'",
                    "result": "Hello, World!"
                }
            ],
            "errors": [],
            "gas_used": 150,
            "execution_time": 25
        }]]
    },
    
    server_error_500 = {
        status_code = 500,
        headers = {"Content-Type: application/json"},
        body = [[{
            "error": "Internal server error",
            "code": "INTERNAL_ERROR",
            "message": "An unexpected error occurred while processing your request",
            "request_id": "req_error_12345"
        }]]
    },
    
    not_found_404 = {
        status_code = 404,
        headers = {"Content-Type: application/json"},
        body = [[{
            "error": "Process not found",
            "code": "PROCESS_NOT_FOUND", 
            "message": "The specified process ID does not exist",
            "process_id": "nonexistent_process_id"
        }]]
    },
    
    rate_limit_429 = {
        status_code = 429,
        headers = {
            ["Content-Type"] = "application/json",
            ["Retry-After"] = "60"
        },
        body = [[{
            "error": "Rate limit exceeded",
            "code": "RATE_LIMIT_EXCEEDED",
            "message": "Too many requests. Please wait before retrying.",
            "retry_after": 60
        }]]
    },
    
    network_timeout = {
        error = "timeout",
        message = "Request timeout after 30000ms"
    },
    
    connection_refused = {
        error = "connection_refused", 
        message = "Connection refused by server"
    },
    
    malformed_json_response = {
        status_code = 200,
        headers = {"Content-Type: application/json"},
        body = '{"incomplete": json response without closing brace'
    }
}

-- AO Process Test Data
test_data.ao_processes = {
    active_aos_process = {
        id = "aos_process_1234567890abcdef1234567890abcdef12",
        type = "aos",
        version = "1.0.0",
        status = "active",
        owner = "owner_address_1234567890abcdef1234567890abcdef",
        created_at = 1672531200,
        last_activity = 1672531800,
        message_count = 156,
        memory_usage = 2048000,
        cpu_usage = 15.5,
        tags = {
            "aos",
            "production",
            "lua-5.4"
        },
        metadata = {
            name = "Test AOS Process",
            description = "A test AOS process for unit testing",
            author = "Test Suite"
        }
    },
    
    idle_lua_process = {
        id = "lua_process_abcdef1234567890abcdef1234567890ab",
        type = "lua",
        version = "0.9.8", 
        status = "idle",
        owner = "owner_address_abcdef1234567890abcdef1234567890",
        created_at = 1672444800,
        last_activity = 1672531000,
        message_count = 23,
        memory_usage = 512000,
        cpu_usage = 0.1,
        tags = {
            "lua",
            "legacy"
        },
        metadata = {
            name = "Legacy Lua Process",
            description = "An older Lua process for compatibility testing"
        }
    },
    
    error_process = {
        id = "error_process_567890123456789012345678901234567",
        type = "unknown",
        version = "0.0.1",
        status = "error",
        owner = "owner_address_567890123456789012345678901234567",
        created_at = 1672531100,
        last_activity = 1672531150,
        message_count = 1,
        memory_usage = 0,
        cpu_usage = 0,
        error_message = "Process initialization failed",
        tags = {
            "error",
            "test"
        }
    }
}

-- Message Test Data
test_data.messages = {
    eval_message = {
        id = "msg_eval_1234567890abcdef1234567890abcdef",
        action = "eval",
        data = "return 'Hello from AO process!'",
        timestamp = 1672531200,
        sender = "test_sender_address",
        target = "test_process_12345678901234567890123456789012",
        tags = {
            {name = "Action", value = "eval"},
            {name = "Data", value = "return 'Hello from AO process!'"}
        }
    },
    
    complex_eval_message = {
        id = "msg_complex_abcdef1234567890abcdef1234567890",
        action = "eval", 
        data = [[
local function fibonacci(n)
    if n <= 1 then return n end
    return fibonacci(n-1) + fibonacci(n-2)
end
return fibonacci(10)
]],
        timestamp = 1672531300,
        sender = "test_sender_address",
        target = "test_process_12345678901234567890123456789012"
    },
    
    send_message = {
        id = "msg_send_567890123456789012345678901234567",
        action = "send",
        data = "Process communication test",
        timestamp = 1672531400,
        sender = "sending_process_id",
        target = "receiving_process_id",
        tags = {
            {name = "Action", value = "send"},
            {name = "Recipient", value = "receiving_process_id"}
        }
    },
    
    error_message = {
        id = "msg_error_234567890123456789012345678901234",
        action = "eval",
        data = "invalid lua syntax )(",
        timestamp = 1672531500,
        sender = "test_sender_address",
        target = "test_process_12345678901234567890123456789012",
        error = "Syntax error: unexpected symbol '(' at line 1",
        status = "failed"
    },
    
    large_message = {
        id = "msg_large_345678901234567890123456789012345",
        action = "eval",
        data = string.rep("-- Large comment for testing message size limits\n", 100) .. "return 'large message processed'",
        timestamp = 1672531600,
        sender = "test_sender_address",
        target = "test_process_12345678901234567890123456789012"
    }
}

-- ANS104 Test Data
test_data.ans104 = {
    valid_bundle = {
        id = "bundle_1234567890abcdef1234567890abcdef1234567890abcdef",
        items = {
            {
                id = "item_1_abcdef1234567890abcdef1234567890abcdef123456",
                owner = "owner_address_1234567890abcdef1234567890abcdef",
                target = "target_process_12345678901234567890123456789012",
                data = "SGVsbG8gZnJvbSBBTlMxMDQ=", -- "Hello from ANS104" in base64
                tags = {
                    {name = "Content-Type", value = "text/plain"},
                    {name = "Action", value = "eval"}
                },
                signature = "signature_data_for_item_1"
            },
            {
                id = "item_2_567890123456789012345678901234567890123456",
                owner = "owner_address_567890123456789012345678901234567",
                target = "target_process_abcdef1234567890abcdef1234567890",
                data = "eyJhY3Rpb24iOiAic2VuZCIsICJkYXRhIjogInRlc3QifQ==", -- JSON data in base64
                tags = {
                    {name = "Content-Type", value = "application/json"},
                    {name = "Action", value = "send"}
                },
                signature = "signature_data_for_item_2"
            }
        },
        signature = "bundle_signature_data_here"
    },
    
    malformed_bundle = {
        id = "malformed_bundle_id",
        items = {
            {
                -- Missing required fields
                data = "incomplete_item_data"
            }
        }
    },
    
    invalid_signature = {
        id = "invalid_sig_bundle",
        items = {
            {
                id = "item_invalid_sig",
                owner = "test_owner",
                data = "test_data",
                signature = "invalid_signature_format_!@#$%"
            }
        },
        signature = "invalid_bundle_signature"
    }
}

-- Performance Test Data
test_data.performance = {
    benchmarks = {
        http_request_targets = {
            {
                name = "small_response",
                url = "/api/small",
                expected_size = 256,
                target_time_ms = 5
            },
            {
                name = "medium_response", 
                url = "/api/medium",
                expected_size = 8192,
                target_time_ms = 15
            },
            {
                name = "large_response",
                url = "/api/large", 
                expected_size = 262144, -- 256KB
                target_time_ms = 100
            }
        },
        
        concurrent_load = {
            users = 50,
            requests_per_user = 10,
            ramp_up_time = 5, -- seconds
            target_response_time = 50 -- ms
        },
        
        memory_thresholds = {
            startup_mb = 10,
            per_request_kb = 5,
            max_increase_mb = 100,
            gc_efficiency = 0.9
        }
    },
    
    stress_data = {
        large_json = {
            processes = {}
        },
        
        deep_nested = {
            level1 = {
                level2 = {
                    level3 = {
                        level4 = {
                            level5 = {
                                data = "deeply nested test data"
                            }
                        }
                    }
                }
            }
        },
        
        unicode_strings = {
            "Hello 世界",
            "Здравствуй мир", 
            "🚀 Emoji test 🎉",
            "Ñoño niño año",
            "Iñtërnâtiônàlizætiøn"
        }
    }
}

-- Generate large performance test data
for i = 1, 1000 do
    table.insert(test_data.performance.stress_data.large_json.processes, {
        id = string.format("stress_process_%04d_%s", i, string.rep("a", 32)),
        type = i % 3 == 0 and "aos" or "lua",
        status = i % 4 == 0 and "idle" or "active",
        memory_usage = math.random(100000, 5000000),
        created_at = 1672531200 + i * 60
    })
end

-- Security Test Data
test_data.security = {
    malicious_inputs = {
        xss_attempts = {
            '<script>alert("xss")</script>',
            'javascript:alert("xss")',
            '<img src="x" onerror="alert(\'xss\')" />',
            '"><script>alert("xss")</script>'
        },
        
        injection_attempts = {
            "'; DROP TABLE processes; --",
            "1' OR '1'='1",
            "admin'/*",
            "UNION SELECT * FROM users--"
        },
        
        path_traversal = {
            "../../etc/passwd",
            "..\\..\\windows\\system32\\config\\sam",
            "/etc/shadow",
            "../../../../proc/self/environ",
            "file:///etc/hosts"
        },
        
        buffer_overflow = {
            string.rep("A", 65536),
            string.rep("X", 1048576), -- 1MB
            "\x00" .. string.rep("B", 1000),
            string.rep("\xff", 2048)
        },
        
        format_strings = {
            "%s%s%s%s%s%s%s%s%s%s",
            "%n%n%n%n%n",
            "%x%x%x%x%x%x%x%x"
        }
    },
    
    vulnerable_patterns = {
        private_key_exposure = {
            "-----BEGIN PRIVATE KEY-----",
            "-----BEGIN RSA PRIVATE KEY-----",
            '"d":"[A-Za-z0-9_-]+"',
            '"private_key"'
        },
        
        sensitive_data = {
            "password",
            "secret",
            "token", 
            "api_key",
            "credential"
        },
        
        file_inclusion = {
            "include(",
            "require(",
            "dofile(",
            "loadfile("
        }
    }
}

return test_data