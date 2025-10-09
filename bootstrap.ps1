# bootstrap-fixed-drive.ps1 - Fixed cross-drive issues for Flux

# Check required environment variables
if (-not $env:GITHUB_TOKEN) {
    Write-Error "Error: Please set GITHUB_TOKEN environment variable"
    exit 1
}

if (-not $env:GITHUB_OWNER) {
    Write-Error "Error: Please set GITHUB_OWNER environment variable"
    exit 1
}

if (-not $env:REPOSITORY_NAME) {
    Write-Error "Error: Please set REPOSITORY_NAME environment variable"
    exit 1
}

Write-Host "GitHub Owner: $env:GITHUB_OWNER" -ForegroundColor Cyan
Write-Host "Repository: $env:REPOSITORY_NAME" -ForegroundColor Cyan

# Verify GitHub token first
Write-Host "`nVerifying GitHub token..." -ForegroundColor Green
$headers = @{
    "Authorization" = "token $env:GITHUB_TOKEN"
    "Accept" = "application/vnd.github.v3+json"
}

try {
    $user = Invoke-RestMethod -Uri "https://api.github.com/user" -Headers $headers
    Write-Host "✓ Authenticated as: $($user.login)" -ForegroundColor Green
} catch {
    Write-Error "✗ GitHub token validation failed"
    exit 1
}

# Verify repository access
try {
    $repoUrl = "https://api.github.com/repos/$env:GITHUB_OWNER/$env:REPOSITORY_NAME"
    $repo = Invoke-RestMethod -Uri $repoUrl -Headers $headers
    Write-Host "✓ Repository access confirmed: $($repo.full_name)" -ForegroundColor Green
} catch {
    Write-Error "✗ Cannot access repository: $env:GITHUB_OWNER/$env:REPOSITORY_NAME"
    exit 1
}

# Verify cluster connection
Write-Host "`nVerifying cluster connection..." -ForegroundColor Green
kubectl cluster-info
if ($LASTEXITCODE -ne 0) {
    Write-Error "Failed to connect to cluster. Please check your kubeconfig."
    exit 1
}

# Set ALL temporary directories to D: drive to avoid cross-drive issues
$originalTemp = $env:TEMP
$originalTmp = $env:TMP
$originalHome = $env:HOME

# Create temp directory on D: drive
$dDriveTemp = "D:\Temp\Flux"
New-Item -ItemType Directory -Path $dDriveTemp -Force | Out-Null

# Set all environment variables to use D: drive
$env:TEMP = $dDriveTemp
$env:TMP = $dDriveTemp
$env:HOME = $dDriveTemp

Write-Host "Temporary directories set to: $dDriveTemp" -ForegroundColor Yellow

# Change to a consistent working directory on D: drive
$workingDir = "D:\pfe\pfe\infrastructure\flux-bootstrap"
Set-Location $workingDir
Write-Host "Working directory: $workingDir" -ForegroundColor Yellow

# Bootstrap Flux with explicit paths
Write-Host "`nBootstrapping Flux CD..." -ForegroundColor Green
flux bootstrap github `
    --owner=$env:GITHUB_OWNER `
    --repository=$env:REPOSITORY_NAME `
    --branch=master `
    --path=./clusters/production `
    --personal `
    --private=false `
    --verbose

# Restore original environment variables
$env:TEMP = $originalTemp
$env:TMP = $originalTmp
$env:HOME = $originalHome

if ($LASTEXITCODE -eq 0) {
    Write-Host "Flux bootstrap completed successfully!" -ForegroundColor Green
} else {
    Write-Error "Flux bootstrap failed"
    exit 1
}
