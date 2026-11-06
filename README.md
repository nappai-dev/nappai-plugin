# Plugin de NappAI para Claude Code

Trae las skills con las que el asistente de NappAI construye flujos —planificar, investigar el
catálogo, construir y arreglar, y además migrar desde n8n, Make o Zapier, montar un RAG o un
agente de voz y llevar la cuenta— y los comandos para conectar el MCP de la plataforma, que es
lo que convierte esas instrucciones en cambios reales sobre un lienzo.

Los comandos de conexión son de **Claude Code** (usan `claude mcp add`). Las skills valen también
en Claude (cowork); allí el MCP se añade como conector: ver [Desde cowork](#desde-cowork).

## Instalar

Dos vías. La primera, desde el repositorio del plugin en GitHub:

```sh
claude plugin marketplace add nappai-dev/nappai-plugin
claude plugin install nappai@napptilus
```

La segunda, desde el propio despliegue, con tu API key de plataforma:

```sh
curl -fsSL -H "x-api-key: $NAPPAI_API_KEY" \
  https://<host>/api/v2/claude-plugin/nappai.tar.gz | tar xz -C ~/.claude/skills/
```

Traen lo mismo. La diferencia es que la primera se puede actualizar sola y la segunda sólo
repitiendo el `curl`.

### Que se actualice solo

Claude Code no actualiza solo los plugins de marketplaces de terceros: hay que activarlo una vez.
En una sesión, `/plugin` → **Marketplaces** → `napptilus` → **Enable auto-update**. O, en
`~/.claude/settings.json`, añade `"autoUpdate": true` a la entrada que dejó el
`marketplace add`:

```json
"extraKnownMarketplaces": {
  "napptilus": {
    "source": { "source": "github", "repo": "nappai-dev/nappai-plugin" },
    "autoUpdate": true
  }
}
```

Con eso, al poco de empezar cada sesión Claude Code mira si hay versión nueva y la descarga; se
carga en la sesión siguiente o con `/reload-plugins`. Sin activarlo, `claude plugin update
nappai@napptilus` la trae a mano.

### Si lo instalaste desde `Kosmo00/nappai-plugin`

El plugin se mudó a `nappai-dev/nappai-plugin`. El repositorio antiguo ya sólo redirige aquí, así
que tu instalación sigue recibiendo versiones nuevas (`claude plugin marketplace update napptilus`
y `claude plugin update nappai@napptilus`). Pero conviene apuntar al nuevo, porque el antiguo
dejará de mantenerse:

```sh
claude plugin marketplace remove napptilus      # desinstala el plugin; el MCP no se toca
claude plugin marketplace add nappai-dev/nappai-plugin
claude plugin install nappai@napptilus
```

Y vuelve a activar la actualización automática, que va con el marketplace.

## Poner en marcha

**Un comando, con la API key pegada dentro.** Es la forma principal y no necesita nada más:

```sh
claude mcp add-json --scope user nappai \
  '{"type":"http","url":"https://<host>/flow-editor-mcp/mcp","headers":{"Authorization":"Bearer PEGA_TU_API_KEY"},"timeout":600000}'
```

Sustituye `<host>` por el de tu despliegue (en desarrollo, `http://localhost:5163`) y
`PEGA_TU_API_KEY` por tu API key **de plataforma** — la misma con la que se llaman los flujos
por API, no un token de sesión. Después **reabre Claude Code** y comprueba con `/nappai:status`.

La credencial queda en tu configuración de usuario (`~/.claude.json`, permisos 600), y volver a
ejecutar el comando **reemplaza** el registro: es también la forma de actualizar una key rotada
(antes, `claude mcp remove nappai --scope user`).

**El `"timeout"` de 10 minutos importa.** Claude Code corta una llamada al MCP si en 60 s no
recibe respuesta, y aplicar un flujo grande o ejecutarlo puede tardar más: sin él, la llamada
falla aunque el servidor la termine bien. Por si tu versión de Claude Code no lo respeta, añade
también esto al `env` de `~/.claude/settings.json` (afecta a todos tus MCP):

```json
{ "env": { "MCP_TOOL_TIMEOUT": "600000" } }
```

`/nappai:connect` hace las dos cosas por ti.

> Al pegar la key en la consola queda en el historial del shell. Para evitarlo, escribe la línea
> empezando con un espacio (con `HISTCONTROL=ignorespace` en bash o `setopt HIST_IGNORE_SPACE`
> en zsh), o bórrala después con `history -d <número>`.

### Si prefieres que el plugin lo haga

Registra el servidor igual, con el mismo timeout y `MCP_TOOL_TIMEOUT` en tus settings (nunca lo
baja si ya era mayor), y además comprueba la key contra el servidor **antes** de
guardarla, así que una key equivocada da un mensaje claro en vez de un servidor que falla en
cada turno:

```sh
mkdir -p ~/.nappai
printf '%s' 'PEGA_TU_API_KEY' > ~/.nappai/api-key
chmod 600 ~/.nappai/api-key
```

y dentro de Claude Code:

```
/nappai:connect https://<host>/flow-editor-mcp/mcp
```

El `printf` en vez de `echo` es a propósito: con `echo` el fichero se queda con un salto de
línea al final, y la cabecera saldría con ese salto dentro, lo que da un 401 que no se parece en nada a la
causa.

**No escribas la key en el chat**: lo que se teclea ahí queda en la transcripción de la
conversación y viaja al modelo en cada turno.

### Desde cowork

En Claude (la app y cowork) el plugin llega desde la biblioteca de tu organización y trae las
skills, pero `/nappai:connect` no sirve: no hay `claude mcp add`. El MCP se añade como
**conector** en claude.ai (*Configuración → Conectores → Añadir conector personalizado*) con la
URL `https://<host>/flow-editor-mcp/mcp`, y se inicia sesión con tu cuenta de NappAI.

Un conector sólo hace OAuth: no puede mandar la API key. Para eso el despliegue tiene que tener
configurados `NAPPAI_MCP_OAUTH_ISSUER` (el IdentityServer) y `NAPPAI_MCP_PUBLIC_URL` (la URL
pública del MCP); sin ellos el servidor contesta 401 y el conector no encuentra dónde iniciar
sesión. Se comprueba con `curl https://<host>/.well-known/oauth-protected-resource/flow-editor-mcp/mcp`,
que debe devolver un JSON con `authorization_servers`.

## Los comandos

| Comando | Qué hace |
|---|---|
| `/nappai:connect [url]` | Registra el MCP con tu API key, validándola antes. Repetirlo **actualiza** la credencial, no duplica el servidor |
| `/nappai:status` | Si el plugin está cargado, si el servidor está registrado, si contesta y de dónde sale la credencial. Las cabeceras salen tapadas |
| `/nappai:disconnect` | Retira el servidor (`claude mcp remove nappai --scope user`). No borra el fichero de la key |

## Qué hace cada skill

| Skill | Cuándo entra |
|---|---|
| `nappai-plan` | Siempre primero: convierte el encargo en un plan y pide conformidad antes de tocar el lienzo |
| `nappai-researcher` | Cuando hay que averiguar qué componente existe o qué espera de verdad una API |
| `nappai-flow-builder` | Montar y configurar: topología, campos, `operation`, código y prompts |
| `nappai-fixer` | Cuando el flujo ya está montado y falla: ejecutar, leer la traza y corregir |
| `nappai-importar` | Para traer un flujo de n8n, Make o Zapier: lo traduce, lo construye y prueba que hace lo mismo |
| `nappai-rag` | Un agente que responde desde documentos: elige las técnicas de recuperación y demuestra que mejoran a la básica |
| `nappai-voz` | Agentes de voz: atender llamadas, centralitas, llamadas salientes, publicarlos y probarlos |
| `nappai-plataforma` | La cuenta fuera del lienzo: API keys, equipo, consumo, compartir, credenciales, entornos y qué depende de qué |

Se cargan solas cuando hacen falta; no hay que invocarlas.

## Desinstalar

```sh
claude mcp remove nappai --scope user      # el servidor
claude plugin uninstall nappai@napptilus   # el plugin, si vino del marketplace
rm -rf ~/.claude/skills/nappai             # el plugin, si vino del tar
rm ~/.nappai/api-key                       # la key, si la dejaste en el fichero
```

---

## Para quien mantiene esto

Este directorio es la FUENTE. Lo que hay aquí:

| | |
|---|---|
| `plugin.json` | La ficha del plugin: nombre, versión, descripción, autor. **El único sitio** donde se toca la versión |
| `commands/` | Los `/nappai:*` que ve la persona |
| `scripts/` | Lo que ejecutan. La lógica vive aquí, para que se pueda probar sin un modelo delante |
| `hooks/` | El aviso de arranque cuando el MCP no está registrado |
| | *La superficie de cara al usuario —comandos, mensajes de los scripts— está en inglés; los comentarios de mantenimiento, en español, como el resto del repositorio* |
| `mcp.ejemplo.json` | **Plantilla, no se empaqueta.** Para Claude Desktop/Cowork, donde el MCP no se registra con `claude mcp add` sino por configuración gestionada (headers, headersHelper u OAuth) |
| `README.md` | Esto, que viaja dentro del paquete |
| `sincroniza.py` | Publica el plugin en su repositorio de distribución |

Las skills **no están aquí**: viven en `.claude/skills/` del repositorio, que son las mismas que
el Dockerfile del runner copia a `/workspace/.claude/skills/`. Un solo sitio donde mantenerlas.
Las que no viajan (las de desarrollo del repo y `nappai-video`, que sólo funciona dentro del
runner) están en `_FUERA_DEL_PLUGIN`, en `nappai/api/v2/claude_plugin.py`.

Para publicar una versión nueva: subir `version` en `plugin.json`, y

> **La versión manda.** Claude Code sólo entrega una actualización cuando cambia `version`: con
> la misma versión y contenido nuevo, nadie la recibe, tampoco quien tiene la actualización
> automática. Por eso `sincroniza.py` se niega a publicar cambios sin subirla.

```sh
python nappai-plugin/sincroniza.py ../nappai-plugin   # el repositorio de distribución
cd ../nappai-plugin && git add -A && git commit && git push
```

El script no copia nada a mano: le pide el paquete al mismo código que sirve
`GET /api/v2/claude-plugin` y lo desempaqueta, así que lo publicado es byte a byte lo que
descarga quien usa el endpoint. No hay dos generadores que puedan discrepar, y por eso tampoco
hay que acordarse de sincronizar dos formatos cuando cambie la estructura del plugin.
