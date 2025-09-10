#!/bin/bash

# HBOS Release Management Script
# Handles versioning, changelog generation, and release preparation

set -e

# Configuration
PROJECT_NAME="hbos"
CHANGELOG_FILE="CHANGELOG.md"
VERSION_FILE="hype.json"
BUILD_SCRIPT="./hype-build.sh"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[RELEASE]${NC} $1"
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

# Check if we're in a git repository
check_git_repo() {
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        error "Not in a git repository"
    fi
}

# Check if working directory is clean
check_clean_working_dir() {
    if ! git diff-index --quiet HEAD --; then
        error "Working directory is not clean. Please commit or stash changes."
    fi
}

# Get current version
get_current_version() {
    if [ -f "$VERSION_FILE" ]; then
        grep '"version"' "$VERSION_FILE" | cut -d'"' -f4 || echo "0.0.0"
    else
        error "Version file $VERSION_FILE not found"
    fi
}

# Validate version format
validate_version() {
    local version="$1"
    if ! echo "$version" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9]+(\.[0-9]+)?)?$'; then
        error "Invalid version format: $version (expected: x.y.z or x.y.z-suffix)"
    fi
}

# Update version in hype.json
update_version() {
    local new_version="$1"
    log "Updating version to $new_version..."
    
    if [ ! -f "$VERSION_FILE" ]; then
        error "Version file $VERSION_FILE not found"
    fi
    
    # Create backup
    cp "$VERSION_FILE" "$VERSION_FILE.bak"
    
    # Update version using jq if available, otherwise use sed
    if command -v jq >/dev/null; then
        jq ".version = \"$new_version\"" "$VERSION_FILE" > "$VERSION_FILE.tmp" && mv "$VERSION_FILE.tmp" "$VERSION_FILE"
    else
        # Fallback: sed replacement
        sed -i.tmp "s/\"version\": \"[^\"]*\"/\"version\": \"$new_version\"/g" "$VERSION_FILE"
        rm -f "$VERSION_FILE.tmp"
    fi
    
    # Remove backup on success
    rm -f "$VERSION_FILE.bak"
    
    success "Version updated to $new_version"
}

# Generate changelog entry
generate_changelog_entry() {
    local version="$1"
    local previous_tag="$2"
    
    log "Generating changelog entry for $version..."
    
    local changelog_entry=$(mktemp)
    local date=$(date +"%Y-%m-%d")
    
    echo "## [$version] - $date" > "$changelog_entry"
    echo "" >> "$changelog_entry"
    
    # Get commits since last tag
    if [ -n "$previous_tag" ]; then
        log "Getting commits since $previous_tag..."
        
        # Categorize commits
        local features=$(git log --pretty=format:"%s" "$previous_tag"..HEAD | grep -E "^(feat|feature)" | sed 's/^[^:]*: */- /' || true)
        local fixes=$(git log --pretty=format:"%s" "$previous_tag"..HEAD | grep -E "^(fix|bugfix)" | sed 's/^[^:]*: */- /' || true)
        local improvements=$(git log --pretty=format:"%s" "$previous_tag"..HEAD | grep -E "^(improve|enhancement|perf)" | sed 's/^[^:]*: */- /' || true)
        local docs=$(git log --pretty=format:"%s" "$previous_tag"..HEAD | grep -E "^(docs|doc)" | sed 's/^[^:]*: */- /' || true)
        local others=$(git log --pretty=format:"%s" "$previous_tag"..HEAD | grep -vE "^(feat|feature|fix|bugfix|improve|enhancement|perf|docs|doc)" | sed 's/^/- /' || true)
        
        if [ -n "$features" ]; then
            echo "### ✨ Features" >> "$changelog_entry"
            echo "$features" >> "$changelog_entry"
            echo "" >> "$changelog_entry"
        fi
        
        if [ -n "$fixes" ]; then
            echo "### 🐛 Bug Fixes" >> "$changelog_entry"
            echo "$fixes" >> "$changelog_entry"
            echo "" >> "$changelog_entry"
        fi
        
        if [ -n "$improvements" ]; then
            echo "### 🚀 Improvements" >> "$changelog_entry"
            echo "$improvements" >> "$changelog_entry"
            echo "" >> "$changelog_entry"
        fi
        
        if [ -n "$docs" ]; then
            echo "### 📚 Documentation" >> "$changelog_entry"
            echo "$docs" >> "$changelog_entry"
            echo "" >> "$changelog_entry"
        fi
        
        if [ -n "$others" ]; then
            echo "### 🔧 Other Changes" >> "$changelog_entry"
            echo "$others" >> "$changelog_entry"
            echo "" >> "$changelog_entry"
        fi
    else
        echo "### Initial Release" >> "$changelog_entry"
        echo "" >> "$changelog_entry"
        echo "- First release of HBOS - Hyperbeam AO CLI Client" >> "$changelog_entry"
        echo "" >> "$changelog_entry"
    fi
    
    # Add to changelog
    if [ -f "$CHANGELOG_FILE" ]; then
        # Insert new entry after the header
        local temp_changelog=$(mktemp)
        head -n 3 "$CHANGELOG_FILE" > "$temp_changelog" 2>/dev/null || echo "# Changelog" > "$temp_changelog"
        echo "" >> "$temp_changelog"
        cat "$changelog_entry" >> "$temp_changelog"
        tail -n +4 "$CHANGELOG_FILE" >> "$temp_changelog" 2>/dev/null || true
        mv "$temp_changelog" "$CHANGELOG_FILE"
    else
        # Create new changelog
        echo "# Changelog" > "$CHANGELOG_FILE"
        echo "" >> "$CHANGELOG_FILE"
        echo "All notable changes to this project will be documented in this file." >> "$CHANGELOG_FILE"
        echo "" >> "$CHANGELOG_FILE"
        cat "$changelog_entry" >> "$CHANGELOG_FILE"
    fi
    
    rm -f "$changelog_entry"
    success "Changelog updated"
}

# Create and push git tag
create_git_tag() {
    local version="$1"
    local tag_name="v$version"
    
    log "Creating git tag $tag_name..."
    
    # Commit version changes
    git add "$VERSION_FILE" "$CHANGELOG_FILE" 2>/dev/null || true
    git commit -m "chore: bump version to $version"
    
    # Create annotated tag
    git tag -a "$tag_name" -m "Release $version"
    
    success "Git tag $tag_name created"
}

# Push changes and tag
push_release() {
    local version="$1"
    local tag_name="v$version"
    
    log "Pushing release to remote..."
    
    # Push commits and tag
    git push origin "$(git branch --show-current)"
    git push origin "$tag_name"
    
    success "Release pushed to remote"
}

# Build release binaries
build_release() {
    log "Building release binaries..."
    
    if [ ! -x "$BUILD_SCRIPT" ]; then
        error "Build script not found or not executable: $BUILD_SCRIPT"
    fi
    
    # Clean previous builds and build release
    "$BUILD_SCRIPT" clean
    "$BUILD_SCRIPT" build-all release
    
    success "Release binaries built"
}

# Run pre-release checks
run_pre_release_checks() {
    log "Running pre-release checks..."
    
    # Check dependencies
    "$BUILD_SCRIPT" check
    
    # Run tests using Hype
    "$BUILD_SCRIPT" test
    
    # Run linting if available
    if command -v luacheck >/dev/null 2>&1; then
        luacheck src/ hbos.lua --config .luacheckrc || true
    else
        log "luacheck not available, running syntax check"
        hype check hbos.lua --plugins ans104
    fi
    
    # Check for TODO/FIXME comments
    local todos=$(grep -r "TODO\|FIXME" src/ || true)
    if [ -n "$todos" ]; then
        warning "Found TODO/FIXME comments:"
        echo "$todos"
        echo -n "Continue with release? (y/N): "
        read -r continue_release
        if [ "$continue_release" != "y" ] && [ "$continue_release" != "Y" ]; then
            error "Release cancelled due to TODO/FIXME comments"
        fi
    fi
    
    success "Pre-release checks passed"
}

# Create GitHub release
create_github_release() {
    local version="$1"
    local tag_name="v$version"
    
    if ! command -v gh >/dev/null; then
        warning "GitHub CLI not found, skipping GitHub release creation"
        return 0
    fi
    
    log "Creating GitHub release..."
    
    # Extract changelog for this version
    local release_notes=$(mktemp)
    awk "/^## \[$version\]/{flag=1; next} /^## \[/{flag=0} flag" "$CHANGELOG_FILE" > "$release_notes"
    
    # Create release
    gh release create "$tag_name" \
        --title "HBOS $version" \
        --notes-file "$release_notes" \
        releases/*
    
    rm -f "$release_notes"
    success "GitHub release created"
}

# Show release summary
show_release_summary() {
    local version="$1"
    local previous_version="$2"
    
    echo ""
    echo "Release Summary:"
    echo "================"
    echo "Project: $PROJECT_NAME"
    echo "Previous version: $previous_version"
    echo "New version: $version"
    echo "Tag: v$version"
    echo ""
    echo "Next steps:"
    echo "1. Check the GitHub release: https://github.com/hyperbeam/hbos/releases/tag/v$version"
    echo "2. Announce the release on social media"
    echo "3. Update documentation if needed"
    echo "4. Monitor for any issues"
}

# Main release function
main() {
    local version_type=""
    local custom_version=""
    local dry_run=false
    local skip_build=false
    local skip_push=false
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            major|minor|patch)
                version_type="$1"
                shift
                ;;
            --version)
                custom_version="$2"
                shift 2
                ;;
            --dry-run)
                dry_run=true
                shift
                ;;
            --skip-build)
                skip_build=true
                shift
                ;;
            --skip-push)
                skip_push=true
                shift
                ;;
            --help)
                echo "HBOS Release Management Script"
                echo ""
                echo "Usage: $0 <major|minor|patch> [options]"
                echo "       $0 --version <version> [options]"
                echo ""
                echo "Arguments:"
                echo "  major         Increment major version (x.0.0)"
                echo "  minor         Increment minor version (x.y.0)"
                echo "  patch         Increment patch version (x.y.z)"
                echo ""
                echo "Options:"
                echo "  --version     Specify exact version"
                echo "  --dry-run     Show what would be done without making changes"
                echo "  --skip-build  Skip building release binaries"
                echo "  --skip-push   Skip pushing to remote repository"
                echo "  --help        Show this help message"
                echo ""
                exit 0
                ;;
            *)
                error "Unknown argument: $1"
                ;;
        esac
    done
    
    if [ -z "$version_type" ] && [ -z "$custom_version" ]; then
        error "Must specify version type (major|minor|patch) or --version"
    fi
    
    log "HBOS Release Management"
    log "======================="
    
    check_git_repo
    check_clean_working_dir
    
    # Get current version
    local current_version=$(get_current_version)
    log "Current version: $current_version"
    
    # Calculate new version
    local new_version=""
    if [ -n "$custom_version" ]; then
        new_version="$custom_version"
    else
        # Parse current version
        local major=$(echo "$current_version" | cut -d. -f1)
        local minor=$(echo "$current_version" | cut -d. -f2)
        local patch=$(echo "$current_version" | cut -d. -f3 | cut -d- -f1)
        
        case "$version_type" in
            major)
                new_version="$((major + 1)).0.0"
                ;;
            minor)
                new_version="$major.$((minor + 1)).0"
                ;;
            patch)
                new_version="$major.$minor.$((patch + 1))"
                ;;
        esac
    fi
    
    validate_version "$new_version"
    log "New version: $new_version"
    
    # Get previous tag for changelog
    local previous_tag=$(git describe --tags --abbrev=0 2>/dev/null || echo "")
    log "Previous tag: ${previous_tag:-none}"
    
    if [ "$dry_run" = true ]; then
        log "DRY RUN - No changes will be made"
        echo ""
        echo "Would perform the following actions:"
        echo "1. Update version from $current_version to $new_version"
        echo "2. Generate changelog entry"
        echo "3. Create git commit and tag v$new_version"
        if [ "$skip_build" != true ]; then
            echo "4. Build release binaries"
        fi
        if [ "$skip_push" != true ]; then
            echo "5. Push to remote repository"
            echo "6. Create GitHub release"
        fi
        exit 0
    fi
    
    # Confirm release
    echo ""
    echo -n "Create release $new_version? (y/N): "
    read -r confirm
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        log "Release cancelled"
        exit 0
    fi
    
    # Run pre-release checks
    run_pre_release_checks
    
    # Update version
    update_version "$new_version"
    
    # Generate changelog
    generate_changelog_entry "$new_version" "$previous_tag"
    
    # Create git tag
    create_git_tag "$new_version"
    
    # Build release
    if [ "$skip_build" != true ]; then
        build_release
    fi
    
    # Push release
    if [ "$skip_push" != true ]; then
        push_release "$new_version"
        create_github_release "$new_version"
    fi
    
    success "Release $new_version completed successfully!"
    show_release_summary "$new_version" "$current_version"
}

# Run main function
main "$@"