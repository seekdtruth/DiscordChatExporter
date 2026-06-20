const { spawn } = require("child_process");
const fs = require("fs");
const path = require("path");
const os = require("os");

const settingsPath =
  process.env.DISCORD_MCP_SETTINGS ||
  path.join(os.homedir(), "discord-mcp-settings.json");

let discordToken = process.env.DISCORD_TOKEN;
try {
  const settings = JSON.parse(fs.readFileSync(settingsPath, "utf8"));
  if (settings.token) discordToken = settings.token;
} catch (e) {
  process.stderr.write(
    `[discord-mcp] Could not read settings file: ${e.message}\n`
  );
}

if (!discordToken) {
  process.stderr.write(
    "[discord-mcp] ERROR: DISCORD_TOKEN not found in settings file or environment.\n" +
      `[discord-mcp] Create ${settingsPath} with a "token" field, or set DISCORD_TOKEN env var.\n`
  );
  process.exit(1);
}

const exePath =
  process.env.DISCORD_MCP_EXE_PATH ||
  path.join(__dirname, "bin", "DiscordChatExporter.Mcp.exe");

process.stderr.write(`[discord-mcp] Starting: ${exePath}\n`);

const server = spawn(exePath, [], {
  stdio: ["pipe", "pipe", "pipe"],
  env: {
    ...process.env,
    DISCORD_MCP_SETTINGS: settingsPath,
    DISCORD_TOKEN: discordToken
  }
});

server.on("error", err => {
  process.stderr.write(`[discord-mcp] spawn error: ${err.message}\n`);
  process.exit(1);
});

server.on("exit", (code, signal) => {
  process.stderr.write(`[discord-mcp] exited code=${code} signal=${signal}\n`);
  process.exit(code ?? 1);
});

process.stdin.pipe(server.stdin);
server.stdout.pipe(process.stdout);
server.stderr.on("data", data => process.stderr.write(data));
process.stdin.on("end", () => server.stdin.end());
