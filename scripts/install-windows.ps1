# HBOS Installation Script for Windows
# PowerShell script for installing HBOS on Windows systems

param(
    [switch]$System = $false,
    [switch]$User = $false,
    [string]$Version = "latest",
    [string]$Platform = "",
    [switch]$Help = $false
)

$ErrorActionPreference = "Stop"

# Configuration
$ProjectName = "hbos"
$GitHubRepo = "hyperbeam/hbos"
$InstallDirSystem = "$env:ProgramFiles\hbos"
$InstallDirUser = "$env:LOCALAPPDATA\hbos"
$ConfigDirUser = "$env:APPDATA\hbos"

# Show help
if ($Help) {
    Write-Output "HBOS Installation Script for Windows"
    Write-Output ""
    Write-Output "Usage: .\install-windows.ps1 [options]"
    Write-Output ""
    Write-Output "Options:"
    Write-Output "  -System      Install system-wide (requires admin)"
    Write-Output "  -User        Install to user directory"
    Write-Output "  -Version     Specific version to install (default: latest)"
    Write-Output "  -Platform    Target platform (auto-detected if not specified)"
    Write-Output "  -Help        Show this help message"
    Write-Output ""
    exit 0
}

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
    Write-ColorOutput "[INSTALL] $Message" "Blue"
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

# Test if running as administrator
function Test-Administrator {
    $CurrentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $Principal = New-Object Security.Principal.WindowsPrincipal($CurrentUser)
    return $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Detect platform
function Get-Platform {
    $OS = "windows"
    $Arch = if ([Environment]::Is64BitOperatingSystem) { "x64" } else { "x86" }
    return "$OS-$Arch"
}

# Check dependencies
function Test-Dependencies {
    Write-Log "Checking system dependencies..."
    
    # PowerShell version check
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        Write-Error "PowerShell 5.0 or later is required"
    }
    
    # .NET Framework check (for older systems)
    try {
        $NetVersion = [System.Runtime.InteropServices.RuntimeInformation]::FrameworkDescription
        Write-Log ".NET Version: $NetVersion"
    }
    catch {
        Write-Warning "Could not determine .NET version"
    }
    
    Write-Success "System dependencies check passed"
}

# Download file with progress
function Get-FileWithProgress {
    param(
        [string]$Url,
        [string]$OutputPath
    )
    
    Write-Log "Downloading from: $Url"
    
    try {
        # Use Invoke-WebRequest with progress
        $ProgressPreference = 'Continue'
        Invoke-WebRequest -Uri $Url -OutFile $OutputPath -UseBasicParsing
        Write-Success "Download completed"
    }
    catch {
        Write-Error "Download failed: $_"
    }
}

# Get latest release info
function Get-LatestRelease {
    $ApiUrl = "https://api.github.com/repos/$GitHubRepo/releases/latest"
    
    Write-Log "Fetching latest release information..."
    
    try {
        $Response = Invoke-RestMethod -Uri $ApiUrl -UseBasicParsing
        $Version = $Response.tag_name -replace '^v', ''
        return $Version
    }
    catch {
        Write-Error "Failed to fetch release information: $_"
    }
}

# Install from local binary
function Install-LocalBinary {
    param(
        [string]$BinaryPath,
        [string]$InstallDir
    )
    
    if (!(Test-Path $BinaryPath)) {
        return $false
    }
    
    Write-Log "Installing local binary..."
    
    # Create install directory
    if (!(Test-Path $InstallDir)) {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    }
    
    # Copy binary
    $TargetPath = Join-Path $InstallDir "$ProjectName.exe"
    Copy-Item $BinaryPath $TargetPath -Force
    
    Write-Success "Local binary installed to $TargetPath"
    return $true
}

# Install from GitHub release
function Install-FromGitHub {
    param(
        [string]$Platform,
        [string]$InstallDir,
        [string]$Version = "latest"
    )
    
    Write-Log "Installing $ProjectName for $Platform..."
    
    if ($Version -eq "latest") {
        $Version = Get-LatestRelease
        if (!$Version) {
            Write-Error "Failed to determine latest version"
        }
        Write-Log "Latest version: $Version"
    }
    
    # Construct download URL
    $PackageName = "$ProjectName-v$Version-$Platform"
    $ArchiveName = "$PackageName.zip"
    $DownloadUrl = "https://github.com/$GitHubRepo/releases/download/v$Version/$ArchiveName"
    
    # Create temporary directory
    $TempDir = [System.IO.Path]::GetTempPath() + [System.Guid]::NewGuid().ToString()
    New-Item -ItemType Directory -Path $TempDir -Force | Out-Null
    $ArchivePath = Join-Path $TempDir $ArchiveName
    
    try {
        # Download archive
        Get-FileWithProgress -Url $DownloadUrl -OutputPath $ArchivePath
        
        # Extract archive
        Write-Log "Extracting archive..."
        Expand-Archive -Path $ArchivePath -DestinationPath $TempDir -Force
        
        # Install binary
        $ExtractedDir = Join-Path $TempDir $PackageName
        $BinaryPath = Join-Path $ExtractedDir "$ProjectName.exe"
        
        if (!(Test-Path $BinaryPath)) {
            Write-Error "Binary not found in archive"
        }
        
        # Create install directory
        if (!(Test-Path $InstallDir)) {
            New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        }
        
        # Copy binary
        $TargetPath = Join-Path $InstallDir "$ProjectName.exe"
        Copy-Item $BinaryPath $TargetPath -Force
        
        # Verify installation
        try {
            & $TargetPath version | Out-Null
            Write-Success "Installation verification passed"
        }
        catch {
            Write-Error "Installation verification failed"
        }
        
        Write-Success "HBOS installed to $TargetPath"
    }
    finally {
        # Cleanup
        if (Test-Path $TempDir) {
            Remove-Item $TempDir -Recurse -Force
        }
    }
}

# Setup configuration directory
function Set-Configuration {
    $ConfigDir = $ConfigDirUser
    
    if (!(Test-Path $ConfigDir)) {
        Write-Log "Creating configuration directory: $ConfigDir"
        New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null
        
        # Create default configuration file
        $ConfigContent = @"
# HBOS Configuration File
# See https://hyperbeam.ar.io/docs/cli for full documentation

[general]
log_level = "info"
auto_update = true

[hyperbeam]
default_node = "https://hyperbeam.ar.io"
timeout = 30
retry_attempts = 3

[ao]
default_process_timeout = 60
max_message_size = 1048576

[wallet]
auto_discovery = true
# wallet_path = "%USERPROFILE%\.arweave\keyfile.json"

[ui]
colors = true
interactive = true
show_progress = true
"@
        
        $ConfigPath = Join-Path $ConfigDir "config.toml"
        $ConfigContent | Out-File -FilePath $ConfigPath -Encoding UTF8
        
        Write-Success "Default configuration created at $ConfigPath"
    }
}

# Add to PATH
function Add-ToPath {
    param([string]$InstallDir)
    
    Write-Log "Adding $InstallDir to PATH..."
    
    # Get current user PATH
    $CurrentPath = [Environment]::GetEnvironmentVariable("Path", "User")
    
    # Check if already in PATH
    if ($CurrentPath -like "*$InstallDir*") {
        Write-Success "Install directory already in PATH"
        return
    }
    
    # Add to PATH
    $NewPath = if ($CurrentPath) { "$CurrentPath;$InstallDir" } else { $InstallDir }
    [Environment]::SetEnvironmentVariable("Path", $NewPath, "User")
    
    Write-Success "Added to PATH. Restart your terminal to use 'hbos' command."
}

# Setup Windows service (optional)
function Install-Service {
    param([string]$InstallDir)
    
    # This is a placeholder for future service installation
    # Currently not implemented
    Write-Log "Service installation not yet implemented"
}

# Post-installation setup
function Invoke-PostInstall {
    param([string]$InstallDir)
    
    Set-Configuration
    Add-ToPath $InstallDir
    
    # Run initial setup
    $BinaryPath = Join-Path $InstallDir "$ProjectName.exe"
    if (Test-Path $BinaryPath) {
        Write-Log "Running initial setup..."
        try {
            & $BinaryPath setup --quiet
        }
        catch {
            Write-Warning "Initial setup failed: $_"
        }
    }
}

# Create uninstaller
function New-Uninstaller {
    param([string]$InstallDir)
    
    $UninstallScript = @"
# HBOS Uninstaller for Windows

`$ErrorActionPreference = "Stop"

Write-Host "Uninstalling HBOS..."

# Remove from PATH
`$CurrentPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (`$CurrentPath -like "*$InstallDir*") {
    `$NewPath = `$CurrentPath -replace [regex]::Escape("$InstallDir"), "" -replace ";;", ";"
    `$NewPath = `$NewPath.Trim(';')
    [Environment]::SetEnvironmentVariable("Path", `$NewPath, "User")
    Write-Host "Removed from PATH"
}

# Remove installation directory
if (Test-Path "$InstallDir") {
    Remove-Item "$InstallDir" -Recurse -Force
    Write-Host "Removed installation directory"
}

# Remove configuration (optional)
`$ConfigDir = "$env:APPDATA\hbos"
if (Test-Path `$ConfigDir) {
    `$Response = Read-Host "Remove configuration directory? (y/N)"
    if (`$Response -eq "y" -or `$Response -eq "Y") {
        Remove-Item `$ConfigDir -Recurse -Force
        Write-Host "Removed configuration directory"
    }
}

Write-Host "✓ HBOS uninstalled successfully!"
"@
    
    $UninstallPath = Join-Path $InstallDir "uninstall.ps1"
    $UninstallScript | Out-File -FilePath $UninstallPath -Encoding UTF8
    
    Write-Log "Uninstaller created at $UninstallPath"
}

# Main installation function
function Start-Installation {
    Write-Log "HBOS Installation Script for Windows"
    Write-Log "====================================="
    
    Test-Dependencies
    
    # Detect platform if not specified
    if (!$Platform) {
        $Platform = Get-Platform
        Write-Log "Detected platform: $Platform"
    }
    
    # Determine installation directory
    $InstallDir = ""
    if ($System -or (!(Test-Administrator) -eq $false -and !$User)) {
        if (!(Test-Administrator)) {
            Write-Error "System-wide installation requires administrator privileges"
        }
        $InstallDir = $InstallDirSystem
        Write-Log "Installing system-wide to: $InstallDir"
    }
    else {
        $InstallDir = $InstallDirUser
        Write-Log "Installing to user directory: $InstallDir"
    }
    
    # Try local installation first
    $LocalPaths = @(".\$ProjectName.exe", ".\dist\$ProjectName.exe")
    $LocalInstalled = $false
    
    foreach ($LocalPath in $LocalPaths) {
        if (Install-LocalBinary -BinaryPath $LocalPath -InstallDir $InstallDir) {
            Write-Log "Installed from local binary"
            $LocalInstalled = $true
            break
        }
    }
    
    if (!$LocalInstalled) {
        # Download and install from GitHub
        Install-FromGitHub -Platform $Platform -InstallDir $InstallDir -Version $Version
    }
    
    # Post-installation setup
    Invoke-PostInstall $InstallDir
    New-Uninstaller $InstallDir
    
    Write-Success "HBOS installation completed!"
    Write-Output ""
    Write-Output "Next steps:"
    Write-Output "1. Restart your terminal or PowerShell"
    Write-Output "2. Run 'hbos --help' to get started"
    Write-Output "3. Configure your wallet: hbos wallet setup"
    Write-Output ""
    Write-Output "Documentation: https://hyperbeam.ar.io/docs/cli"
}

# Run main installation
Start-Installation