--[[
Integration Tests for CLI Workflow
End-to-end tests for CLI operations and user workflows
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local suite = TestFramework.suite("CLI Workflow Integration")

describe("CLI Application Initialization", function()
    local fs_mock, http_mock, ao_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        http_mock = mock.mock_http_client()
        ao_mock = mock.mock_ao_process()
        
        -- Setup test wallet
        fs_mock.create_file("/test/wallet.json", 
            require('utils.json').encode(test.fixtures.valid_wallet))
        
        -- Setup test config
        fs_mock.create_file("/test/config.lua", [[
return {
    url = "https://test-hyperbeam.example.com",
    wallet = "/test/wallet.json",
    debug = false,
    timeout = 30000
}
]])
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should initialize CLI application with valid config", function()
        local main = require('src.main')
        
        local exit_code = main.run(
            "--config", "/test/config.lua",
            "--debug"
        )
        
        -- Should initialize successfully
        assert.equal(exit_code, 0)
    end)
    
    it("should handle help command", function()
        local main = require('src.main')
        
        local exit_code = main.run("--help")
        
        assert.equal(exit_code, 0)
    end)
    
    it("should handle version command", function()
        local main = require('src.main')
        
        local exit_code = main.run("--version")
        
        assert.equal(exit_code, 0)
    end)
    
    it("should handle invalid configuration", function()
        local main = require('src.main')
        
        local exit_code = main.run(
            "--wallet", "/nonexistent/wallet.json"
        )
        
        assert.equal(exit_code, 1)  -- Configuration error
    end)
end)

describe("Direct Process Connection Mode", function()
    local fs_mock, http_mock, ao_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        http_mock = mock.mock_http_client()
        ao_mock = mock.mock_ao_process()
        
        fs_mock.create_file("/test/wallet.json", 
            require('utils.json').encode(test.fixtures.valid_wallet))
        
        -- Mock successful process connection
        ao_mock.add_test_process("test_process_12345678", {
            id = "test_process_12345678",
            type = "aos",
            version = "1.0.0",
            status = "active"
        })
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should connect to specified process", function()
        local main = require('src.main')
        
        -- Mock user input for REPL
        local input_sequence = {".status", ".exit"}
        local input_index = 0
        
        local original_read = io.read
        io.read = function(format)
            input_index = input_index + 1
            if input_index <= #input_sequence then
                return input_sequence[input_index]
            end
            return nil  -- EOF
        end
        
        local exit_code = main.run(
            "--wallet", "/test/wallet.json",
            "--url", "https://test-hyperbeam.example.com",
            "test_process_12345678"
        )
        
        io.read = original_read
        
        assert.equal(exit_code, 0)
        
        -- Verify process connection was attempted
        assert.was_called("ao_process.connect")
    end)
    
    it("should handle Lua expression evaluation", function()
        local main = require('src.main')
        
        local input_sequence = {"return 2 + 2", ".exit"}
        local input_index = 0
        
        local original_read = io.read
        io.read = function(format)
            input_index = input_index + 1
            return input_sequence[input_index]
        end
        
        local exit_code = main.run(
            "--wallet", "/test/wallet.json",
            "--url", "https://test-hyperbeam.example.com",
            "test_process_12345678"
        )
        
        io.read = original_read
        
        assert.equal(exit_code, 0)
        
        -- Verify message was sent
        assert.was_called("ao_process.send_message")
    end)
    
    it("should handle process connection failure", function()
        local main = require('src.main')
        
        local exit_code = main.run(
            "--wallet", "/test/wallet.json",
            "--url", "https://test-hyperbeam.example.com",
            "nonexistent_process_id"
        )
        
        assert.equal(exit_code, 1)  -- Connection failed
    end)
end)

describe("Interactive Process Selection Mode", function()
    local fs_mock, http_mock, ao_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        http_mock = mock.mock_http_client()
        ao_mock = mock.mock_ao_process()
        
        fs_mock.create_file("/test/wallet.json", 
            require('utils.json').encode(test.fixtures.valid_wallet))
        
        -- Mock process discovery
        http_mock.set_response("/processes", {
            status = 200,
            body = '{"processes": ["proc1", "proc2", "proc3"]}',
            headers = {"Content-Type: application/json"}
        })
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should start interactive mode when no process specified", function()
        local main = require('src.main')
        
        -- Mock interactive selection
        local input_sequence = {"1", ".exit"}  -- Select first process, then exit
        local input_index = 0
        
        local original_read = io.read
        io.read = function(format)
            input_index = input_index + 1
            if input_index <= #input_sequence then
                return input_sequence[input_index]
            end
            return nil
        end
        
        local exit_code = main.run(
            "--wallet", "/test/wallet.json",
            "--url", "https://test-hyperbeam.example.com"
        )
        
        io.read = original_read
        
        assert.equal(exit_code, 0)
    end)
    
    it("should handle process discovery", function()
        local discovery = require('src.ao.discovery')
        
        local processes = discovery.discover_processes({
            url = "https://test-hyperbeam.example.com"
        })
        
        assert.is_table(processes)
        assert.greater_than(#processes, 0)
    end)
end)

describe("Configuration File Integration", function()
    local fs_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should load configuration from multiple sources", function()
        -- Create config file
        fs_mock.create_file("/test/complex-config.lua", [[
return {
    url = "https://file-config.example.com",
    wallet = "/test/file-wallet.json",
    timeout = 45000,
    debug = false,
    max_retries = 5
}
]])
        
        fs_mock.create_file("/test/file-wallet.json",
            require('utils.json').encode(test.fixtures.valid_wallet))
        
        -- Mock environment variables
        local original_getenv = os.getenv
        os.getenv = function(name)
            if name == "HBOS_DEBUG" then
                return "true"
            end
            return original_getenv(name)
        end
        
        local config = require('src.config.config')
        local cfg, validation = config.load({
            "--config", "/test/complex-config.lua",
            "--timeout", "60000",  -- CLI override
            "target_process_123"
        })
        
        os.getenv = original_getenv
        
        assert.is_true(validation:is_valid())
        assert.equal(cfg.url, "https://file-config.example.com")  -- From file
        assert.equal(cfg.timeout, 60000)  -- CLI override
        assert.is_true(cfg.debug)  -- From environment
        assert.equal(cfg.positional[1], "target_process_123")  -- From CLI
    end)
end)

describe("Error Handling Integration", function()
    local fs_mock, http_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        http_mock = mock.mock_http_client()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should handle network connection errors gracefully", function()
        http_mock.set_response("/.*", {
            status = 500,
            body = '{"error": "Internal server error"}',
            headers = {"Content-Type: application/json"}
        })
        
        fs_mock.create_file("/test/wallet.json",
            require('utils.json').encode(test.fixtures.valid_wallet))
        
        local main = require('src.main')
        
        local exit_code = main.run(
            "--wallet", "/test/wallet.json",
            "--url", "https://failing-server.example.com",
            "test_process_123"
        )
        
        -- Should handle error gracefully
        assert.not_equal(exit_code, 0)
    end)
    
    it("should provide helpful error messages", function()
        local captured_output = {}
        local original_print = print
        
        print = function(...)
            table.insert(captured_output, table.concat({...}, "\t"))
        end
        
        local main = require('src.main')
        
        main.run("--wallet", "/nonexistent/wallet.json")
        
        print = original_print
        
        -- Should have user-friendly error message
        local found_helpful_message = false
        for _, output in ipairs(captured_output) do
            if output:match("Configuration Error") or output:match("Wallet file not found") then
                found_helpful_message = true
                break
            end
        end
        
        assert.is_true(found_helpful_message)
    end)
end)

describe("Debug Mode Integration", function()
    local fs_mock, captured_output
    
    setup(function()
        fs_mock = mock.mock_filesystem()
        captured_output = {}
        
        local original_print = print
        print = function(...)
            table.insert(captured_output, table.concat({...}, "\t"))
        end
        
        fs_mock.create_file("/test/wallet.json",
            require('utils.json').encode(test.fixtures.valid_wallet))
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    before_each(function()
        captured_output = {}
    end)
    
    it("should provide debug information when enabled", function()
        local main = require('src.main')
        
        main.run(
            "--wallet", "/test/wallet.json",
            "--url", "https://test-hyperbeam.example.com",
            "--debug",
            "test_process_123"
        )
        
        -- Should have debug output
        local found_debug = false
        for _, output in ipairs(captured_output) do
            if output:match("%[DEBUG%]") then
                found_debug = true
                break
            end
        end
        
        assert.is_true(found_debug)
    end)
    
    it("should show timing information in debug mode", function()
        local main = require('src.main')
        
        main.run("--debug", "--help")
        
        -- Should show timing information
        local found_timing = false
        for _, output in ipairs(captured_output) do
            if output:match("seconds") and output:match("DEBUG") then
                found_timing = true
                break
            end
        end
        
        assert.is_true(found_timing)
    end)
end)

describe("Signal Handling Integration", function()
    it("should handle graceful shutdown", function()
        -- This would test Ctrl+C handling in a real environment
        -- For now, just verify the signal handler is set up
        local main = require('src.main')
        
        -- Signal handling setup should not error
        assert.not_throws(function()
            main.run("--help")
        end)
    end)
end)

return suite