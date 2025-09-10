# User Guide

Complete guide to using HBOS (Hyperbeam AO CLI Client) for interacting with AO processes.

## 📖 Table of Contents

- [Getting Started](#getting-started)
- [Interactive Mode](#interactive-mode)
- [REPL Commands](#repl-commands)
- [Direct Connection Mode](#direct-connection-mode)
- [Lua Expression Evaluation](#lua-expression-evaluation)
- [File Operations](#file-operations)
- [Process Management](#process-management)
- [Configuration](#configuration)
- [Troubleshooting](#troubleshooting)
- [Tips and Best Practices](#tips-and-best-practices)

## 🚀 Getting Started

### First Launch

After installation and wallet setup, launch HBOS:

```bash
hbos
```

You'll see the welcome screen:

```
=== Hyperbeam AO CLI Client v0.1.0 ===
Hyperbeam Endpoint: https://forward.computer
Wallet: ~/hbos.json
Mode: Interactive process selection

=== Process Selection ===

Enter process ID or name (or .help): 
```

### Basic Workflow

1. **Launch HBOS** - Start in interactive or direct mode
2. **Connect to Process** - Select or specify AO process
3. **Evaluate Expressions** - Execute Lua code on the process
4. **Manage Session** - Use REPL commands for advanced operations
5. **Exit Cleanly** - Use `.exit` or Ctrl+C to quit

## 🎮 Interactive Mode

Interactive mode provides a rich environment for process discovery and management.

### Starting Interactive Mode

```bash
# Start without arguments
hbos

# With custom configuration
hbos --url https://my-node.com --debug
```

### Process Selection

When you start interactive mode, you'll be prompted to select a process:

```
Enter process ID or name (or .help): my-process-name
```

**Options:**
- **Process ID**: Full process identifier (long string)
- **Process Name**: Human-readable name if available
- **Partial Match**: HBOS will search for partial matches
- **.help**: Show available commands

### Interactive Session Flow

```
=== Process Selection ===
Enter process ID or name (or .help): my-aos-process

🔍 Discovering process: my-aos-process
✓ Process found: my-aos-process (hyper-aos)
🔌 Connecting to Hyperbeam node...
✓ Connected to https://forward.computer
🔍 Detecting process type...
✓ Detected hyper-aos v1.0.0

=== Connected to Process: my-aos-process ===
Type Lua expressions or .help for commands
Use .exit or Ctrl+C to quit

aos[my-aos-p]> print("Hello, AO!")
Hello, AO!

aos[my-aos-p]> .status
Status: Connected to my-aos-process
Type: hyper-aos v1.0.0
Endpoint: https://forward.computer

aos[my-aos-p]> .exit
Goodbye!
```

## 🔧 REPL Commands

HBOS provides a rich set of REPL commands for process and session management.

### Process Management Commands

#### `.connect <process>`
Connect to an AO process.

```
aos[]> .connect my-process-id
🔍 Discovering process: my-process-id
✓ Connected to my-process-id
```

#### `.disconnect`
Disconnect from current process.

```
aos[my-proce]> .disconnect
✓ Disconnected from my-process-id
aos[]> 
```

#### `.processes`
List available AO processes.

```
aos[]> .processes
Available AO processes:
  • my-process-1 (hyper-aos v1.0.0)
  • my-process-2 (hyper v0.9.0)  
  • test-process (hyper-aos v1.1.0)
```

#### `.status`
Show current connection status and process information.

```
aos[my-proce]> .status
Status: Connected
Process: my-process-id
Type: hyper-aos v1.0.0
Endpoint: https://forward.computer
Wallet: ~/hbos.json
```

### Code Execution Commands

#### `.eval <expression>`
Evaluate a Lua expression (same as direct input).

```
aos[my-proce]> .eval 2 + 2
4

aos[my-proce]> .eval require('process')._version()
"1.0.0"
```

#### `.load <file>`
Load and execute a Lua file as an ANS-104 message.

```
aos[my-proce]> .load script.lua
📁 Loading file: script.lua
📝 Creating ANS-104 message...
🔐 Signing message...
📤 Sending to process...
✓ Message sent successfully

-- Output from script.lua execution --
Script loaded and executed!
```

#### `.pad`
Open a multi-line text editor for complex expressions.

```
aos[my-proce]> .pad
Opening text editor for multi-line input...
-- Enter your Lua code, save and close to execute --

for i = 1, 5 do
    print("Line " .. i)
end

-- Save and close editor --
✓ Multi-line expression executed:
Line 1
Line 2
Line 3
Line 4
Line 5
```

### Configuration Commands

#### `.config`
Show current configuration settings.

```
aos[my-proce]> .config
Current Configuration:
  URL: https://forward.computer
  Wallet: ~/hbos.json
  Timeout: 30s
  Max Retries: 6
  Debug: disabled
```

#### `.debug [on|off]`
Toggle debug mode on/off.

```
aos[my-proce]> .debug on
✓ Debug mode enabled

aos[my-proce]> .debug off
✓ Debug mode disabled
```

### Utility Commands

#### `.help`
Show command help and usage information.

```
aos[my-proce]> .help

HBOS REPL Commands:

Process Management:
  .connect <id>     Connect to AO process
  .disconnect       Disconnect from current process
  .processes        List available processes
  .status           Show connection status

Code Execution:
  .eval <expr>      Evaluate Lua expression
  .load <file>      Load and execute Lua file
  .pad              Multi-line editor

Configuration:
  .config           Show configuration
  .debug [on|off]   Toggle debug mode

Utilities:
  .help             Show this help
  .history          Show command history
  .clear            Clear screen
  .exit             Exit REPL

Or enter Lua expressions directly:
  print("Hello!")   Execute Lua code
  2 + 2            Evaluate expressions
```

#### `.history`
Show recent command history.

```
aos[my-proce]> .history
Recent commands:
  1. print("Hello, AO!")
  2. require('process')._version()
  3. .status
  4. .config
  5. .help
```

#### `.clear`
Clear the terminal screen.

```
aos[my-proce]> .clear
[Screen cleared]
```

#### `.exit` / `.quit`
Exit the REPL session.

```
aos[my-proce]> .exit
Disconnecting...
Goodbye!
```

## 🎯 Direct Connection Mode

Direct connection mode connects immediately to a specified process.

### Starting Direct Mode

```bash
# Connect to specific process
hbos my-process-id

# With configuration options
hbos --debug --timeout 60 my-process-id
```

### Direct Mode Session

```
=== Hyperbeam AO CLI Client v0.1.0 ===
Hyperbeam Endpoint: https://forward.computer
Wallet: ~/hbos.json
Target Process: my-process-id

Connecting to process: my-process-id
✓ Detected hyper-aos v1.0.0
✓ Connected to my-process-id

==================================================
Direct Connection Mode - Ready!
Use .exit to quit or .help for commands
==================================================

aos[my-proce]> print("Direct mode works!")
Direct mode works!
```

### Direct Mode Features

- **Immediate Connection** - No process selection step
- **Same REPL Commands** - All commands available
- **Auto-retry** - Automatic reconnection on failure
- **Session Persistence** - Maintains connection state

## 💻 Lua Expression Evaluation

HBOS evaluates Lua expressions directly on connected AO processes.

### Basic Expressions

```lua
aos[my-proce]> 2 + 2
4

aos[my-proce]> "Hello, " .. "AO!"
Hello, AO!

aos[my-proce]> math.pi
3.1415926535898
```

### Variables and Functions

```lua
aos[my-proce]> x = 42
aos[my-proce]> y = x * 2
aos[my-proce]> print(x, y)
42    84

aos[my-proce]> function greet(name)
  return "Hello, " .. name .. "!"
end
aos[my-proce]> greet("AO")
Hello, AO!
```

### Process Introspection

```lua
aos[my-proce]> require('process')._version()
"1.0.0"

aos[my-proce]> Owner
"1234567890abcdef..."

aos[my-proce]> Name
"my-process-name"

aos[my-proce]> Handlers
{...handler definitions...}
```

### Control Structures

```lua
aos[my-proce]> for i = 1, 3 do print("Count:", i) end
Count: 1
Count: 2 
Count: 3

aos[my-proce]> if math.random() > 0.5 then print("Lucky!") else print("Try again") end
Lucky!
```

### Table Operations

```lua
aos[my-proce]> data = {name = "Alice", age = 30}
aos[my-proce]> data.name
Alice

aos[my-proce]> for k, v in pairs(data) do print(k, v) end
name    Alice
age     30
```

### Error Handling

```lua
aos[my-proce]> invalid_function()
✗ Error: attempt to call a nil value (global 'invalid_function')

aos[my-proce]> pcall(function() error("test") end)
false   test
```

### JSON and Data Handling

```lua
aos[my-proce]> json = require('json')
aos[my-proce]> json.encode({hello = "world"})
{"hello":"world"}

aos[my-proce]> json.decode('{"foo":"bar"}')
{foo = "bar"}
```

## 📁 File Operations

HBOS supports loading and executing Lua files on AO processes.

### File Loading with `.load`

Create a Lua file:

```lua
-- script.lua
print("Executing script.lua")

local function fibonacci(n)
    if n <= 1 then return n end
    return fibonacci(n-1) + fibonacci(n-2)
end

for i = 1, 10 do
    print("fib(" .. i .. ") =", fibonacci(i))
end

return "Script completed successfully"
```

Load and execute:

```
aos[my-proce]> .load script.lua
📁 Loading file: script.lua
📝 Creating ANS-104 message...
🔐 Signing with RSA key...
📤 Sending to process...
✓ Message sent successfully

Executing script.lua
fib(1) = 1
fib(2) = 1
fib(3) = 2
fib(4) = 3
fib(5) = 5
fib(6) = 8
fib(7) = 13
fib(8) = 21
fib(9) = 34
fib(10) = 55
Script completed successfully
```

### Multi-line Editor with `.pad`

```
aos[my-proce]> .pad
```

Opens your default text editor with a temporary file. Write your code:

```lua
-- Temporary editor content
local users = {}

function add_user(name, email)
    table.insert(users, {name = name, email = email})
    print("Added user:", name)
end

function list_users()
    print("Users:")
    for i, user in ipairs(users) do
        print(i .. ".", user.name, "(" .. user.email .. ")")
    end
end

add_user("Alice", "alice@example.com")
add_user("Bob", "bob@example.com")
list_users()
```

Save and close the editor to execute:

```
✓ Multi-line expression executed:
Added user: Alice
Added user: Bob
Users:
1. Alice (alice@example.com)
2. Bob (bob@example.com)
```

### File Path Resolution

HBOS supports various path formats:

```
# Absolute paths
aos[my-proce]> .load /home/user/scripts/init.lua

# Relative paths (from current directory)
aos[my-proce]> .load ./scripts/utils.lua
aos[my-proce]> .load ../common/helpers.lua

# Home directory expansion  
aos[my-proce]> .load ~/ao-scripts/main.lua
```

## 🔍 Process Management

HBOS provides comprehensive process discovery and management features.

### Process Discovery

```
aos[]> .processes
🔍 Discovering AO processes...

Available processes:
┌────────────────────────────────────────┬──────────────┬───────────┬────────────┐
│ Process ID                             │ Name         │ Type      │ Version    │
├────────────────────────────────────────┼──────────────┼───────────┼────────────┤
│ 1234567890abcdef1234567890abcdef123456 │ my-process   │ hyper-aos │ 1.0.0      │
│ abcdef1234567890abcdef1234567890123456 │ test-process │ hyper     │ 0.9.0      │
│ 567890abcdef1234567890abcdef1234567890 │ prod-process │ hyper-aos │ 1.1.0      │
└────────────────────────────────────────┴──────────────┴───────────┴────────────┘

Use .connect <id> or .connect <name> to connect
```

### Process Types

HBOS automatically detects different AO process types:

#### hyper-aos
Advanced AO processes with full AO protocol support:
- Full Lua environment
- Message handling
- State management
- Handler registration

#### hyper  
Basic processes with limited functionality:
- Basic Lua evaluation
- Simple message passing
- Limited state

### Connection Management

#### Auto-reconnection
HBOS automatically handles connection failures:

```
aos[my-proce]> print("Hello")
⚠️ Connection lost, attempting reconnection...
🔄 Reconnecting... (attempt 1/6)
✓ Reconnected successfully
Hello
```

#### Connection Pooling
HBOS maintains efficient connections:
- Reuses HTTP connections
- Manages connection timeouts
- Handles concurrent requests

#### Health Checking
Periodic health checks ensure connection stability:

```
aos[my-proce]> .status
Status: Connected ✓
Health: Good (last check: 2s ago)
Latency: 45ms
Messages sent: 23
```

## ⚙️ Configuration

### Runtime Configuration

Change settings during a session:

```
aos[my-proce]> .config timeout 60
✓ Timeout set to 60 seconds

aos[my-proce]> .config debug on
✓ Debug mode enabled
```

### Environment Variables in Session

```
aos[my-proce]> .config show
Current Configuration:
  URL: https://forward.computer (default)
  Wallet: ~/hbos.json (env: HBOS_WALLET)  
  Timeout: 30s (default)
  Debug: off (default)
  
Priority: CLI flags > Environment > Config files > Defaults
```

### Session Persistence

HBOS saves session state:

```bash
# Session history
~/.hbos/history

# Connection cache
~/.hbos/cache/connections.json

# Configuration overrides
~/.hbos/session.toml
```

## 🐛 Troubleshooting

### Common Issues and Solutions

#### Connection Problems

**Issue**: Process connection fails
```
✗ Connection failed: timeout after 30s
```

**Solutions**:
```bash
# Increase timeout
aos[]> .config timeout 60

# Use debug mode for details
hbos --debug

# Check network connectivity
curl -I https://forward.computer
```

**Issue**: Process not found
```
✗ Process not found: my-process
```

**Solutions**:
```bash
# List available processes
aos[]> .processes

# Try full process ID instead of name
aos[]> .connect 1234567890abcdef...

# Check spelling and case sensitivity
```

#### Wallet Issues

**Issue**: Wallet loading fails
```
✗ Wallet file not found: ~/hbos.json
```

**Solutions**:
```bash
# Check wallet exists
ls -la ~/hbos.json

# Use custom wallet path
hbos --wallet /path/to/wallet.jwk

# Create new wallet (see setup guide)
```

**Issue**: Invalid wallet format
```
✗ Invalid JWK format: missing required field 'd'
```

**Solutions**:
```bash
# Validate JSON structure
python -m json.tool ~/hbos.json

# Check required fields are present
# Regenerate wallet if corrupted
```

#### Expression Evaluation Issues

**Issue**: Lua syntax errors
```
aos[my-proce]> if true print("hello") end
✗ Error: syntax error near 'print'
```

**Solutions**:
```lua
# Use correct Lua syntax
aos[my-proce]> if true then print("hello") end

# Use .pad for complex multi-line code
aos[my-proce]> .pad
```

**Issue**: Process-specific errors
```
aos[my-proce]> Handlers.add("test", function(msg) ... end)
✗ Error: attempt to index a nil value (global 'Handlers')
```

**Solutions**:
```lua
# Check process type supports feature
aos[my-proce]> .status
# Type: hyper (basic) - Handlers not supported

# Connect to hyper-aos process for full features
aos[]> .connect my-aos-process
```

### Debug Mode

Enable debug mode for detailed troubleshooting:

```bash
hbos --debug
```

Debug output includes:
- HTTP request/response details
- Message signing information
- Connection timing
- Error stack traces

```
[DEBUG] Loading wallet from ~/hbos.json
[DEBUG] Wallet loaded: RSA 4096-bit key
[DEBUG] Connecting to https://forward.computer
[DEBUG] HTTP POST /ao/process/connect
[DEBUG] Request: {"process_id": "123...", "timestamp": 1694...}
[DEBUG] Response: 200 OK (156ms)
[DEBUG] Process type detected: hyper-aos v1.0.0
[DEBUG] Connection established successfully
```

### Performance Issues

**Slow response times:**
```bash
# Check network latency
ping forward.computer

# Use closer Hyperbeam node
hbos --url https://closer-node.com

# Enable connection pooling (automatic)
```

**Memory usage:**
```bash
# Monitor memory in debug mode
hbos --debug
# Shows memory cleanup operations

# Force garbage collection
aos[my-proce]> collectgarbage()
```

### Getting Help

1. **Use built-in help**:
   ```
   aos[]> .help
   hbos --help
   ```

2. **Check documentation**:
   - [API Documentation](api.md)
   - [Setup Guide](setup-guide.md)
   - [Developer Guide](developer-guide.md)

3. **Community support**:
   - [GitHub Issues](https://github.com/hyperbeam/hbos/issues)
   - [Discussions](https://github.com/hyperbeam/hbos/discussions)
   - [Discord Community](https://discord.gg/hyperbeam)

## 💡 Tips and Best Practices

### Efficient Usage

1. **Use tab completion** (when available):
   ```
   aos[my-proce]> .con<TAB>
   .connect  .config
   ```

2. **History navigation**:
   ```
   # Use Up/Down arrows to navigate command history
   # Use Ctrl+R for reverse search
   ```

3. **Batch operations**:
   ```lua
   -- Instead of multiple single commands
   aos[my-proce]> .load batch_operations.lua
   ```

4. **Process bookmarks**:
   ```bash
   # Save frequently used processes
   export MY_AOS_PROCESS="1234567890abcdef..."
   hbos $MY_AOS_PROCESS
   ```

### Security Best Practices

1. **Wallet security**:
   ```bash
   # Always use proper permissions
   chmod 600 ~/hbos.json
   
   # Regular backups
   cp ~/hbos.json ~/.hbos/backups/$(date +%Y%m%d).json
   ```

2. **Connection security**:
   ```bash
   # Use HTTPS endpoints only
   hbos --url https://trusted-node.com
   
   # Verify endpoint certificates
   openssl s_client -connect trusted-node.com:443
   ```

3. **Code validation**:
   ```lua
   -- Validate inputs before execution
   aos[my-proce]> if type(input) == "string" then process(input) end
   ```

### Performance Optimization

1. **Connection reuse**:
   ```bash
   # Stay connected to processes you use frequently
   # HBOS automatically reuses connections
   ```

2. **Efficient expressions**:
   ```lua
   -- Use local variables for repeated operations
   aos[my-proce]> local data = require('mymodule').data
   aos[my-proce]> for i = 1, 1000 do process(data[i]) end
   ```

3. **Batch file operations**:
   ```lua
   -- Combine multiple operations in one file
   aos[my-proce]> .load batch_script.lua
   ```

### Development Workflow

1. **Iterative development**:
   ```
   # Edit file -> .load -> test -> repeat
   aos[my-proce]> .load dev_script.lua
   ```

2. **Testing approach**:
   ```lua
   -- Use dedicated test process
   aos[]> .connect test-process-id
   aos[test-proc]> .load test_suite.lua
   ```

3. **Version management**:
   ```lua
   -- Track script versions
   aos[my-proce]> SCRIPT_VERSION = "1.2.0"
   aos[my-proce]> print("Loaded version:", SCRIPT_VERSION)
   ```

---

**Next Steps**: After mastering the basics, explore the [API Documentation](api.md) for programmatic usage and the [Developer Guide](developer-guide.md) for contributing to HBOS development.