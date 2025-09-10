# HBOS Hype Runtime Architecture

Detailed technical architecture document for HBOS integration with the Hype runtime environment.

## 🏗️ Runtime Architecture Overview

HBOS is built as a native Hype runtime application, leveraging Hype's built-in modules and plugin system for maximum performance and minimal dependencies.

```
┌─────────────────────────────────────────────────────────────────┐
│                    Operating System Layer                      │
│         Linux / macOS / Windows / FreeBSD / ...               │
└─────────────────────────────────────────────────────────────────┘
                                  ▲
                                  │
┌─────────────────────────────────────────────────────────────────┐
│                     Hype Runtime Core                          │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌───────────┐ │
│  │   LuaJIT    │ │   Event     │ │   Memory    │ │  Signal   │ │
│  │   Engine    │ │   Loop      │ │  Manager    │ │ Handler   │ │
│  └─────────────┘ └─────────────┘ └─────────────┘ └───────────┘ │
│                                                                 │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌───────────┐ │
│  │ hype.http   │ │ hype.json   │ │ hype.crypto │ │ hype.fs   │ │
│  │ (HTTP/2)    │ │ (Parser)    │ │ (JWK/Sign)  │ │ (Files)   │ │
│  └─────────────┘ └─────────────┘ └─────────────┘ └───────────┘ │
│                                                                 │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐               │
│  │ hype.time   │ │ hype.kv     │ │   Plugin    │               │
│  │(Precision)  │ │ (Storage)   │ │   System    │               │
│  └─────────────┘ └─────────────┘ └─────────────┘               │
└─────────────────────────────────────────────────────────────────┘
                                  ▲
                                  │
┌─────────────────────────────────────────────────────────────────┐
│                       Plugin Layer                             │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │                hype-plugin-ans104                       │   │
│  │  • Native ANS-104 message signing (C/Rust)             │   │
│  │  • Hardware crypto acceleration                        │   │
│  │  • Arweave gateway integration                         │   │
│  │  • Signature verification and validation               │   │
│  └─────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
                                  ▲
                                  │
┌─────────────────────────────────────────────────────────────────┐
│                   HBOS Application Layer                       │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │              Runtime Integration                        │   │
│  │        src/utils/runtime.lua                           │   │
│  │  • Module detection and fallback handling              │   │
│  │  • Performance monitoring and capabilities             │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────┐ ┌───────────┐ │
│  │    CLI      │ │   Config    │ │   Wallet    │ │    AO     │ │
│  │  (Pure Lua) │ │ (Multi-src) │ │(hype.crypto)│ │ Manager   │ │
│  └─────────────┘ └─────────────┘ └─────────────┘ └───────────┘ │
│                                                                 │
│  ┌─────────────┐ ┌─────────────┐ ┌─────────────────────────┐   │
│  │ Hyperbeam   │ │  Message    │ │      ANS-104            │   │
│  │Client(HTTP/2│ │ Processing  │ │   Integration           │   │
│  │Pool/Retry)  │ │             │ │                         │   │
│  └─────────────┘ └─────────────┘ └─────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

## 🔧 Core Integration Components

### 1. Runtime Integration Module (`src/utils/runtime.lua`)

The runtime integration module serves as the abstraction layer between HBOS application code and the Hype runtime environment.

```lua
-- Runtime integration with automatic fallback
local runtime = {}

-- Cached module references
local _http = nil
local _json = nil  
local _crypto = nil
local _time = nil
local _fs = nil

-- Capability detection
local _capabilities = {
    hype_available = false,
    modules = {},
    plugins = {},
    version = nil
}

function runtime.validate_hype_environment()
    local ok, hype = pcall(require, 'hype')
    if not ok then
        return false, "Hype runtime not available"
    end
    
    _capabilities.hype_available = true
    _capabilities.version = hype.VERSION
    
    -- Test built-in modules
    local modules = {'http', 'json', 'crypto', 'fs', 'time', 'signal', 'kv'}
    for _, module_name in ipairs(modules) do
        local module_ok, module = pcall(require, module_name)
        if module_ok then
            _capabilities.modules[module_name] = {
                available = true,
                version = module.VERSION or "unknown"
            }
        end
    end
    
    -- Test plugins
    local plugins = {'ans104'}
    for _, plugin_name in ipairs(plugins) do
        local plugin_ok, plugin = pcall(require, plugin_name)
        if plugin_ok then
            _capabilities.plugins[plugin_name] = {
                available = true,
                version = plugin.VERSION or "unknown"
            }
        end
    end
    
    return true, _capabilities
end

function runtime.get_http()
    if _http then return _http end
    
    -- Try Hype built-in first
    local ok, hype_http = pcall(require, 'http')
    if ok then
        _http = hype_http
        return _http
    end
    
    -- Fallback to custom implementation
    local fallback_http = require('src.hyperbeam.http.fallback_client')
    _http = fallback_http
    return _http
end

function runtime.get_json()
    if _json then return _json end
    
    -- Try Hype built-in first
    local ok, hype_json = pcall(require, 'json')
    if ok then
        _json = hype_json
        return _json
    end
    
    -- Fallback to custom implementation
    local fallback_json = require('src.utils.json_fallback')
    _json = fallback_json
    return _json
end

function runtime.get_crypto()
    if _crypto then return _crypto end
    
    -- Try Hype built-in first
    local ok, hype_crypto = pcall(require, 'crypto')
    if ok then
        _crypto = hype_crypto
        return _crypto
    end
    
    -- Fallback to custom implementation
    local fallback_crypto = require('src.utils.crypto_fallback')
    _crypto = fallback_crypto
    return _crypto
end

function runtime.get_time()
    if _time then return _time end
    
    -- Try Hype built-in first (nanosecond precision)
    local ok, hype_time = pcall(require, 'time')
    if ok then
        _time = hype_time
        return _time
    end
    
    -- Fallback to standard os.time
    _time = {
        now = os.time,
        now_ns = function() return os.time() * 1000000000 end,
        sleep = function(seconds) os.execute("sleep " .. seconds) end
    }
    return _time
end

function runtime.get_capabilities()
    return _capabilities
end

return runtime
```

### 2. HTTP Client Integration

The HTTP client leverages `hype.http` for native HTTP/2 support with connection pooling:

```lua
-- src/hyperbeam/client.lua
local runtime = require('src.utils.runtime')
local http = runtime.get_http()

local hyperbeam_client = {}

function hyperbeam_client.new(config)
    local client = {
        config = config or {},
        http = http,
        connection_pool = nil
    }
    
    -- Initialize HTTP client with Hype optimizations
    if http.create_pool then
        client.connection_pool = http.create_pool({
            max_connections = config.max_connections or 10,
            keep_alive = true,
            http2_enabled = true,
            compression = config.compression or "gzip"
        })
    end
    
    function client:request(method, url, options)
        local start_time = runtime.get_time().now_ns()
        
        local request_options = {
            method = method,
            url = url,
            headers = options.headers or {},
            body = options.body,
            timeout = self.config.timeout or 30,
            pool = self.connection_pool
        }
        
        local response, err = self.http.request(request_options)
        
        local end_time = runtime.get_time().now_ns()
        local duration_ns = end_time - start_time
        
        if response then
            response.performance = {
                duration_ns = duration_ns,
                duration_ms = duration_ns / 1000000
            }
        end
        
        return response, err
    end
    
    return client
end

return hyperbeam_client
```

### 3. ANS-104 Plugin Integration

Native ANS-104 integration via the hype-plugin-ans104:

```lua
-- src/ans104/signer.lua
local runtime = require('src.utils.runtime')

local ans104_signer = {}

function ans104_signer.new(jwk, config)
    config = config or {}
    
    local signer = {
        jwk = jwk,
        config = config,
        plugin = nil,
        fallback = nil
    }
    
    -- Try to load native ANS-104 plugin
    local plugin_ok, ans104_plugin = pcall(require, 'ans104')
    if plugin_ok then
        signer.plugin = ans104_plugin
        
        -- Initialize plugin with JWK
        local init_ok, err = signer.plugin.init_wallet(jwk)
        if not init_ok then
            print("Warning: ANS-104 plugin initialization failed:", err)
            signer.plugin = nil
        end
    end
    
    -- Fallback implementation if plugin unavailable
    if not signer.plugin then
        signer.fallback = require('src.ans104.fallback_signer')
    end
    
    function signer:sign_message(message)
        local start_time = runtime.get_time().now_ns()
        local result, err
        
        if self.plugin then
            -- Use native plugin for performance
            result, err = self.plugin.sign_message(message)
            if result then
                result.signed_with = "plugin"
            end
        else
            -- Fallback to Lua implementation
            result, err = self.fallback.sign_message(message, self.jwk)
            if result then
                result.signed_with = "fallback"
            end
        end
        
        local end_time = runtime.get_time().now_ns()
        
        if result then
            result.performance = {
                signing_time_ns = end_time - start_time,
                signing_time_ms = (end_time - start_time) / 1000000
            }
        end
        
        return result, err
    end
    
    function signer:verify_signature(signed_message)
        local start_time = runtime.get_time().now_ns()
        local valid, details
        
        if self.plugin then
            valid, details = self.plugin.verify_signature(signed_message)
            if details then
                details.verifier = "plugin"
            end
        else
            valid, details = self.fallback.verify_signature(signed_message, self.jwk)
            if details then
                details.verifier = "fallback"
            end
        end
        
        local end_time = runtime.get_time().now_ns()
        
        if details then
            details.verification_time_ns = end_time - start_time
        end
        
        return valid, details
    end
    
    return signer
end

return ans104_signer
```

## 🚀 Performance Optimizations

### 1. Module Loading and Caching

```lua
-- Efficient module caching with lazy loading
local runtime = {}
local _module_cache = {}

local function cached_require(module_name, fallback_path)
    if _module_cache[module_name] then
        return _module_cache[module_name]
    end
    
    -- Try Hype built-in first
    local ok, module = pcall(require, module_name)
    if ok then
        _module_cache[module_name] = module
        return module
    end
    
    -- Try fallback
    if fallback_path then
        local fallback_ok, fallback_module = pcall(require, fallback_path)
        if fallback_ok then
            _module_cache[module_name] = fallback_module
            return fallback_module
        end
    end
    
    error("Module not available: " .. module_name)
end

function runtime.get_http()
    return cached_require('http', 'src.hyperbeam.http.fallback_client')
end
```

### 2. Connection Pool Management

```lua
-- HTTP connection pooling with intelligent management
local connection_pool = {
    pools = {},
    stats = {}
}

function connection_pool.get_pool(endpoint)
    if not connection_pool.pools[endpoint] then
        local http = runtime.get_http()
        connection_pool.pools[endpoint] = http.create_pool({
            endpoint = endpoint,
            max_connections = 10,
            keep_alive_timeout = 30,
            http2_enabled = true,
            connection_reuse = true
        })
        
        connection_pool.stats[endpoint] = {
            created_at = runtime.get_time().now_ns(),
            requests = 0,
            errors = 0
        }
    end
    
    return connection_pool.pools[endpoint]
end

function connection_pool.request(endpoint, options)
    local pool = connection_pool.get_pool(endpoint)
    local stats = connection_pool.stats[endpoint]
    
    stats.requests = stats.requests + 1
    
    local response, err = pool:request(options)
    
    if err then
        stats.errors = stats.errors + 1
    end
    
    return response, err
end
```

### 3. High-Precision Timing

```lua
-- Nanosecond precision timing for performance monitoring
local timing = {}

function timing.measure(func, ...)
    local time_module = runtime.get_time()
    local start_ns = time_module.now_ns()
    
    local results = {func(...)}
    
    local end_ns = time_module.now_ns()
    local duration_ns = end_ns - start_ns
    
    return {
        results = results,
        timing = {
            start_ns = start_ns,
            end_ns = end_ns,
            duration_ns = duration_ns,
            duration_ms = duration_ns / 1000000,
            duration_us = duration_ns / 1000
        }
    }
end
```

## 🔄 Build System Integration

### Hype Build Configuration

The `hype.json` configuration defines the complete build and runtime environment:

```json
{
  "name": "hbos",
  "version": "0.1.0",
  "entry": "hbos.lua",
  "description": "Hyperbeam AO CLI Client",
  
  "runtime": {
    "features": [
      "http",      // HTTP/2 client with connection pooling
      "json",      // High-performance JSON parser
      "crypto",    // JWK wallet and signing operations
      "fs",        // Secure file system operations
      "time",      // Nanosecond precision timing
      "signal",    // Signal handling for graceful shutdown
      "kv"         // Key-value storage for caching
    ],
    "optimization": "performance",
    "jit": true,
    "gc": "incremental"
  },
  
  "plugins": [
    {
      "name": "hype-plugin-ans104",
      "version": ">=1.0.0",
      "required": true,
      "config": {
        "enable_hardware_acceleration": true,
        "signature_cache_size": 1000,
        "default_gateway": "https://arweave.net"
      }
    }
  ],
  
  "build": {
    "target": "standalone",
    "embed_runtime": true,
    "embed_plugins": true,
    "optimization": "size",
    "compression": "upx",
    "strip_debug": true,
    
    "platforms": [
      "linux-x64",
      "darwin-x64", 
      "darwin-arm64",
      "windows-x64"
    ],
    
    "output": {
      "directory": "dist",
      "format": "{name}-{platform}",
      "extension": {
        "windows": ".exe"
      }
    }
  },
  
  "development": {
    "watch": ["src/**/*.lua", "hbos.lua"],
    "reload": true,
    "debug": true,
    "profiler": true
  }
}
```

### Build Script Integration

The `hype-build.sh` script orchestrates the complete build process:

```bash
#!/bin/bash

set -e

HYPE_CONFIG="hype.json"
BUILD_DIR="dist"
PLATFORMS=("linux-x64" "darwin-x64" "darwin-arm64" "windows-x64")

function build_platform() {
    local platform=$1
    echo "Building for platform: $platform"
    
    hype build \
        --config "$HYPE_CONFIG" \
        --platform "$platform" \
        --output "$BUILD_DIR/hbos-$platform" \
        --optimize \
        --embed-runtime \
        --embed-plugins
    
    # Apply UPX compression for smaller binaries
    if command -v upx >/dev/null 2>&1; then
        echo "Compressing binary for $platform..."
        upx --best "$BUILD_DIR/hbos-$platform" 2>/dev/null || true
    fi
}

case "$1" in
    "build")
        echo "Building for current platform..."
        hype build --config "$HYPE_CONFIG" --output "$BUILD_DIR/hbos"
        ;;
    
    "build-all") 
        echo "Building for all platforms..."
        for platform in "${PLATFORMS[@]}"; do
            build_platform "$platform"
        done
        ;;
        
    "dev")
        echo "Starting development mode with file watching..."
        hype run hbos.lua --plugins ans104 --watch --reload
        ;;
        
    "test")
        echo "Running tests with Hype runtime..."
        hype run tests/hype_runner.lua --plugins ans104
        ;;
        
    *)
        echo "Usage: $0 {build|build-all|dev|test}"
        exit 1
        ;;
esac
```

## 📊 Performance Monitoring

### Built-in Metrics Collection

```lua
-- src/utils/metrics.lua
local runtime = require('src.utils.runtime')
local time = runtime.get_time()

local metrics = {
    counters = {},
    timers = {},
    gauges = {}
}

function metrics.counter(name, value)
    value = value or 1
    metrics.counters[name] = (metrics.counters[name] or 0) + value
end

function metrics.timer(name, func, ...)
    local start = time.now_ns()
    local results = {func(...)}
    local duration = time.now_ns() - start
    
    if not metrics.timers[name] then
        metrics.timers[name] = {count = 0, total = 0, min = math.huge, max = 0}
    end
    
    local timer = metrics.timers[name]
    timer.count = timer.count + 1
    timer.total = timer.total + duration
    timer.min = math.min(timer.min, duration)
    timer.max = math.max(timer.max, duration)
    timer.avg = timer.total / timer.count
    
    return unpack(results)
end

function metrics.gauge(name, value)
    metrics.gauges[name] = value
end

function metrics.report()
    return {
        counters = metrics.counters,
        timers = metrics.timers,
        gauges = metrics.gauges,
        timestamp = time.now_ns()
    }
end

return metrics
```

This architecture provides a robust, high-performance foundation for HBOS that fully leverages the Hype runtime's capabilities while maintaining compatibility and extensibility for future enhancements.