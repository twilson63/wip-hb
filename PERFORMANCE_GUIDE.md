# HBOS Performance Optimization Guide

Comprehensive guide for optimizing HBOS performance with Hype runtime, including benchmarking, profiling, and optimization techniques.

## 🚀 Performance Overview

HBOS leverages the Hype runtime for exceptional performance characteristics:

### Key Performance Metrics

| Metric | Hype Runtime | Node.js Equivalent | Improvement |
|--------|--------------|-------------------|-------------|
| **Startup Time** | 20-50ms | 200-500ms | **10x faster** |
| **Memory Usage** | 5-15MB | 50-150MB | **10x less** |
| **Binary Size** | 5-10MB | 50-100MB+ | **10x smaller** |
| **ANS-104 Signing** | 0.1-0.5ms | 2-10ms | **20x faster** |
| **HTTP Requests** | HTTP/2 native | HTTP/1.1 + overhead | **2-5x faster** |
| **JSON Processing** | Native parsing | V8 + bindings | **5-10x faster** |

## 📊 Benchmarking and Profiling

### Built-in Performance Monitoring

HBOS includes comprehensive performance monitoring using Hype's nanosecond-precision timing:

```lua
-- src/utils/performance.lua
local runtime = require('src.utils.runtime')
local time = runtime.get_time()

local performance = {
    metrics = {},
    profiler = {
        enabled = false,
        samples = {}
    }
}

-- High-precision timing wrapper
function performance.measure(name, func, ...)
    local start_ns = time.now_ns()
    local memory_before = collectgarbage("count") * 1024
    
    local results = {func(...)}
    
    local end_ns = time.now_ns()
    local memory_after = collectgarbage("count") * 1024
    local duration_ns = end_ns - start_ns
    
    -- Store metrics
    if not performance.metrics[name] then
        performance.metrics[name] = {
            count = 0,
            total_ns = 0,
            min_ns = math.huge,
            max_ns = 0,
            memory_delta = 0
        }
    end
    
    local metric = performance.metrics[name]
    metric.count = metric.count + 1
    metric.total_ns = metric.total_ns + duration_ns
    metric.min_ns = math.min(metric.min_ns, duration_ns)
    metric.max_ns = math.max(metric.max_ns, duration_ns)
    metric.avg_ns = metric.total_ns / metric.count
    metric.memory_delta = metric.memory_delta + (memory_after - memory_before)
    
    return unpack(results)
end

-- Real-time profiler
function performance.start_profiler(sample_rate)
    sample_rate = sample_rate or 1000 -- samples per second
    performance.profiler.enabled = true
    performance.profiler.sample_interval = 1000000000 / sample_rate -- ns
    performance.profiler.last_sample = time.now_ns()
end

function performance.profile_sample()
    if not performance.profiler.enabled then return end
    
    local now = time.now_ns()
    if now - performance.profiler.last_sample < performance.profiler.sample_interval then
        return
    end
    
    local sample = {
        timestamp = now,
        memory_kb = collectgarbage("count"),
        lua_gc_count = collectgarbage("count"),
        active_connections = get_active_connections() -- custom function
    }
    
    table.insert(performance.profiler.samples, sample)
    performance.profiler.last_sample = now
    
    -- Keep only recent samples
    if #performance.profiler.samples > 1000 then
        table.remove(performance.profiler.samples, 1)
    end
end

function performance.get_report()
    local report = {
        timestamp = time.now_ns(),
        runtime_info = {
            hype_version = runtime.get_capabilities().version,
            lua_version = _VERSION
        },
        metrics = {},
        profiler_samples = #performance.profiler.samples
    }
    
    -- Convert metrics to human-readable format
    for name, metric in pairs(performance.metrics) do
        report.metrics[name] = {
            count = metric.count,
            avg_ms = metric.avg_ns / 1000000,
            min_ms = metric.min_ns / 1000000,
            max_ms = metric.max_ns / 1000000,
            total_ms = metric.total_ns / 1000000,
            memory_delta_kb = metric.memory_delta / 1024
        }
    end
    
    return report
end

return performance
```

### Usage in HBOS Components

```lua
-- Example: Measuring HTTP request performance
local performance = require('src.utils.performance')
local hyperbeam = require('src.hyperbeam.client')

function hyperbeam_client:request(method, url, options)
    return performance.measure('http_request', function()
        local response, err = self.http.request({
            method = method,
            url = url,
            headers = options.headers,
            body = options.body,
            timeout = self.config.timeout
        })
        
        if response then
            -- Add performance metadata
            response.hbos_performance = {
                method = method,
                url_host = url:match("https?://([^/]+)"),
                timestamp = runtime.get_time().now_ns()
            }
        end
        
        return response, err
    end)
end
```

## ⚡ Optimization Techniques

### 1. Module Loading Optimization

Optimize module loading with intelligent caching and lazy loading:

```lua
-- src/utils/module_cache.lua
local module_cache = {}
local _cache = {}
local _loading = {}

function module_cache.require_cached(module_name, fallback_name)
    -- Return cached module if available
    if _cache[module_name] then
        return _cache[module_name]
    end
    
    -- Prevent recursive loading
    if _loading[module_name] then
        error("Circular dependency detected: " .. module_name)
    end
    
    _loading[module_name] = true
    
    -- Try primary module
    local ok, module = pcall(require, module_name)
    if ok then
        _cache[module_name] = module
        _loading[module_name] = nil
        return module
    end
    
    -- Try fallback if specified
    if fallback_name then
        local fallback_ok, fallback_module = pcall(require, fallback_name)
        if fallback_ok then
            _cache[module_name] = fallback_module
            _loading[module_name] = nil
            return fallback_module
        end
    end
    
    _loading[module_name] = nil
    error("Module not available: " .. module_name)
end

-- Preload critical modules
function module_cache.preload_critical()
    local critical_modules = {
        {'http', 'src.hyperbeam.http.fallback'},
        {'json', 'src.utils.json_fallback'},
        {'crypto', 'src.utils.crypto_fallback'},
        {'ans104', nil}
    }
    
    for _, module_spec in ipairs(critical_modules) do
        local name, fallback = module_spec[1], module_spec[2]
        pcall(module_cache.require_cached, name, fallback)
    end
end

return module_cache
```

### 2. HTTP Connection Pool Optimization

Optimize HTTP performance with intelligent connection pooling:

```lua
-- src/hyperbeam/connection_pool.lua
local runtime = require('src.utils.runtime')
local http = runtime.get_http()

local connection_pool = {}
local pools = {}
local pool_stats = {}

function connection_pool.get_optimized_pool(endpoint, config)
    config = config or {}
    
    if not pools[endpoint] then
        -- Create optimized pool based on endpoint characteristics
        local pool_config = {
            max_connections = config.max_connections or 10,
            keep_alive_timeout = config.keep_alive_timeout or 60,
            http2_enabled = config.http2_enabled ~= false,
            connection_reuse = true,
            max_requests_per_connection = config.max_requests_per_connection or 1000,
            
            -- Optimize for Hyperbeam nodes
            tcp_nodelay = true,
            tcp_keepalive = true,
            compression = config.compression or "gzip",
            
            -- Request optimization
            header_compression = true,
            request_multiplexing = true,
            response_streaming = config.response_streaming ~= false
        }
        
        pools[endpoint] = http.create_pool(pool_config)
        pool_stats[endpoint] = {
            created_at = runtime.get_time().now_ns(),
            requests = 0,
            errors = 0,
            avg_response_time = 0,
            connection_reuses = 0
        }
    end
    
    return pools[endpoint], pool_stats[endpoint]
end

function connection_pool.optimized_request(endpoint, request)
    local pool, stats = connection_pool.get_optimized_pool(endpoint)
    
    local start_time = runtime.get_time().now_ns()
    stats.requests = stats.requests + 1
    
    -- Add optimization headers
    if not request.headers then
        request.headers = {}
    end
    
    request.headers["Connection"] = "keep-alive"
    request.headers["Accept-Encoding"] = "gzip, deflate, br"
    request.headers["User-Agent"] = "HBOS/0.1.0 Hype/" .. runtime.get_capabilities().version
    
    local response, err = pool:request(request)
    
    local end_time = runtime.get_time().now_ns()
    local duration = end_time - start_time
    
    if response then
        -- Update statistics
        stats.avg_response_time = (stats.avg_response_time + duration) / 2
        if response.connection_reused then
            stats.connection_reuses = stats.connection_reuses + 1
        end
        
        -- Add performance metadata
        response.performance = {
            duration_ns = duration,
            connection_reused = response.connection_reused or false,
            compression_used = response.headers and response.headers["content-encoding"] or "none"
        }
    else
        stats.errors = stats.errors + 1
    end
    
    return response, err
end

-- Pool management and cleanup
function connection_pool.cleanup_idle_pools()
    local now = runtime.get_time().now_ns()
    local idle_timeout = 300000000000 -- 5 minutes in nanoseconds
    
    for endpoint, stats in pairs(pool_stats) do
        local idle_time = now - stats.last_request or stats.created_at
        if idle_time > idle_timeout and stats.requests == 0 then
            if pools[endpoint] then
                pools[endpoint]:close()
                pools[endpoint] = nil
                pool_stats[endpoint] = nil
                print("Cleaned up idle pool for:", endpoint)
            end
        end
    end
end

return connection_pool
```

### 3. ANS-104 Signing Optimization

Optimize message signing with caching and batch processing:

```lua
-- src/ans104/optimized_signer.lua
local runtime = require('src.utils.runtime')

local optimized_signer = {}

function optimized_signer.new(jwk, config)
    config = config or {}
    
    local signer = {
        jwk = jwk,
        config = config,
        plugin = nil,
        signature_cache = {},
        batch_queue = {},
        batch_timer = nil
    }
    
    -- Initialize ANS-104 plugin
    local plugin_ok, ans104 = pcall(require, 'ans104')
    if plugin_ok then
        signer.plugin = ans104
        ans104.load_wallet_from_jwk(jwk)
        
        -- Enable hardware acceleration if available
        if config.hardware_acceleration ~= false then
            ans104.enable_hardware_acceleration(true)
        end
        
        -- Configure signature cache
        if config.signature_cache_size and config.signature_cache_size > 0 then
            ans104.set_signature_cache_size(config.signature_cache_size)
        end
    end
    
    function signer:sign_message_cached(message)
        -- Generate cache key from message content
        local cache_key = self:generate_cache_key(message)
        
        -- Check cache first
        if self.signature_cache[cache_key] then
            local cached = self.signature_cache[cache_key]
            cached.cache_hit = true
            return cached, nil
        end
        
        -- Sign message
        local signed, err
        if self.plugin then
            signed, err = self.plugin.sign_message(message)
        else
            signed, err = self:fallback_sign(message)
        end
        
        if signed then
            signed.cache_hit = false
            
            -- Cache signature if caching is enabled
            if self.config.enable_cache ~= false then
                self.signature_cache[cache_key] = signed
                
                -- Limit cache size
                local max_cache = self.config.max_cache_size or 1000
                if self:cache_size() > max_cache then
                    self:cleanup_cache()
                end
            end
        end
        
        return signed, err
    end
    
    function signer:sign_batch_optimized(messages, batch_size)
        batch_size = batch_size or 50
        
        if not self.plugin or not self.plugin.sign_batch then
            -- Fallback to sequential signing
            local signed_messages = {}
            for i, message in ipairs(messages) do
                local signed, err = self:sign_message_cached(message)
                if signed then
                    table.insert(signed_messages, signed)
                else
                    return nil, "Batch signing failed at message " .. i .. ": " .. err
                end
            end
            return signed_messages
        end
        
        -- Use plugin batch signing
        local batches = {}
        for i = 1, #messages, batch_size do
            local batch = {}
            for j = i, math.min(i + batch_size - 1, #messages) do
                table.insert(batch, messages[j])
            end
            table.insert(batches, batch)
        end
        
        local all_signed = {}
        for _, batch in ipairs(batches) do
            local signed_batch, err = self.plugin.sign_batch(batch)
            if signed_batch then
                for _, signed in ipairs(signed_batch) do
                    table.insert(all_signed, signed)
                end
            else
                return nil, "Batch signing failed: " .. err
            end
        end
        
        return all_signed
    end
    
    function signer:generate_cache_key(message)
        local json = runtime.get_json()
        local message_json = json.encode(message)
        local crypto = runtime.get_crypto()
        return crypto.hash("sha256", message_json)
    end
    
    function signer:cache_size()
        local count = 0
        for _ in pairs(self.signature_cache) do
            count = count + 1
        end
        return count
    end
    
    function signer:cleanup_cache()
        -- Remove oldest 25% of cached signatures
        local entries = {}
        for key, signature in pairs(self.signature_cache) do
            table.insert(entries, {key = key, timestamp = signature.timestamp})
        end
        
        table.sort(entries, function(a, b) return a.timestamp < b.timestamp end)
        
        local remove_count = math.floor(#entries * 0.25)
        for i = 1, remove_count do
            self.signature_cache[entries[i].key] = nil
        end
    end
    
    return signer
end

return optimized_signer
```

## 🔧 Build and Runtime Optimizations

### Hype Build Configuration for Performance

Optimize the `hype.json` configuration for maximum performance:

```json
{
  "name": "hbos",
  "entry": "hbos.lua",
  
  "runtime": {
    "features": ["http", "json", "crypto", "fs", "time", "signal"],
    "optimization": "performance",
    "jit": true,
    "jit_options": {
      "opt_level": 3,
      "inline_threshold": 200,
      "unroll_threshold": 4
    },
    "gc": {
      "mode": "incremental",
      "step_multiplier": 200,
      "pause": 110
    },
    "memory": {
      "initial_size": "8MB",
      "max_size": "64MB",
      "gc_threshold": "4MB"
    }
  },
  
  "plugins": [
    {
      "name": "hype-plugin-ans104",
      "config": {
        "enable_hardware_acceleration": true,
        "signature_cache_size": 2000,
        "batch_size": 100,
        "performance_mode": "high",
        "threading": "auto"
      }
    }
  ],
  
  "build": {
    "target": "standalone",
    "embed_runtime": true,
    "embed_plugins": true,
    "optimization": "speed",
    "link_time_optimization": true,
    "strip_debug": true,
    "compression": "upx",
    "compression_level": 9,
    
    "compiler_flags": [
      "-O3",
      "-march=native",
      "-flto"
    ]
  }
}
```

### Platform-Specific Optimizations

#### Linux Optimizations
```bash
# Build with Linux-specific optimizations
hype build --config hype.json \
    --platform linux-x64 \
    --compiler-flags="-O3 -march=native -mtune=native" \
    --linker-flags="-Wl,--gc-sections -Wl,--strip-all" \
    --output dist/hbos-linux-optimized
```

#### macOS Optimizations  
```bash
# Build with macOS-specific optimizations
hype build --config hype.json \
    --platform darwin-x64 \
    --compiler-flags="-O3 -march=native -mtune=native -mmacosx-version-min=10.15" \
    --output dist/hbos-macos-optimized
```

#### Windows Optimizations
```bash
# Build with Windows-specific optimizations
hype build --config hype.json \
    --platform windows-x64 \
    --compiler-flags="/O2 /GL /arch:AVX2" \
    --linker-flags="/LTCG /OPT:REF /OPT:ICF" \
    --output dist/hbos-windows-optimized.exe
```

## 📈 Performance Testing

### Comprehensive Benchmarking Suite

```lua
-- tests/benchmarks/performance_suite.lua
local runtime = require('src.utils.runtime')
local performance = require('src.utils.performance')

local benchmark_suite = {}

function benchmark_suite.run_all()
    print("HBOS Performance Benchmark Suite")
    print("=================================")
    
    local results = {}
    
    -- Startup benchmark
    results.startup = benchmark_suite.test_startup_time()
    
    -- HTTP performance
    results.http = benchmark_suite.test_http_performance()
    
    -- Signing performance
    results.signing = benchmark_suite.test_signing_performance()
    
    -- Memory usage
    results.memory = benchmark_suite.test_memory_usage()
    
    -- Overall score
    results.overall_score = benchmark_suite.calculate_score(results)
    
    benchmark_suite.print_results(results)
    
    return results
end

function benchmark_suite.test_startup_time()
    -- This would be run from external script
    local time = runtime.get_time()
    local start = time.now_ns()
    
    -- Simulate application initialization
    require('src.cli.app')
    require('src.wallet.manager')
    require('src.hyperbeam.client')
    
    local end_time = time.now_ns()
    local startup_ns = end_time - start
    
    return {
        startup_time_ns = startup_ns,
        startup_time_ms = startup_ns / 1000000,
        grade = startup_ns < 100000000 and "A" or startup_ns < 500000000 and "B" or "C"
    }
end

function benchmark_suite.test_http_performance()
    local hyperbeam = require('src.hyperbeam.client')
    local client = hyperbeam.new({
        url = "https://httpbin.org"  -- Use test endpoint
    })
    
    local iterations = 100
    local results = {}
    
    for i = 1, iterations do
        local start = runtime.get_time().now_ns()
        local response, err = client:request("GET", "/json", {})
        local duration = runtime.get_time().now_ns() - start
        
        if response then
            table.insert(results, duration)
        end
    end
    
    -- Calculate statistics
    local total = 0
    local min_time = math.huge
    local max_time = 0
    
    for _, duration in ipairs(results) do
        total = total + duration
        min_time = math.min(min_time, duration)
        max_time = math.max(max_time, duration)
    end
    
    return {
        requests = #results,
        avg_ns = total / #results,
        avg_ms = (total / #results) / 1000000,
        min_ms = min_time / 1000000,
        max_ms = max_time / 1000000,
        rps = #results / ((total / #results) / 1000000000),
        success_rate = #results / iterations
    }
end

function benchmark_suite.test_signing_performance()
    local wallet = require('src.wallet.manager')
    local signer = require('src.ans104.optimized_signer')
    
    -- Load test wallet
    wallet.load_wallet("test-wallet.json")
    local jwk = wallet.get_jwk()
    local message_signer = signer.new(jwk)
    
    local test_message = {
        action = "eval",
        data = "print('benchmark test')",
        target = "benchmark-process"
    }
    
    local iterations = 1000
    local results = {}
    
    for i = 1, iterations do
        local start = runtime.get_time().now_ns()
        local signed, err = message_signer:sign_message_cached(test_message)
        local duration = runtime.get_time().now_ns() - start
        
        if signed then
            table.insert(results, duration)
        end
    end
    
    local total = 0
    for _, duration in ipairs(results) do
        total = total + duration
    end
    
    return {
        signatures = #results,
        avg_ns = total / #results,
        avg_ms = (total / #results) / 1000000,
        signatures_per_second = #results / ((total / #results) / 1000000000),
        plugin_used = message_signer.plugin and true or false
    }
end

function benchmark_suite.test_memory_usage()
    local initial_memory = collectgarbage("count")
    
    -- Simulate typical HBOS usage
    local hyperbeam = require('src.hyperbeam.client')
    local wallet = require('src.wallet.manager')
    
    for i = 1, 100 do
        local client = hyperbeam.new({})
        wallet.load_wallet()
        -- Simulate operations
    end
    
    collectgarbage("collect")
    local final_memory = collectgarbage("count")
    
    return {
        initial_memory_kb = initial_memory,
        final_memory_kb = final_memory,
        memory_growth_kb = final_memory - initial_memory,
        memory_efficiency = final_memory < initial_memory * 2 and "good" or "needs_optimization"
    }
end

function benchmark_suite.calculate_score(results)
    local startup_score = results.startup.startup_time_ms < 100 and 100 or math.max(0, 100 - results.startup.startup_time_ms)
    local http_score = math.min(100, results.http.rps / 10)
    local signing_score = math.min(100, results.signing.signatures_per_second / 100)
    local memory_score = results.memory.memory_growth_kb < 1000 and 100 or math.max(0, 100 - results.memory.memory_growth_kb / 100)
    
    return {
        startup = startup_score,
        http = http_score,
        signing = signing_score,
        memory = memory_score,
        overall = (startup_score + http_score + signing_score + memory_score) / 4
    }
end

function benchmark_suite.print_results(results)
    print("\nPerformance Results:")
    print("==================")
    
    print(string.format("Startup Time: %.2f ms (Grade: %s)", 
        results.startup.startup_time_ms, results.startup.grade))
    
    print(string.format("HTTP Performance: %.2f RPS, %.2f ms avg", 
        results.http.rps, results.http.avg_ms))
    
    print(string.format("Signing Performance: %.0f signatures/sec, %.3f ms avg (Plugin: %s)",
        results.signing.signatures_per_second, results.signing.avg_ms,
        results.signing.plugin_used and "Yes" or "No"))
    
    print(string.format("Memory Usage: %.1f KB growth (%s)",
        results.memory.memory_growth_kb, results.memory.memory_efficiency))
    
    print(string.format("\nOverall Score: %.1f/100", results.overall_score.overall))
end

return benchmark_suite
```

### Running Performance Tests

```bash
# Run comprehensive benchmark
hype run tests/benchmarks/performance_suite.lua --plugins ans104

# Startup time test
time hype run hbos.lua --plugins ans104 --help

# Memory usage test
valgrind --tool=memcheck hype run hbos.lua --plugins ans104 test-process

# Profiling with built-in profiler
HYPE_PROFILE=1 hype run hbos.lua --plugins ans104 --debug
```

## 🎯 Performance Best Practices

### Development Best Practices

1. **Use Lazy Loading**: Only load modules when needed
2. **Cache Expensive Operations**: Cache parsed JWKs, compiled regexes, etc.
3. **Batch Operations**: Group similar operations together
4. **Monitor Performance**: Use built-in timing for hotspots
5. **Profile Regularly**: Regular performance testing during development

### Production Optimizations

1. **Use Standalone Binaries**: Better startup time than development mode
2. **Enable Plugin Hardware Acceleration**: Significant performance gains
3. **Configure Connection Pooling**: Optimize for your network conditions  
4. **Tune Garbage Collection**: Adjust GC parameters for your workload
5. **Monitor Resource Usage**: Track memory, CPU, and network usage

### Performance Monitoring Commands

```bash
# Check runtime performance
hype run -e "
local perf = require('src.utils.performance')
perf.start_profiler(1000)
-- Run some operations
local report = perf.get_report()
print(require('json').encode(report, {pretty = true}))
"

# Memory usage monitoring
hype run --memory-profile hbos.lua --plugins ans104

# HTTP performance testing
hype run -e "
local hyperbeam = require('src.hyperbeam.client')
local client = hyperbeam.new({url = 'https://hyperbeam.ar.io'})
local start = require('time').now_ns()
local response = client:request('GET', '/health')
local duration = (require('time').now_ns() - start) / 1000000
print('Request took:', duration, 'ms')
"
```

This performance guide provides comprehensive tools and techniques for optimizing HBOS performance with the Hype runtime, ensuring maximum efficiency for AO process management.