# Hyperbeam AO CLI Client

A REPL-style CLI for interacting with AO processes using Hype runtime and Lua.

## Installation

The CLI is designed to be invoked as `hbos` and built with the Hype runtime.

## Usage

### Basic Usage

```bash
# Interactive mode with process selection
hbos

# Connect directly to a specific process
hbos my-process-name
hbos 1234567890abcdef123456

# Show help
hbos --help

# Show version
hbos --version
```

### Configuration Options

```bash
# Use custom Hyperbeam node
hbos --url https://my-node.example.com

# Use custom wallet file
hbos --wallet /path/to/my-wallet.jwk

# Enable debug mode for verbose output
hbos --debug

# Set connection timeout
hbos --timeout 60

# Combine options
hbos --url https://custom.node --wallet ~/my-wallet.jwk --debug my-process
```

### Environment Variables

Configuration can also be set via environment variables:

```bash
export HBOS_URL=https://my-node.example.com
export HBOS_WALLET=/path/to/wallet.jwk
export HBOS_DEBUG=1

hbos  # Will use the environment variables
```

### Configuration Precedence

1. Command line flags (highest priority)
2. Environment variables
3. Configuration files
4. Default values (lowest priority)

## Interactive Mode

When in interactive mode, you can use these REPL commands:

### REPL Commands

- `.help` - Display help information
- `.load <file>` - Load and send Lua file content as ANS104 message
- `.pad` - Open text editor for multi-line expression input
- `.processes` - List available AO processes
- `.connect <id>` - Connect to specific process
- `.disconnect` - Disconnect from current process
- `.status` - Show current connection status
- `.exit` or `.quit` - Exit the REPL

### Lua Expression Evaluation

You can evaluate Lua expressions directly:

```lua
aos[12345678]> 2 + 2
4

aos[12345678]> require('process')._version()
"1.0.0"

aos[12345678]> print('Hello, AO!')
Hello, AO!

aos[12345678]> for i = 1, 5 do print(i) end
1
2
3
4
5
```

## Wallet Setup

The CLI requires a JWK (JSON Web Key) file for message signing. The wallet should contain an RSA or ECDSA private key in JWK format.

### Default wallet location: 
`~/hbos.json`

### Example JWK structure:
```json
{
  "kty": "RSA",
  "n": "...",
  "e": "AQAB",
  "d": "...",
  "p": "...",
  "q": "...",
  "dp": "...",
  "dq": "...",
  "qi": "..."
}
```

### Creating a wallet:
1. Generate a JWK key pair using a crypto library or online tool
2. Save the private key as JSON in the wallet file
3. Set appropriate file permissions: `chmod 600 ~/hbos.json`

## Architecture

The CLI is built with a modular architecture:

### Core Modules

- **cli.lua** - Main CLI entry point and orchestration
- **args_parser.lua** - Command line argument parsing
- **interactive.lua** - Interactive mode and REPL handling
- **help.lua** - Help system and documentation
- **version.lua** - Version information and display

### Integration Points

- **Configuration System** - Integrates with existing config management
- **HTTP Client** - For Hyperbeam node communication (TODO)
- **Wallet System** - For ANS104 message signing (TODO)
- **AO Process Manager** - For process discovery and communication (TODO)

## CLI Workflow

1. Parse command line arguments
2. Initialize configuration system
3. Set up logging based on debug mode
4. Load and validate wallet
5. Initialize HTTP client
6. Discover/connect to AO process
7. Enter interactive mode or execute direct command

## Features

### ✅ Implemented
- Command line argument parsing
- Help system with comprehensive documentation
- Version information display
- Interactive REPL command structure
- Configuration system integration
- Debug mode with timing information
- Error handling and user feedback
- Cross-platform compatibility

### 🚧 TODO (Implementation Required)
- HTTP client for Hyperbeam communication
- Wallet loading and validation
- ANS104 message creation and signing
- AO process discovery and connection
- Lua expression evaluation and response handling
- File loading (.load command)
- Multi-line editor (.pad command)
- Process type detection (hyper-aos vs hyper)

## Testing

Run the test suite to verify CLI functionality:

```bash
lua test_cli.lua
```

This tests:
- Argument parsing with various flag combinations
- Help system functionality
- Version information display
- Interactive command definitions
- Configuration integration

## Error Handling

The CLI provides comprehensive error handling:

- Clear error messages for invalid arguments
- Configuration validation with helpful guidance
- Graceful handling of missing files
- Debug mode for detailed troubleshooting
- Proper exit codes for scripting

## Debug Mode

Enable debug mode with `--debug` for:

- Verbose logging of all operations
- Performance timing information
- HTTP request/response details (when implemented)
- Message signing details (when implemented)
- Configuration summary display

## Examples

### Basic Interactive Usage
```bash
$ hbos
=== Hyperbeam AO CLI Client v1.0.0 ===
Hyperbeam Endpoint: https://forward.computer
Wallet: ~/hbos.json
Mode: Interactive process selection

=== Process Selection ===

Enter process ID or name (or .help): my-process
Process selected: my-process

=== Connected to Process: my-process ===
Type Lua expressions or .help for commands
Use .exit or Ctrl+C to quit

aos[my-proce]> print("Hello, AO!")
aos[my-proce]> .exit
Goodbye!
```

### Direct Connection
```bash
$ hbos my-aos-process
=== Hyperbeam AO CLI Client v1.0.0 ===
Hyperbeam Endpoint: https://forward.computer
Wallet: ~/hbos.json
Target Process: my-aos-process

Connecting to process: my-aos-process
Direct connection mode not yet implemented
```

### Custom Configuration
```bash
$ hbos --url https://my-node.com --wallet ~/custom-wallet.jwk --debug
=== Hyperbeam AO CLI Client v1.0.0 ===
[DEBUG] Debug logging enabled
[DEBUG] Configuration initialized:
[DEBUG]   URL: https://my-node.com
[DEBUG]   Wallet: /Users/user/custom-wallet.jwk
[DEBUG]   Timeout: 30s
...
```

## Contributing

When implementing TODO items:

1. Follow existing code patterns and conventions
2. Add comprehensive error handling
3. Include debug logging for new features
4. Update tests and documentation
5. Maintain cross-platform compatibility

## License

MIT License - See LICENSE file for details