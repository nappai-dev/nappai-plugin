#!/usr/bin/env bash
# Registers the NappAI MCP server in Claude Code, with no environment variables involved.
#
#   scripts/connect.sh <mcp-url>
#
# Este script es la comodidad, no el mecanismo: hace lo mismo que un `claude mcp add` a mano,
# más comprobar la credencial ANTES de guardarla. Ver el README.
set -uo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

URL="${1:-}"
if [ -z "${URL}" ]; then
  echo "[nappai] Missing the MCP URL. For example:" >&2
  echo "         scripts/connect.sh https://<host>/flow-editor-mcp/mcp" >&2
  exit 64
fi
case "${URL}" in
  */flow-editor-mcp/mcp) ;;
  *)
    # La otra superficie (`/assistant-mcp/mcp`) publica las mismas tools pero aísla el lienzo
    # del chat y descarta los efectos: se construiría bien y no se vería moverse nada.
    echo "[nappai] Warning: the URL doesn't end in /flow-editor-mcp/mcp, which is the external" >&2
    echo "[nappai] client surface. Carry on if that's deliberate." >&2
    ;;
esac

# shellcheck source=./credential.sh
source "${DIR}/credential.sh" || exit 78

NAME="${NAPPAI_MCP_NAME:-nappai}"

# La credencial se comprueba ANTES de tocar la configuración. Guardar primero y descubrirlo
# luego deja un servidor que aparece en la lista y falla en cada turno.
code="$(curl -s -o /dev/null -w '%{http_code}' -m 20 -X POST "${URL}" \
  -H "Authorization: Bearer ${NAPPAI_KEY}" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"nappai-plugin","version":"1"}}}' 2>/dev/null)"

case "${code}" in
  200) echo "[nappai] the credential works against ${URL}" ;;
  401|403)
    echo "[nappai] The MCP rejected the credential (HTTP ${code}). It must be a PLATFORM API" >&2
    echo "[nappai] key — the one you call flows with — not a session token." >&2
    exit 77 ;;
  000)
    echo "[nappai] Couldn't reach ${URL}. If that's an internal address, you need the VPN." >&2
    exit 69 ;;
  *)
    echo "[nappai] Unexpected reply from the MCP (HTTP ${code}); leaving your config alone." >&2
    exit 69 ;;
esac

# `remove` primero para que volver a ejecutarlo ACTUALICE en vez de fallar por duplicado: es lo
# que se hace al rotar la key, y es cuando más molesta un error.
#
# Con `"timeout"` de 10 min, el tope de una ejecución en el servidor. Claude Code corta un POST
# al MCP si en 60 s no le llegan las cabeceras, y por eso fallaban las llamadas largas (aplicar
# un flujo grande, ejecutarlo) aunque el servidor las terminara bien (Westfield, 04 y 05-11-2026).
# `claude mcp add` no tiene opción de timeout; `add-json` guarda la entrada entera.
TIMEOUT_MS=600000
claude mcp remove "${NAME}" --scope user >/dev/null 2>&1 || true
ENTRY="$(printf '{"type":"http","url":"%s","headers":{"Authorization":"Bearer %s"},"timeout":%s}' \
  "${URL}" "${NAPPAI_KEY}" "${TIMEOUT_MS}")"
if claude mcp add-json --scope user "${NAME}" "${ENTRY}" >/dev/null 2>&1; then
  echo "[nappai] server \"${NAME}\" registered in your user configuration (timeout ${TIMEOUT_MS} ms)."
else
  echo "[nappai] Couldn't register the server. Try it directly:" >&2
  echo "         claude mcp add-json --scope user ${NAME} '{\"type\":\"http\",\"url\":\"${URL}\",\"headers\":{\"Authorization\":\"Bearer YOUR_API_KEY\"},\"timeout\":${TIMEOUT_MS}}'" >&2
  exit 70
fi

# Y MCP_TOOL_TIMEOUT en el `env` de los settings de usuario, por si una versión de Claude Code
# no respeta el timeout de la entrada. Afecta a todos los MCP; nunca lo BAJA si ya era mayor.
SETTINGS="${HOME}/.claude/settings.json"
if command -v python3 >/dev/null 2>&1; then
  python3 - "${SETTINGS}" "${TIMEOUT_MS}" <<'PY' && echo "[nappai] MCP_TOOL_TIMEOUT set to ${TIMEOUT_MS} in ${SETTINGS}."
import json, os, sys
path, ms = sys.argv[1], int(sys.argv[2])
data = {}
if os.path.exists(path):
    with open(path) as f:
        data = json.load(f)
env = data.setdefault("env", {})
try:
    actual = int(env.get("MCP_TOOL_TIMEOUT", 0))
except (TypeError, ValueError):
    actual = 0
if actual < ms:
    env["MCP_TOOL_TIMEOUT"] = str(ms)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        json.dump(data, f, indent=2)
        f.write("\n")
PY
else
  echo "[nappai] Add this to the \"env\" of ${SETTINGS} (no python3 here to do it for you):" >&2
  echo "         \"MCP_TOOL_TIMEOUT\": \"${TIMEOUT_MS}\"" >&2
fi
echo "[nappai] Reopen Claude Code so the session picks it up."
