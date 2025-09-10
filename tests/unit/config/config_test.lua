--[[
Unit Tests for Configuration System
Tests for configuration loading, validation, and merging
]]

local TestFramework = require('tests.framework')
TestFramework.init()

local config = require('src.config.config')
local defaults = require('src.config.defaults')

local suite = TestFramework.suite("Configuration System")

describe("Configuration Loading", function()
    local fs_mock
    
    setup(function()
        fs_mock = mock.mock_filesystem()
    end)
    
    teardown(function()
        mock.restore_all()
    end)
    
    it("should load default configuration", function()
        local cfg, validation = config.load({})
        
        assert.is_not_nil(cfg)
        assert.is_true(validation:is_valid())
        assert.equal(cfg.url, defaults.url)
        assert.equal(cfg.wallet, defaults.wallet)
        assert.equal(cfg.timeout, defaults.timeout)
    end)
    
    it("should handle help flag", function()
        local cfg, validation = config.load({"--help"})
        
        assert.is_true(cfg.help_requested)
        assert.is_not_nil(cfg.help_text)
        assert.is_true(validation:is_valid())
    end)
    
    it("should handle version flag", function()
        local cfg, validation = config.load({"--version"})
        
        assert.is_true(cfg.version_requested)
        assert.is_not_nil(cfg.version_text)
        assert.is_true(validation:is_valid())
    end)
    
    it("should parse command line arguments", function()
        local cfg, validation = config.load({
            "--url", "https://custom.example.com",
            "--wallet", "custom-wallet.json",
            "--debug",
            "--timeout", "60",
            "test_process_123"
        })
        
        assert.is_true(validation:is_valid())
        assert.equal(cfg.url, "https://custom.example.com")
        assert.equal(cfg.wallet, "custom-wallet.json")
        assert.is_true(cfg.debug)
        assert.equal(cfg.timeout, 60)
        assert.equal(cfg.positional[1], "test_process_123")
    end)
    
    it("should load configuration from file", function()
        -- Create test config file
        local config_content = [[
return {
    url = "https://file-config.example.com",
    wallet = "file-wallet.json",
    debug = false,
    timeout = 45
}
]]
        fs_mock.create_file("/test/config.lua", config_content)
        
        local cfg, validation = config.load({"--config", "/test/config.lua"})
        
        assert.is_true(validation:is_valid())
        assert.equal(cfg.url, "https://file-config.example.com")
        assert.equal(cfg.wallet, "file-wallet.json")
        assert.equal(cfg.timeout, 45)
    end)
    
    it("should merge configuration sources in priority order", function()
        -- Create config file
        local config_content = [[
return {
    url = "https://file-config.example.com",
    wallet = "file-wallet.json",
    timeout = 45
}
]]
        fs_mock.create_file("/test/priority-config.lua", config_content)
        
        -- Command line should override file config
        local cfg, validation = config.load({
            "--config", "/test/priority-config.lua",
            "--url", "https://cli-override.example.com",
            "--debug"
        })
        
        assert.is_true(validation:is_valid())
        assert.equal(cfg.url, "https://cli-override.example.com")  -- CLI override
        assert.equal(cfg.wallet, "file-wallet.json")                -- From file
        assert.equal(cfg.timeout, 45)                               -- From file
        assert.is_true(cfg.debug)                                   -- From CLI
    end)
    
    it("should validate required fields", function()
        local cfg, validation = config.load({
            "--wallet", ""  -- Empty wallet path should fail
        })
        
        assert.is_false(validation:is_valid())
        assert.contains(validation:get_messages(), "wallet")
    end)
    
    it("should validate URL format", function()
        local cfg, validation = config.load({
            "--url", "invalid-url"
        })
        
        assert.is_false(validation:is_valid())
        assert.contains(validation:get_messages(), "Invalid URL")
    end)
    
    it("should validate numeric values", function()
        local cfg, validation = config.load({
            "--timeout", "invalid-number"
        })
        
        assert.is_false(validation:is_valid())
        assert.contains(validation:get_messages(), "timeout")
    end)
    
    it("should handle environment variables", function()
        -- Mock environment
        local original_getenv = os.getenv
        os.getenv = function(name)
            if name == "HBOS_URL" then
                return "https://env-config.example.com"
            elseif name == "HBOS_DEBUG" then
                return "true"
            end
            return original_getenv(name)
        end
        
        local cfg, validation = config.load({})
        
        -- Restore original
        os.getenv = original_getenv
        
        assert.is_true(validation:is_valid())
        assert.equal(cfg.url, "https://env-config.example.com")
        assert.is_true(cfg.debug)
    end)
    
    it("should handle missing config file gracefully", function()
        local cfg, validation = config.load({
            "--config", "/nonexistent/config.lua"
        })
        
        -- Should still be valid with defaults and warnings
        assert.is_true(validation:is_valid())
        assert.greater_than(#validation.warnings, 0)
    end)
    
    it("should deep copy configuration", function()
        local original = {
            nested = {
                value = 42
            }
        }
        
        local copy = config._deep_copy(original)
        copy.nested.value = 100
        
        assert.equal(original.nested.value, 42)  -- Original unchanged
        assert.equal(copy.nested.value, 100)     -- Copy changed
    end)
end)

describe("Configuration Validation", function()
    it("should validate wallet file exists", function()
        local cfg, validation = config.load({
            "--wallet", "/nonexistent/wallet.json"
        })
        
        assert.is_false(validation:is_valid())
        assert.contains(validation:get_messages(), "Wallet file not found")
    end)
    
    it("should validate process ID format", function()
        local cfg, validation = config.load({
            "invalid_process_id_too_short"
        })
        
        assert.is_false(validation:is_valid())
        assert.contains(validation:get_messages(), "Invalid process ID format")
    end)
    
    it("should validate timeout ranges", function()
        local cfg, validation = config.load({
            "--timeout", "-1"
        })
        
        assert.is_false(validation:is_valid())
        assert.contains(validation:get_messages(), "Timeout must be positive")
    end)
    
    it("should validate retry parameters", function()
        local cfg, validation = config.load({
            "--max-retries", "100"
        })
        
        assert.is_false(validation:is_valid())
        assert.contains(validation:get_messages(), "max_retries must be between 0 and 10")
    end)
end)

describe("Configuration Summary", function()
    it("should generate readable configuration summary", function()
        local cfg, validation = config.load({
            "--url", "https://test.example.com",
            "--wallet", "test-wallet.json",
            "--debug"
        })
        
        local summary = config.summary(cfg)
        
        assert.is_string(summary)
        assert.contains(summary, "https://test.example.com")
        assert.contains(summary, "test-wallet.json")
        assert.contains(summary, "debug: true")
    end)
end)

return suite