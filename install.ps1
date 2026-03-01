# figma-console-mcp Windows Installer
# Run with: powershell -ExecutionPolicy Bypass -File install.ps1

param(
    [string]$FigmaToken = "",
    [string]$InstallDir = "$env:USERPROFILE\figma-console-mcp",
    [string]$ClaudeConfig = "$env:USERPROFILE\.claude.json"
)

$ErrorActionPreference = "Stop"

Write-Host "=== figma-console-mcp Windows Installer ===" -ForegroundColor Cyan

# ─── 1. Find Node.js ───────────────────────────────────────────────────────────
$NodePath = $null
$candidates = @(
    "C:\Program Files\nodejs\node.exe",
    "C:\Program Files (x86)\nodejs\node.exe",
    "$env:APPDATA\nvm\current\node.exe",
    "$env:ProgramFiles\nodejs\node.exe"
)
foreach ($c in $candidates) {
    if (Test-Path $c) { $NodePath = $c; break }
}
if (-not $NodePath) {
    $NodePath = (Get-Command node -ErrorAction SilentlyContinue)?.Source
}
if (-not $NodePath) {
    Write-Error "Node.js not found. Install it from https://nodejs.org"
    exit 1
}
$NodeDir = Split-Path $NodePath
Write-Host "✓ Node.js found: $NodePath" -ForegroundColor Green

# ─── 2. Add nodejs to PATH for this session ───────────────────────────────────
$env:PATH = "$NodeDir;$env:PATH"
$NpmCmd  = Join-Path $NodeDir "npm.cmd"
$NpxCmd  = Join-Path $NodeDir "npx.cmd"

# ─── 3. Get Figma token ───────────────────────────────────────────────────────
if (-not $FigmaToken) {
    $FigmaToken = Read-Host "Enter your Figma Access Token (starts with figd_)"
}
if (-not $FigmaToken.StartsWith("figd_")) {
    Write-Warning "Token should start with 'figd_'. Continuing anyway..."
}

# ─── 4. Clone or update repo ──────────────────────────────────────────────────
Write-Host "`nCloning figma-console-mcp..." -ForegroundColor Cyan
if (Test-Path $InstallDir) {
    Write-Host "Directory exists, pulling latest..." -ForegroundColor Yellow
    git -C $InstallDir pull
} else {
    git clone https://github.com/southleft/figma-console-mcp.git $InstallDir
}
Write-Host "✓ Repo ready at $InstallDir" -ForegroundColor Green

# ─── 5. Install dependencies and build ───────────────────────────────────────
Write-Host "`nInstalling dependencies..." -ForegroundColor Cyan
Set-Location $InstallDir
& $NpmCmd install --prefer-offline 2>&1 | Select-Object -Last 3

Write-Host "Building..." -ForegroundColor Cyan
& $NpmCmd run build 2>&1 | Select-Object -Last 3
Write-Host "✓ Build complete" -ForegroundColor Green

# ─── 6. Update Claude Code config ────────────────────────────────────────────
Write-Host "`nUpdating Claude Code config..." -ForegroundColor Cyan

$NodeEscaped  = $NodePath  -replace '\\', '\\\\'
$EntryPoint   = Join-Path $InstallDir "dist\local.js"
$EntryEscaped = $EntryPoint -replace '\\', '\\\\'

$config = Get-Content $ClaudeConfig -Raw | ConvertFrom-Json

if (-not $config.mcpServers) {
    $config | Add-Member -NotePropertyName mcpServers -NotePropertyValue ([PSCustomObject]@{})
}

$figmaConsole = [PSCustomObject]@{
    command = $NodePath
    args    = @($EntryPoint)
    env     = [PSCustomObject]@{
        FIGMA_ACCESS_TOKEN = $FigmaToken
        ENABLE_MCP_APPS    = "true"
    }
    type    = "stdio"
}

$config.mcpServers | Add-Member -NotePropertyName "figma-console" -NotePropertyValue $figmaConsole -Force

$config | ConvertTo-Json -Depth 20 | Set-Content $ClaudeConfig -Encoding UTF8
Write-Host "✓ Claude config updated" -ForegroundColor Green

# ─── 7. Summary ──────────────────────────────────────────────────────────────
Write-Host "`n=== Installation Complete ===" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Open Figma Desktop"
Write-Host "  2. Go to: Plugins -> Development -> Import plugin from manifest..."
Write-Host "  3. Select: $InstallDir\figma-desktop-bridge\manifest.json"
Write-Host "  4. Run the plugin: Plugins -> Development -> Figma Desktop Bridge"
Write-Host "  5. Restart Claude Code"
Write-Host ""
Write-Host "Done! figma-console-mcp is ready." -ForegroundColor Cyan
