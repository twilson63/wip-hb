# Hyperbeam HTTP Client

A production-ready HTTP client library for Hyperbeam node communication, built in Lua for the Hype runtime. This library provides comprehensive HTTP/HTTPS communication capabilities with advanced features like connection pooling, retry mechanisms, and AO process integration.

## Features

- **HTTPS Communication**: Secure communication with SSL/TLS support
- **Connection Pooling**: Efficient connection reuse and management
- **Retry Logic**: Exponential backoff with configurable retry policies
- **JSON Handling**: Robust JSON encoding/decoding with multiple library support
- **Performance Monitoring**: Request/response timing and statistics
- **Debug Logging**: Comprehensive debugging and request tracing
- **AO Integration**: Specialized functions for AO process communication
- **Cross-Platform**: Compatible with various Lua environments

## Quick Start

```lua
local client = require('hyperbeam.http.client')

-- Create HTTP client
local http_client = client.new({
    timeout = 30,
    max_retries = 6,
    debug = false
})

-- Simple GET request
local response = http_client:get("https://forward.computer/health")
if response.success then
    print("Status:", response.status)
    print("Response time:", response.response_time, "seconds")
end

-- POST JSON data
local data = { message = "Hello Hyperbeam!" }
local response = http_client:post_json("https://forward.computer/process/123", data)

-- Clean up
http_client:close()
```

## Architecture

The library is structured into modular components:

```
src/hyperbeam/http/
├── client.lua              # Main client interface
├── modules/
│   ├── http_client.lua     # Core HTTP client implementation
│   ├── retry.lua           # Retry mechanism with exponential backoff
│   ├── connection_pool.lua # Connection pooling and management
│   ├── json_handler.lua    # JSON encoding/decoding
│   ├── request_builder.lua # HTTP request construction
│   └── response_parser.lua # HTTP response parsing
├── examples/
│   └── basic_usage.lua     # Usage examples
└── README.md
```

## Configuration

### Basic Configuration

```lua
local http_client = client.new({
    timeout = 30,           -- Request timeout in seconds
    connect_timeout = 10,   -- Connection timeout in seconds
    max_retries = 6,        -- Maximum retry attempts
    debug = false,          -- Enable debug logging
    ssl_verify = true,      -- Verify SSL certificates
    user_agent = "HBOS-HTTP-Client/1.0",
    keep_alive = true,      -- Use connection pooling
    max_connections = 20,   -- Maximum total connections
    max_connections_per_host = 10  -- Maximum per host
})
```

### Configuration Templates

Pre-configured templates for common scenarios:

```lua
-- Development environment
local dev_client = client.new(client.CONFIG_TEMPLATES.DEVELOPMENT)

-- Production environment  
local prod_client = client.new(client.CONFIG_TEMPLATES.PRODUCTION)

-- Fast operations
local fast_client = client.new(client.CONFIG_TEMPLATES.FAST)

-- Reliable operations
local reliable_client = client.new(client.CONFIG_TEMPLATES.RELIABLE)
```

## HTTP Methods

### Basic HTTP Methods

```lua
-- GET request
local response = http_client:get(url, options)

-- POST request
local response = http_client:post(url, options)

-- PUT, PATCH, DELETE, HEAD
local response = http_client:put(url, options)
local response = http_client:patch(url, options)
local response = http_client:delete(url, options)
local response = http_client:head(url, options)
```

### JSON Requests

```lua
-- POST JSON
local data = { name = "test", value = 123 }
local response = http_client:post_json(url, data, options)

-- GET with JSON response parsing
local response = http_client:get_json(url, options)
if response.json then
    print("Parsed JSON:", response.json.key)
end
```

### Request Options

```lua
local options = {
    headers = {
        ["X-API-Key"] = "your-key",
        ["Content-Type"] = "application/json"
    },
    body = "request body",
    timeout = 20,
    auth = {
        type = "bearer",
        token = "your-token"
    }
}
```

## Hyperbeam Integration

### AO Process Communication

```lua
-- Send Lua expression for evaluation
local response = client.eval_lua(http_client, endpoint, process_id, 
                                "return 'Hello from AO!'", options)

-- Load and send Lua file
local file_content = io.open("script.lua", "r"):read("*all")
local response = client.load_lua_file(http_client, endpoint, process_id, 
                                     file_content, options)

-- Parse AO response
local result = client.parse_ao_response(response)
if result.success then
    print("AO Result:", result.data)
end
```

### Node Operations

```lua
-- Get node information
local info = client.get_node_info(http_client, endpoint)

-- Health check
local health = client.health_check(http_client, endpoint)

-- Get process information
local process = client.get_process_info(http_client, endpoint, process_id)

-- Get process messages
local messages = client.get_process_messages(http_client, endpoint, process_id, {
    limit = 50,
    offset = 0
})
```

## Authentication

### Bearer Token

```lua
local auth = client.create_auth_bearer("your-jwt-token")
local response = http_client:get(url, { auth = auth })
```

### API Key

```lua
local auth = client.create_auth_apikey("your-api-key", "X-API-Key")
local response = http_client:get(url, { auth = auth })
```

### Custom Authentication

```lua
local options = {
    auth = {
        type = "custom",
        header = "Authorization",
        value = "Custom your-token"
    }
}
```

## Retry Logic

The retry mechanism uses exponential backoff with jitter:

- **Default intervals**: 2, 4, 8, 16, 32, 64 seconds
- **Maximum attempts**: 6
- **Jitter**: Random variation to prevent thundering herd

```lua
-- Custom retry configuration
local http_client = client.new({
    max_retries = 3,
    -- Retry handler will use: 2s, 4s, 8s delays
})
```

### Retry Policies

```lua
local retry_handler = retry.with_policy("NETWORK")  -- Optimized for network ops
local retry_handler = retry.with_policy("FAST")     -- Quick operations
local retry_handler = retry.with_policy("CONSERVATIVE")  -- Fewer retries
```

## Performance Monitoring

### Request Statistics

```lua
local stats = http_client:get_stats()
print("Total requests:", stats.requests.total)
print("Success rate:", stats.requests.success_rate)
print("Average response time:", stats.performance.avg_response_time)
print("Connection reuse rate:", stats.connections.efficiency.reuse_rate)
```

### Performance Testing

```lua
-- Connection test
local test_result = client.test_connection("https://forward.computer")
if test_result.success then
    print("All tests passed!")
else
    for _, test in ipairs(test_result.tests) do
        if not test.success then
            print("Failed:", test.name, "-", test.error)
        end
    end
end
```

## Batch Operations

```lua
local requests = {
    {
        method = "GET",
        url = "https://api.example.com/users",
        options = { timeout = 5 }
    },
    {
        method = "POST",
        url = "https://api.example.com/data",
        json = { test = true },
        options = { timeout = 10 }
    }
}

local results = client.batch_requests(http_client, requests)
for i, result in ipairs(results) do
    print(string.format("Request %d: %s", i, result.success and "OK" or "FAILED"))
end
```

## Error Handling

### Response Structure

All requests return a consistent response structure:

```lua
{
    success = true/false,      -- Request success status
    status = 200,              -- HTTP status code
    headers = {},              -- Response headers
    body = "response body",    -- Raw response body
    json = {},                 -- Parsed JSON (if applicable)
    response_time = 0.123,     -- Request duration in seconds
    bytes_sent = 1024,         -- Bytes sent
    bytes_received = 2048,     -- Bytes received
    error = "error message"    -- Error message (if failed)
}
```

### Error Types

- **Network errors**: Connection failures, timeouts
- **HTTP errors**: 4xx, 5xx status codes
- **JSON errors**: Parsing failures
- **SSL errors**: Certificate verification failures

## Debug Mode

Enable comprehensive logging:

```lua
local http_client = client.new({ debug = true })

-- Or create debug client
local debug_client = client.debug()
```

Debug output includes:
- Request/response details
- Timing information
- Retry attempts
- Connection pool activity
- JSON parsing details

## Testing

Run the test suite:

```lua
local tests = require('tests.hyperbeam.http.test_http_client')
local success = tests.run_all()
```

## Examples

See `examples/basic_usage.lua` for comprehensive usage examples including:

- Basic HTTP requests
- Hyperbeam node communication
- AO process interaction
- Error handling patterns
- Performance monitoring
- Batch operations

## Dependencies

The library automatically detects and uses available JSON libraries:

- **cjson** (recommended for performance)
- **dkjson** (pure Lua, good compatibility)
- **rapidjson** (fast C-based library)
- **hype.json** (if available in Hype runtime)

Fallback pure Lua JSON implementation is included.

## Performance

Typical performance characteristics:

- **Connection reuse**: 60-90% connection reuse rate
- **Response times**: Sub-second for most operations
- **Memory usage**: Minimal with connection pooling
- **Throughput**: Handles hundreds of concurrent requests

## Security

- **SSL/TLS**: Full certificate verification
- **Input validation**: Request parameter validation
- **Memory safety**: Secure handling of sensitive data
- **No credential logging**: Sensitive data excluded from debug output

## Version Information

```lua
local info = client.version()
print("Version:", info.version)
print("Features:", table.concat(info.features, ", "))
```

## License

MIT License - see the project root for full license details.