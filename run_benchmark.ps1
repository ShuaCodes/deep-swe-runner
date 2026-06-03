param (
    [string]$Model = "openrouter/qwen/qwen-2.5-coder-32b-instruct",
    [string]$Agent = "mini-swe-agent",
    [int]$Tasks = 1,
    [int]$Seed = 0,
    [string]$TaskId = $null,
    [string]$EnvFile = ".env",
    [double]$TimeoutMultiplier = 1.0,
    [int]$Concurrency = 4
)

# 1. Ensure .env file exists
if (-not (Test-Path $EnvFile)) {
    if ($EnvFile -eq ".env" -and (Test-Path ".env.template")) {
        Write-Host "No .env file found. Creating one from .env.template..." -ForegroundColor Yellow
        Copy-Item ".env.template" ".env"
        Write-Host "Please edit the '.env' file to add your API keys/endpoints, then run this script again." -ForegroundColor Green
        exit
    } else {
        Write-Error "Environment file '$EnvFile' not found."
        exit 1
    }
}

# 2. Add local bin to PATH and set Python terminal encoding to UTF-8
$localBin = Join-Path $env:USERPROFILE ".local\bin"
if ($env:PATH -notlike "*$localBin*") {
    $env:PATH = "$localBin;$env:PATH"
}
$env:PYTHONIOENCODING = "utf-8"
$env:PYTHONUTF8 = "1"

# 3. Read environment file and set variables for the session
Write-Host "Loading environment variables from $EnvFile..." -ForegroundColor Cyan
Get-Content $EnvFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith("#")) {
        $key, $value = $line -split '=', 2
        if ($key -and $value) {
            $keyTrimmed = $key.Trim()
            $valueTrimmed = $value.Trim()
            [System.Environment]::SetEnvironmentVariable($keyTrimmed, $valueTrimmed, "Process")
        }
    }
}

# 4. Construct pier run command
$pierArgs = @("run", "-p", "deep-swe/tasks", "--agent", $Agent, "--model", $Model)

# Add env-file
$pierArgs += @("--env-file", $EnvFile)

# Add timeout multiplier if adjusted
if ($TimeoutMultiplier -ne 1.0) {
    $pierArgs += @("--timeout-multiplier", $TimeoutMultiplier)
}

# Add concurrency if adjusted
if ($Concurrency -ne 4) {
    $pierArgs += @("--n-concurrent", $Concurrency)
}

# Set task scoping
if ($TaskId) {
    # If a specific task ID is specified, override path to target it
    $pierArgs[2] = "deep-swe/tasks/$TaskId"
} else {
    if ($Tasks -gt 0) {
        $pierArgs += @("--n-tasks", $Tasks)
    }
    $pierArgs += @("--sample-seed", $Seed)
}

Write-Host "`nExecuting: pier $($pierArgs -join ' ')" -ForegroundColor Cyan
& "pier" $pierArgs
