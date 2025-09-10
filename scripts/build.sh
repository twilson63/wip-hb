#!/bin/bash

# Build script for HBOS
# Builds the CLI application using Hype runtime

set -e

echo "Building HBOS..."

# Check for required dependencies
if ! command -v hype &> /dev/null; then
    echo "Error: Hype runtime not found. Please install Hype first."
    exit 1
fi

# Create build directory
mkdir -p dist

# Build with Hype
echo "Running Hype build..."
hype build --config hype.json --output dist/hbos

# Make executable
chmod +x dist/hbos

echo "Build completed successfully!"
echo "Output: dist/hbos"

# Show build info
echo ""
echo "Build Information:"
echo "=================="
echo "Input: src/main.lua"
echo "Output: dist/hbos"
echo "Runtime: Hype $(hype --version 2>/dev/null || echo 'unknown')"
echo "Plugins: hype-plugin-ans104"

# Run basic validation
echo ""
echo "Validating build..."
if ./dist/hbos version &> /dev/null; then
    echo "✓ Build validation passed"
else
    echo "✗ Build validation failed"
    exit 1
fi