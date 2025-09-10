# Agent Coding Guidelines

## Project Overview
Hyperbeam AO CLI Client - A REPL-style CLI for interacting with AO processes using Hype runtime and Lua.

**Reference Documents:**
- See `architecture.md` for detailed system architecture and engineering practices
- See `prd.md` for complete product requirements and technical specifications

**External Resources:**
- [Hype Runtime](https://github.com/twilson63/hype) - Core runtime for distributed applications
- [hype-plugin-ans104](https://github.com/twilson63/hype-plugin-ans104) - ANS-104 plugin for CLI functionality
- [Hyperbeam Documentation](https://hyperbeam.ar.io) - Official docs for Hyperbeam nodes

## Build/Test Commands
This is an early-stage project without established build/test infrastructure yet. Common commands will be added as the project develops.

## Code Style & Conventions

### Language & Runtime
- **Primary Language**: Lua (lightweight, embeddable scripting)
- **Runtime**: Hype with hype-plugin-ans104 plugin
- **Architecture**: Modular CLI with plugin-based extensions

### Code Organization
- `src/cli/` - CLI command definitions and handlers
- `src/hyperbeam/` - Hyperbeam node connection and communication  
- `src/ao/` - AO process management and messaging
- `src/utils/` - Shared utilities and helpers
- `src/config/` - Configuration management

### Naming Conventions
- Follow Lua community standards and conventions
- Use snake_case for variables and functions
- Use PascalCase for modules and classes

### Error Handling
- Implement robust error handling with meaningful messages
- Use structured logging for debugging and monitoring
- Include retry mechanisms for network operations with exponential backoff

### Security Best Practices
- Secure ANS104 message signing with JWK wallets
- HTTPS communication with Hyperbeam nodes
- Input validation for process IDs and Lua expressions
- Safe handling of sensitive wallet data in memory