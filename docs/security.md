# Security Guide

Comprehensive security documentation for HBOS (Hyperbeam AO CLI Client), covering security architecture, best practices, and threat mitigation strategies.

## 📋 Table of Contents

- [Security Overview](#security-overview)
- [Wallet Security](#wallet-security)
- [Communication Security](#communication-security)
- [Data Protection](#data-protection)
- [System Security](#system-security)
- [Threat Model](#threat-model)
- [Security Best Practices](#security-best-practices)
- [Incident Response](#incident-response)
- [Security Auditing](#security-auditing)
- [Compliance Considerations](#compliance-considerations)

## 🛡️ Security Overview

HBOS implements a defense-in-depth security strategy with multiple layers of protection for user data, cryptographic material, and communications.

### Security Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Application Security                     │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │Input Valid- │  │ Command     │  │ Process     │        │
│  │ation Layer  │  │ Validation  │  │ Isolation   │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
├─────────────────────────────────────────────────────────────┤
│                  Cryptographic Security                     │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │   Wallet    │  │  Message    │  │   Key       │        │
│  │  Security   │  │  Signing    │  │ Management  │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
├─────────────────────────────────────────────────────────────┤
│                 Communication Security                      │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │    TLS/     │  │   Message   │  │ Certificate │        │
│  │    HTTPS    │  │ Integrity   │  │ Validation  │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
├─────────────────────────────────────────────────────────────┤
│                    Data Security                            │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │   Memory    │  │    File     │  │   Access    │        │
│  │  Protection │  │ Permissions │  │   Control   │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
└─────────────────────────────────────────────────────────────┘
```

### Core Security Principles

1. **Zero Trust**: Never trust, always verify
2. **Least Privilege**: Minimal permissions required
3. **Defense in Depth**: Multiple security layers
4. **Secure by Default**: Security-first configuration
5. **Fail Securely**: Safe failure modes
6. **Audit Everything**: Comprehensive logging

## 🔑 Wallet Security

### JWK Wallet Protection

#### File System Security

```bash
# Proper wallet file permissions (owner read/write only)
chmod 600 ~/hbos.json

# Verify permissions
ls -la ~/hbos.json
# Should show: -rw------- 1 user user ...

# Secure directory permissions
chmod 700 ~/.hbos/
```

#### Wallet Creation Best Practices

```bash
# Generate wallet securely using Node.js crypto
node -e "
const crypto = require('crypto');
const { privateKey } = crypto.generateKeyPairSync('rsa', {
  modulusLength: 4096,  // Use 4096-bit keys minimum
  publicKeyEncoding: { type: 'jwk', format: 'jwk' },
  privateKeyEncoding: { type: 'jwk', format: 'jwk' }
});
console.log(JSON.stringify(privateKey, null, 2));
" > ~/hbos.json

# Secure the file immediately
chmod 600 ~/hbos.json
```

#### Key Management

**DO:**
- ✅ Use 4096-bit RSA keys or P-384/P-521 ECDSA keys
- ✅ Generate keys using cryptographically secure random sources
- ✅ Store wallets with restrictive file permissions (600)
- ✅ Regular backup of wallet files to secure locations
- ✅ Use hardware security modules (HSMs) for high-value keys

**DON'T:**
- ❌ Generate keys using online tools for production
- ❌ Share wallet files via email or unencrypted channels
- ❌ Store wallets in version control systems
- ❌ Use the same wallet across multiple environments
- ❌ Store wallets on shared file systems

### Memory Protection

HBOS implements automatic memory protection for sensitive data:

```lua
-- Example: Secure memory handling
local function secure_operation(wallet_data)
    -- Process wallet data
    local result = process_wallet(wallet_data)
    
    -- Automatic secure clearing
    crypto_utils.secure_clear(wallet_data)
    
    -- Force garbage collection
    collectgarbage("collect")
    
    return result
end
```

#### Memory Security Features

- **Automatic Clearing**: Sensitive data cleared after use
- **Explicit Overwriting**: Memory overwritten with random data
- **Garbage Collection**: Forced collection after sensitive operations
- **Stack Protection**: Local variables cleared on function exit

### Key Rotation

Regular key rotation is recommended for security:

```bash
# 1. Generate new wallet
node generate_wallet.js > ~/hbos-new.json
chmod 600 ~/hbos-new.json

# 2. Test new wallet
HBOS_WALLET=~/hbos-new.json hbos --debug

# 3. Update all services to use new wallet
# ... update configurations ...

# 4. Securely delete old wallet
shred -vfz -n 3 ~/hbos.json  # Linux
rm -P ~/hbos.json            # macOS

# 5. Rename new wallet
mv ~/hbos-new.json ~/hbos.json
```

## 🔐 Communication Security

### HTTPS/TLS Configuration

HBOS enforces secure communication with Hyperbeam nodes:

```lua
-- Secure HTTP client configuration
local http_config = {
    tls = {
        verify_peer = true,        -- Verify server certificate
        verify_hostname = true,    -- Verify hostname matches certificate
        min_version = "TLSv1.2",  -- Minimum TLS version
        cipher_suites = {          -- Strong cipher suites only
            "ECDHE-RSA-AES256-GCM-SHA384",
            "ECDHE-RSA-AES128-GCM-SHA256"
        },
        ca_bundle = system_ca_bundle()
    }
}
```

### Certificate Validation

```bash
# Verify Hyperbeam node certificate
openssl s_client -connect forward.computer:443 -verify_hostname forward.computer

# Check certificate expiry
echo | openssl s_client -connect forward.computer:443 2>/dev/null | openssl x509 -noout -dates
```

### Message Integrity

All messages are signed using ANS-104 protocol:

```lua
-- Message signing process
local function sign_message(message, jwk)
    -- Create message hash
    local message_hash = crypto.sha256(serialize_message(message))
    
    -- Sign hash with private key
    local signature = crypto.sign(message_hash, jwk.d, jwk.algorithm)
    
    -- Attach signature to message
    message.signature = signature
    message.signature_algorithm = jwk.algorithm
    
    return message
end
```

### Network Security

#### Connection Security

```lua
-- Secure connection management
local connection_pool = {
    max_idle_time = 300,      -- 5 minutes
    max_connections = 10,
    enable_keep_alive = true,
    tcp_keepalive = {
        idle = 60,
        interval = 30,
        count = 3
    }
}
```

#### Request Validation

```lua
-- Input validation for network requests
local function validate_request(request)
    -- Validate URL
    if not is_valid_url(request.url) then
        return false, "Invalid URL format"
    end
    
    -- Check for HTTPS
    if not request.url:match("^https://") then
        return false, "HTTPS required"
    end
    
    -- Validate headers
    if not validate_headers(request.headers) then
        return false, "Invalid headers"
    end
    
    return true
end
```

## 🛠️ Data Protection

### Sensitive Data Handling

#### Data Classification

**Critical**: Private keys, wallet data, authentication tokens
**Sensitive**: Process IDs, user configurations, logs with personal data
**Internal**: Application state, temporary data, debug information
**Public**: Help text, version information, public configurations

#### Protection Levels

```lua
-- Critical data protection
local function handle_critical_data(data)
    -- 1. Minimize exposure time
    local processed = quick_process(data)
    
    -- 2. Clear immediately after use
    secure_clear(data)
    
    -- 3. No logging of critical data
    logger:debug("Critical operation completed", {
        operation_id = generate_id(),
        -- Never log actual critical data
    })
    
    return processed
end
```

### File Security

#### Secure File Operations

```lua
-- Secure file reading with validation
local function secure_read_file(path)
    -- 1. Validate path to prevent traversal
    local clean_path = sanitize_file_path(path)
    if not is_safe_path(clean_path) then
        return nil, "Unsafe file path"
    end
    
    -- 2. Check file permissions
    local perms = get_file_permissions(clean_path)
    if perms.world_readable or perms.group_readable then
        return nil, "File has insecure permissions"
    end
    
    -- 3. Limit file size
    local size = get_file_size(clean_path)
    if size > MAX_FILE_SIZE then
        return nil, "File too large"
    end
    
    -- 4. Read and validate content
    local content = read_file(clean_path)
    return validate_file_content(content)
end
```

#### Temporary File Security

```lua
-- Secure temporary file handling
local function create_secure_temp_file()
    -- Create in secure location
    local temp_dir = get_secure_temp_dir()  -- /tmp with proper permissions
    local temp_file = temp_dir .. "/hbos_" .. generate_random_id()
    
    -- Create with restrictive permissions
    local fd = io.open(temp_file, "w")
    set_file_permissions(temp_file, "600")
    
    return fd, temp_file
end

local function cleanup_temp_file(path)
    if file_exists(path) then
        -- Overwrite before deletion
        overwrite_file(path, random_data(get_file_size(path)))
        os.remove(path)
    end
end
```

### Log Security

#### Secure Logging Configuration

```lua
local logger_config = {
    -- Never log sensitive data
    redacted_fields = {
        "password", "private_key", "secret", "token", 
        "signature", "wallet", "jwk", "auth"
    },
    
    -- Log file permissions
    log_file_permissions = "600",
    
    -- Log retention
    max_log_age = 30 * 24 * 3600, -- 30 days
    max_log_size = 100 * 1024 * 1024, -- 100MB
    
    -- Log levels
    production_level = "INFO",
    development_level = "DEBUG"
}
```

#### Log Redaction

```lua
-- Automatic sensitive data redaction
local function redact_sensitive_data(log_entry)
    for field, value in pairs(log_entry) do
        for _, sensitive in ipairs(logger_config.redacted_fields) do
            if field:lower():find(sensitive) then
                log_entry[field] = "[REDACTED]"
                break
            end
        end
    end
    return log_entry
end
```

## 🏠 System Security

### Runtime Security

#### Process Isolation

```lua
-- Sandbox configuration for Lua execution
local sandbox = {
    -- Allowed modules
    allowed_modules = {
        "math", "string", "table", "os.time", "os.date"
    },
    
    -- Blocked modules  
    blocked_modules = {
        "io", "os.execute", "debug", "package", "require"
    },
    
    -- Memory limits
    max_memory = 64 * 1024 * 1024, -- 64MB
    
    -- Execution limits
    max_execution_time = 30, -- seconds
    max_instructions = 1000000
}
```

#### Resource Limits

```lua
-- Resource management
local resource_limits = {
    max_open_files = 100,
    max_network_connections = 20,
    max_memory_usage = 256 * 1024 * 1024, -- 256MB
    max_cpu_time = 60, -- seconds
    max_disk_usage = 1024 * 1024 * 1024 -- 1GB
}
```

### Input Validation

#### Command Line Security

```lua
-- Secure command line argument parsing
local function validate_cli_args(args)
    for i, arg in ipairs(args) do
        -- Check for command injection
        if contains_shell_metacharacters(arg) then
            return false, "Invalid characters in argument " .. i
        end
        
        -- Validate length
        if #arg > MAX_ARG_LENGTH then
            return false, "Argument " .. i .. " too long"
        end
        
        -- Validate format based on expected type
        if not validate_arg_format(arg, get_expected_type(i)) then
            return false, "Invalid format for argument " .. i
        end
    end
    
    return true
end
```

#### User Input Security

```lua
-- REPL input validation
local function validate_repl_input(input)
    -- Length check
    if #input > MAX_INPUT_LENGTH then
        return false, "Input too long"
    end
    
    -- Basic syntax validation
    if not is_valid_lua_syntax(input) then
        return false, "Invalid Lua syntax"
    end
    
    -- Check for dangerous patterns
    local dangerous_patterns = {
        "os%.execute", "io%.popen", "loadfile", 
        "dofile", "require.*io", "debug%."
    }
    
    for _, pattern in ipairs(dangerous_patterns) do
        if input:find(pattern) then
            return false, "Potentially dangerous operation: " .. pattern
        end
    end
    
    return true
end
```

## 🎯 Threat Model

### Identified Threats

#### 1. Wallet Compromise
**Threat**: Unauthorized access to private keys
**Impact**: Complete compromise of user identity
**Mitigation**:
- File permission validation
- Memory protection
- Secure key generation
- Regular key rotation

#### 2. Man-in-the-Middle Attacks
**Threat**: Interception of communications
**Impact**: Data theft, message tampering
**Mitigation**:
- Mandatory HTTPS/TLS
- Certificate validation
- Message signing (ANS-104)
- Connection integrity checks

#### 3. Code Injection
**Threat**: Malicious code execution via user input
**Impact**: System compromise, data theft
**Mitigation**:
- Input validation and sanitization
- Lua sandbox environment
- Command injection prevention
- Process isolation

#### 4. Denial of Service
**Threat**: Resource exhaustion attacks
**Impact**: Service unavailability
**Mitigation**:
- Resource limits (memory, CPU, network)
- Rate limiting
- Connection pooling
- Timeout management

#### 5. Data Exfiltration
**Threat**: Unauthorized data access and theft
**Impact**: Privacy breach, compliance violation
**Mitigation**:
- Data classification and protection
- Secure logging practices
- Access controls
- Network monitoring

### Attack Scenarios

#### Scenario 1: Compromised Wallet File

```
Attack Vector: Attacker gains access to wallet file
Potential Impact: 
  - Message signing capability
  - Identity impersonation
  - Transaction authorization

Mitigations:
  - File permission enforcement (chmod 600)
  - Wallet encryption at rest
  - Hardware security module integration
  - Regular security audits
```

#### Scenario 2: Network Eavesdropping

```
Attack Vector: Network traffic interception
Potential Impact:
  - Message content exposure
  - Process ID discovery
  - Communication pattern analysis

Mitigations:
  - End-to-end encryption (HTTPS/TLS)
  - Certificate pinning
  - Message-level encryption
  - Traffic padding/obfuscation
```

## 🛡️ Security Best Practices

### For Users

#### Wallet Management

```bash
# DO: Create secure wallet
node -e "..." > ~/hbos.json && chmod 600 ~/hbos.json

# DO: Regular backups
cp ~/hbos.json ~/secure-backup/hbos-$(date +%Y%m%d).json

# DO: Use environment variables for custom paths
export HBOS_WALLET="/secure/path/wallet.jwk"

# DON'T: Store in shared directories
# DON'T: Use world-readable permissions
# DON'T: Commit wallets to version control
```

#### Network Security

```bash
# DO: Use trusted endpoints
hbos --url https://forward.computer

# DO: Verify certificates
openssl s_client -connect forward.computer:443

# DON'T: Use HTTP endpoints
# DON'T: Disable certificate verification
# DON'T: Use untrusted networks for sensitive operations
```

#### Operational Security

```bash
# DO: Use debug mode carefully
hbos --debug > debug.log && chmod 600 debug.log

# DO: Regular updates
npm update -g hbos

# DON'T: Share debug logs
# DON'T: Run as root/administrator
# DON'T: Use on untrusted systems
```

### For Developers

#### Secure Coding

```lua
-- DO: Validate all inputs
local function secure_function(user_input)
    local valid, error = validate_input(user_input)
    if not valid then
        return nil, error
    end
    -- Process validated input
end

-- DO: Clear sensitive data
local function process_wallet(wallet_data)
    local result = process(wallet_data)
    crypto_utils.secure_clear(wallet_data)
    return result
end

-- DON'T: Log sensitive data
logger:debug("Processing wallet", {
    -- wallet_data = wallet_data  -- NEVER!
    operation_id = op_id
})
```

#### Error Handling

```lua
-- DO: Safe error messages
local function safe_operation()
    local success, error = risky_operation()
    if not success then
        -- Log detailed error privately
        logger:error("Internal error", {
            error = error,
            stack_trace = debug.traceback()
        })
        
        -- Return safe error to user
        return false, "Operation failed"
    end
    return success
end
```

### For System Administrators

#### Infrastructure Security

```bash
# Secure system configuration
umask 077  # Restrictive default permissions

# Network security
iptables -A OUTPUT -p tcp --dport 443 -j ACCEPT
iptables -A OUTPUT -p tcp --dport 80 -j DROP

# File system security
mount /tmp -o noexec,nosuid,nodev
```

#### Monitoring

```bash
# Log monitoring
tail -f ~/.hbos/logs/hbos.log | grep -E "(ERROR|WARN|SECURITY)"

# Network monitoring
netstat -an | grep :443

# Process monitoring
ps aux | grep hbos
```

## 🚨 Incident Response

### Security Incident Classification

#### Critical (P0)
- Private key compromise
- Remote code execution
- Data breach with PII exposure
- Service-wide compromise

#### High (P1)  
- Authentication bypass
- Privilege escalation
- Large-scale DoS
- Significant data exposure

#### Medium (P2)
- Information disclosure
- Limited DoS
- Configuration vulnerabilities
- Weak cryptographic implementation

#### Low (P3)
- Minor information leakage
- Non-exploitable vulnerabilities
- Security configuration issues

### Response Procedures

#### Immediate Response (0-1 hours)

```bash
# 1. Isolate affected systems
# Stop HBOS processes
pkill -f hbos

# 2. Preserve evidence
cp ~/.hbos/logs/hbos.log /secure/incident-$(date +%Y%m%d)/
cp ~/.hbos/config.toml /secure/incident-$(date +%Y%m%d)/

# 3. Assess scope
grep -r "ERROR\|SECURITY" ~/.hbos/logs/

# 4. Notify stakeholders
echo "Security incident detected at $(date)" | mail -s "HBOS Security Alert" security@company.com
```

#### Investigation Phase (1-24 hours)

```bash
# Detailed log analysis
awk '/SECURITY|ERROR|WARN/ {print $0}' ~/.hbos/logs/hbos.log | sort | uniq -c

# Network traffic analysis
tcpdump -r network.pcap 'host forward.computer'

# File integrity check
find ~/.hbos -type f -exec sha256sum {} \; > current-hashes.txt
diff baseline-hashes.txt current-hashes.txt
```

#### Recovery Phase (24-72 hours)

```bash
# 1. Patch vulnerabilities
npm update -g hbos

# 2. Rotate compromised credentials
./scripts/rotate-wallet.sh

# 3. Update configurations
./scripts/harden-config.sh

# 4. Restore from clean backup
./scripts/restore-clean-state.sh
```

### Incident Documentation

```markdown
# Security Incident Report

**Incident ID**: INC-YYYYMMDD-001
**Classification**: Critical/High/Medium/Low
**Date/Time**: 2024-01-01 12:00:00 UTC
**Reporter**: Name <email>

## Summary
Brief description of the incident

## Timeline
- 12:00 - Initial detection
- 12:15 - Containment initiated
- 12:30 - Investigation started
- ...

## Impact Assessment
- Systems affected
- Data compromised
- Users impacted
- Financial impact

## Root Cause
Technical details of how the incident occurred

## Resolution
Steps taken to resolve the incident

## Lessons Learned
- What went well
- What could be improved
- Preventive measures

## Action Items
- [ ] Update security procedures
- [ ] Implement additional monitoring
- [ ] Train team on new procedures
```

## 🔍 Security Auditing

### Regular Security Assessments

#### Monthly Checks

```bash
#!/bin/bash
# Monthly security checklist

echo "=== HBOS Security Audit $(date) ==="

# 1. Check wallet permissions
echo "Checking wallet permissions..."
ls -la ~/.hbos/*.json 2>/dev/null | awk '$1 !~ /^-rw-------/ {print "INSECURE: " $0}'

# 2. Verify HTTPS configuration
echo "Checking HTTPS configuration..."
hbos --debug --url https://forward.computer .exit 2>&1 | grep -i "tls\|ssl\|cert"

# 3. Check for sensitive data in logs
echo "Scanning logs for sensitive data..."
grep -i "password\|private\|secret\|key" ~/.hbos/logs/*.log || echo "No sensitive data found"

# 4. Verify file permissions
echo "Checking file permissions..."
find ~/.hbos -type f -not -perm 600 -ls

# 5. Check for updates
echo "Checking for updates..."
npm outdated -g hbos

echo "=== Audit Complete ==="
```

#### Quarterly Reviews

```bash
#!/bin/bash
# Quarterly comprehensive review

# 1. Dependency vulnerability scan
npm audit --audit-level=moderate

# 2. Code quality analysis
luacheck src/ --config .luacheckrc

# 3. Certificate validation
openssl s_client -connect forward.computer:443 -verify 9 < /dev/null

# 4. Network security scan
nmap -sS -O forward.computer

# 5. Log analysis
./scripts/analyze-security-logs.sh
```

### Automated Monitoring

#### Security Monitoring Script

```bash
#!/bin/bash
# Continuous security monitoring

LOGFILE="/var/log/hbos-security.log"
ALERTEMAIL="security@company.com"

while true; do
    # Monitor for suspicious activity
    if tail -n 100 ~/.hbos/logs/hbos.log | grep -q "SECURITY\|INTRUSION\|BREACH"; then
        echo "$(date): Security event detected" >> $LOGFILE
        tail -n 20 ~/.hbos/logs/hbos.log | mail -s "HBOS Security Alert" $ALERTEMAIL
    fi
    
    # Check system integrity
    if ! ./scripts/integrity-check.sh; then
        echo "$(date): Integrity check failed" >> $LOGFILE
        echo "System integrity compromised" | mail -s "HBOS Integrity Alert" $ALERTEMAIL
    fi
    
    sleep 300  # Check every 5 minutes
done
```

## 📋 Compliance Considerations

### Data Protection Regulations

#### GDPR Compliance

- **Data Minimization**: Collect only necessary data
- **Purpose Limitation**: Use data only for stated purposes  
- **Storage Limitation**: Retain data only as long as necessary
- **Accuracy**: Ensure data accuracy and update capabilities
- **Security**: Implement appropriate technical measures
- **Accountability**: Document all data processing activities

#### Implementation

```lua
-- GDPR-compliant logging
local gdpr_logger = {
    retention_days = 30,      -- Automatic deletion after 30 days
    pseudonymization = true,  -- Replace identifiers with pseudonyms
    encryption_at_rest = true,-- Encrypt log files
    access_controls = {       -- Restrict log access
        read = {"security", "admin"},
        write = {"system"},
        delete = {"admin"}
    }
}
```

### Industry Standards

#### SOC 2 Type II

- **Security**: Access controls and monitoring
- **Availability**: System uptime and reliability
- **Processing Integrity**: Complete and accurate processing
- **Confidentiality**: Protection of confidential information
- **Privacy**: Personal information protection

#### ISO 27001

- **Risk Management**: Systematic security risk assessment
- **Access Control**: User access management
- **Cryptography**: Proper cryptographic controls
- **Operations Security**: Secure operational procedures
- **Communications Security**: Network security controls

---

**This security guide provides comprehensive coverage of HBOS security features and best practices. For technical implementation details, see the [API Documentation](api.md). For operational procedures, see the [User Guide](user-guide.md).**

**Security Questions?** Contact our security team at security@hyperbeam.ar.io or report vulnerabilities via our [responsible disclosure program](https://hyperbeam.ar.io/security).