# Product Requirements Document (PRD)

## Project Overview
**Product Name**: Hyperbeam AO CLI Client  
**Purpose**: Create a REPL-like CLI client using Hype runtime and Lua to connect and interact with AO processes over HTTP and ANS104 protocols.

## Core Vision
Build a command-line interface that provides developers with an interactive, REPL-style environment for managing and communicating with AO (Actor Oriented) processes through Hyperbeam nodes.

## Technology Stack
- **Runtime**: Hype
- **Language**: Lua
- **Protocols**: HTTP, ANS104
- **Plugin**: hype-plugin-ans104

## Requirements (To Be Gathered)

### User Experience Requirements
- [ ] Simple installation via platform-specific bash script
- [ ] CLI invocation: `hbos` (interactive mode) or `hbos {id or name}` (direct connection)
- [ ] Interactive prompt for process ID/name if not provided
- [ ] REPL-style interface for Lua expression evaluation
- [ ] Clear feedback on connection status and process type detection
- [ ] Automatic update checking with user prompt for confirmation
- [ ] Version-specific installation support

### Functional Requirements  
- [ ] Process discovery and validation (ID or name-based)
- [ ] Automatic process type detection (hyper-aos vs hyper)
- [ ] Version detection via `require('process')._version()` call
- [ ] ANS104 message creation and signing
- [ ] HTTP communication with Hyperbeam nodes
- [ ] Interactive Lua expression evaluation in REPL mode
- [ ] HTTP response parsing: extract and display `results.data` value
- [ ] Error handling: display appropriate error messages from HTTP responses
- [ ] Special REPL commands:
  - `.load <file>` - Load and send Lua file content as signed ANS104 message
  - `.pad` - Open text editor for multi-line expression input
  - `.help` - Display command help and usage information

### Technical Requirements
- [ ] Default Hyperbeam endpoint: https://forward.computer
- [ ] Environment variable support: `URL` for custom endpoint
- [ ] Command line flag support: `--url {endpoint}` for custom endpoint
- [ ] Endpoint priority: CLI flag > Environment variable > Default
- [ ] Wallet support: RSA and ECDSA key formats
- [ ] JWK file format for wallet storage
- [ ] ANS104 plugin integration for message creation and signing
- [ ] Default wallet location: `~/hbos.json`
- [ ] Environment variable support: `WALLET` for custom wallet path
- [ ] Command line flag support: `--wallet {path}` for custom wallet path
- [ ] Wallet priority: CLI flag > Environment variable > Default location
- [ ] Missing wallet handling: Display instructions for wallet creation (no auto-generation)
- [ ] Debug mode: `--debug` flag for verbose logging
- [ ] Performance tracking: Timing information for all operations in debug mode
- [ ] HTTP request/response logging in debug mode
- [ ] Message signing details logging in debug mode

### Performance Requirements
- [ ] HTTP request retry mechanism with exponential backoff
- [ ] Retry intervals: 2, 4, 8, 16, 32, 64 seconds
- [ ] Maximum retry attempts: 6
- [ ] Clear timeout and failure feedback to user

### Security Requirements
- [ ] Secure ANS104 message signing with JWK wallets
- [ ] HTTPS communication with Hyperbeam nodes
- [ ] Wallet file security (appropriate file permissions)
- [ ] Input validation for process IDs and Lua expressions
- [ ] Safe handling of sensitive wallet data in memory

---
*This document will be updated as requirements are gathered through Q&A sessions.*