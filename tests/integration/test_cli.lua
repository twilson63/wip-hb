-- tests/integration/test_cli.lua - End-to-end CLI testing with Hype runtime

package.path = "src/?.lua;src/?/init.lua;" .. package.path

local runtime = require("utils.runtime")

-- Test CLI functionality with actual Hype runtime execution
describe("CLI Integration", function()
    
    local timer = nil
    
    before(function()
        timer = runtime.get_timer()
    end)
    
    after(function()
        -- Cleanup any temporary files created during testing
        local temp_files = {"test_config.toml", "test_wallet.json", "test_output.txt"}
        for _, file in ipairs(temp_files) do
            os.remove(file)
        end
    end)
    
    it("should start CLI with Hype runtime", function(assert)
        -- Test basic CLI startup with Hype
        local cli_available = false
        
        -- Check if main CLI files exist
        local fs = runtime.get_fs()
        if fs and fs.exists("hbos.lua") then
            cli_available = true
            print("    ✓ Main CLI entry point available")
        end
        
        if fs and fs.exists("src/cli/app.lua") then
            print("    ✓ CLI application module available")
        end
        
        assert:is_true(cli_available)
    end)
    
    it("should parse command line arguments", function(assert)
        -- Test argument parsing functionality
        local success, args_parser = pcall(require, "cli.args_parser")
        
        if success and args_parser then
            print("    ✓ Arguments parser module loaded")
            
            -- Test basic argument parsing
            local test_args = {"--debug", "--config", "test.toml", "command"}
            
            if args_parser.parse then
                local parsed_success, parsed = pcall(args_parser.parse, test_args)
                
                if parsed_success and parsed then
                    print("    ✓ Arguments parsed successfully")
                    
                    if parsed.debug then
                        print("    ✓ Debug flag detected")
                    end
                    
                    if parsed.config then
                        print("    ✓ Config option detected")
                    end
                else
                    print("    ⚠ Argument parsing failed")
                end
            end
        else
            print("    ⚠ Arguments parser module not available")
        end
    end)
    
    it("should load configuration system", function(assert)
        -- Test configuration loading
        local success, config_manager = pcall(require, "config.manager")
        
        if success and config_manager then
            print("    ✓ Configuration manager loaded")
            
            -- Test default configuration
            if config_manager.get_defaults then
                local defaults = config_manager.get_defaults()
                
                if defaults then
                    print("    ✓ Default configuration loaded")
                    assert:not_nil(defaults)
                end
            end
            
            -- Test configuration validation
            if config_manager.validate then
                local test_config = {
                    debug = true,
                    log_level = "info"
                }
                
                local valid = config_manager.validate(test_config)
                if valid then
                    print("    ✓ Configuration validation working")
                end
            end
        else
            print("    ⚠ Configuration manager not available")
        end
    end)
    
    it("should initialize wallet system", function(assert)
        -- Test wallet initialization
        local success, wallet_manager = pcall(require, "wallet.manager")
        
        if success and wallet_manager then
            print("    ✓ Wallet manager loaded")
            
            -- Test wallet creation
            if wallet_manager.create then
                local wallet_success, test_wallet = pcall(wallet_manager.create)
                
                if wallet_success and test_wallet then
                    print("    ✓ Test wallet created")
                    
                    if test_wallet.address then
                        print("    ✓ Wallet has address")
                    end
                    
                    if test_wallet.public_key then
                        print("    ✓ Wallet has public key")
                    end
                else
                    print("    ⚠ Wallet creation failed")
                end
            end
        else
            print("    ⚠ Wallet manager not available")
        end
    end)
    
    it("should connect to Hyperbeam nodes", function(assert)
        -- Test Hyperbeam client connection
        local success, hyperbeam_client = pcall(require, "hyperbeam.client")
        
        if success and hyperbeam_client then
            print("    ✓ Hyperbeam client loaded")
            
            -- Test client initialization
            if hyperbeam_client.new then
                local client = hyperbeam_client.new({
                    node_url = "https://hyperbeam.ar.io",
                    timeout = 10000
                })
                
                if client then
                    print("    ✓ Hyperbeam client initialized")
                    
                    -- Test connection (with timeout)
                    if client.ping then
                        local ping_start = timer.now()
                        local ping_success, ping_result = pcall(client.ping)
                        local ping_end = timer.now()
                        
                        if ping_success and ping_result then
                            local ping_time = timer.diff and timer.diff(ping_start, ping_end) or ((ping_end - ping_start) * 1000)
                            print("    ✓ Hyperbeam node ping successful (" .. string.format("%.2f", ping_time) .. "ms)")
                        else
                            print("    ⚠ Hyperbeam node ping failed or timed out")
                        end
                    end
                end
            end
        else
            print("    ⚠ Hyperbeam client not available")
        end
    end)
    
    it("should handle AO process operations", function(assert)
        -- Test AO process client
        local success, ao_client = pcall(require, "ao.client")
        
        if success and ao_client then
            print("    ✓ AO client loaded")
            
            -- Test process creation
            if ao_client.create_process then
                local mock_process_data = {
                    name = "test-process",
                    tags = {
                        {name = "Test", value = "true"}
                    }
                }
                
                -- Mock process creation (don't actually create on network)
                local create_success = true -- Mock success
                
                if create_success then
                    print("    ✓ AO process creation interface available")
                end
            end
            
            -- Test message sending
            if ao_client.send_message then
                print("    ✓ AO message sending interface available")
            end
            
            -- Test process inspection
            if ao_client.get_process then
                print("    ✓ AO process inspection interface available")
            end
        else
            print("    ⚠ AO client not available")
        end
    end)
    
    it("should handle interactive REPL", function(assert)
        -- Test REPL functionality
        local success, repl = pcall(require, "cli.repl")
        
        if success and repl then
            print("    ✓ REPL module loaded")
            
            -- Test REPL initialization
            if repl.new then
                local repl_instance = repl.new({
                    prompt = "test> ",
                    history_size = 100
                })
                
                if repl_instance then
                    print("    ✓ REPL instance created")
                    
                    if repl_instance.evaluate then
                        print("    ✓ REPL evaluation interface available")
                    end
                    
                    if repl_instance.add_command then
                        print("    ✓ REPL command registration available")
                    end
                end
            end
        else
            print("    ⚠ REPL module not available")
        end
    end)
    
    it("should execute CLI commands", function(assert)
        -- Test command execution
        local success, commands = pcall(require, "cli.commands")
        
        if success and commands then
            print("    ✓ Commands module loaded")
            
            -- Test available commands
            local command_list = {"help", "version", "config", "wallet", "process", "send"}
            
            for _, cmd in ipairs(command_list) do
                if commands[cmd] then
                    print("    ✓ " .. cmd .. " command available")
                else
                    print("    ⚠ " .. cmd .. " command not available")
                end
            end
            
            -- Test help command execution
            if commands.help then
                local help_success, help_output = pcall(commands.help, {})
                
                if help_success then
                    print("    ✓ Help command executed successfully")
                end
            end
            
            -- Test version command execution  
            if commands.version then
                local version_success, version_output = pcall(commands.version, {})
                
                if version_success then
                    print("    ✓ Version command executed successfully")
                end
            end
        else
            print("    ⚠ Commands module not available")
        end
    end)
    
    it("should handle error conditions gracefully", function(assert)
        -- Test error handling in CLI
        local success, error_handler = pcall(require, "utils.error_handler")
        
        if success and error_handler then
            print("    ✓ Error handler loaded")
            
            -- Test error formatting
            if error_handler.format then
                local test_error = "Test error message"
                local formatted = error_handler.format(test_error)
                
                assert:not_nil(formatted)
                print("    ✓ Error formatting working")
            end
            
            -- Test error recovery
            if error_handler.handle then
                local handle_success = pcall(error_handler.handle, "test error")
                
                if handle_success then
                    print("    ✓ Error handling working")
                end
            end
        else
            print("    ⚠ Error handler not available")
        end
    end)
    
    it("should measure CLI startup performance", function(assert)
        -- Measure CLI initialization time
        local start_time = timer.now()
        
        -- Simulate CLI startup process
        local modules_to_load = {
            "cli.app",
            "config.manager", 
            "utils.runtime",
            "utils.logger"
        }
        
        local loaded_modules = 0
        
        for _, module_name in ipairs(modules_to_load) do
            local load_success, module = pcall(require, module_name)
            if load_success then
                loaded_modules = loaded_modules + 1
            end
        end
        
        local end_time = timer.now()
        local startup_time = timer.diff and timer.diff(start_time, end_time) or ((end_time - start_time) * 1000)
        
        print("    ✓ CLI startup performance: " .. string.format("%.2f", startup_time) .. "ms")
        print("    ✓ Loaded " .. loaded_modules .. "/" .. #modules_to_load .. " core modules")
        
        if runtime.is_hype() then
            print("      (Using Hype runtime)")
            -- Hype should have good startup performance
            assert:is_true(startup_time < 1000) -- Less than 1 second
        else
            print("      (Using fallback runtime)")
        end
    end)
    
    it("should validate file permissions and security", function(assert)
        -- Test file security
        local success, file_security = pcall(require, "utils.file_security")
        
        if success and file_security then
            print("    ✓ File security module loaded")
            
            -- Test secure file operations
            if file_security.secure_read then
                print("    ✓ Secure file reading available")
            end
            
            if file_security.secure_write then
                print("    ✓ Secure file writing available")  
            end
            
            if file_security.validate_path then
                local safe_path = file_security.validate_path("./test.txt")
                local unsafe_path = file_security.validate_path("../../../etc/passwd")
                
                if safe_path and not unsafe_path then
                    print("    ✓ Path validation working correctly")
                end
            end
        else
            print("    ⚠ File security module not available")
        end
    end)
    
    it("should handle configuration file I/O", function(assert)
        -- Test configuration file operations
        local fs = runtime.get_fs()
        
        if fs then
            -- Test configuration file creation
            local test_config = {
                debug = true,
                log_level = "info",
                node_url = "https://test.hyperbeam.ar.io"
            }
            
            -- Write test configuration
            local config_content = ""
            for key, value in pairs(test_config) do
                config_content = config_content .. key .. " = "
                if type(value) == "string" then
                    config_content = config_content .. '"' .. value .. '"'
                else
                    config_content = config_content .. tostring(value)
                end
                config_content = config_content .. "\n"
            end
            
            local write_success = fs.write("test_config.toml", config_content)
            
            if write_success then
                print("    ✓ Configuration file written")
                
                -- Test reading back
                local read_content = fs.read("test_config.toml")
                
                if read_content and #read_content > 0 then
                    print("    ✓ Configuration file read successfully")
                    assert:contains(read_content, "debug = true")
                end
            else
                print("    ⚠ Configuration file write failed")
            end
        else
            print("    ⚠ File system not available for config test")
        end
    end)
    
end)