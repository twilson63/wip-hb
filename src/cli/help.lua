-- help.lua
-- Help system and documentation for Hyperbeam AO CLI Client
--
-- This module provides comprehensive help information, usage examples,
-- and documentation for CLI flags, commands, and interactive features.

local config = require('config.defaults')

local help = {}

-- Main usage information
local usage_text = [[
Usage: hbos [OPTIONS] [PROCESS_ID_OR_NAME]

Hyperbeam AO CLI Client - Interactive REPL for AO process communication

Examples:
  hbos                           # Interactive mode with process selection
  hbos my-process               # Connect directly to named process
  hbos 1234567890abcdef         # Connect directly to process by ID
  hbos --url https://custom.node # Use custom Hyperbeam node
  hbos --wallet ~/my-wallet.jwk  # Use custom wallet file
  hbos --debug                   # Enable verbose debug output
]]

-- Detailed description
local description_text = [[
The Hyperbeam AO CLI Client provides a REPL-style interface for interacting
with AO (Actor Oriented) processes through Hyperbeam nodes. It supports both
interactive process selection and direct connection modes.

Key Features:
• Interactive Lua expression evaluation
• ANS104 message creation and signing  
• HTTP communication with Hyperbeam nodes
• Automatic process type detection
• Multi-line expression editor
• File loading and execution
• Comprehensive error handling
• Debug mode with performance timing
]]

-- Configuration precedence explanation
local config_precedence_text = [[
Configuration Precedence (highest to lowest):
1. Command line flags (--url, --wallet, --debug)
2. Environment variables (HBOS_URL, HBOS_WALLET)
3. Default values

Environment Variables:
  HBOS_URL      Hyperbeam node endpoint URL
  HBOS_WALLET   Path to wallet file containing JWK
  HBOS_DEBUG    Enable debug mode (any non-empty value)
]]

-- REPL commands documentation
local repl_help_text = [[
REPL Commands:
  .help          Display this help information
  .load <file>   Load and send Lua file content as ANS104 message
  .pad           Open text editor for multi-line expression input
  .processes     List available AO processes  
  .connect <id>  Connect to specific process
  .disconnect    Disconnect from current process
  .status        Show current connection status
  .exit, .quit   Exit the REPL

Lua Expression Examples:
  > 2 + 2
  > require('process')._version()
  > print('Hello, AO!')
  > for i = 1, 5 do print(i) end
]]

-- Wallet setup instructions
local wallet_help_text = [[
Wallet Setup:
The CLI requires a JWK (JSON Web Key) file for message signing. The wallet
should contain an RSA or ECDSA private key in JWK format.

Default wallet location: ~/hbos.json

Example JWK structure:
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

To generate a wallet:
1. Use an online JWK generator or crypto library
2. Save the private key as JSON in the wallet file
3. Set appropriate file permissions: chmod 600 ~/hbos.json
]]

-- Troubleshooting guide
local troubleshooting_text = [[
Troubleshooting:

Connection Issues:
• Verify Hyperbeam node URL is correct and accessible
• Check network connectivity and firewall settings
• Try using --debug flag for detailed connection logs

Wallet Issues:
• Ensure wallet file exists and is readable
• Verify JWK format is valid JSON
• Check file permissions (should be 600 or 644)

Process Issues:
• Verify process ID/name is correct
• Ensure process is deployed and running
• Check process type (hyper-aos vs hyper)

Performance Issues:
• Use --debug to see timing information
• Check network latency to Hyperbeam node
• Monitor resource usage during large operations
]]

-- Generate formatted flag help
local function format_flag_help()
    return [[Options:
  -u, --url URL           Hyperbeam node endpoint URL
  -w, --wallet PATH       Path to wallet file containing JWK
  -d, --debug             Enable debug mode for verbose output
  -t, --timeout SECONDS   Connection timeout in seconds
  -c, --config PATH       Path to configuration file
      --max-retries N     Maximum number of retry attempts
      --retry-delay N     Delay between retries in seconds
      --buffer-size N     Message buffer size in bytes
  -h, --help              Show this help message
  -v, --version           Show version information]]
end

-- Show basic usage information
function help.show_usage()
    print(usage_text)
    print(format_flag_help())
end

-- Show comprehensive help information
function help.show_help()
    print(usage_text)
    print(format_flag_help())
    print()
    print(description_text)
    print()
    print(config_precedence_text)
    print()
    print(repl_help_text)
    print()
    print(wallet_help_text)
    print()
    print(troubleshooting_text)
end

-- Show REPL-specific help
function help.show_repl_help()
    print(repl_help_text)
end

-- Show wallet setup help
function help.show_wallet_help()
    print(wallet_help_text)
end

-- Show configuration help
function help.show_config_help()
    print(config_precedence_text)
    print()
    print("Current defaults:")
    print(string.format("  URL: %s", config.url))
    print(string.format("  Wallet: %s", config.wallet))
    print(string.format("  Debug: %s", tostring(config.debug)))
    print(string.format("  Timeout: %d seconds", config.timeout))
end

-- Show troubleshooting information
function help.show_troubleshooting()
    print(troubleshooting_text)
end

-- Generate help for specific topic
function help.show_topic_help(topic)
    local topics = {
        usage = help.show_usage,
        repl = help.show_repl_help,
        wallet = help.show_wallet_help,
        config = help.show_config_help,
        troubleshooting = help.show_troubleshooting
    }
    
    local handler = topics[topic]
    if handler then
        handler()
    else
        print("Unknown help topic: " .. topic)
        print()
        print("Available topics:")
        for topic_name, _ in pairs(topics) do
            print("  " .. topic_name)
        end
    end
end

-- Get list of available help topics
function help.get_topics()
    return {
        "usage",
        "repl", 
        "wallet",
        "config",
        "troubleshooting"
    }
end

-- Format help text for specific flag
function help.get_flag_help(flag_name)
    local help_text = config.help and config.help[flag_name]
    if help_text then
        return help_text
    end
    return "No help available for " .. flag_name
end

-- Show examples for common use cases
function help.show_examples()
    print("Common Usage Examples:")
    print()
    print("1. Basic interactive mode:")
    print("   $ hbos")
    print()
    print("2. Connect to specific process:")
    print("   $ hbos my-aos-process")
    print("   $ hbos 1234567890abcdef123456")
    print()
    print("3. Use custom Hyperbeam node:")
    print("   $ hbos --url https://my-node.example.com")
    print()
    print("4. Use custom wallet:")
    print("   $ hbos --wallet /path/to/my-wallet.jwk")
    print()
    print("5. Enable debug mode:")
    print("   $ hbos --debug my-process")
    print()
    print("6. Environment variable configuration:")
    print("   $ export HBOS_URL=https://my-node.example.com")
    print("   $ export HBOS_WALLET=/path/to/wallet.jwk")
    print("   $ hbos")
    print()
    print("7. REPL commands:")
    print("   aos[12345678]> .load my-script.lua")
    print("   aos[12345678]> require('process')._version()")
    print("   aos[12345678]> .status")
    print("   aos[12345678]> .exit")
end

-- Show quick reference card
function help.show_quick_reference()
    print("Quick Reference:")
    print()
    print("CLI Usage:")
    print("  hbos [--url URL] [--wallet PATH] [--debug] [PROCESS]")
    print()
    print("Key Flags:")
    print("  --help, -h     Show help")
    print("  --version, -v  Show version")
    print("  --debug        Enable debug mode")
    print()
    print("REPL Commands:")
    print("  .help          Show help")
    print("  .load <file>   Load Lua file")
    print("  .pad           Multi-line editor")
    print("  .exit          Quit")
    print()
    print("Environment:")
    print("  HBOS_URL       Node endpoint")
    print("  HBOS_WALLET    Wallet file path")
end

return help