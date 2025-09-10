#!/bin/bash

# Test Watch Script for HBOS
# Automatically runs tests when source files change

WATCH_DIRS="src/ tests/"
TEST_COMMAND="lua tests/runner_comprehensive.lua --type unit"

echo "🔍 Watching for changes in: $WATCH_DIRS"
echo "📋 Test command: $TEST_COMMAND"
echo ""

# Function to run tests
run_tests() {
    echo "🔄 Running tests..."
    echo "===================="
    $TEST_COMMAND
    echo ""
    echo "⏱️  $(date '+%H:%M:%S') - Waiting for changes..."
}

# Initial test run
run_tests

# Watch for changes (using fswatch if available, otherwise fall back to basic polling)
if command -v fswatch >/dev/null 2>&1; then
    echo "Using fswatch for file monitoring"
    fswatch -o $WATCH_DIRS | while read; do
        run_tests
    done
elif command -v inotifywait >/dev/null 2>&1; then
    echo "Using inotifywait for file monitoring"
    while true; do
        inotifywait -r -e modify,create,delete $WATCH_DIRS >/dev/null 2>&1
        run_tests
        sleep 1  # Prevent rapid successive runs
    done
else
    echo "⚠️  No file watcher found. Install fswatch or inotify-tools for automatic testing."
    echo "    Falling back to manual polling..."
    
    # Simple polling fallback
    while true; do
        sleep 5
        echo "💭 Run tests manually with: $TEST_COMMAND"
    done
fi