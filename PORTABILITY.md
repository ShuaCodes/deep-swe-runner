# DeepSWE Benchmark Portability & Setup Guide

This folder is highly portable. You can zip it up and copy it to any Windows PC with Docker Desktop. 

However, since `pier` is installed globally on the system (and has a line-endings bug on Windows when building Docker containers), the other PC will need a quick setup. 

---

## Machine Prerequisites

Ensure the target PC has the following installed:
1. **Git**
2. **Python 3.10+** (with pip)
3. **Docker Desktop** (Make sure it is running and WSL2 backend is enabled)

---

## Setup Steps on the New PC

1. **Install `uv`**:
   Open PowerShell and run:
   ```powershell
   pip install uv
   ```

2. **Install `datacurve-pier`**:
   ```powershell
   python -m uv tool install datacurve-pier
   ```

3. **Apply the Windows Proxy Line-Endings Patch (CRITICAL)**:
   By default, `pier` writes the container's proxy bootstrap script (`start-squid.sh`) with Windows CRLF line endings, which causes the Linux container to crash with a `Bungled line` error. 
   
   To fix this, the other LLM (or you) can run the following PowerShell snippet to force `pier` to write the script with Unix `LF` line endings:
   ```powershell
   # 1. Locate the file in the uv tool packages directory
   $setupFile = Resolve-Path "$env:APPDATA\uv\tools\datacurve-pier\Lib\site-packages\pier\environments\agent_setup.py"
   
   # 2. Replace the write command to force Unix line endings (\n)
   $content = Get-Content $setupFile -Raw
   $target = '(proxy_dir / "start-squid.sh").write_text(squid_bootstrap_command())'
   $replacement = '(proxy_dir / "start-squid.sh").write_text(squid_bootstrap_command(), newline=' + "'`n'" + ')'
   
   if ($content -contains $target) {
       $content = $content.Replace($target, $replacement)
       Set-Content $setupFile $content -NoNewline
       Write-Host "Patch successfully applied!" -ForegroundColor Green
   } else {
       Write-Host "Target line not found or already patched." -ForegroundColor Yellow
   }
   ```

---

## Running with Local LMStudio

1. Edit the `.env` file to configure LMStudio:
   ```ini
   OPENAI_API_BASE=http://host.docker.internal:1234/v1
   OPENAI_API_KEY=lm-studio
   ```
2. Start the local server in LMStudio (ensure it is set to bind to `0.0.0.0` or allow LAN connections in settings so the Docker container can route to it).
3. Run the benchmark:
   ```powershell
   $env:PYTHONIOENCODING="utf-8"
   $env:PYTHONUTF8="1"
   .\run_benchmark.ps1 -Agent opencode -Model opencode/minimax-m3-free -Tasks 1
   ```
