# HBOS Plugin Integration Guide

Comprehensive guide for integrating and developing plugins for HBOS, with focus on ANS-104 plugin and future extensibility.

## 🔌 Plugin System Overview

HBOS leverages the Hype runtime plugin system for extending functionality with native performance. Plugins are dynamically loaded modules that can provide additional capabilities while maintaining the core application's simplicity.

### Current Plugins

1. **hype-plugin-ans104** - Native ANS-104 message signing and verification
2. **Future plugins** - Wallet integrations, custom protocols, etc.

## 📦 ANS-104 Plugin Integration

### Installation and Setup

The ANS-104 plugin provides native message signing capabilities for Arweave's ANS-104 data format.

```bash
# Install ANS-104 plugin globally
hype plugin install hype-plugin-ans104

# Or install for current project only
hype plugin install hype-plugin-ans104 --local

# Verify installation
hype plugin list | grep ans104

# Test plugin functionality
hype run --plugins ans104 -e "print(require('ans104').VERSION)"
```

### Plugin Configuration

Configure the ANS-104 plugin through `hype.json`:

```json
{
  "plugins": [
    {
      "name": "hype-plugin-ans104",
      "version": ">=1.0.0",
      "required": true,
      "config": {
        "enable_hardware_acceleration": true,
        "signature_cache_size": 1000,
        "default_gateway": "https://arweave.net",
        "signing_algorithm": "RS256",
        "key_size_minimum": 2048,
        "secure_random": true,
        "performance_mode": "high"
      }
    }
  ]
}
```

### Using the ANS-104 Plugin

#### Basic Message Signing

```lua
-- Load ANS-104 plugin (available when running with --plugins ans104)
local ans104 = require('ans104')

-- Initialize with wallet
local wallet_path = "~/hbos.json"
local success, err = ans104.load_wallet(wallet_path)
if not success then
    error("Failed to load wallet: " .. err)
end

-- Create and sign message
local message = {
    action = "eval",
    data = "print('Hello, AO!')",
    target = "process-id-here"
}

local signed_message, sign_err = ans104.sign_message(message)
if signed_message then
    print("Message signed successfully")
    print("Message ID:", signed_message.id)
    print("Signature:", signed_message.signature:sub(1, 20) .. "...")
else
    print("Signing failed:", sign_err)
end
```

#### Advanced Plugin Features

```lua
-- Generate wallet optimized for ANS-104
local new_wallet = ans104.generate_wallet({
    algorithm = "RS256",
    key_size = 4096,
    hardware_random = true
})

-- Batch sign multiple messages (performance optimization)
local messages = {
    {action = "eval", data = "message1", target = "process1"},
    {action = "eval", data = "message2", target = "process2"},
    {action = "eval", data = "message3", target = "process3"}
}

local signed_batch, batch_err = ans104.sign_batch(messages)
if signed_batch then
    print("Batch signed:", #signed_batch, "messages")
    for i, signed in ipairs(signed_batch) do
        print("Message", i, "ID:", signed.id)
    end
end

-- Verify signatures with plugin acceleration
for _, signed in ipairs(signed_batch) do
    local valid, verification = ans104.verify_signature(signed)
    print("Message", signed.id, "valid:", valid)
    if verification.performance then
        print("  Verification time:", verification.performance.duration_ns, "ns")
    end
end
```

#### Plugin Performance Monitoring

```lua
-- Get plugin performance statistics
local stats = ans104.get_statistics()
print("Plugin Statistics:")
print("  Version:", stats.version)
print("  Total signatures:", stats.signatures_created)
print("  Total verifications:", stats.signatures_verified)
print("  Average signing time:", stats.avg_signing_time_ns, "ns")
print("  Hardware acceleration:", stats.hardware_acceleration and "enabled" or "disabled")

-- Reset statistics
ans104.reset_statistics()
```

### Plugin Integration in HBOS Code

#### Wallet Manager Integration

```lua
-- src/wallet/manager.lua
local runtime = require('src.utils.runtime')

local wallet_manager = {}

function wallet_manager.load_wallet(path)
    path = path or (os.getenv("HOME") .. "/hbos.json")
    
    -- Try ANS-104 plugin first for optimized loading
    local ans104_ok, ans104 = pcall(require, 'ans104')
    if ans104_ok then
        local success, err = ans104.load_wallet(path)
        if success then
            return true, {
                provider = "ans104_plugin",
                path = path,
                compatible = true,
                performance_tier = "native"
            }
        end
    end
    
    -- Fallback to custom wallet loading
    local crypto = runtime.get_crypto()
    local fs = runtime.get_fs()
    
    -- Validate file security
    local file_stats, stat_err = fs.stat(path)
    if not file_stats then
        return false, "Wallet file not found: " .. path
    end
    
    if file_stats.mode & 0x077 ~= 0 then
        return false, "Wallet file has insecure permissions. Run: chmod 600 " .. path
    end
    
    -- Load and parse JWK
    local wallet_data, read_err = fs.read_file(path)
    if not wallet_data then
        return false, "Failed to read wallet: " .. read_err
    end
    
    local json = runtime.get_json()
    local jwk, parse_err = json.decode(wallet_data)
    if not jwk then
        return false, "Failed to parse JWK: " .. parse_err
    end
    
    -- Validate with crypto module
    local valid, validation_err = crypto.validate_jwk(jwk)
    if not valid then
        return false, "Invalid JWK: " .. validation_err
    end
    
    return true, {
        provider = "fallback",
        path = path,
        jwk = jwk,
        compatible = true,
        performance_tier = "standard"
    }
end

function wallet_manager.sign_message(message)
    -- Try ANS-104 plugin first
    local ans104_ok, ans104 = pcall(require, 'ans104')
    if ans104_ok then
        return ans104.sign_message(message)
    end
    
    -- Fallback implementation
    local fallback_signer = require('src.ans104.fallback_signer')
    return fallback_signer.sign_message(message)
end

return wallet_manager
```

#### Message Builder with Plugin

```lua
-- src/ans104/message_builder.lua
local runtime = require('src.utils.runtime')

local message_builder = {}

function message_builder.new(config)
    config = config or {}
    
    local builder = {
        config = config,
        plugin = nil,
        fallback = nil
    }
    
    -- Try to use ANS-104 plugin
    local plugin_ok, ans104_plugin = pcall(require, 'ans104')
    if plugin_ok then
        builder.plugin = ans104_plugin
    else
        builder.fallback = require('src.ans104.fallback_builder')
    end
    
    function builder:create_message(data)
        local time = runtime.get_time()
        
        -- Ensure required fields
        local message = {
            action = data.action or "eval",
            data = data.data or "",
            target = data.target,
            timestamp = data.timestamp or time.now_ns(),
            tags = data.tags or {}
        }
        
        -- Add default tags
        if self.config.default_tags then
            for key, value in pairs(self.config.default_tags) do
                if not message.tags[key] then
                    message.tags[key] = value
                end
            end
        end
        
        if self.plugin then
            -- Use plugin for optimized message creation
            return self.plugin.create_message(message)
        else
            -- Use fallback implementation
            return self.fallback.create_message(message)
        end
    end
    
    return builder
end

return message_builder
```

## 🔧 Plugin Development Guide

### Creating Custom Plugins

While the ANS-104 plugin is the primary plugin for HBOS, the architecture supports additional plugins for extended functionality.

#### Plugin Structure

```lua
-- Example: hype-plugin-custom/init.lua
local plugin = {
    VERSION = "1.0.0",
    NAME = "custom-plugin",
    DESCRIPTION = "Custom functionality for HBOS"
}

-- Plugin initialization
function plugin.init(config)
    -- Initialize plugin with configuration
    plugin.config = config or {}
    return true, nil
end

-- Plugin functionality
function plugin.custom_function(data)
    -- Implementation here
    return result, error
end

-- Plugin cleanup
function plugin.cleanup()
    -- Cleanup resources
end

-- Export plugin interface
return plugin
```

#### Plugin Configuration in hype.json

```json
{
  "plugins": [
    {
      "name": "hype-plugin-ans104",
      "version": ">=1.0.0",
      "required": true,
      "config": {
        "enable_hardware_acceleration": true
      }
    },
    {
      "name": "hype-plugin-custom",
      "version": ">=1.0.0",
      "required": false,
      "config": {
        "custom_option": "value"
      }
    }
  ]
}
```

#### Using Custom Plugins in HBOS

```lua
-- src/custom/integration.lua
local custom_integration = {}

function custom_integration.use_plugin()
    -- Try to load custom plugin
    local plugin_ok, custom_plugin = pcall(require, 'custom')
    if not plugin_ok then
        return false, "Custom plugin not available"
    end
    
    -- Use plugin functionality
    local result, err = custom_plugin.custom_function({data = "test"})
    return result, err
end

return custom_integration
```

## 🚀 Performance Optimization with Plugins

### Plugin vs Fallback Performance

The plugin system provides significant performance benefits:

```lua
-- Performance comparison utility
local performance = {}

function performance.compare_implementations()
    local runtime = require('src.utils.runtime')
    local time = runtime.get_time()
    
    -- Test data
    local test_message = {
        action = "eval",
        data = "print('performance test')",
        target = "test-process"
    }
    
    local results = {}
    
    -- Test ANS-104 plugin (if available)
    local plugin_ok, ans104 = pcall(require, 'ans104')
    if plugin_ok then
        local start = time.now_ns()
        for i = 1, 100 do
            ans104.sign_message(test_message)
        end
        local plugin_duration = time.now_ns() - start
        results.plugin = plugin_duration / 100 -- Average per operation
    end
    
    -- Test fallback implementation
    local fallback = require('src.ans104.fallback_signer')
    local start = time.now_ns()
    for i = 1, 100 do
        fallback.sign_message(test_message)
    end
    local fallback_duration = time.now_ns() - start
    results.fallback = fallback_duration / 100 -- Average per operation
    
    return results
end

-- Example output:
-- Plugin: 125,000 ns (0.125 ms) per signature
-- Fallback: 2,500,000 ns (2.5 ms) per signature  
-- Improvement: 20x faster with plugin
```

### Plugin Caching and Optimization

```lua
-- src/utils/plugin_cache.lua
local plugin_cache = {}
local _cache = {}

function plugin_cache.get_plugin(name)
    if _cache[name] then
        return _cache[name]
    end
    
    local ok, plugin = pcall(require, name)
    if ok then
        _cache[name] = plugin
        return plugin
    end
    
    return nil
end

function plugin_cache.clear()
    _cache = {}
end

function plugin_cache.stats()
    local count = 0
    for _ in pairs(_cache) do
        count = count + 1
    end
    return {cached_plugins = count}
end

return plugin_cache
```

## 🔍 Plugin Debugging and Monitoring

### Debug Mode with Plugins

```bash
# Run HBOS with plugin debugging
HYPE_PLUGIN_DEBUG=1 hype run hbos.lua --plugins ans104 --debug

# Check plugin loading and initialization
hype run --plugins ans104 -e "
local ans104 = require('ans104')
print('Plugin loaded:', ans104 and 'YES' or 'NO')
print('Plugin version:', ans104.VERSION)
print('Hardware acceleration:', ans104.get_capabilities().hardware_acceleration)
"
```

### Plugin Monitoring

```lua
-- src/utils/plugin_monitor.lua
local plugin_monitor = {}
local runtime = require('src.utils.runtime')

function plugin_monitor.monitor_plugin_performance(plugin_name, operation, func, ...)
    local time = runtime.get_time()
    local start = time.now_ns()
    
    local results = {func(...)}
    
    local duration = time.now_ns() - start
    
    -- Log performance data
    plugin_monitor.log_performance(plugin_name, operation, duration)
    
    return unpack(results)
end

function plugin_monitor.log_performance(plugin, operation, duration_ns)
    -- Store performance metrics for analysis
    local metrics = plugin_monitor.get_metrics()
    
    if not metrics[plugin] then
        metrics[plugin] = {}
    end
    
    if not metrics[plugin][operation] then
        metrics[plugin][operation] = {
            count = 0,
            total_ns = 0,
            min_ns = math.huge,
            max_ns = 0
        }
    end
    
    local op_metrics = metrics[plugin][operation]
    op_metrics.count = op_metrics.count + 1
    op_metrics.total_ns = op_metrics.total_ns + duration_ns
    op_metrics.min_ns = math.min(op_metrics.min_ns, duration_ns)
    op_metrics.max_ns = math.max(op_metrics.max_ns, duration_ns)
    op_metrics.avg_ns = op_metrics.total_ns / op_metrics.count
end

local _metrics = {}
function plugin_monitor.get_metrics()
    return _metrics
end

function plugin_monitor.report()
    local report = {
        timestamp = runtime.get_time().now_ns(),
        plugins = {}
    }
    
    for plugin, operations in pairs(_metrics) do
        report.plugins[plugin] = {}
        for operation, metrics in pairs(operations) do
            report.plugins[plugin][operation] = {
                count = metrics.count,
                avg_ms = metrics.avg_ns / 1000000,
                min_ms = metrics.min_ns / 1000000,
                max_ms = metrics.max_ns / 1000000,
                total_ms = metrics.total_ns / 1000000
            }
        end
    end
    
    return report
end

return plugin_monitor
```

## 🛠️ Troubleshooting Plugin Issues

### Common Plugin Problems

#### Plugin Not Found
```bash
# Check plugin installation
hype plugin list

# Install missing plugin
hype plugin install hype-plugin-ans104

# Check plugin path
echo $HYPE_PLUGIN_PATH
```

#### Plugin Initialization Failures
```lua
-- Debug plugin loading
local ok, plugin = pcall(require, 'ans104')
if not ok then
    print("Plugin load failed:", plugin)
else
    print("Plugin loaded successfully")
    
    local init_ok, init_err = pcall(plugin.init, {})
    if not init_ok then
        print("Plugin init failed:", init_err)
    else
        print("Plugin initialized successfully")
    end
end
```

#### Performance Issues with Plugins
```bash
# Profile plugin performance
HYPE_PROFILE=1 hype run hbos.lua --plugins ans104 --debug

# Check plugin compatibility
hype run --plugins ans104 -e "
local ans104 = require('ans104')
local caps = ans104.get_capabilities()
print('Hardware acceleration available:', caps.hardware_acceleration)
print('Optimized algorithms:', table.concat(caps.algorithms, ', '))
"
```

### Plugin Diagnostic Tools

```lua
-- src/utils/plugin_diagnostics.lua
local diagnostics = {}

function diagnostics.test_plugin(plugin_name)
    print("Testing plugin:", plugin_name)
    
    -- Test loading
    local load_ok, plugin = pcall(require, plugin_name)
    if not load_ok then
        print("❌ Plugin loading failed:", plugin)
        return false
    end
    print("✅ Plugin loaded successfully")
    
    -- Test basic functionality
    if plugin.test then
        local test_ok, test_result = pcall(plugin.test)
        if test_ok then
            print("✅ Plugin self-test passed")
        else
            print("❌ Plugin self-test failed:", test_result)
        end
    end
    
    -- Test performance
    if plugin.benchmark then
        local bench_ok, bench_result = pcall(plugin.benchmark)
        if bench_ok then
            print("📊 Plugin benchmark:", bench_result.avg_duration_ns, "ns average")
        end
    end
    
    return true
end

function diagnostics.test_all_plugins()
    local plugins = {'ans104'}  -- Add more as needed
    
    for _, plugin_name in ipairs(plugins) do
        print("\n" .. string.rep("=", 50))
        diagnostics.test_plugin(plugin_name)
    end
end

return diagnostics
```

## 📈 Future Plugin Development

### Planned Plugin Extensions

1. **Wallet Integration Plugins**
   - Hardware wallet support (Ledger, Trezor)
   - Cloud wallet providers
   - Multi-signature wallets

2. **Protocol Plugins**
   - Additional message formats
   - Custom encryption schemes
   - Alternative signature algorithms

3. **Utility Plugins**
   - Process monitoring and alerting
   - Batch operations
   - Configuration management

### Plugin Architecture Evolution

The plugin system is designed to be extensible and future-proof:

```lua
-- Future plugin interface (conceptual)
local future_plugin = {
    VERSION = "2.0.0",
    API_VERSION = "2.0",
    CAPABILITIES = {
        "signing", "verification", "encryption", "monitoring"
    }
}

function future_plugin.get_capabilities()
    return {
        hardware_acceleration = true,
        algorithms = {"RS256", "RS384", "RS512", "ES256", "ES384", "ES512"},
        features = {"batch_operations", "async_signing", "key_rotation"}
    }
end

return future_plugin
```

This plugin integration guide provides a comprehensive foundation for working with the current ANS-104 plugin and developing future extensions to HBOS functionality.