# Architecture Overview

Comprehensive architectural documentation for HBOS (Hyperbeam AO CLI Client), covering system design, module relationships, and data flow.

## 📋 Table of Contents

- [System Overview](#system-overview)
- [Architectural Principles](#architectural-principles)
- [Module Architecture](#module-architecture)
- [Data Flow](#data-flow)
- [Communication Patterns](#communication-patterns)
- [Security Architecture](#security-architecture)
- [Performance Considerations](#performance-considerations)
- [Scalability Design](#scalability-design)
- [Integration Points](#integration-points)

## 🔍 System Overview

HBOS is a modular CLI application built on the Hype runtime using Lua, designed for secure and efficient interaction with AO (Actor Oriented) processes through Hyperbeam nodes.

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        User Interface                       │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │ CLI Args    │  │    REPL     │  │    Help     │        │
│  │ Parsing     │  │ Interface   │  │   System    │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
├─────────────────────────────────────────────────────────────┤
│                    Application Layer                        │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │ Interactive │  │   Config    │  │    Error    │        │
│  │   Control   │  │  Manager    │  │  Handling   │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
├─────────────────────────────────────────────────────────────┤
│                     Service Layer                           │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │  AO Process │  │   Wallet    │  │  ANS-104    │        │
│  │   Manager   │  │   System    │  │  Handler    │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
├─────────────────────────────────────────────────────────────┤
│                  Communication Layer                        │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │ Hyperbeam   │  │    HTTP     │  │  Connection │        │
│  │   Client    │  │   Client    │  │    Pool     │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
├─────────────────────────────────────────────────────────────┤
│                   Infrastructure Layer                      │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │   Logger    │  │    JSON     │  │   Crypto    │        │
│  │   System    │  │   Parser    │  │   Utils     │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
└─────────────────────────────────────────────────────────────┘
```

### System Components

#### **User Interface Layer**
- **CLI Argument Parsing**: Command line argument processing and validation
- **REPL Interface**: Interactive read-eval-print loop with command handling
- **Help System**: Context-sensitive help and documentation

#### **Application Layer** 
- **Interactive Control**: Session management and user interaction flow
- **Configuration Manager**: Multi-source configuration with precedence handling
- **Error Handling**: Centralized error processing and user feedback

#### **Service Layer**
- **AO Process Manager**: High-level process discovery, connection, and messaging
- **Wallet System**: JWK wallet management with security features
- **ANS-104 Handler**: Message signing, verification, and transmission

#### **Communication Layer**
- **Hyperbeam Client**: Protocol-specific communication with Hyperbeam nodes
- **HTTP Client**: Low-level HTTP operations with retry logic and connection pooling
- **Connection Pool**: Efficient connection reuse and management

#### **Infrastructure Layer**
- **Logging System**: Structured logging with configurable levels
- **JSON Parser**: Secure JSON parsing and encoding
- **Crypto Utilities**: Cryptographic operations and security helpers

## 🎯 Architectural Principles

### 1. Modularity and Separation of Concerns

Each module has a single, well-defined responsibility:

```lua
-- Clear module boundaries
local config = require("config.config")        -- Configuration only
local wallet = require("crypto.wallet")        -- Wallet operations only  
local ao_process = require("ao.ao_process")    -- Process management only
```

### 2. Dependency Inversion

Higher-level modules don't depend on lower-level implementation details:

```lua
-- Process manager depends on abstract interfaces
local process_manager = ao_process.new({
    http_client = http_client,    -- Injected dependency
    wallet = wallet_service,      -- Injected dependency
    logger = logger              -- Injected dependency
})
```

### 3. Configuration-Driven Design

All behavior is configurable through multiple sources:

```lua
-- Configuration precedence: CLI > ENV > Files > Defaults
local cfg = config.load({
    sources = {"cli", "env", "file", "defaults"},
    precedence = "highest_wins"
})
```

### 4. Security by Default

Security measures are built-in, not optional:

```lua
-- Automatic security features
wallet.load_wallet(path)  -- Validates file permissions
crypto.secure_clear(data) -- Clears sensitive memory
http.https_only(true)     -- Enforces HTTPS
```

### 5. Error-First Design

Comprehensive error handling with structured error objects:

```lua
local success, error = operation()
if not success then
    return handle_structured_error(error)
end
```

## 🏗️ Module Architecture

### Core Module Relationships

```mermaid
graph TD
    A[main.lua] --> B[config.config]
    A --> C[cli.interactive]
    A --> D[ao.ao_process]
    
    B --> E[config.manager]
    B --> F[config.validator]
    
    C --> G[cli.repl]
    C --> H[cli.help]
    
    D --> I[ao.client]
    D --> J[hyperbeam.client]
    D --> K[crypto.wallet]
    
    J --> L[hyperbeam.http.http_client]
    J --> M[ans104.signer]
    
    K --> N[crypto.jwk_parser]
    K --> O[crypto.crypto_utils]
    
    L --> P[utils.logger]
    L --> Q[utils.json]
```

### Module Dependencies

#### **Configuration System**
```lua
config.config
├── config.manager      # Configuration loading and merging
├── config.validator    # Validation and error reporting  
└── config.defaults     # Default values and schema
```

#### **CLI System**
```lua
cli/
├── cli.lua            # Main CLI orchestration
├── args_parser.lua    # Argument parsing and validation
├── interactive.lua    # Interactive mode management
├── repl.lua          # REPL implementation
└── help.lua          # Help system and documentation
```

#### **Cryptographic System**
```lua
crypto/
├── wallet.lua         # High-level wallet management
├── jwk_parser.lua     # JWK parsing and validation
├── key_handler.lua    # Key operations (RSA/ECDSA)
└── crypto_utils.lua   # Cryptographic utilities
```

#### **Communication System**
```lua
hyperbeam/
├── client.lua         # High-level Hyperbeam client
└── http/
    ├── http_client.lua      # HTTP client with retry
    ├── connection_pool.lua  # Connection management
    ├── request_builder.lua  # Request construction
    └── response_parser.lua  # Response processing
```

#### **AO System**
```lua
ao/
├── ao_process.lua     # Process management and events
├── client.lua         # AO protocol client
├── connection.lua     # Connection handling
└── discovery.lua      # Process discovery
```

#### **ANS-104 System**
```lua
ans104/
├── message_builder.lua # Message construction
├── signer.lua         # Message signing
├── transmitter.lua    # Message transmission
└── validator.lua      # Message validation
```

## 🔄 Data Flow

### Application Startup Flow

```
1. Command Line Parsing
   ├── Parse arguments with args_parser
   ├── Validate argument structure
   └── Handle special cases (help, version)

2. Configuration Loading
   ├── Load from CLI arguments (highest priority)
   ├── Load from environment variables
   ├── Load from configuration files
   ├── Apply default values (lowest priority)
   └── Validate merged configuration

3. System Initialization
   ├── Initialize logging system
   ├── Load and validate wallet
   ├── Initialize HTTP client with connection pooling
   └── Create process manager

4. Mode Selection
   ├── Interactive mode: Start process selection
   └── Direct mode: Connect to specified process
```

### Interactive Session Flow

```
1. Process Selection
   ├── Prompt user for process ID/name
   ├── Validate input format
   └── Handle special commands (.help, .exit)

2. Process Discovery
   ├── Query Hyperbeam nodes for process
   ├── Validate process exists and is accessible
   └── Detect process type (hyper-aos vs hyper)

3. Connection Establishment  
   ├── Create secure HTTPS connection
   ├── Perform handshake with process
   ├── Verify process capabilities
   └── Set up event handlers

4. REPL Loop
   ├── Display prompt with process context
   ├── Read user input (command or expression)
   ├── Parse input type (REPL command vs Lua)
   ├── Execute appropriate handler
   ├── Display formatted results
   └── Loop until exit command
```

### Message Processing Flow

```
1. Input Processing
   ├── Validate Lua syntax (if expression)
   ├── Handle special REPL commands
   └── Prepare message data

2. Message Construction
   ├── Create ANS-104 message structure
   ├── Add required metadata (timestamp, nonce)
   ├── Set target process and action type
   └── Validate message structure

3. Message Signing
   ├── Load JWK from wallet system
   ├── Validate key compatibility with algorithm
   ├── Generate message signature
   └── Attach signature to message

4. Message Transmission
   ├── Serialize message to wire format
   ├── Send via HTTP client with retry logic
   ├── Handle network errors and timeouts
   └── Process response from Hyperbeam node

5. Response Processing
   ├── Parse response data structure
   ├── Extract result or error information
   ├── Format output for display
   └── Update connection state
```

## 📡 Communication Patterns

### Event-Driven Architecture

HBOS uses event-driven patterns for loose coupling:

```lua
-- Process manager emits events
process_manager:on('connected', function(data)
    logger:info("Connected to process", data.process.id)
end)

process_manager:on('message_sent', function(data)
    logger:debug("Message sent", {
        message_id = data.message.id,
        timestamp = data.timestamp
    })
end)

process_manager:on('error', function(data)
    error_handler:handle(data.error)
end)
```

### Request-Response Pattern

HTTP communication follows async request-response:

```lua
-- Non-blocking HTTP requests
local response, error = http_client:request_async("POST", endpoint, {
    body = message_data,
    headers = required_headers,
    timeout = 30
})

if response then
    handle_success(response)
else
    handle_error(error)
end
```

### Observer Pattern

Configuration changes notify interested components:

```lua
-- Configuration observers
config:on_change('debug', function(new_value)
    logger:set_level(new_value and "DEBUG" or "INFO")
end)

config:on_change('wallet', function(new_path) 
    wallet:reload(new_path)
end)
```

## 🔒 Security Architecture

### Defense in Depth

Multiple security layers protect sensitive operations:

```
┌─────────────────────────────────────────────┐
│              Input Validation               │ ← CLI args, user input
├─────────────────────────────────────────────┤
│            Authentication Layer             │ ← JWK wallet validation
├─────────────────────────────────────────────┤
│            Authorization Layer              │ ← Process access control
├─────────────────────────────────────────────┤
│            Transport Security               │ ← HTTPS/TLS encryption
├─────────────────────────────────────────────┤  
│            Message Integrity                │ ← ANS-104 signatures
├─────────────────────────────────────────────┤
│             Data Protection                 │ ← Memory clearing, file permissions
└─────────────────────────────────────────────┘
```

### Wallet Security

```lua
-- Secure wallet loading with multiple checks
local function load_wallet_securely(path)
    -- 1. Validate file permissions (600 or stricter)
    if not file_security.check_permissions(path) then
        return nil, "Insecure file permissions"
    end
    
    -- 2. Validate file size (prevent memory exhaustion)
    if file_security.get_size(path) > MAX_WALLET_SIZE then
        return nil, "Wallet file too large"
    end
    
    -- 3. Parse and validate JWK structure
    local jwk, parse_error = jwk_parser.parse_jwk(data)
    if not jwk then
        return nil, "Invalid JWK: " .. parse_error
    end
    
    -- 4. Validate cryptographic parameters
    local valid, crypto_error = crypto_utils.validate_key(jwk)
    if not valid then
        return nil, "Invalid key: " .. crypto_error
    end
    
    return jwk
end
```

### Communication Security

```lua
-- Secure HTTP client configuration
local http_client = http.new({
    tls = {
        verify_peer = true,
        verify_hostname = true,
        ca_bundle = "/etc/ssl/certs/ca-bundle.crt"
    },
    headers = {
        ["User-Agent"] = "HBOS/0.1.0",
        ["Accept"] = "application/json",
        ["Content-Type"] = "application/json"
    },
    timeout = 30,
    max_redirects = 3
})
```

### Memory Security

```lua
-- Automatic memory clearing for sensitive data
local function secure_operation(sensitive_data)
    local result = process_data(sensitive_data)
    
    -- Always clear sensitive data, even on errors
    local success, error = pcall(function()
        return compute_result(result)
    end)
    
    -- Secure cleanup
    crypto_utils.secure_clear(sensitive_data)
    crypto_utils.secure_clear(result)
    collectgarbage("collect")
    
    if success then
        return error  -- Actually the result when pcall succeeds
    else
        return nil, error
    end
end
```

## ⚡ Performance Considerations

### Connection Pooling

```lua
-- HTTP connection pool for efficiency
local connection_pool = {
    max_connections = 10,
    idle_timeout = 60,
    keep_alive = true,
    connections = {}
}

function connection_pool:get_connection(host)
    local key = host
    if self.connections[key] and self.connections[key].active then
        return self.connections[key]
    end
    
    -- Create new connection
    local conn = http.new_connection(host)
    self.connections[key] = conn
    return conn
end
```

### Request Batching

```lua
-- Batch multiple operations for efficiency
local function batch_operations(operations)
    local batch = {}
    local results = {}
    
    -- Collect operations
    for i, op in ipairs(operations) do
        table.insert(batch, {
            id = i,
            method = op.method,
            url = op.url,
            data = op.data
        })
    end
    
    -- Send batch request
    local batch_response = http_client:batch_request(batch)
    
    -- Process batch response
    for _, response in ipairs(batch_response) do
        results[response.id] = response.result
    end
    
    return results
end
```

### Caching Strategy

```lua
-- Multi-level caching for performance
local cache = {
    memory = {},        -- In-memory cache for frequent data
    disk = {},         -- Disk cache for persistent data
    ttl = {}           -- Time-to-live tracking
}

function cache:get(key)
    -- 1. Check memory cache first
    if self.memory[key] and not self:is_expired(key) then
        return self.memory[key]
    end
    
    -- 2. Check disk cache
    local disk_value = self:load_from_disk(key)
    if disk_value and not self:is_expired(key) then
        -- Promote to memory cache
        self.memory[key] = disk_value
        return disk_value
    end
    
    return nil
end
```

## 🔧 Scalability Design

### Asynchronous Operations

```lua
-- Non-blocking I/O for better scalability
local function parallel_process_discovery()
    local nodes = {"node1.com", "node2.com", "node3.com"}
    local futures = {}
    
    -- Start all requests concurrently
    for _, node in ipairs(nodes) do
        futures[node] = http_client:request_async("GET", 
            "https://" .. node .. "/processes")
    end
    
    -- Collect results as they complete
    local all_processes = {}
    for node, future in pairs(futures) do
        local processes, error = future:wait(30) -- 30s timeout
        if processes then
            for _, process in ipairs(processes) do
                table.insert(all_processes, process)
            end
        else
            logger:warn("Failed to query node", {node = node, error = error})
        end
    end
    
    return all_processes
end
```

### Resource Management

```lua
-- Resource pooling and lifecycle management
local resource_manager = {
    connections = pool.new(max_connections),
    memory_limit = 100 * 1024 * 1024, -- 100MB
    open_files = {},
    cleanup_interval = 60
}

function resource_manager:acquire_connection(endpoint)
    local conn = self.connections:acquire()
    if not conn then
        conn = http.new_connection(endpoint)
    end
    return conn
end

function resource_manager:release_connection(conn)
    if conn:is_healthy() then
        self.connections:release(conn)
    else
        conn:close()
    end
end

-- Automatic cleanup
timer.schedule(resource_manager.cleanup_interval, function()
    resource_manager:cleanup_expired_resources()
end)
```

### Load Balancing

```lua
-- Simple load balancing across Hyperbeam nodes
local load_balancer = {
    nodes = {},
    current = 1,
    strategy = "round_robin"
}

function load_balancer:get_next_node()
    if self.strategy == "round_robin" then
        local node = self.nodes[self.current]
        self.current = (self.current % #self.nodes) + 1
        return node
    elseif self.strategy == "least_connections" then
        return self:find_least_loaded_node()
    end
end

function load_balancer:health_check()
    for i, node in ipairs(self.nodes) do
        local health = http_client:health_check(node.url)
        node.healthy = health.ok
        node.latency = health.latency
    end
end
```

## 🔌 Integration Points

### Hype Runtime Integration

```lua
-- Leverage Hype runtime features
local hype = require("hype")

-- Runtime configuration
hype.configure({
    async = true,           -- Enable async operations
    gc_mode = "incremental", -- Better for CLI apps
    max_memory = "100M",    -- Memory limit
    plugins = {
        "hype-plugin-ans104"  -- ANS-104 support
    }
})

-- Event loop integration
hype.on("idle", function()
    -- Perform cleanup during idle time
    crypto_utils.cleanup_memory()
    connection_pool.close_idle_connections()
end)
```

### ANS-104 Plugin Integration

```lua
-- Plugin configuration and usage
local ans104 = hype.plugin("ans104")

ans104.configure({
    default_algorithm = "RS256",
    gateway_url = "https://arweave.net",
    retry_count = 3,
    timeout = 30
})

-- Use plugin for message operations
local message = ans104.create_message({
    data = lua_code,
    target = process_id,
    action = "eval"
})

local signed = ans104.sign_message(message, jwk)
local result = ans104.transmit_message(signed)
```

### External Tool Integration

```lua
-- Integration with external editors
local function open_editor(initial_content)
    local temp_file = os.tmpname()
    
    -- Write initial content
    local f = io.open(temp_file, "w")
    f:write(initial_content or "")
    f:close()
    
    -- Open in user's preferred editor
    local editor = os.getenv("EDITOR") or "vi"
    local exit_code = os.execute(editor .. " " .. temp_file)
    
    if exit_code == 0 then
        -- Read edited content
        local f = io.open(temp_file, "r")
        local content = f:read("*all")
        f:close()
        
        -- Clean up
        os.remove(temp_file)
        return content
    else
        os.remove(temp_file)
        return nil, "Editor exited with error"
    end
end
```

## 📊 Monitoring and Observability

### Metrics Collection

```lua
local metrics = {
    counters = {},
    timers = {},
    gauges = {}
}

function metrics:increment(name, value, tags)
    self.counters[name] = (self.counters[name] or 0) + (value or 1)
    if tags then
        self:add_tags(name, tags)
    end
end

function metrics:time_operation(name, operation)
    local start_time = os.clock()
    local success, result = pcall(operation)
    local duration = os.clock() - start_time
    
    self.timers[name] = {
        duration = duration,
        success = success,
        timestamp = os.time()
    }
    
    return success, result
end
```

### Health Checks

```lua
local health_checker = {
    checks = {},
    interval = 30
}

function health_checker:register_check(name, check_function)
    self.checks[name] = check_function
end

function health_checker:run_all_checks()
    local results = {}
    for name, check in pairs(self.checks) do
        local success, result = pcall(check)
        results[name] = {
            healthy = success and result,
            timestamp = os.time(),
            details = not success and result or nil
        }
    end
    return results
end

-- Register system health checks
health_checker:register_check("wallet", function()
    return wallet.is_wallet_loaded()
end)

health_checker:register_check("network", function()
    local success = http_client:ping("https://forward.computer")
    return success
end)
```

This architecture provides a solid foundation for a secure, performant, and maintainable CLI application while maintaining flexibility for future enhancements and integrations.

---

**For implementation details, see the [API Documentation](api.md). For usage patterns, see the [User Guide](user-guide.md). For development practices, see the [Developer Guide](developer-guide.md).**