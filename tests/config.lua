-- tests/config.lua - Test configuration for Hype runtime testing

local config = {
    -- Test execution settings
    execution = {
        timeout = 30000,              -- Default test timeout in ms
        retry_attempts = 3,           -- Number of retry attempts for flaky tests
        parallel = false,             -- Whether to run tests in parallel
        fail_fast = false,            -- Stop on first failure
        verbose = os.getenv("VERBOSE") == "true" or os.getenv("HYPE_TEST_VERBOSE") == "true"
    },
    
    -- Runtime detection and requirements
    runtime = {
        require_hype = os.getenv("REQUIRE_HYPE") == "true",
        require_ans104 = os.getenv("REQUIRE_ANS104") == "true",
        fallback_mode = os.getenv("HYPE_FALLBACK_MODE") == "true",
        hype_version_min = "0.1.0",
        
        -- Required Hype modules
        required_modules = {
            "http",
            "json", 
            "crypto"
        },
        
        -- Optional Hype modules
        optional_modules = {
            "fs",
            "kv",
            "time",
            "signal",
            "websocket"
        },
        
        -- Required plugins
        required_plugins = {
            "hype-plugin-ans104"
        }
    },
    
    -- Test categories and their settings
    categories = {
        unit = {
            enabled = true,
            timeout = 10000,
            patterns = {
                "tests/unit/**/*_test.lua",
                "tests/unit/**/test_*.lua"
            }
        },
        
        integration = {
            enabled = true,
            timeout = 30000,
            require_network = true,
            patterns = {
                "tests/integration/**/*_test.lua",
                "tests/integration/**/test_*.lua"
            }
        },
        
        performance = {
            enabled = true,
            timeout = 60000,
            benchmark = os.getenv("BENCHMARK") == "true",
            patterns = {
                "tests/performance/**/*_test.lua",
                "tests/performance/**/test_*.lua"
            }
        },
        
        security = {
            enabled = true,
            timeout = 20000,
            patterns = {
                "tests/security/**/*_test.lua",
                "tests/security/**/test_*.lua"
            }
        }
    },
    
    -- Network configuration for integration tests
    network = {
        -- Test endpoints
        endpoints = {
            httpbin = "https://httpbin.org",
            jsonplaceholder = "https://jsonplaceholder.typicode.com",
            hyperbeam_public = "https://hyperbeam.ar.io"
        },
        
        -- Timeout settings
        timeouts = {
            connection = 5000,      -- Connection timeout
            request = 10000,        -- Request timeout
            response = 15000        -- Response timeout
        },
        
        -- Retry settings for network tests
        retry = {
            attempts = 3,
            delay = 1000,           -- Initial delay between retries
            backoff = 2.0           -- Backoff multiplier
        },
        
        -- Rate limiting
        rate_limit = {
            requests_per_second = 10,
            burst_size = 5
        }
    },
    
    -- Performance benchmarking settings
    performance = {
        -- Performance targets
        targets = {
            startup_time = 500,         -- ms
            module_load_time = 100,     -- ms total
            json_encode_time = 0.5,     -- ms per operation
            json_decode_time = 0.5,     -- ms per operation
            http_request_time = 2000,   -- ms
            memory_per_request = 100,   -- KB
            memory_baseline = 2048      -- KB
        },
        
        -- Benchmark iterations
        iterations = {
            micro = 1000,       -- Micro benchmarks
            small = 100,        -- Small operations
            medium = 50,        -- Medium operations
            large = 10,         -- Large operations
            network = 5         -- Network operations
        },
        
        -- Performance comparison
        compare_implementations = true,
        generate_charts = os.getenv("GENERATE_CHARTS") == "true"
    },
    
    -- Mock and fixture settings
    mocking = {
        enable_http_mocks = true,
        enable_crypto_mocks = false,
        mock_network_delay = 50,    -- ms
        mock_failure_rate = 0.05,   -- 5% of requests fail
        
        -- Mock data directory
        fixtures_dir = "tests/fixtures",
        
        -- Default mock responses
        default_responses = {
            get = {status = 200, body = '{"mock": true}'},
            post = {status = 201, body = '{"created": true}'},
            put = {status = 200, body = '{"updated": true}'},
            delete = {status = 204, body = ''}
        }
    },
    
    -- Logging and reporting
    reporting = {
        -- Output formats
        formats = {
            console = true,
            json = os.getenv("JSON_OUTPUT") == "true",
            html = os.getenv("HTML_REPORT") == "true",
            junit = os.getenv("JUNIT_OUTPUT") == "true"
        },
        
        -- Report files
        output_files = {
            json = "test-results.json",
            html = "test-report.html",
            junit = "test-results.xml",
            performance = "performance-report.json"
        },
        
        -- What to include in reports
        include = {
            performance_data = true,
            memory_usage = true,
            stack_traces = true,
            environment_info = true,
            runtime_capabilities = true
        },
        
        -- Console output settings
        console = {
            colors = os.getenv("NO_COLOR") ~= "true",
            progress_bar = true,
            show_skipped = true,
            show_timing = true
        }
    },
    
    -- CI/CD specific settings
    ci = {
        is_ci = os.getenv("CI") == "true" or os.getenv("HYPE_TEST_MODE") == "ci",
        
        -- CI-specific timeouts (longer for slower CI environments)
        timeouts = {
            test_timeout = 60000,       -- 1 minute per test
            suite_timeout = 600000,     -- 10 minutes per suite
            total_timeout = 1800000     -- 30 minutes total
        },
        
        -- Artifact collection
        artifacts = {
            collect_logs = true,
            collect_performance_data = true,
            collect_memory_dumps = false,
            collect_crash_dumps = true
        },
        
        -- Notification settings
        notifications = {
            on_failure = true,
            on_success = false,
            include_performance = true
        }
    },
    
    -- Security testing settings
    security = {
        -- Secret detection
        check_secrets = true,
        secret_patterns = {
            "password",
            "secret",
            "key",
            "token",
            "credential"
        },
        
        -- File permission checks
        check_permissions = true,
        safe_permissions = {
            config_files = "644",
            executables = "755",
            temp_files = "600"
        },
        
        -- Network security
        allow_insecure_connections = false,
        verify_ssl_certificates = true,
        
        -- Input validation
        test_injection_attacks = true,
        test_path_traversal = true
    },
    
    -- Cleanup settings
    cleanup = {
        remove_temp_files = true,
        clear_cache = os.getenv("CLEAR_CACHE") == "true",
        reset_state = true,
        garbage_collect = true,
        
        -- Files to preserve for debugging
        preserve_on_failure = {
            "test-logs.txt",
            "crash-dump.txt",
            "memory-profile.json"
        }
    },
    
    -- Platform-specific settings
    platforms = {
        linux = {
            enabled = true,
            specific_tests = {}
        },
        macos = {
            enabled = true,
            specific_tests = {}
        },
        windows = {
            enabled = true,
            path_separator = "\\",
            specific_tests = {}
        }
    }
}

-- Helper functions for config access
function config.get_timeout(category, default)
    category = category or "execution"
    if config.ci.is_ci and config.ci.timeouts[category .. "_timeout"] then
        return config.ci.timeouts[category .. "_timeout"]
    end
    return config[category] and config[category].timeout or default or config.execution.timeout
end

function config.is_category_enabled(category)
    return config.categories[category] and config.categories[category].enabled
end

function config.get_performance_target(metric)
    return config.performance.targets[metric]
end

function config.should_mock(service)
    if service == "http" then
        return config.mocking.enable_http_mocks
    elseif service == "crypto" then
        return config.mocking.enable_crypto_mocks
    end
    return false
end

function config.get_network_config()
    return config.network
end

function config.is_ci()
    return config.ci.is_ci
end

-- Environment variable overrides
local function apply_env_overrides()
    -- Test execution overrides
    if os.getenv("TEST_TIMEOUT") then
        config.execution.timeout = tonumber(os.getenv("TEST_TIMEOUT"))
    end
    
    if os.getenv("FAIL_FAST") == "true" then
        config.execution.fail_fast = true
    end
    
    if os.getenv("PARALLEL") == "true" then
        config.execution.parallel = true
    end
    
    -- Network overrides
    if os.getenv("REQUEST_TIMEOUT") then
        config.network.timeouts.request = tonumber(os.getenv("REQUEST_TIMEOUT"))
    end
    
    if os.getenv("RETRY_ATTEMPTS") then
        config.network.retry.attempts = tonumber(os.getenv("RETRY_ATTEMPTS"))
    end
    
    -- Performance overrides
    if os.getenv("BENCHMARK_ITERATIONS") then
        local iterations = tonumber(os.getenv("BENCHMARK_ITERATIONS"))
        for k, _ in pairs(config.performance.iterations) do
            config.performance.iterations[k] = iterations
        end
    end
    
    -- Reporting overrides
    if os.getenv("NO_COLOR") == "true" then
        config.reporting.console.colors = false
    end
    
    if os.getenv("QUIET") == "true" then
        config.execution.verbose = false
        config.reporting.console.progress_bar = false
    end
end

-- Apply environment overrides
apply_env_overrides()

return config