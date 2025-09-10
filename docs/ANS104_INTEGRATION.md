# ANS104 Plugin Integration for Hyperbeam AO CLI Client

This document provides comprehensive documentation for the ANS104 plugin integration in the Hyperbeam AO CLI Client.

## Overview

The ANS104 integration provides secure message signing and transmission capabilities for communicating with AO processes through Hyperbeam nodes. It implements the ANS104 specification for data items with JWK wallet support for RSA and ECDSA signatures.

## Architecture

### Core Modules

1. **ans104.lua** - Main ANS104 plugin interface
2. **message_builder.lua** - ANS104 message construction
3. **signer.lua** - Message signing with JWK wallets
4. **transmitter.lua** - Message transmission over HTTP
5. **validator.lua** - Message validation and verification

### Integration Points

- **Hype Runtime** - Core runtime with plugin system
- **hype-plugin-ans104** - ANS104 plugin for enhanced functionality
- **JWK Wallets** - RSA/ECDSA key support for signing
- **Hyperbeam Nodes** - HTTP endpoints for message transmission

## Quick Start

### Basic Usage

```lua
local ans104_integration = require('ans104.init')

-- Initialize with configuration
local config = {
    debug = true,
    process_id = "your-process-id",
    wallet_path = "~/hbos.json",
    endpoint = "https://forward.computer"
}

-- Send a Lua expression
local result, err = ans104_integration.send_lua_expression(
    "return math.sqrt(64)",
    config.process_id,
    config.wallet_path,
    config.endpoint,
    { config = config }
)

if result then
    print("Result:", result)
else
    print("Error:", err)
end
```

### Configuration

```lua
local ans104_config = require('config.ans104')

-- Load environment-specific configuration
local config = ans104_config.load("development", {
    debug_logging = true,
    max_retries = 3
})

-- Validate configuration
local valid, err = ans104_config.validate(config)
if not valid then
    error("Invalid configuration: " .. err)
end
```

## Core Features

### Message Creation and Signing

The ANS104 integration provides comprehensive message creation with automatic signing:

```lua
local ans104 = require('ans104.ans104')
local client = ans104.new({ debug = true })

-- Create and sign a message
local wallet_data = { 
    kty = "RSA", 
    -- ... JWK fields
}

local message, err = client:create_message(
    "return 'Hello, AO!'",
    wallet_data,
    {
        process_id = "target-process-id",
        action = "Eval",
        tags = {
            { name = "Custom-Tag", value = "custom-value" }
        }
    }
)
```

### Message Transmission

Messages are transmitted to Hyperbeam nodes with automatic retry logic:

```lua
-- Transmit a signed message
local response, err = client:transmit_message(
    message,
    "https://forward.computer",
    { timeout = 30000 }
)

-- Combined create and transmit
local response, err = client:send_message(
    payload,
    wallet_data,
    endpoint,
    options
)
```

### Message Validation

Comprehensive validation ensures ANS104 compliance:

```lua
local validator = require('ans104.validator')
local val = validator.new({ debug = true })

-- Validate message structure
local valid, err = val:validate(message)

-- Verify cryptographic signature
local verified, err = val:verify_signature(signed_message)
```

## Configuration Options

### Environment Configurations

- **Development**: Debug logging enabled, relaxed validation
- **Production**: Optimized for performance, strict validation
- **Testing**: Fast execution, minimal validation

### Message Types

- **eval**: Lua expression evaluation
- **spawn**: Process spawning
- **message**: General messaging

### Performance Settings

```lua
{
    max_retries = 6,
    retry_intervals = { 2, 4, 8, 16, 32, 64 }, -- seconds
    timeout = 30000, -- milliseconds
    cache_size = 1000,
    cache_ttl = 3600 -- seconds
}
```

## Wallet Management

### JWK Wallet Format

```json
{
    "kty": "RSA",
    "use": "sig",
    "n": "base64url-encoded-modulus",
    "e": "base64url-encoded-exponent",
    "d": "base64url-encoded-private-exponent",
    "p": "base64url-encoded-first-prime",
    "q": "base64url-encoded-second-prime",
    "dp": "base64url-encoded-first-crt-exponent",
    "dq": "base64url-encoded-second-crt-exponent",
    "qi": "base64url-encoded-crt-coefficient"
}
```

### Supported Algorithms

- **RSA**: RS256, RS384, RS512, PS256, PS384, PS512
- **ECDSA**: ES256, ES384, ES512

### Security Best Practices

1. Store wallets with restricted file permissions (600)
2. Use secure random number generation for keys
3. Validate all wallet fields before use
4. Clear sensitive data from memory after use

## Error Handling

### Error Categories

- **ANS104_001**: Invalid format
- **ANS104_002**: Invalid signature
- **ANS104_003**: Invalid wallet
- **ANS104_004**: Validation failed
- **ANS104_005**: Transmission failed
- **ANS104_006**: Timeout exceeded
- **ANS104_007**: Unsupported algorithm
- **ANS104_008**: Invalid tag
- **ANS104_009**: Message too large
- **ANS104_010**: Invalid timestamp

### Retry Logic

Automatic retry with exponential backoff:
- Maximum 6 attempts
- Intervals: 2, 4, 8, 16, 32, 64 seconds
- Non-retryable errors: 4xx client errors, authentication failures

## Performance Monitoring

### Metrics Collection

```lua
local metrics = client:get_performance_metrics()
print("Message creation:", metrics.message_creation_time * 1000, "ms")
print("Signing:", metrics.signing_time * 1000, "ms")
print("Transmission:", metrics.transmission_time * 1000, "ms")
print("Validation:", metrics.validation_time * 1000, "ms")
```

### Performance Thresholds

- Message creation: < 100ms
- Signing: < 500ms
- Transmission: < 5 seconds
- Validation: < 50ms

## Testing

### Running Tests

```bash
# Run comprehensive test suite
lua tests/ans104/test_integration.lua

# Run specific test categories
lua -e "require('tests.ans104.test_integration').test_message_builder()"
```

### Test Coverage

- Unit tests for all modules
- Integration tests for end-to-end flows
- Performance benchmarks
- Error scenario validation
- Security verification

## Examples

### REPL Integration

```lua
-- Interactive expression evaluation
local result = ans104_integration.repl_eval("return os.time()", config)

-- Load and execute file
local result = ans104_integration.load_file("script.lua", config)

-- Process version detection
local version = ans104_integration.detect_process_version(process_id, config)
```

### Batch Operations

```lua
local expressions = {
    "return 1 + 1",
    "return 'Hello'",
    "return math.pi"
}

local results = ans104_integration.batch_expressions(expressions, config)
print("Success count:", results.success_count)
```

### Health Monitoring

```lua
local health = ans104_integration.health_check({
    wallet_path = "~/hbos.json",
    endpoint = "https://forward.computer"
})

print("ANS104 plugin:", health.ans104_plugin)
print("Wallet access:", health.wallet_access)
print("Endpoint connectivity:", health.endpoint_connectivity)
```

## Troubleshooting

### Common Issues

1. **Wallet Loading Errors**
   - Check file permissions
   - Verify JSON format
   - Validate JWK structure

2. **Signature Verification Failures**
   - Ensure correct algorithm selection
   - Verify wallet key completeness
   - Check timestamp validity

3. **Transmission Errors**
   - Validate endpoint URL
   - Check network connectivity
   - Review retry configuration

4. **Performance Issues**
   - Enable debug logging
   - Monitor operation metrics
   - Adjust timeout settings

### Debug Mode

Enable comprehensive logging:

```lua
local config = {
    debug = true,
    log_signatures = true,
    log_performance = true,
    log_validation = true
}
```

## Security Considerations

### Message Security

- All messages are cryptographically signed
- Signatures are verified before processing
- Timestamps prevent replay attacks
- Message integrity is guaranteed

### Wallet Security

- Private keys never leave the client
- Secure key generation required
- File permissions enforced
- Memory cleared after use

### Network Security

- HTTPS required for transmission
- Request/response validation
- Timeout protection
- Retry limits enforced

## API Reference

### Main Interface

- `ans104.new(config)` - Initialize ANS104 client
- `client:create_message(payload, wallet, options)` - Create signed message
- `client:transmit_message(message, endpoint, options)` - Send message
- `client:send_message(payload, wallet, endpoint, options)` - Create and send
- `client:verify_message(message, public_key)` - Verify signature
- `client:get_performance_metrics()` - Get timing data

### Integration Helpers

- `integration.send_lua_expression(...)` - Send Lua code
- `integration.load_wallet(path)` - Load JWK wallet
- `integration.health_check(config)` - System health check
- `integration.batch_expressions(expressions, config)` - Batch operations

### Configuration

- `ans104_config.load(environment, overrides)` - Load configuration
- `ans104_config.validate(config)` - Validate settings
- `ans104_config.for_message_type(type, config)` - Type-specific config

## Version Compatibility

- **ANS104 Format**: Version 2
- **Hype Runtime**: >= 0.1.0
- **Lua Version**: >= 5.3
- **Plugin Version**: hype-plugin-ans104 ^0.1.0

## Contributing

When contributing to the ANS104 integration:

1. Follow Lua coding standards
2. Add comprehensive tests
3. Update documentation
4. Verify security implications
5. Test with real wallets and endpoints

## License

This integration is part of the Hyperbeam AO CLI Client project and follows the same MIT license terms.