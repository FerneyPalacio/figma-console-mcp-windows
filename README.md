# figma-console-mcp — Windows Setup Guide

Quick installer for [figma-console-mcp](https://github.com/southleft/figma-console-mcp) on Windows, resolving common path and npm issues.

## Prerequisites

- [Node.js 18+](https://nodejs.org) (verify: `node --version`)
- [Git](https://git-scm.com/download/win)
- [Figma Desktop](https://www.figma.com/downloads/)
- Claude Code CLI

## Quick Install (PowerShell)

```powershell
# 1. Download and run the installer
powershell -ExecutionPolicy Bypass -File install.ps1 -FigmaToken "figd_YOUR_TOKEN_HERE"
```

Or interactive (will prompt for token):

```powershell
powershell -ExecutionPolicy Bypass -File install.ps1
```

## What the installer does

1. **Finds Node.js** — searches common install paths (`C:\Program Files\nodejs`, nvm, etc.)
2. **Fixes PATH** — adds nodejs directory to PATH for the session (fixes `node: command not found`)
3. **Clones the repo** — to `%USERPROFILE%\figma-console-mcp`
4. **Installs & builds** — runs `npm install` and `npm run build` with correct PATH
5. **Updates Claude config** — adds `figma-console` to `~/.claude.json` using the local build (avoids `npx` + spaces-in-path issues)

## Windows-specific issues solved

| Issue | Root Cause | Fix |
|-------|-----------|-----|
| `node: command not found` in Git Bash | `C:\Program Files\nodejs` not in Git Bash PATH | Explicitly set PATH before npm commands |
| `spawn npx ENOENT` | `.cmd` files can't be spawned directly in Node.js | Use local build + full `node.exe` path |
| `npm install` fails with "node not recognized" | npm calls `node` internally via `cmd.exe` | Add nodejs dir to `%PATH%` before running npm |
| `npx` path with spaces | `C:\Program Files\` has a space | Use local build (`dist/local.js`) instead of npx |

## Manual Install (if script fails)

### Step 1 — Clone and build

Open **PowerShell** or **Command Prompt**:

```powershell
# Find your nodejs directory
where.exe node

# Set PATH (replace with your actual path)
$env:PATH = "C:\Program Files\nodejs;$env:PATH"

# Clone
git clone https://github.com/southleft/figma-console-mcp.git "$env:USERPROFILE\figma-console-mcp"
cd "$env:USERPROFILE\figma-console-mcp"

# Install and build
npm install
npm run build
```

### Step 2 — Add to Claude Code config

Edit `%USERPROFILE%\.claude.json` and add to `mcpServers`:

```json
{
  "mcpServers": {
    "figma-console": {
      "command": "C:\\Program Files\\nodejs\\node.exe",
      "args": ["C:\\Users\\YOUR_USERNAME\\figma-console-mcp\\dist\\local.js"],
      "env": {
        "FIGMA_ACCESS_TOKEN": "figd_YOUR_TOKEN_HERE",
        "ENABLE_MCP_APPS": "true"
      },
      "type": "stdio"
    }
  }
}
```

### Step 3 — Install the Figma Desktop Bridge plugin

1. Open **Figma Desktop**
2. Go to **Plugins → Development → Import plugin from manifest...**
3. Select `%USERPROFILE%\figma-console-mcp\figma-desktop-bridge\manifest.json`
4. Run the plugin: **Plugins → Development → Figma Desktop Bridge**

### Step 4 — Restart Claude Code

Close and reopen Claude Code. The `figma-console` MCP tools will now be available.

## Figma Token Scopes

When creating your token at **Figma → Settings → Security → Personal access tokens**:

| Scope | Required |
|-------|----------|
| `file_content:read` | Yes |
| `file_metadata:read` | Yes |
| `library_assets:read` | Yes |
| `library_content:read` | Yes |
| `file_comments:read/write` | Optional |

> Write operations (create shapes, variables) go through the Desktop Bridge plugin, not the REST API — no write scopes needed on the token.

## Troubleshooting

**"Cannot connect to Figma Desktop"**
→ Open the Desktop Bridge plugin in Figma: Plugins → Development → Figma Desktop Bridge

**"figma-console tools not available in Claude"**
→ Restart Claude Code after updating the config

**"npm: node not recognized"**
→ Run in PowerShell: `$env:PATH = "C:\Program Files\nodejs;$env:PATH"` then retry

**Plugin not connecting to new MCP port**
→ Close and reopen the Desktop Bridge plugin in Figma to trigger a port rescan (scans 9223–9232)
