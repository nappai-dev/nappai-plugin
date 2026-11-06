---
name: nappai-connect
description: Connect this Claude Code to the NappAI MCP server with a platform API key, using `claude mcp add-json` with the key in the `Authorization` header and a 10-minute timeout. Use it when the user asks how to connect, set up or register NappAI, where to put their API key, or when /nappai:status says the server is not registered.
argument-hint: [mcp-url]
allowed-tools: Bash(bash:*)
---

# Connect to the NappAI MCP server

You need **the MCP URL** for the user's deployment; it ends in `/flow-editor-mcp/mcp`. If they
haven't said it, ask — don't guess it and don't use an example one.

## The way to tell them (this is the main one)

One command, pasting the key straight into it. Give them this to run **in their terminal**,
with their URL and their key:

```
claude mcp add-json --scope user nappai \
  '{"type":"http","url":"https://<host>/flow-editor-mcp/mcp","headers":{"Authorization":"Bearer YOUR_API_KEY"},"timeout":600000}'
```

Then they reopen Claude Code and the tools are there. The credential lives in their user
configuration (`~/.claude.json`, mode 600).

Keep the `"timeout"`: Claude Code cuts an MCP call that gets no answer in 60 s, and applying a
big flow or running it can take longer, so without it those calls fail even though the server
finishes them. Also tell them to add `"MCP_TOOL_TIMEOUT": "600000"` to the `env` of
`~/.claude/settings.json` (it applies to all their MCP servers), in case their Claude Code
version ignores the per-server timeout.

It must be a **platform** API key — the one used to call flows over the API — not a session
token. To update a rotated key, remove the server first (`claude mcp remove nappai --scope
user`) and run the command again.

## If they'd rather this plugin did it

The plugin's script registers it the same way, with the same timeout and `MCP_TOOL_TIMEOUT` in
their settings (never lowering a bigger one), and additionally checks the key against the
server **before** storing it, which turns a wrong key into a clear message instead of a server
that fails on every turn:

```
bash "${CLAUDE_PLUGIN_ROOT}/scripts/connect.sh" <URL>
```

It reads the key from `~/.nappai/api-key` (mode 600); if that file isn't there, it prints the
three lines that create it.

## Never ask for the key in the chat

**Don't ask them to paste the API key here, and if they do paste it, don't repeat it and don't
put it in any command.** What is typed in the chat stays in the conversation transcript and is
sent to the model on every turn. The key belongs in their terminal, in the command above.

## Reading the script's output

| It says | What it means |
|---|---|
| `server "nappai" registered` | Done. Tell them to **reopen Claude Code**, then `/nappai:status` |
| `The MCP rejected the credential` | Wrong key for that deployment, or a session token instead of a platform key |
| `Couldn't reach …` | The URL doesn't answer; if it's internal, they need the VPN |
| `I can't find your platform API key` | No key file — it prints both ways to fix it |
