# Windows Build Script for HBOS
# PowerShell script for building on Windows systems

param(
    [string]$Platform = "windows-x64",
    [switch]$Compress = $false,
    [switch]$Clean = $false
)

$ErrorActionPreference = "Stop"

# Configuration
$ProjectName = "hbos"
$BuildDir = "dist"
$ReleaseDir = "releases"

# Colors for output (Windows PowerShell compatible)
function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Color = "White"
    )
    
    $OriginalColor = $Host.UI.RawUI.ForegroundColor
    $Host.UI.RawUI.ForegroundColor = $Color
    Write-Output $Message
    $Host.UI.RawUI.ForegroundColor = $OriginalColor
}

function Write-Log {
    param([string]$Message)
    Write-ColorOutput "[BUILD] $Message" "Blue"
}

function Write-Success {
    param([string]$Message)
    Write-ColorOutput "[SUCCESS] $Message" "Green"
}

function Write-Warning {
    param([string]$Message)
    Write-ColorOutput "[WARNING] $Message" "Yellow"
}

function Write-Error {
    param([string]$Message)
    Write-ColorOutput "[ERROR] $Message" "Red"
    exit 1
}

# Check dependencies
function Test-Dependencies {
    Write-Log "Checking build dependencies..."
    
    if (!(Get-Command "hype" -ErrorAction SilentlyContinue)) {
        Write-Error "Hype runtime not found. Please install Hype first."
    }
    
    if (!(Get-Command "node" -ErrorAction SilentlyContinue)) {
        Write-Error "Node.js not found. Please install Node.js first."
    }
    
    if ($Compress -and !(Get-Command "upx" -ErrorAction SilentlyContinue)) {
        Write-Warning "UPX not found. Binary compression will be skipped."
        $Script:Compress = $false
    }
    
    Write-Success "All required dependencies found"
}

# Clean build directories
function Clear-BuildDirs {
    Write-Log "Cleaning build directories..."
    
    if (Test-Path $BuildDir) {
        Remove-Item $BuildDir -Recurse -Force
    }
    if (Test-Path $ReleaseDir) {
        Remove-Item $ReleaseDir -Recurse -Force
    }
    
    New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
    New-Item -ItemType Directory -Path $ReleaseDir -Force | Out-Null
    
    Write-Success "Build directories cleaned"
}

# Build for Windows platform
function Build-Platform {
    param([string]$TargetPlatform)
    
    $PlatformParts = $TargetPlatform.Split('-')
    $OS = $PlatformParts[0]
    $Arch = $PlatformParts[1]
    $BinaryExt = if ($OS -eq "windows") { ".exe" } else { "" }
    
    Write-Log "Building for $TargetPlatform..."
    
    # Create platform-specific directory
    $PlatformDir = Join-Path $BuildDir $TargetPlatform
    New-Item -ItemType Directory -Path $PlatformDir -Force | Out-Null
    
    # Set platform-specific environment
    $env:HYPE_TARGET_OS = $OS
    $env:HYPE_TARGET_ARCH = $Arch
    
    # Build binary
    $OutputPath = Join-Path $PlatformDir "$ProjectName$BinaryExt"
    
    try {
        & hype build `
            --config hype.json `
            --target $TargetPlatform `
            --output $OutputPath `
            --standalone `
            --embed-runtime `
            --optimize
        
        if ($LASTEXITCODE -ne 0) {
            throw "Hype build failed with exit code $LASTEXITCODE"
        }
    }
    catch {
        Write-Error "Failed to build binary for $TargetPlatform`: $_"
    }
    
    # Verify binary was created
    if (!(Test-Path $OutputPath)) {
        Write-Error "Failed to build binary for $TargetPlatform"
    }
    
    # Compress binary if requested and UPX is available
    if ($Compress -and $OS -ne "darwin") {
        Write-Log "Compressing binary for $TargetPlatform..."
        try {
            & upx --best $OutputPath 2>$null
        }
        catch {
            Write-Warning "Failed to compress binary for $TargetPlatform"
        }
    }
    
    # Generate checksums
    $ChecksumPath = Join-Path $PlatformDir "$ProjectName.sha256"
    $Hash = Get-FileHash -Path $OutputPath -Algorithm SHA256
    "$($Hash.Hash.ToLower())  $ProjectName$BinaryExt" | Out-File -FilePath $ChecksumPath -Encoding ASCII
    
    Write-Success "Built binary for $TargetPlatform"
}

# Package release
function New-ReleasePackage {
    param([string]$TargetPlatform)
    
    $Version = (Get-Content "package.json" | ConvertFrom-Json).version
    $PlatformParts = $TargetPlatform.Split('-')
    $OS = $PlatformParts[0]
    $Arch = $PlatformParts[1]
    $PlatformDir = Join-Path $BuildDir $TargetPlatform
    $BinaryExt = if ($OS -eq "windows") { ".exe" } else { "" }
    
    if (!(Test-Path $PlatformDir)) {
        Write-Warning "Skipping packaging for $TargetPlatform - build not found"
        return
    }
    
    Write-Log "Packaging $TargetPlatform..."
    
    # Create package directory
    $PackageName = "$ProjectName-v$Version-$TargetPlatform"
    $PackageDir = Join-Path $ReleaseDir $PackageName
    New-Item -ItemType Directory -Path $PackageDir -Force | Out-Null
    
    # Copy binary and metadata
    $BinarySource = Join-Path $PlatformDir "$ProjectName$BinaryExt"
    $BinaryDest = Join-Path $PackageDir "$ProjectName$BinaryExt"
    Copy-Item $BinarySource $BinaryDest
    
    $ChecksumSource = Join-Path $PlatformDir "$ProjectName.sha256"
    if (Test-Path $ChecksumSource) {
        Copy-Item $ChecksumSource (Join-Path $PackageDir "$ProjectName.sha256")
    }
    
    if (Test-Path "README.md") {
        Copy-Item "README.md" $PackageDir
    }
    if (Test-Path "LICENSE") {
        Copy-Item "LICENSE" $PackageDir
    }
    
    # Create PowerShell install script for Windows
    $InstallScript = @'
# HBOS Installation Script for Windows

$ErrorActionPreference = "Stop"

Write-Host "Installing HBOS..."

$BinaryName = "hbos.exe"
$InstallDir = "$env:LOCALAPPDATA\hbos"
$BinaryPath = "$InstallDir\$BinaryName"

# Create install directory
if (!(Test-Path $InstallDir)) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
}

# Copy binary
Copy-Item $BinaryName $BinaryPath -Force

# Add to PATH if not already there
$CurrentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($CurrentPath -notlike "*$InstallDir*") {
    $NewPath = "$CurrentPath;$InstallDir"
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    Write-Host "Added $InstallDir to PATH"
}

Write-Host "✓ HBOS installed successfully!"
Write-Host "Restart your terminal and run 'hbos --help' to get started."
'@
    
    $InstallScript | Out-File -FilePath (Join-Path $PackageDir "install.ps1") -Encoding UTF8
    
    # Create archive
    $ArchivePath = Join-Path $ReleaseDir "$PackageName.zip"
    Compress-Archive -Path $PackageDir -DestinationPath $ArchivePath -Force
    
    # Generate package checksum
    $PackageHash = Get-FileHash -Path $ArchivePath -Algorithm SHA256
    "$($PackageHash.Hash.ToLower())  $PackageName.zip" | Out-File -FilePath "$ArchivePath.sha256" -Encoding ASCII
    
    Write-Success "Packaged $TargetPlatform"
}

# Main build process
function Start-Build {
    $Version = (Get-Content "package.json" | ConvertFrom-Json).version
    Write-Log "Starting Windows build for HBOS v$Version"
    
    Test-Dependencies
    
    if ($Clean) {
        Clear-BuildDirs
    }
    
    Build-Platform $Platform
    New-ReleasePackage $Platform
    
    Write-Success "Windows build completed!"
    Write-Log "Release artifacts available in: $ReleaseDir"
    
    # Show summary
    Write-Output ""
    Write-Output "Build Summary:"
    Write-Output "=============="
    Write-Output "Version: $Version"
    Write-Output "Platform: $Platform"
    Write-Output ""
    Get-ChildItem $ReleaseDir | Format-Table Name, Length, LastWriteTime
}

# Run the build
Start-Build