---
name: nappai-artefactos
description: Los ARTEFACTOS de la persona — páginas web que NappAI le guarda en «Artefactos» (el acta de una reunión de los agentes de voz, o una página que le escribes tú). Úsala SIEMPRE que pida leer, resumir, preguntar por, cambiar, corregir, traducir, compartir o borrar un artefacto o el acta de una reunión, o que pida una página, un informe visual, un panel, un resumen para compartir o «un artefacto» con algo.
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

## Cómo cerrar

Cuando crees o cambies una página, di en una frase qué has hecho y dónde lo ve: «Lo tienes en
Artefactos → *título* (versión 2)». No pegues el HTML en el chat ni lo describas línea a línea.
