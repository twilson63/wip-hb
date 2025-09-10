# AO Process Discovery, Validation, and Connection Implementation

This document describes the complete implementation of AO process discovery, validation, and connection logic for the Hyperbeam AO CLI Client (hbos).

## Overview

The implementation provides a comprehensive system for discovering, validating, and connecting to AO processes through Hyperbeam nodes. It supports both interactive and direct connection modes with robust error handling and user feedback.

## Architecture

### Core Modules

#### 1. `ao_process.lua` - Main AO Process Manager
- **Purpose**: Central coordinator for all AO process operations
- **Features**: 
  - Process lifecycle management
  - Event-driven architecture with callbacks
  - Status tracking and reporting
  - Connection health monitoring
  - Message passing interface

#### 2. `discovery.lua` - Process Discovery
- **Purpose**: Discover AO processes by ID or name
- **Features**:
  - Direct process ID lookup
  - Process name resolution 
  - Process listing with filtering
  - Caching with TTL for performance
  - Interactive process selection

#### 3. `detector.lua` - Process Type & Version Detection
- **Purpose**: Automatically detect process type (hyper-aos vs hyper)
- **Features**:
  - Multiple detection strategies
  - Version detection via `require('process')._version()` calls
  - Capability detection
  - Confidence scoring
  - Fallback detection methods

#### 4. `validator.lua` - Process Validation & Connectivity
- **Purpose**: Validate processes and test connectivity
- **Features**:
  - Comprehensive validation chain
  - ID format validation
  - Connectivity testing
  - Response format validation
  - Health check endpoints
  - Detailed validation reporting

#### 5. `connection.lua` - Connection Management
- **Purpose**: Manage active connections to AO processes
- **Features**:
  - Connection establishment and teardown
  - Message sending and receiving
  - Health monitoring with automatic recovery
  - Connection statistics and metrics
  - Connection pooling (future)

### Supporting Infrastructure

#### Runtime Utilities (`utils/runtime.lua`)
- Handles Hype runtime vs standard Lua environments
- Provides fallback implementations for testing
- Runtime feature detection

#### Mock Implementations
- `http_mock.lua`: Mock HTTP client for testing
- `json_mock.lua`: Basic JSON encoder/decoder for testing

## Usage Examples

### Direct Connection Mode
```lua
-- Connect directly to a process
hbos abc123def456...

-- With custom node
hbos --url https://my-node.com abc123def456...
```

### Interactive Mode
```lua
-- Start interactive process selection
hbos

-- Available commands in REPL:
.processes    -- List available processes
.connect <id> -- Connect to specific process  
.status       -- Show connection status
.health       -- Check connection health
.disconnect   -- Disconnect from current process
.exit         -- Exit the CLI
```

### Programmatic Usage
```lua
local ao_process = require('ao.ao_process')

-- Create process manager
local manager = ao_process.new({
    url = "https://forward.computer",
    debug = true
})

-- Set up event handlers
manager:on('connected', function(data)
    print("Connected to: " .. data.process.id)
end)

-- Connect to process
local success, result = manager:connect("process-id-or-name")

if success then
    -- Send messages
    local response = manager:send_message({
        action = "eval",
        data = "2 + 2"
    })
    
    -- Check health
    local healthy = manager:monitor_health()
    
    -- Disconnect
    manager:disconnect()
end
```

## Connection Workflow

The complete connection workflow consists of these phases:

### 1. Discovery Phase
- Parse identifier (ID vs name)
- Query Hyperbeam node for process information
- Cache results for performance
- Handle process not found scenarios

### 2. Validation Phase
- **Basic Validation**: Check required fields
- **ID Format**: Validate process ID format
- **Existence**: Confirm process exists on node
- **Connectivity**: Test basic network connectivity
- **Response Format**: Validate process responds correctly

### 3. Detection Phase
- **Version Call Strategy**: Call `require('process')._version()`
- **Info Endpoint**: Query process info endpoint
- **Eval Response**: Analyze evaluation responses
- **Metadata Analysis**: Use existing process metadata
- **Confidence Scoring**: Rank detection results

### 4. Connection Phase
- Establish HTTP connection to process
- Test initial connectivity
- Set up health monitoring
- Configure message routing
- Update connection status

### 5. Operational Phase
- Send/receive messages
- Monitor connection health
- Handle connection errors
- Provide status updates
- Support graceful disconnection

## Event System

The implementation uses an event-driven architecture:

```lua
manager:on('status_changed', function(data)
    -- Status: unknown, discovering, validating, connecting, connected, error
    print("Status: " .. data.status .. " - " .. data.message)
end)

manager:on('process_discovered', function(data)
    print("Found process: " .. data.process.id)
end)

manager:on('type_detected', function(data)
    print("Detected: " .. data.process.type .. " v" .. data.process.version)
end)

manager:on('connected', function(data)
    print("Connected to: " .. data.process.display_name)
end)

manager:on('error', function(data)
    print("Error: " .. data.error)
end)
```

## Error Handling

### Discovery Errors
- Process not found
- Network connectivity issues
- Invalid node responses
- Authentication failures

### Validation Errors
- Invalid process ID format
- Process unreachable
- Incompatible process type
- Connection timeout

### Connection Errors
- Connection establishment failure
- Authentication required
- Process overloaded
- Network interruption

### Recovery Mechanisms
- Automatic retry with exponential backoff
- Fallback detection strategies
- Connection health monitoring
- Graceful degradation

## Configuration

### Required Configuration
```lua
{
    url = "https://forward.computer",  -- Hyperbeam node URL
    wallet = "~/wallet.json",          -- Wallet file path
    timeout = 30,                      -- Connection timeout
    debug = false                      -- Debug mode
}
```

### Optional Configuration
```lua
{
    max_retries = 3,                   -- Retry attempts
    retry_delay = 1,                   -- Retry delay (seconds)
    eval_timeout = 30000,              -- Eval timeout (ms)
    max_health_failures = 3,           -- Health check failures
    auth_token = "bearer-token"        -- Authentication token
}
```

## CLI Integration

The AO modules are fully integrated with the existing CLI system:

### Interactive Mode
- Enhanced `interactive.lua` with full AO process support
- Real process discovery and connection
- Live status updates and health monitoring
- Comprehensive error handling

### Direct Connection Mode  
- Updated `main.lua` with direct connection support
- Streamlined connection workflow
- Debug output and progress reporting
- Graceful error handling and cleanup

### Configuration Integration
- Uses existing configuration system
- Environment variable support
- Command-line flag integration
- Validation and error reporting

## Testing

### Unit Tests
```bash
# Test module loading
lua test_modules.lua

# Test functionality
lua test_functionality.lua

# Test CLI integration
lua test_cli.lua

# Run integration demo
lua demo_ao_integration.lua
```

### Mock Environment
- Complete mock implementations for testing
- Realistic response simulation
- Error condition testing
- Performance testing support

## Future Enhancements

### Planned Features
1. **WebSocket Support**: Real-time bidirectional communication
2. **Connection Pooling**: Efficient resource management
3. **Process Caching**: Enhanced performance for repeated operations
4. **Batch Operations**: Multiple process operations
5. **Advanced Health Checks**: More sophisticated monitoring

### Extensibility Points
- Custom detection strategies
- Additional validation checks
- Custom message formats
- Plugin system for process types

## Performance Characteristics

### Optimizations
- Process information caching (5-minute TTL)
- Connection reuse
- Efficient JSON parsing
- Minimal memory footprint

### Scalability
- Supports concurrent connections
- Efficient event handling
- Lazy loading of modules
- Configurable timeouts and limits

## Security Considerations

- Secure HTTPS communication
- JWK wallet integration
- Input validation and sanitization
- Safe handling of sensitive data
- Error message sanitization

## Compliance

The implementation follows:
- AO process communication protocols
- Hyperbeam node API standards
- ANS-104 message format
- Lua coding conventions
- Hype runtime requirements

---

This implementation provides a robust, production-ready foundation for AO process interaction through the Hyperbeam AO CLI Client.