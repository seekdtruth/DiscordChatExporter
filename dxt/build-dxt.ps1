# Builds and packages the Discord MCP server as a .dxt for Claude Desktop.
# Run from any directory: .\dxt\build-dxt.ps1
#
# Output: discord-mcp.dxt in the repo root — drag it into Claude Desktop to install.
#
# On a new machine, create ~/discord-mcp-settings.json before installing:
# {
#   "token": "YOUR_DISCORD_TOKEN",
#   "allowedGuilds": ["YOUR_GUILD_ID"],
#   "guildsAllowingAllChannels": ["YOUR_GUILD_ID"],
#   "allowedChannels": [],
#   "discoveryMode": false
# }

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path $PSScriptRoot -Parent
$dxtDir   = $PSScriptRoot
$binDir   = Join-Path $dxtDir "bin"
$output   = Join-Path $repoRoot "discord-mcp.dxt"

Write-Host "Publishing DiscordChatExporter.Mcp (self-contained, win-x64)..."
dotnet publish "$repoRoot/DiscordChatExporter.Mcp" `
    -r win-x64 `
    --self-contained `
    -c Release `
    -p:PublishSingleFile=true `
    -p:CSharpier_Bypass=true `
    -o "$binDir"

if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Packaging $output..."
if (Test-Path $output) { Remove-Item $output }

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open($output, "Create")

foreach ($name in @("index.js", "manifest.json")) {
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
        $zip, (Join-Path $dxtDir $name), $name) | Out-Null
}

foreach ($f in (Get-ChildItem $binDir -Recurse -File)) {
    $entry = "bin/" + $f.FullName.Substring($binDir.Length + 1).Replace('\', '/')
    [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
        $zip, $f.FullName, $entry) | Out-Null
}

$zip.Dispose()

$size = [math]::Round((Get-Item $output).Length / 1MB, 1)
Write-Host "Done: $output ($size MB)"
Write-Host "Drag discord-mcp.dxt into Claude Desktop to install."
