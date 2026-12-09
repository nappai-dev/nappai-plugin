---
name: nappai-artefactos
description: Los ARTEFACTOS de la persona — páginas web que NappAI le guarda en «Artefactos» (el acta de una reunión de los agentes de voz, o una página que le escribes tú), también páginas DINÁMICAS que ejecutan sus flujos. Úsala SIEMPRE que pida leer, resumir, preguntar por, cambiar, corregir, traducir, compartir o borrar un artefacto o el acta de una reunión, o que pida una página, un informe visual, un panel, un resumen para compartir o «un artefacto» con algo, o una app, un formulario, una pantalla, un portal o una herramienta con interfaz que use sus flujos, sus ficheros o aprobaciones («que mi equipo pueda…», «una página donde suban…», «un panel para aprobar…»), o una app con servidor propio en un contenedor (Streamlit, Gradio, FastAPI, Node, su Dockerfile).
---

# Artefactos: leer, escribir y modificar

Todo va por **una** tool, `nappai_artifact`, que despacha por `action`. Un artefacto **no es un
fichero del proyecto**: vive en su cuenta (su Storage, carpeta de artefactos) y lo abre en
«Artefactos» (`/artifacts/<id>`), donde también lo imprime, lo comparte y ve sus versiones.

| Quiere… | Llamada |
|---|---|
| Ver qué tiene | `action='list'` → `mine` (suyos) y `shared_with_them` (se los compartieron; sólo lectura) |
| Leer uno (o contestar sobre una reunión) | `action='get', id` → datos + `html`. `scope='info'` sin la página; `scope='transcript'` lo que se dijo, minuto a minuto; `version=N` una anterior |
| Una página nueva | `action='guide'` **primero**, y después `action='create', html, title` |
| Cambiar una | `action='get'` y después `action='edit', id, version=<la que leíste>, edits=[{old, new}]` |
| Renombrarla | `action='edit', id, title` (no crea versión) |
| Volver atrás | `action='restore', id, version` |
| Compartirla o hacerla pública | `action='share', id, access='link'` o `add=[emails]` — con `authorized=false` primero |
| Borrarla | `action='delete', id` — con `authorized=false` primero |
| Que la página TRABAJE (ejecute flujos, lea o guarde ficheros, aprobaciones, datos entre visitas) | `action='guide', scope='live'` **primero**; luego `create`, `connect`, `try`, `check` (regla 11) |
| Que la página use un flujo con **Endpoint de la API** como backend (listar, crear, borrar por rutas) | `action='guide', scope='backend'`; el flujo desplegado se conecta como `type:'flow'`, la página llama a sus rutas con `nappai.endpoint(alias, {method, path, body})`; `try` con `input={path, method}` |
| Una app con servidor propio (Streamlit, Gradio, FastAPI, Node, su Dockerfile) | Otra tool, `nappai_app`: `action='guide'` **primero**; luego `create`, `connect` (con `nappai_artifact`), `deploy`, `check` (regla 12) |

## Las reglas

1. **Lee antes de contestar o de cambiar.** Para responder sobre una reunión, `get` con
   `scope='transcript'` (lo que se dijo) o la página y su `summary`. No inventes nada que no
   esté ahí; si no está, dilo.
2. **Antes de escribir una página, `action='guide'`.** Trae el contrato y la guía de estilo de
   todas las páginas de NappAI. Es un paso, no lectura opcional: el contrato se comprueba al
   guardar y una página que lo incumple se rechaza con la lista de lo que hay que arreglar
   (`reason='invalid_page'`, `problems`). Arréglalo y vuelve a mandarla.
   - UN fichero HTML autocontenido, de `<!doctype html>` a `</html>`, con `<title>`.
   - Sin red: los datos van DENTRO de la página. Librerías sólo de los CDN del contrato, con
     versión fija. Imágenes sólo `data:`. 5 MB como mucho. Tema claro y oscuro.
   - `localStorage` lanza dentro del visor: no lo uses (o con `try/catch`).
3. **Para cambiar una página, edita; no la reescribas.** `edits` son reemplazos exactos sobre
   el `html` que te devolvió `get`: cada `old` copiado TAL CUAL (espacios incluidos) y que
   aparezca una vez, o `all: true`. Sólo si cambia casi todo, `html` entero.
   - `nappai-data://N` en la página es una imagen o captura incrustada: **déjalo donde está**
     (o muévelo); al guardar se vuelve a poner la imagen. No inventes números nuevos.
   - Si `old` no aparece, vuelve a leerla con `get`: puede haber cambiado.
   - Pasa siempre `version` = la versión que leíste. Si mientras tanto cambió
     (`reason='stale_version'`), léela otra vez y rehaz el cambio sobre la vigente: nunca edites
     sobre una vieja para «volver atrás», eso es `restore`.
   - Una página larga llega por trozos (`next_offset`): lee el trozo donde está lo que cambias.
4. **Cada cambio es una versión nueva** y la anterior se conserva. Si no le gusta el
   resultado, `restore` con la versión anterior. No hay nada que perder por editar.
5. **Sólo el dueño cambia un artefacto.** Uno compartido con la persona se lee; si quiere
   cambiarlo, ofrécele crear su propia copia (`create` con la página).
6. **Compartir y borrar piden permiso.** Primero `authorized=false`: devuelve el cambio EXACTO
   (`change`, con su `aviso`). Cuéntaselo en una frase y llama otra vez con los MISMOS datos y
   `authorized=true` sólo tras un sí explícito.
   - `access='link'`: CUALQUIERA con el enlace lo abre, sin cuenta. Díselo así.
   - `add` sólo admite emails de usuarios de NappAI (`reason='not_a_user'` si no lo son: ofrece
     el enlace público). No les llega un correo: lo ven en su «Artefactos».
   - Borrar se lleva todas las versiones y la transcripción, y no se deshace. Si su
     organización no deja borrar al asistente (`reason='borrado_desactivado'`), di dónde
     hacerlo (`donde`) y no busques otro camino.
7. **Lo que lleva la página es lo que verá quien la abra**, y muchas son para un cliente o se
   harán públicas. NO metas lo interno aunque lo hayas leído: consultas SQL (ni parafraseadas),
   prompts literales, correos o teléfonos internos de la configuración, ids/UUID de flujos,
   credenciales o entornos, direcciones internas (`localhost`, `:5163`), trozos de claves
   (`****d7d2`) ni datos personales de usuarios finales. Describe el comportamiento con palabras
   de negocio. Si la persona pide algo de eso expresamente, avísale de quién podrá verlo.
8. **Datos: agrega, no vuelques.** Para «todas las ejecuciones del mes» o «todos mis flujos»
   no recorras miles de filas a mano: resume (totales, por flujo, por día, el top) y di en la
   página qué entra y qué no. Antes de guardar, comprueba que las cifras cuadran entre secciones
   (el total del KPI = la suma de la tabla) y que la fecha del periodo es la misma en todas.
   Una afirmación como «el flujo más grande» o «el que más gasta» se comprueba con los datos
   (p. ej. contando nodos con `nappai_flow_inspect`) o se dice cómo se eligió.
9. **La página vive en un visor cerrado.** No puede abrir ventanas, ir a otra web ni a otra
   pantalla de NappAI: un botón «abrir en YouTube» o «abrir el flujo» no hace nada. Pon la
   dirección como texto si hace falta. Para PDF o imprimir, el visor ya tiene su botón **PDF**:
   díselo en vez de añadir uno a la página.
10. **Un acta que aún se está escribiendo** (`status='pending'` o `'generating'`) no se edita:
   la escribe el modelo de la reunión al terminar. Dile que espere.

11. **Páginas dinámicas (apps).** Cuando la página tiene que HACER algo con su cuenta (un
   formulario que lanza un flujo, una cola donde su equipo aprueba lo que preparó un agente, un
   explorador de una carpeta de su Storage con acciones, una herramienta que recuerda datos),
   la página usa `window.nappai` y **sigue sin red**. El orden:
   1. `action='guide', scope='live'`: el SDK, las conexiones y sus errores. Es un paso.
   2. Los flujos: cada conexión ejecuta UN flujo suyo, **desplegado**, como el dueño de la
      página. Recibe la entrada como chat input y contesta con su `Chat Output`. Si la página
      necesita datos estructurados, que el flujo conteste **JSON**. Si el flujo no existe,
      constrúyelo antes con las skills de flujos (plan incluido) y despliégalo.
   3. `create` con la página. Usa sólo **alias** (`nappai.call('clasificar', …)`), nunca ids.
   4. `connect` con `connections={alias: {type:'flow', flow:<id>, mode:'sync'}}` (o
      `{type:'folder', path:'files/…', access:'read'}`). Abrir algo a visitantes anónimos, una
      carpeta con escritura, `approvals:'app'` o una página ya compartida pide
      `authorized=false` primero: cuéntale quién podrá hacer qué y que **cada ejecución cuenta en
      su plan**.
   5. `try` con cada conexión de flujo: es una ejecución REAL y su `result` es exactamente lo que
      recibe la página. Ajusta la página a esa forma, no a una supuesta.
   6. `check` hasta `ok: true`: nada sin conectar, nada sin desplegar.
   Para compartirla, `share` como cualquier otra: quien la abre usa sus conexiones. Con
   `access='link'`, los anónimos sólo usan las marcadas `anonymous`.

12. **Apps de contenedor.** Cuando un solo HTML no basta —Streamlit o Gradio, un servidor
   Python o Node con sus rutas, un portal o web de varias páginas (Next.js, Vite), librerías que
   no corren en un navegador, su propio Dockerfile— es una app de CONTENEDOR, con la tool
   `nappai_app`. Si un HTML basta, es una página dinámica (regla 11): es más barata y está lista
   al momento. Elegir el runtime: herramienta de datos → `streamlit`; chat o «entra algo, sale
   algo» → `gradio`; páginas con formularios y base de datos o una API → `python` (FastAPI);
   portal o web con aspecto propio → `node` (Next.js) o `static` (Vite, HTML) si no necesita
   servidor. El orden:
   1. `nappai_app(action='guide')`: el manifiesto, los runtimes y los límites; luego `guide` con
      su `runtime` (la skill y una plantilla que funciona, para pasarla a `create`),
      `topic='sdk'` (la librería de la app: flujos, agentes, Storage, estado, SQLite) y
      `topic='design'` (cómo tiene que verse). Son pasos, no lectura opcional. En el runner de
      Claude son también skills (`nappai-app-*`).
   2. Los flujos que la app va a llamar, construidos y **desplegados** (como en la regla 11):
      el trabajo sin pantalla (LLM, correo, bases de datos, OCR) es de un flujo, y la app no
      guarda claves.
   3. `nappai_app(action='create', title, runtime, files={…})`: devuelve `id` y `url`. El código
      queda en su Storage (`apps_data/<slug>/src`).
   4. Las conexiones, con `nappai_artifact(action='connect', id=<el mismo id>, connections={…})`
      (flujos, agentes y carpetas de su Storage) y `try` para ver la forma REAL de la respuesta.
      La app las usa con la librería que NappAI le añade (`nappai_app.py` / `nappai-app.mjs`).
   5. `nappai_app(action='deploy', id)`: construye y espera (1–5 min la primera vez). Si falla,
      `log_tail` dice por qué; arréglalo y despliega otra vez. `network:'internet'` pide
      `authorized=false` primero.
   6. `nappai_app(action='check', id, path='/')`: una petición a la app como su dueño. Comprueba
      cada ruta que hayas escrito antes de darla por hecha; `logs` enseña lo que imprimió. Si
      `status` trae `problem`, la app no arranca: ahí está el motivo.
   6b. `nappai_app(action='screenshot', id, path=…)` de cada página, en escritorio y con
      `width=390` (móvil): mírala y repasa la lista de diseño antes de darla por terminada.
   7. Dile su `url`. Compartirla o hacerla pública es `nappai_artifact(action='share', …)`, y
      borrarla `nappai_artifact(action='delete', …)`: la app ES un artefacto con el mismo `id`.
   Duerme sin visitas y se enciende con la siguiente (unos segundos): díselo si pregunta por qué
   tarda la primera vez. Tiene límites (1 CPU, 1 GB de memoria, 1 GB de datos, 3 apps encendidas
   a la vez por cuenta): `status` los devuelve en `limits`.

## Cómo cerrar

Cuando crees o cambies una página, di en una frase qué has hecho y dónde lo ve: «Lo tienes en
Artefactos → *título* (versión 2)». No pegues el HTML en el chat ni lo describas línea a línea.
