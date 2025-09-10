#!/bin/bash

# HBOS Performance Benchmark Script
# Tests CLI performance and generates reports

set -e

# Configuration
PROJECT_NAME="hbos"
BINARY="${HBOS_BINARY:-./dist/$PROJECT_NAME}"
RESULTS_DIR="benchmark-results"
ITERATIONS=10
WARMUP_ITERATIONS=3

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[BENCHMARK]${NC} $1"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

# Check if binary exists
check_binary() {
    if [ ! -f "$BINARY" ]; then
        error "Binary not found: $BINARY"
    fi
    
    if [ ! -x "$BINARY" ]; then
        error "Binary is not executable: $BINARY"
    fi
    
    log "Using binary: $BINARY"
}

# Setup benchmark environment
setup_benchmark() {
    log "Setting up benchmark environment..."
    
    # Create results directory
    mkdir -p "$RESULTS_DIR"
    
    # Create temporary test files
    mkdir -p "$RESULTS_DIR/temp"
    
    # Generate test data
    echo '{"test": "data", "value": 42}' > "$RESULTS_DIR/temp/test.json"
    echo "Test wallet content" > "$RESULTS_DIR/temp/wallet.json"
    
    success "Benchmark environment ready"
}

# Cleanup benchmark environment
cleanup_benchmark() {
    log "Cleaning up benchmark environment..."
    rm -rf "$RESULTS_DIR/temp"
}

# Run command multiple times and measure performance
benchmark_command() {
    local test_name="$1"
    local command="$2"
    local description="$3"
    
    log "Running benchmark: $test_name"
    
    local results_file="$RESULTS_DIR/${test_name}.results"
    local times_file="$RESULTS_DIR/${test_name}.times"
    
    # Clear previous results
    > "$results_file"
    > "$times_file"
    
    echo "# $test_name Benchmark Results" >> "$results_file"
    echo "Description: $description" >> "$results_file"
    echo "Command: $command" >> "$results_file"
    echo "Iterations: $ITERATIONS" >> "$results_file"
    echo "Date: $(date)" >> "$results_file"
    echo "" >> "$results_file"
    
    # Warmup runs
    log "Warming up ($WARMUP_ITERATIONS iterations)..."
    for i in $(seq 1 $WARMUP_ITERATIONS); do
        eval "$command" >/dev/null 2>&1 || true
    done
    
    # Actual benchmark runs
    local total_time=0
    local min_time=999999
    local max_time=0
    local successful_runs=0
    
    for i in $(seq 1 $ITERATIONS); do
        local start_time=$(date +%s.%N)
        
        if eval "$command" >/dev/null 2>&1; then
            local end_time=$(date +%s.%N)
            local duration=$(echo "$end_time - $start_time" | bc)
            
            echo "$duration" >> "$times_file"
            total_time=$(echo "$total_time + $duration" | bc)
            successful_runs=$((successful_runs + 1))
            
            # Update min/max
            if (( $(echo "$duration < $min_time" | bc -l) )); then
                min_time=$duration
            fi
            if (( $(echo "$duration > $max_time" | bc -l) )); then
                max_time=$duration
            fi
            
            printf "."
        else
            printf "x"
        fi
    done
    echo ""
    
    if [ $successful_runs -eq 0 ]; then
        warning "All benchmark runs failed for $test_name"
        echo "Status: FAILED - All runs failed" >> "$results_file"
        return 1
    fi
    
    # Calculate statistics
    local avg_time=$(echo "scale=4; $total_time / $successful_runs" | bc)
    local success_rate=$(echo "scale=2; $successful_runs * 100 / $ITERATIONS" | bc)
    
    # Calculate median and standard deviation
    local median=$(sort -n "$times_file" | awk '{a[i++]=$1} END {print (i%2==1) ? a[int(i/2)] : (a[i/2-1]+a[i/2])/2}')
    
    # Results summary
    echo "Statistics:" >> "$results_file"
    echo "  Successful runs: $successful_runs/$ITERATIONS ($success_rate%)" >> "$results_file"
    echo "  Average time: ${avg_time}s" >> "$results_file"
    echo "  Median time: ${median}s" >> "$results_file"
    echo "  Min time: ${min_time}s" >> "$results_file"
    echo "  Max time: ${max_time}s" >> "$results_file"
    
    # Performance rating
    local rating="UNKNOWN"
    if (( $(echo "$avg_time < 0.1" | bc -l) )); then
        rating="EXCELLENT"
    elif (( $(echo "$avg_time < 0.5" | bc -l) )); then
        rating="GOOD"
    elif (( $(echo "$avg_time < 1.0" | bc -l) )); then
        rating="ACCEPTABLE"
    elif (( $(echo "$avg_time < 2.0" | bc -l) )); then
        rating="SLOW"
    else
        rating="VERY SLOW"
    fi
    
    echo "  Performance rating: $rating" >> "$results_file"
    echo "" >> "$results_file"
    
    success "$test_name completed (avg: ${avg_time}s, rating: $rating)"
}

# Basic CLI benchmarks
benchmark_basic_commands() {
    log "Running basic command benchmarks..."
    
    benchmark_command "version" "$BINARY version" "Version command performance"
    benchmark_command "help" "$BINARY --help" "Help command performance"
    benchmark_command "invalid_command" "$BINARY invalid-command 2>/dev/null || true" "Error handling performance"
}

# Startup performance
benchmark_startup() {
    log "Running startup benchmarks..."
    
    benchmark_command "startup_time" "$BINARY version" "CLI startup time"
    benchmark_command "cold_start" "sleep 1 && $BINARY version" "Cold start performance"
}

# Configuration benchmarks
benchmark_config() {
    log "Running configuration benchmarks..."
    
    local config_file="$RESULTS_DIR/temp/test-config.toml"
    cat > "$config_file" << 'EOF'
[general]
log_level = "info"

[hyperbeam]
default_node = "https://hyperbeam.ar.io"

[ao]
default_process_timeout = 60
EOF
    
    benchmark_command "config_load" "$BINARY --config $config_file version" "Configuration loading performance"
}

# Memory usage benchmark
benchmark_memory() {
    log "Running memory usage benchmark..."
    
    local memory_file="$RESULTS_DIR/memory_usage.results"
    
    echo "# Memory Usage Benchmark" > "$memory_file"
    echo "Date: $(date)" >> "$memory_file"
    echo "" >> "$memory_file"
    
    # Measure memory usage during different operations
    local operations=(
        "version:$BINARY version"
        "help:$BINARY --help"
    )
    
    for operation in "${operations[@]}"; do
        local name=$(echo "$operation" | cut -d: -f1)
        local command=$(echo "$operation" | cut -d: -f2-)
        
        log "Measuring memory usage for: $name"
        
        # Run command in background and measure memory
        $command &
        local pid=$!
        
        # Wait a moment for the process to start
        sleep 0.1
        
        # Get memory usage (if ps supports it)
        local memory_kb=$(ps -o rss= -p $pid 2>/dev/null || echo "N/A")
        
        wait $pid 2>/dev/null || true
        
        if [ "$memory_kb" != "N/A" ]; then
            local memory_mb=$(echo "scale=2; $memory_kb / 1024" | bc)
            echo "$name: ${memory_mb}MB (${memory_kb}KB)" >> "$memory_file"
        else
            echo "$name: N/A (measurement not supported)" >> "$memory_file"
        fi
    done
    
    success "Memory usage benchmark completed"
}

# Binary size analysis
analyze_binary_size() {
    log "Analyzing binary size..."
    
    local size_file="$RESULTS_DIR/binary_size.results"
    
    echo "# Binary Size Analysis" > "$size_file"
    echo "Date: $(date)" >> "$size_file"
    echo "Binary: $BINARY" >> "$size_file"
    echo "" >> "$size_file"
    
    # File size
    local size_bytes=$(stat -f%z "$BINARY" 2>/dev/null || stat -c%s "$BINARY" 2>/dev/null || echo "0")
    local size_kb=$(echo "scale=2; $size_bytes / 1024" | bc)
    local size_mb=$(echo "scale=2; $size_bytes / 1024 / 1024" | bc)
    
    echo "Size: ${size_mb}MB (${size_kb}KB, ${size_bytes} bytes)" >> "$size_file"
    
    # File type
    if command -v file >/dev/null; then
        local file_type=$(file "$BINARY")
        echo "Type: $file_type" >> "$size_file"
    fi
    
    # Dependencies (if ldd is available)
    if command -v ldd >/dev/null && ldd "$BINARY" >/dev/null 2>&1; then
        echo "" >> "$size_file"
        echo "Dependencies:" >> "$size_file"
        ldd "$BINARY" | while read line; do
            echo "  $line" >> "$size_file"
        done
    fi
    
    success "Binary size analysis completed"
}

# Generate benchmark report
generate_report() {
    log "Generating benchmark report..."
    
    local report_file="$RESULTS_DIR/benchmark_report.md"
    
    cat > "$report_file" << EOF
# HBOS Performance Benchmark Report

Generated: $(date)
Binary: $BINARY
System: $(uname -s) $(uname -m)
Iterations: $ITERATIONS

## Summary

EOF
    
    # Add results from each benchmark
    for results_file in "$RESULTS_DIR"/*.results; do
        if [ -f "$results_file" ]; then
            echo "### $(basename "$results_file" .results | tr '_' ' ' | sed 's/\b\w/\U&/g')" >> "$report_file"
            echo "" >> "$report_file"
            echo '```' >> "$report_file"
            cat "$results_file" >> "$report_file"
            echo '```' >> "$report_file"
            echo "" >> "$report_file"
        fi
    done
    
    # Add recommendations
    cat >> "$report_file" << 'EOF'
## Performance Recommendations

### Excellent (< 0.1s)
- No action needed
- Performance is optimal

### Good (0.1s - 0.5s)
- Performance is acceptable
- Consider minor optimizations

### Acceptable (0.5s - 1.0s)
- Performance is within acceptable range
- Monitor for regressions

### Slow (1.0s - 2.0s)
- Performance optimization recommended
- Investigate bottlenecks

### Very Slow (> 2.0s)
- Performance optimization required
- Significant bottlenecks present

## System Information

EOF
    
    # Add system information
    echo "- OS: $(uname -s) $(uname -r)" >> "$report_file"
    echo "- Architecture: $(uname -m)" >> "$report_file"
    
    if command -v lscpu >/dev/null; then
        local cpu_info=$(lscpu | grep "Model name" | cut -d: -f2- | xargs)
        echo "- CPU: $cpu_info" >> "$report_file"
    fi
    
    if [ -f /proc/meminfo ]; then
        local memory_info=$(grep MemTotal /proc/meminfo | awk '{print $2 / 1024 / 1024 " GB"}')
        echo "- Memory: $memory_info" >> "$report_file"
    fi
    
    success "Benchmark report generated: $report_file"
}

# Show benchmark summary
show_summary() {
    echo ""
    echo "Benchmark Summary:"
    echo "=================="
    echo "Binary: $BINARY"
    echo "Results directory: $RESULTS_DIR"
    echo ""
    
    # Show key metrics
    if [ -f "$RESULTS_DIR/version.results" ]; then
        local avg_time=$(grep "Average time:" "$RESULTS_DIR/version.results" | awk '{print $3}')
        local rating=$(grep "Performance rating:" "$RESULTS_DIR/version.results" | awk '{print $3}')
        echo "Version command: $avg_time ($rating)"
    fi
    
    if [ -f "$RESULTS_DIR/binary_size.results" ]; then
        local size=$(grep "Size:" "$RESULTS_DIR/binary_size.results" | awk '{print $2}')
        echo "Binary size: $size"
    fi
    
    echo ""
    echo "Full report: $RESULTS_DIR/benchmark_report.md"
}

# Main benchmark function
main() {
    local run_all=true
    local run_basic=false
    local run_memory=false
    local run_size=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --basic)
                run_all=false
                run_basic=true
                shift
                ;;
            --memory)
                run_all=false
                run_memory=true
                shift
                ;;
            --size)
                run_all=false
                run_size=true
                shift
                ;;
            --iterations)
                ITERATIONS="$2"
                shift 2
                ;;
            --binary)
                BINARY="$2"
                shift 2
                ;;
            --help)
                echo "HBOS Performance Benchmark Script"
                echo ""
                echo "Usage: $0 [options]"
                echo ""
                echo "Options:"
                echo "  --basic           Run only basic command benchmarks"
                echo "  --memory          Run only memory usage benchmarks"
                echo "  --size            Run only binary size analysis"
                echo "  --iterations N    Number of iterations (default: $ITERATIONS)"
                echo "  --binary PATH     Path to binary (default: $BINARY)"
                echo "  --help            Show this help message"
                echo ""
                exit 0
                ;;
            *)
                warning "Unknown option: $1"
                shift
                ;;
        esac
    done
    
    log "HBOS Performance Benchmark"
    log "=========================="
    
    check_binary
    setup_benchmark
    
    trap cleanup_benchmark EXIT
    
    # Run benchmarks
    if [ "$run_all" = true ] || [ "$run_basic" = true ]; then
        benchmark_basic_commands
        benchmark_startup
        benchmark_config
    fi
    
    if [ "$run_all" = true ] || [ "$run_memory" = true ]; then
        benchmark_memory
    fi
    
    if [ "$run_all" = true ] || [ "$run_size" = true ]; then
        analyze_binary_size
    fi
    
    generate_report
    show_summary
    
    success "Benchmark completed successfully!"
}

# Check for required tools
if ! command -v bc >/dev/null; then
    error "bc (calculator) is required for benchmarks"
fi

# Run main function
main "$@"