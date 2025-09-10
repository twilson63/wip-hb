# JWK Wallet Management System

A comprehensive and secure JWK (JSON Web Key) wallet management system for the Hyperbeam AO CLI Client, implemented in Lua with security-first design principles.

## Overview

The wallet system provides secure loading, validation, and management of cryptographic keys in JWK format for use with the Hyperbeam AO CLI Client. It supports both RSA and ECDSA key formats with comprehensive validation and security features.

## Architecture

### Core Modules

```
src/crypto/
├── wallet.lua           # Main wallet management interface
├── jwk_parser.lua      # JWK format parsing and validation  
├── key_handler.lua     # RSA/ECDSA key operations
├── crypto_utils.lua    # Cryptographic utilities
└── file_security.lua   # Secure file operations (in src/utils/)
```

### Module Responsibilities

#### `wallet.lua` - Main Wallet Management
- Wallet loading and lifecycle management
- Configuration resolution (CLI > ENV > Default)
- Memory management and cleanup
- High-level wallet operations interface

#### `jwk_parser.lua` - JWK Format Handling
- JSON Web Key parsing and validation
- Format compliance checking
- Public/private key separation
- JWK structure validation

#### `key_handler.lua` - Key Operations
- RSA and ECDSA key validation
- Algorithm compatibility checking
- Key security assessment
- Cryptographic operation support

#### `crypto_utils.lua` - Security Utilities
- Secure memory management
- Safe error message creation
- Input validation helpers
- Cryptographic validation functions

#### `file_security.lua` - Secure File Operations
- Cross-platform file handling
- Permission validation and enforcement
- Secure file reading with size limits
- Path validation and sanitization

## Features

### Security Features

- **Secure Memory Handling**: Automatic clearing of sensitive data from memory
- **File Permission Validation**: Ensures wallet files have secure permissions (600)
- **Input Validation**: Comprehensive validation of all inputs and file paths
- **Safe Error Reporting**: Error messages never expose sensitive cryptographic data
- **Cross-platform Security**: Handles Unix and Windows permission models

### Key Format Support

- **RSA Keys**: 2048-bit minimum, 4096-bit recommended
- **ECDSA Keys**: P-256, P-384, P-521 curves supported
- **Algorithm Support**: RS256/384/512, PS256/384/512, ES256/384/512
- **Private Key Detection**: Automatic detection of private key components

### Validation Features

- **JWK Structure Validation**: RFC-compliant JWK format checking
- **Key Security Assessment**: Validates key sizes and parameters
- **Algorithm Compatibility**: Ensures keys work with intended algorithms
- **Use Case Validation**: Verifies keys support intended operations (signing, etc.)

## Usage

### Basic Wallet Loading

```lua
local wallet = require("src.crypto.wallet")

-- Load wallet with default path (~/hbos.json)
local success, err = wallet.load_wallet()
if not success then
    print("Failed to load wallet: " .. err)
    return
end

-- Get wallet information
local info = wallet.get_wallet_info()
print("Loaded " .. info.key_type .. " key with " .. info.algorithm .. " algorithm")
```

### Custom Wallet Path

```lua
-- Load from custom path
local success, err = wallet.load_wallet("/path/to/custom/wallet.json")

-- Or use environment variable: WALLET=/path/to/wallet.json
-- Or CLI argument passed to load_wallet()
```

### Wallet Operations

```lua
-- Check if wallet is loaded
if wallet.is_wallet_loaded() then
    -- Get JWK for cryptographic operations
    local jwk = wallet.get_jwk()
    
    -- Get public key only (removes private components)
    local public_jwk = wallet.get_public_jwk()
    
    -- Check signing capability
    local can_sign = wallet.can_sign()
    
    -- Validate for specific algorithm
    local compatible, err = wallet.validate_for_algorithm("RS256")
    
    -- Get recommended algorithm
    local rec_alg = wallet.get_recommended_algorithm()
end

-- Clear wallet from memory when done
wallet.clear_wallet()
```

### Wallet Creation Instructions

```lua
-- Get comprehensive wallet creation instructions
local instructions = wallet.get_wallet_creation_instructions()
print(instructions)
```

## Configuration

### Wallet Path Resolution Priority

1. **CLI Argument**: Passed to `wallet.load_wallet(path)`
2. **Environment Variable**: `WALLET=/path/to/wallet.json`
3. **Default Location**: `~/hbos.json`

### Environment Variables

- `WALLET`: Custom wallet file path
- File paths support tilde expansion (`~/hbos.json`)

### Security Settings

- **Maximum Wallet Size**: 64KB (configurable)
- **Required Permissions**: 600 (read/write owner only)
- **Supported Key Sizes**: RSA ≥2048 bits, EC standard curves

## Wallet Creation

### Method 1: Using Node.js with jose library

```bash
npm install jose
node -e "
const {generateKeyPair, exportJWK} = require('jose');
(async () => {
  const {privateKey} = await generateKeyPair('RS256', {modulusLength: 4096});
  const jwk = await exportJWK(privateKey);
  console.log(JSON.stringify(jwk, null, 2));
})();
" > ~/hbos.json

chmod 600 ~/hbos.json
```

### Method 2: Using Python with jwcrypto

```bash
pip install jwcrypto
python3 -c "
from jwcrypto import jwk
import json
key = jwk.JWK.generate(kty='RSA', size=4096)
with open('hbos.json', 'w') as f:
    json.dump(key.export_private(), f, indent=2)
"
chmod 600 hbos.json
```

### Method 3: Using OpenSSL + Conversion Tool

```bash
# Generate RSA private key
openssl genpkey -algorithm RSA -pkcs8 -out private.pem -pkeyopt rsa_keygen_bits:4096

# Convert to JWK using a conversion tool
# (requires additional tooling like pem-jwk or online converters)
```

## Example JWK Formats

### RSA Key (Public Components Only)

```json
{
  "kty": "RSA",
  "alg": "RS256",
  "use": "sig",
  "kid": "rsa-key-1",
  "n": "base64url-encoded-modulus",
  "e": "AQAB"
}
```

### RSA Key (With Private Components)

```json
{
  "kty": "RSA",
  "alg": "RS256", 
  "use": "sig",
  "kid": "rsa-key-1",
  "n": "base64url-encoded-modulus",
  "e": "AQAB",
  "d": "base64url-encoded-private-exponent",
  "p": "base64url-encoded-first-prime",
  "q": "base64url-encoded-second-prime",
  "dp": "base64url-encoded-first-factor-crt-exponent",
  "dq": "base64url-encoded-second-factor-crt-exponent", 
  "qi": "base64url-encoded-first-crt-coefficient"
}
```

### ECDSA Key (P-256)

```json
{
  "kty": "EC",
  "alg": "ES256",
  "use": "sig",
  "kid": "ec-key-1", 
  "crv": "P-256",
  "x": "base64url-encoded-x-coordinate",
  "y": "base64url-encoded-y-coordinate",
  "d": "base64url-encoded-private-key"
}
```

## Error Handling

### Common Error Scenarios

1. **Wallet Not Found**: Clear instructions for wallet creation
2. **Invalid JWK Format**: Detailed format validation errors
3. **Weak Key Parameters**: Security requirement violations
4. **Permission Issues**: File permission guidance
5. **Algorithm Mismatches**: Compatibility validation

### Error Message Security

All error messages are sanitized to prevent exposure of sensitive cryptographic data:

- No private key components in error messages
- No raw cryptographic material in logs
- Safe error message construction with input validation

## Testing

Run the comprehensive test suite:

```bash
lua test_wallet_system.lua
```

The test suite covers:
- Wallet loading and validation
- Security feature verification
- Error handling scenarios  
- File permission checks
- Memory cleanup validation

## Security Best Practices

### Wallet File Security

1. **File Permissions**: Always use `chmod 600` for wallet files
2. **Storage Location**: Store in secure, user-only accessible locations
3. **Backup Strategy**: Secure backup of wallet files
4. **Access Control**: Limit application access to wallet files

### Application Security

1. **Memory Management**: Wallet automatically clears sensitive data
2. **Error Handling**: Never log or expose private key material
3. **Input Validation**: All inputs are validated before processing
4. **Secure Defaults**: Conservative security settings by default

### Key Management

1. **Key Strength**: Use recommended key sizes (RSA ≥4096, EC ≥256)
2. **Algorithm Selection**: Use modern, secure algorithms
3. **Key Rotation**: Regularly rotate cryptographic keys
4. **Access Logging**: Monitor wallet access patterns

## Integration with Hyperbeam AO CLI

The wallet system integrates seamlessly with the Hyperbeam AO CLI:

1. **ANS-104 Signing**: Provides keys for message signing
2. **Authentication**: Supports authentication with Hyperbeam nodes
3. **Configuration**: Integrates with CLI configuration system
4. **Error Reporting**: Provides user-friendly error messages

## Dependencies

The wallet system is designed to be self-contained with minimal dependencies:

- **Lua 5.1+**: Core runtime
- **Standard Library**: File I/O, string manipulation, OS functions
- **No External Dependencies**: Pure Lua implementation

## License and Security

This implementation prioritizes security and follows industry best practices for cryptographic key management. The code is designed for production use with appropriate security measures.

For security issues or questions, please refer to the project's security policy and reporting guidelines.

## API Reference

### wallet.lua

- `load_wallet(cli_path)` - Load wallet from file path
- `is_wallet_loaded()` - Check if wallet is loaded
- `get_wallet_info()` - Get sanitized wallet metadata
- `get_jwk()` - Get complete JWK for operations
- `get_public_jwk()` - Get public key components only
- `validate_for_algorithm(alg)` - Validate algorithm compatibility
- `can_sign()` - Check signing capability
- `get_recommended_algorithm()` - Get recommended algorithm
- `clear_wallet()` - Clear wallet from memory
- `reload_wallet()` - Reload current wallet
- `get_wallet_creation_instructions()` - Get creation guide

### Security Utilities

- `crypto_utils.secure_clear()` - Clear sensitive strings
- `crypto_utils.secure_clear_table()` - Clear sensitive tables
- `crypto_utils.create_safe_error()` - Create safe error messages
- `file_security.secure_read_file()` - Secure file reading
- `file_security.check_file_permissions()` - Validate permissions

This wallet system provides a robust, secure foundation for cryptographic key management in the Hyperbeam AO CLI Client.