#!/bin/bash

# Development script for HBOS
# Runs the application in development mode with hot reloading

set -e

echo "Starting HBOS in development mode..."

# Check for required dependencies
if ! command -v hype &> /dev/null; then
    echo "Error: Hype runtime not found. Please install Hype first."
    exit 1
fi

# Set development environment
export HBOS_LOG_LEVEL="DEBUG"
export HBOS_DEBUG="1"

# Run in development mode with hot reloading
echo "Running with hot reload enabled..."
echo "Press Ctrl+C to stop"
echo ""

hype dev src/main.lua --watch --config hype.json