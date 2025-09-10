# API Documentation

Complete API reference for HBOS (Hyperbeam AO CLI Client) built on Hype runtime with Lua modules.

## 📋 Table of Contents

- [Overview](#overview)
- [Hype Runtime Integration](#hype-runtime-integration)
- [Core Modules](#core-modules)
- [Configuration System](#configuration-system)
- [Wallet Management](#wallet-management)
- [HTTP Client](#http-client)
- [ANS-104 Integration](#ans-104-integration)
- [AO Process Management](#ao-process-management)
- [CLI Interface](#cli-interface)
- [Utility Modules](#utility-modules)
- [Error Handling](#error-handling)
- [Examples](#examples)

## 🔍 Overview

HBOS is built with a modular architecture using Lua modules that integrate seamlessly with the Hype runtime. The architecture leverages Hype's built-in modules (`http`, `json`, `crypto`, `fs`, `time`) for maximum performance and minimal dependencies.

### Key Features

- **Native Performance**: Direct integration with Hype's built-in modules
- **ANS-104 Plugin**: Native message signing via `hype-plugin-ans104`
- **Zero Dependencies**: Standalone binary with embedded runtime
- **Hot Reloading**: Development mode with file watching
- **Cross-Platform**: Single codebase for all platforms

## 🚀 Hype Runtime Integration

### Runtime Layer

HBOS integrates with Hype runtime through the `utils.runtime` module, providing unified access to both Hype built-ins and fallback implementations.

```lua
local runtime = require("src.utils.runtime")

-- Get Hype built-in modules with fallbacks
local http = runtime.get_http()      -- Uses hype.http if available
local json = runtime.get_json()      -- Uses hype.json if available  
local crypto = runtime.get_crypto()  -- Uses hype.crypto if available
local time = runtime.get_time()      -- Uses hype.time if available
local fs = runtime.get_fs()          -- Uses hype.fs if available
```

### Module Structure

```
├── hbos.lua                     # Hype runtime entry point
├── hype.json                    # Hype configuration
├── src/
│   ├── utils/
│   │   └── runtime.lua          # Hype integration layer
│   ├── cli/                     # CLI interface modules (pure Lua)
│   │   ├── app.lua              # Main application orchestration
│   │   ├── args_parser.lua      # Command line argument parsing
│   │   ├── interactive.lua      # Interactive mode handling
│   │   ├── repl.lua            # REPL implementation
│   │   └── help.lua            # Help system
│   ├── config/                 # Configuration management
│   ├── wallet/                 # Wallet management (uses hype.crypto)
│   │   └── manager.lua         # JWK wallet operations
│   ├── hyperbeam/             # Hyperbeam communication (uses hype.http)
│   │   └── client.lua         # HTTP client with connection pooling
│   ├── ao/                    # AO process management
│   │   ├── ao_process.lua     # Process lifecycle management
│   │   ├── client.lua         # AO client interface
│   │   └── connection.lua     # Connection handling
│   ├── ans104/                # ANS-104 via hype-plugin-ans104
│   │   ├── message_builder.lua # Message construction
│   │   ├── signer.lua         # Plugin-based signing
│   │   └── transmitter.lua    # Message transmission
│   └── utils/                 # Utility modules
│       ├── logger.lua         # Logging system
│       ├── formatter.lua      # Output formatting
│       └── debug.lua          # Debug utilities
└── tests/                     # Test suites (run with hype runtime)
```

### Entry Point Architecture

**Development Mode:**
```bash
hype run hbos.lua --plugins ans104 [args...]
```

**Production Mode:**
```bash
./hbos [args...]  # Standalone binary with embedded runtime
```

## 🧩 Core Modules

### Runtime Integration Module

The `utils.runtime` module provides the foundation for Hype runtime integration:

```lua
local runtime = require("src.utils.runtime")
```

#### `runtime.validate_hype_environment()`
Check if Hype runtime is available and modules are accessible.

**Returns:**
- `boolean`: True if Hype environment is valid
- `table`: Available modules and their versions

**Example:**
```lua
local runtime = require("src.utils.runtime")

local valid, info = runtime.validate_hype_environment()
if valid then
    print("Hype runtime available")
    print("HTTP module:", info.http and info.http.version or "N/A")
    print("JSON module:", info.json and info.json.version or "N/A")
    print("Crypto module:", info.crypto and info.crypto.version or "N/A")
else
    print("Fallback mode: using custom implementations")
end
```

#### `runtime.get_http()`
Get HTTP client (prefers hype.http, falls back to custom implementation).

**Returns:**
- `table`: HTTP client interface

#### `runtime.get_json()`
Get JSON module (prefers hype.json, falls back to custom implementation).

**Returns:**  
- `table`: JSON interface with encode/decode functions

#### `runtime.get_crypto()`
Get crypto module (prefers hype.crypto, falls back to custom implementation).

**Returns:**
- `table`: Crypto interface with signing and validation functions

#### `runtime.get_time()`
Get high-precision time module (prefers hype.time, falls back to os.time).

**Returns:**
- `table`: Time interface with nanosecond precision

### Application Entry Point

The main entry point is now `hbos.lua` for native Hype runtime integration:

```lua
#!/usr/bin/env hype

-- Main entry point for Hype runtime
local app = require("src.cli.app")

-- Initialize with Hype capabilities
local exit_code = app.run_with_hype({...})
os.exit(exit_code)
```

#### `app.run_with_hype(args)`
Main application entry point optimized for Hype runtime.

**Parameters:**
- `args` (table): Command line arguments

**Returns:**
- `number`: Exit code (0 = success, >0 = error)

**Features:**
- Signal handling with `hype.signal`
- High-precision timing with `hype.time`
- Native module detection and fallback handling
- ANS-104 plugin integration

## ⚙️ Configuration System

### config.config

Main configuration interface providing unified access to all configuration sources.

```lua
local config = require("config.config")
```

#### `config.load(args)`
Load configuration from all sources with precedence handling.

**Parameters:**
- `args` (table): Command line arguments

**Returns:**
- `table`: Configuration object
- `table`: Validation result

**Example:**
```lua
local config = require("config.config")
local cfg, validation = config.load({"--debug", "--url", "https://mynode.com"})

if not validation:is_valid() then
    print("Configuration error:", validation:get_messages())
    return 1
end

print("Using endpoint:", cfg.url)
print("Debug mode:", cfg.debug and "enabled" or "disabled")
```

#### `config.summary(cfg)`
Generate human-readable configuration summary.

**Parameters:**
- `cfg` (table): Configuration object

**Returns:**
- `string`: Formatted configuration summary

**Example:**
```lua
local summary = config.summary(cfg)
print(summary)
-- Output:
-- Configuration Summary:
--   URL: https://forward.computer (default)
--   Wallet: ~/hbos.json (environment)
--   Debug: enabled (command line)
```

### config.manager

Low-level configuration management and validation.

```lua
local manager = require("config.manager")
```

#### `manager.new(defaults)`
Create a new configuration manager.

**Parameters:**
- `defaults` (table): Default configuration values

**Returns:**
- `table`: Configuration manager instance

#### `manager:load_from_env()`
Load configuration from environment variables.

**Returns:**
- `table`: Environment configuration

#### `manager:load_from_file(path)`
Load configuration from file.

**Parameters:**
- `path` (string): Configuration file path

**Returns:**
- `table`: File configuration
- `string`: Error message (if failed)

### config.validator

Configuration validation and error reporting.

```lua
local validator = require("config.validator")
```

#### `validator.new()`
Create a new validation result object.

**Returns:**
- `table`: Validation result instance

#### `validation:is_valid()`
Check if validation passed.

**Returns:**
- `boolean`: True if valid, false otherwise

#### `validation:add_error(message)`
Add validation error.

**Parameters:**
- `message` (string): Error message

#### `validation:get_messages()`
Get all validation messages.

**Returns:**
- `string`: Formatted error messages

## 🔐 Wallet Management

### wallet.manager

Hype-powered wallet management with native crypto operations and ANS-104 integration.

```lua
local wallet = require("src.wallet.manager")
```

#### `wallet.load_wallet(path)`
Load and validate a JWK wallet using Hype crypto module.

**Parameters:**
- `path` (string, optional): Wallet file path (defaults to ~/hbos.json)

**Returns:**
- `boolean`: Success status
- `string`: Error message (if failed)

**Example:**
```lua
local wallet = require("src.wallet.manager")

-- Load default wallet with Hype crypto validation
local success, err = wallet.load_wallet()
if success then
    print("Wallet loaded with Hype crypto validation")
    print("ANS-104 ready:", wallet.is_ans104_compatible())
else
    print("Wallet loading failed:", err)
end

-- Load custom wallet with security validation
local success, err = wallet.load_wallet("/path/to/wallet.jwk")
```

#### `wallet.generate_wallet(algorithm, key_size)`
Generate a new JWK wallet using Hype's crypto module.

**Parameters:**
- `algorithm` (string): Signing algorithm ("RS256", "RS384", "RS512", "ES256", etc.)
- `key_size` (number): Key size in bits (4096 recommended for RSA)

**Returns:**
- `table`: Generated JWK object
- `string`: Error message (if failed)

**Example:**
```lua
local wallet = require("src.wallet.manager")

-- Generate RSA 4096-bit wallet optimized for ANS-104
local jwk, err = wallet.generate_wallet("RS256", 4096)
if jwk then
    print("Generated secure wallet")
    print("Key ID:", jwk.kid)
    print("Algorithm:", jwk.alg)
    
    -- Save securely
    local saved = wallet.save_wallet(jwk, "~/new-wallet.jwk")
    print("Saved:", saved and "SUCCESS" or "FAILED")
else
    print("Generation failed:", err)
end
```

#### `wallet.is_wallet_loaded()`
Check if a wallet is currently loaded.

**Returns:**
- `boolean`: True if wallet is loaded

#### `wallet.get_wallet_info()`
Get detailed information about the loaded wallet using Hype crypto analysis.

**Returns:**
- `table`: Wallet information object

**Wallet Info Structure:**
```lua
{
    key_type = "RSA",              -- Key type: "RSA" or "EC"  
    algorithm = "RS256",           -- Signing algorithm
    key_size = 4096,              -- Key size in bits
    curve = nil,                  -- Curve name (for ECDSA keys)
    use = "sig",                  -- Key usage
    kid = "key-id-123",           -- Key ID (if present)
    ans104_compatible = true,     -- ANS-104 plugin compatibility
    hype_crypto_validated = true, -- Validated with hype.crypto
    security_level = "high",      -- Security assessment
    created_at = 1694567890,      -- Creation timestamp
    performance_tier = "optimal"  -- Performance classification
}
```

#### `wallet.get_jwk()`
Get the JWK object for signing operations.

**Returns:**
- `table`: JWK object
- `nil`: If no wallet loaded

**Example:**
```lua
local jwk = wallet.get_jwk()
if jwk then
    print("Key type:", jwk.kty)
    print("Algorithm:", jwk.alg or "RS256")
end
```

#### `wallet.validate_for_algorithm(algorithm)`
Validate wallet compatibility with specific algorithm.

**Parameters:**
- `algorithm` (string): Algorithm name (e.g., "RS256", "ES256")

**Returns:**
- `boolean`: True if compatible
- `string`: Error message (if incompatible)

**Example:**
```lua
local compatible, err = wallet.validate_for_algorithm("RS256")
if compatible then
    print("Wallet supports RS256 signing")
else
    print("Incompatible:", err)
end
```

#### `wallet.get_public_jwk()`
Extract public key components from loaded wallet.

**Returns:**
- `table`: Public JWK object
- `nil`: If no wallet loaded

#### `wallet.clear_wallet()`
Clear loaded wallet from memory (security cleanup).

**Example:**
```lua
-- Always clear wallet after use
wallet.clear_wallet()
```

### crypto.jwk_parser

JWK parsing and validation functionality.

```lua
local jwk_parser = require("crypto.jwk_parser")
```

#### `jwk_parser.parse_jwk(jwk_data)`
Parse and validate JWK structure.

**Parameters:**
- `jwk_data` (table): Raw JWK data

**Returns:**
- `table`: Parsed JWK object
- `string`: Error message (if invalid)

#### `jwk_parser.validate_jwk(jwk)`
Validate JWK structure and components.

**Parameters:**
- `jwk` (table): JWK object

**Returns:**
- `boolean`: True if valid
- `string`: Error message (if invalid)

### crypto.crypto_utils

Cryptographic utility functions.

```lua
local crypto_utils = require("crypto.crypto_utils")
```

#### `crypto_utils.secure_clear(data)`
Securely clear sensitive data from memory.

**Parameters:**
- `data` (table): Data structure to clear

#### `crypto_utils.base64url_decode(encoded)`
Decode base64url string.

**Parameters:**
- `encoded` (string): Base64url encoded string

**Returns:**
- `string`: Decoded data
- `nil`: If decoding failed

## 🌐 HTTP Client

### hyperbeam.client

Hype-powered HTTP client for Hyperbeam node communication with native performance.

```lua
local hyperbeam = require("src.hyperbeam.client")
```

#### `hyperbeam.new(config)`
Create a new Hyperbeam client instance using Hype's native HTTP module.

**Parameters:**
- `config` (table): Client configuration

**Config Structure:**
```lua
{
    url = "https://hyperbeam.ar.io",
    timeout = 30,
    max_retries = 6,
    retry_delay = 2,
    debug = false,
    use_hype_http = true,          -- Use hype.http (default: true)
    connection_pool_size = 10,     -- HTTP connection pool size
    http2_enabled = true,          -- Enable HTTP/2 (Hype feature)
    compression = "gzip",          -- Compression method
    user_agent = "HBOS/0.1.0 Hype/1.0.0"
}
```

**Returns:**
- `table`: Client instance with Hype HTTP integration

**Features:**
- Native HTTP/2 support via hype.http
- Automatic connection pooling
- Built-in retry logic with exponential backoff
- Request/response compression
- High-precision timing for performance metrics

#### `client:connect(process_id)`
Connect to an AO process.

**Parameters:**
- `process_id` (string): Process ID to connect to

**Returns:**
- `boolean`: Success status
- `table/string`: Process info or error message

**Example:**
```lua
local hyperbeam = require("hyperbeam.client")
local client = hyperbeam.new({url = "https://forward.computer"})

local success, result = client:connect("my-process-id")
if success then
    print("Connected to:", result.name)
    print("Process type:", result.type)
else
    print("Connection failed:", result)
end
```

#### `client:send_message(process_id, message)`
Send message to AO process.

**Parameters:**
- `process_id` (string): Target process ID
- `message` (table): Message object

**Returns:**
- `table`: Response data
- `string`: Error message (if failed)

#### `client:discover_processes()`
Discover available AO processes.

**Returns:**
- `table`: List of process objects
- `string`: Error message (if failed)

### hyperbeam.http.http_client

Low-level HTTP client with retry logic.

```lua
local http_client = require("hyperbeam.http.http_client")
```

#### `http_client.new(config)`
Create HTTP client with configuration.

**Parameters:**
- `config` (table): HTTP client configuration

#### `client:request(method, url, options)`
Make HTTP request with retry logic.

**Parameters:**
- `method` (string): HTTP method ("GET", "POST", etc.)
- `url` (string): Request URL
- `options` (table): Request options (headers, body, etc.)

**Returns:**
- `table`: Response object
- `string`: Error message (if failed)

## 🔗 ANS-104 Integration

HBOS integrates with the native `hype-plugin-ans104` plugin for high-performance message signing and verification.

### ans104 (Plugin Integration)

Native ANS-104 operations via hype-plugin-ans104.

```lua
-- Access ANS-104 plugin (available when running with --plugins ans104)
local ans104 = require("ans104")
```

### ans104.message_builder

ANS-104 message construction using the native plugin.

```lua
local message_builder = require("src.ans104.message_builder")
```

#### `message_builder.new(config)`
Create message builder instance using hype-plugin-ans104.

**Parameters:**
- `config` (table): Builder configuration

**Config Structure:**
```lua
{
    use_plugin = true,         -- Use native ANS-104 plugin (default: true)
    gateway_url = "https://arweave.net",
    default_tags = {           -- Default tags for all messages
        ["App-Name"] = "HBOS",
        ["App-Version"] = "0.1.0"
    },
    precision_timing = true,   -- Use hype.time for timestamps
    security_level = "high"    -- Crypto security level
}
```

#### `builder:create_message(data)`
Create ANS-104 message structure with plugin optimization.

**Parameters:**
- `data` (table): Message data

**Message Data Structure:**
```lua
{
    action = "eval",                    -- Message action
    data = "print('hello')",           -- Lua code or data
    target = "process-id",             -- Target process
    timestamp = nil,                   -- Auto-generated with hype.time precision
    nonce = nil,                       -- Auto-generated secure nonce
    tags = {                           -- Additional tags
        ["Custom-Tag"] = "value"
    },
    ans104_optimized = true            -- Use plugin optimizations
}
```

**Returns:**
- `table`: ANS-104 message object with plugin enhancements
- `string`: Error message (if failed)

**Plugin Features:**
- Native C-speed message construction
- Hardware-accelerated signing (if available)
- Automatic nonce generation with crypto-secure randomness
- Precise timestamp generation with nanosecond accuracy

### ans104.signer

Message signing using hype-plugin-ans104 with JWK wallets.

```lua
local signer = require("src.ans104.signer")
```

#### `signer.new(jwk, config)`
Create signer instance with JWK and plugin integration.

**Parameters:**
- `jwk` (table): JWK wallet object
- `config` (table, optional): Signer configuration

**Config Structure:**
```lua
{
    use_plugin = true,              -- Use native ANS-104 plugin
    hardware_acceleration = true,   -- Use hardware crypto (if available)
    signature_cache = true,         -- Cache signatures for performance
    security_level = "high",        -- Security level
    timing_precision = "nanosecond" -- Timestamp precision
}
```

#### `signer:sign_message(message)`
Sign ANS-104 message using native plugin performance.

**Parameters:**
- `message` (table): Message to sign

**Returns:**
- `table`: Signed message object with plugin enhancements
- `string`: Error message (if failed)

**Signed Message Structure:**
```lua
{
    id = "message-id-hash",           -- Message ID
    signature = "base64-signature",   -- ANS-104 signature
    owner = "public-key-hash",        -- Owner (public key hash)
    target = "process-id",            -- Target process
    anchor = "block-hash",            -- Anchor (optional)
    tags = {...},                     -- Message tags
    data = "message-data",            -- Message payload
    timestamp = 1694567890123456789,  -- Nanosecond precision timestamp
    plugin_version = "1.0.0",        -- ANS-104 plugin version
    performance_metrics = {           -- Performance data (debug mode)
        signing_time_ns = 1234567,
        validation_time_ns = 123456
    }
}
```

**Example with Plugin:**
```lua
local wallet = require("src.wallet.manager")
local signer = require("src.ans104.signer")

-- Load wallet with Hype crypto validation
wallet.load_wallet()
local jwk = wallet.get_jwk()

-- Create signer with plugin optimization
local message_signer = signer.new(jwk, {
    use_plugin = true,
    hardware_acceleration = true
})

-- Sign message with native performance
local signed, err = message_signer:sign_message(message)
if signed then
    print("Message signed with plugin acceleration")
    print("Signing time:", signed.performance_metrics.signing_time_ns, "ns")
else
    print("Signing failed:", err)
end
```

#### `signer:verify_signature(signed_message)`
Verify ANS-104 message signature using plugin validation.

**Parameters:**
- `signed_message` (table): Signed message to verify

**Returns:**
- `boolean`: True if signature is valid
- `table`: Verification details

**Example:**
```lua
local valid, details = message_signer:verify_signature(signed_message)
if valid then
    print("Signature valid")
    print("Verified by:", details.verifier)  -- "plugin" or "fallback"
    print("Verification time:", details.verification_time_ns, "ns")
else
    print("Invalid signature:", details.error)
end
```

## 🎯 AO Process Management

### ao.ao_process

High-level AO process management and communication.

```lua
local ao_process = require("ao.ao_process")
```

#### `ao_process.new(config)`
Create process manager instance.

**Parameters:**
- `config` (table): Process manager configuration

**Returns:**
- `table`: Process manager instance

#### `manager:connect(process_id)`
Connect to AO process with discovery and type detection.

**Parameters:**
- `process_id` (string): Process ID or name

**Returns:**
- `boolean`: Success status
- `table/string`: Process info or error message

#### `manager:send_message(message)`
Send message to connected process.

**Parameters:**
- `message` (table): Message object

**Returns:**
- `table`: Response data
- `string`: Error message (if failed)

#### `manager:disconnect()`
Disconnect from current process.

#### `manager:get_status()`
Get current connection status.

**Returns:**
- `table`: Status object

**Status Structure:**
```lua
{
    connected = true,
    process = {
        id = "process-id",
        name = "process-name",
        type = "hyper-aos",
        version = "1.0.0"
    },
    endpoint = "https://forward.computer",
    last_message = 1694567890
}
```

#### `manager:on(event, callback)`
Register event handler.

**Parameters:**
- `event` (string): Event name
- `callback` (function): Event handler function

**Events:**
- `"connected"` - Process connected
- `"disconnected"` - Process disconnected
- `"message_sent"` - Message sent successfully
- `"message_failed"` - Message sending failed
- `"error"` - General error occurred
- `"status_changed"` - Connection status changed

**Example:**
```lua
local ao_process = require("ao.ao_process")
local manager = ao_process.new(config)

manager:on('connected', function(data)
    print("Connected to:", data.process.name)
end)

manager:on('error', function(data)
    print("Error:", data.error)
end)

manager:connect("my-process")
```

### ao.client

Lower-level AO client interface.

```lua
local ao_client = require("ao.client")
```

#### `ao_client.new(config)`
Create AO client instance.

#### `client:discover_process(id_or_name)`
Discover process by ID or name.

#### `client:get_process_info(process_id)`
Get detailed process information.

#### `client:send_lua(process_id, lua_code)`
Send Lua code for evaluation.

## 🖥️ CLI Interface

### cli.cli

Main CLI interface and command orchestration.

```lua
local cli = require("cli.cli")
```

#### `cli.run(config)`
Start CLI with given configuration.

**Parameters:**
- `config` (table): CLI configuration

**Returns:**
- `number`: Exit code

### cli.args_parser

Command line argument parsing.

```lua
local args_parser = require("cli.args_parser")
```

#### `args_parser.parse(args)`
Parse command line arguments.

**Parameters:**
- `args` (table): Raw arguments list

**Returns:**
- `table`: Parsed arguments
- `table`: Parse errors (if any)

### cli.interactive

Interactive mode and process selection.

```lua
local interactive = require("cli.interactive")
```

#### `interactive.start(config)`
Start interactive mode.

**Parameters:**
- `config` (table): Interactive mode configuration

**Returns:**
- `number`: Exit code

### cli.repl

REPL implementation with command handling.

```lua
local repl = require("cli.repl")
```

#### `repl.new(process_manager)`
Create REPL instance.

**Parameters:**
- `process_manager` (table): Process manager instance

#### `repl:start()`
Start REPL loop.

#### `repl:execute_command(input)`
Execute REPL command or Lua expression.

**Parameters:**
- `input` (string): User input

**Returns:**
- `boolean`: Continue REPL (true) or exit (false)

## 🛠️ Utility Modules

### utils.logger

Structured logging system.

```lua
local logger = require("utils.logger")
```

#### `logger.new(config)`
Create logger instance.

#### `logger:debug(message, ...)`
Log debug message.

#### `logger:info(message, ...)`
Log info message.

#### `logger:warn(message, ...)`
Log warning message.

#### `logger:error(message, ...)`
Log error message.

### utils.json

JSON parsing and encoding.

```lua
local json = require("utils.json")
```

#### `json.encode(data)`
Encode Lua data to JSON string.

#### `json.decode(json_string)`
Decode JSON string to Lua data.

### utils.formatter

Output formatting utilities.

```lua
local formatter = require("utils.formatter")
```

#### `formatter.format_table(data, options)`
Format table data for display.

#### `formatter.format_error(error_info)`
Format error messages consistently.

## ❌ Error Handling

### Error Types

HBOS uses structured error handling with specific error types:

```lua
-- Configuration errors
{
    type = "config_error",
    message = "Invalid configuration value",
    field = "timeout",
    value = -1
}

-- Wallet errors  
{
    type = "wallet_error",
    message = "Invalid JWK format",
    details = "Missing required field 'd'"
}

-- Connection errors
{
    type = "connection_error", 
    message = "Failed to connect to process",
    process_id = "123...",
    retry_count = 3
}

-- ANS-104 errors
{
    type = "signing_error",
    message = "Message signing failed",
    algorithm = "RS256"
}
```

### Error Handling Patterns

#### Basic Error Handling
```lua
local success, error = some_function()
if not success then
    print("Error:", error)
    return 1
end
```

#### Structured Error Handling
```lua
local result, error = some_function()
if not result then
    if error.type == "wallet_error" then
        print("Wallet problem:", error.message)
        print("Try: hbos wallet create")
    elseif error.type == "connection_error" then
        print("Network problem:", error.message)
        print("Check your internet connection")
    else
        print("Unknown error:", error.message)
    end
    return 1
end
```

#### Error Recovery
```lua
local retries = 3
while retries > 0 do
    local success, error = network_operation()
    if success then
        break
    elseif error.type == "network_error" and retries > 1 then
        print("Retrying in 2 seconds...")
        os.execute("sleep 2")
        retries = retries - 1
    else
        print("Failed:", error.message)
        return 1
    end
end
```

## 📚 Examples

### Complete Usage Example

```lua
#!/usr/bin/env hype

-- Load required modules
local config = require("config.config")
local wallet = require("crypto.wallet")
local ao_process = require("ao.ao_process")

-- Main application function
local function main(args)
    -- Load configuration
    local cfg, validation = config.load(args)
    if not validation:is_valid() then
        print("Configuration error:", validation:get_messages())
        return 1
    end
    
    -- Load wallet
    local wallet_success, wallet_error = wallet.load_wallet(cfg.wallet)
    if not wallet_success then
        print("Wallet error:", wallet_error)
        return 1
    end
    
    -- Create process manager
    local process_manager = ao_process.new(cfg)
    
    -- Set up event handlers
    process_manager:on('connected', function(data)
        print("✓ Connected to:", data.process.name or data.process.id)
    end)
    
    process_manager:on('error', function(data)
        print("✗ Error:", data.error)
    end)
    
    -- Connect to process
    local process_id = cfg.positional and cfg.positional[1] or "my-process"
    local connect_success, connect_error = process_manager:connect(process_id)
    if not connect_success then
        print("Connection failed:", connect_error)
        return 1
    end
    
    -- Send a test message
    local message_result, message_error = process_manager:send_message({
        action = "eval",
        data = "return 'Hello from HBOS API!'"
    })
    
    if message_result then
        print("Response:", message_result)
    else
        print("Message failed:", message_error)
    end
    
    -- Cleanup
    process_manager:disconnect()
    wallet.clear_wallet()
    
    return 0
end

-- Execute
local exit_code = main({...})
os.exit(exit_code)
```

### Wallet Management Example

```lua
local wallet = require("crypto.wallet")

-- Load and inspect wallet
print("Loading wallet...")
local success, err = wallet.load_wallet("~/my-wallet.jwk")
if not success then
    print("Failed to load wallet:", err)
    return
end

-- Get wallet information
local info = wallet.get_wallet_info()
print("Wallet Info:")
print("  Type:", info.key_type)
print("  Size:", info.key_size, "bits")
print("  Algorithm:", info.algorithm)

-- Validate for specific algorithm
local compatible, validation_err = wallet.validate_for_algorithm("RS256")
if compatible then
    print("✓ Compatible with RS256")
else
    print("✗ Not compatible:", validation_err)
end

-- Get JWK for signing
local jwk = wallet.get_jwk()
if jwk then
    print("Ready for signing operations")
end

-- Always clean up
wallet.clear_wallet()
```

### HTTP Client Example

```lua
local hyperbeam = require("hyperbeam.client")

-- Create client with configuration
local client = hyperbeam.new({
    url = "https://forward.computer",
    timeout = 30,
    max_retries = 3,
    debug = true
})

-- Discover processes
print("Discovering processes...")
local processes, discover_err = client:discover_processes()
if processes then
    print("Found", #processes, "processes")
    for i, process in ipairs(processes) do
        print("  " .. i .. ":", process.name or process.id)
    end
else
    print("Discovery failed:", discover_err)
    return
end

-- Connect to first process
if #processes > 0 then
    local process = processes[1]
    print("Connecting to:", process.name or process.id)
    
    local success, result = client:connect(process.id)
    if success then
        print("✓ Connected successfully")
        print("Process type:", result.type)
        print("Version:", result.version)
    else
        print("✗ Connection failed:", result)
    end
end
```

### ANS-104 Message Example

```lua
local wallet = require("crypto.wallet")
local message_builder = require("ans104.message_builder")
local signer = require("ans104.signer")

-- Load wallet
wallet.load_wallet()
local jwk = wallet.get_jwk()

-- Create message builder and signer
local builder = message_builder.new({})
local message_signer = signer.new(jwk)

-- Build message
local message, build_err = builder:create_message({
    action = "eval",
    data = "print('Hello from ANS-104!')",
    target = "my-process-id"
})

if not message then
    print("Message building failed:", build_err)
    return
end

-- Sign message
local signed_message, sign_err = message_signer:sign_message(message)
if signed_message then
    print("✓ Message signed successfully")
    print("Message ID:", signed_message.id)
    print("Signature:", signed_message.signature:sub(1, 20) .. "...")
else
    print("✗ Signing failed:", sign_err)
end

-- Cleanup
wallet.clear_wallet()
```

---

**This API documentation covers all major modules and functions in HBOS. For usage examples and tutorials, see the [User Guide](user-guide.md). For development information, see the [Developer Guide](developer-guide.md).**