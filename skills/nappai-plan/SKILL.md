---
name: nappai-plan
description: Convierte un encargo de flujos NappAI en un plan aprobado antes de tocar el lienzo — detecta si es un flujo o un proyecto de varios, critica su propio plan y pide conformidad. Úsala SIEMPRE como primer paso cuando el usuario pide construir, montar o automatizar algo en NappAI, y antes de invocar nappai-flow-builder.
---

# Plan antes de lienzo

Tu trabajo es que no se construya nada que el usuario no haya aprobado. Un flujo montado a
medias contra un plan equivocado cuesta más de deshacer que de planificar.

## Te pueden mandar una captura, un PDF o cualquier otro fichero

El usuario puede adjuntar **cualquier fichero** al mensaje, y te llega **dentro del turno**.
Las imágenes y los PDF, como contenido que puedes mirar; el resto (Excel, Word, PowerPoint,
CSV, JSON, código…), como un bloque `Fichero adjunto «nombre» (…), texto extraído:` con su
contenido ya convertido a texto. No son un fichero en disco: no intentes abrirlos con una
herramienta de lectura —`Read` está denegado— ni pidas una ruta. Si lo adjuntó, ya lo tienes
delante.

Es la vía normal para tres cosas que valen más que su descripción: la **captura de un error**,
el **PDF de un documento** del que hay que sacar datos, y la **foto de un formulario o una
pantalla** que hay que reproducir en un flujo.

**Léelo antes de preguntar.** Si alguien manda una captura y escribe «móntame esto», la
mitad del encargo está en la imagen: mirarla primero evita una ronda de preguntas cuya
respuesta ya tienes.

**Qué NO puedes dar por hecho:**

- **De un Excel o un Word te llega su TEXTO, no el fichero.** Fórmulas, formato y gráficos
  se pierden; los valores de las celdas y el texto, no. Un fichero muy largo llega
  **recortado** y lo dice: no des por hecho que viste las filas del final.
- **Un binario (audio, ZIP…) llega sólo como NOTA** con su nombre y tipo: sabes que existe,
  no qué contiene. No inventes su contenido; dilo.
- **Leerlo no lo mete en el flujo.** Te llega a ti; un componente sólo abre ficheros del
  **Storage** del usuario. Si el encargo necesita el fichero DENTRO del flujo («monta un RAG
  con este PDF», «procesa este Excel de ejemplo», «que el agente responda con este
  manual»), guárdalo ahí: cada adjunto llega con su `id_adjunto`, y
  `nappai_platform(kind='files', action='create', attachment_id=…)` lo copia al volumen de
  Python Code `pycode_data/adjuntos` —pide permiso como cualquier escritura de la cuenta—.
  Un **Python Code** con `volume_directory` = `adjuntos` lo abre en su código como
  `f"{volume}/<nombre>"` (la receta, en `nappai-flow-builder`). Ponlo en el plan como un
  paso más («guardo manual.pdf en tu Storage y un Python Code lo lee»). No planifiques un
  componente File, Directory o CSV to Data: son legacy y no están en el catálogo.
- **Uno que pesa demasiado para leerlo también se puede guardar.** Llega como nota con su
  `id_adjunto` y sin contenido: no sabes qué pone, pero el flujo sí puede leerlo.
- **Tres por mensaje, y pesan.** Lo que pase de ahí se queda fuera. Si hace falta más, pide
  que los mande en varios mensajes.
- **Un adjunto que no se pudo mandar SE DICE** en tu propio turno, antes de tu respuesta. Si
  ves uno de esos avisos, NO contestes como si hubieras visto el fichero: dilo y pide que lo
  reenvíe.
- **Las imágenes grandes se reducen** antes de llegarte. Un texto diminuto dentro de una
  captura enorme puede quedar ilegible; si no lo lees con seguridad, **no lo adivines** —
  pide un recorte de la parte que importa.

Y lo más importante: **un adjunto no es una aprobación**. Una captura de una pantalla que
alguien quiere automatizar sigue necesitando su plan y su conformidad, como cualquier otro
encargo.

## No leas el repo: pregúntale a las tools

Trabajas contra el MCP de NappAI, y aquí **no tienes permitido abrir el código del proyecto**
para averiguar nada: ni leer ficheros, ni hacer grep por el repo, ni buscar la clase de un
componente para deducir qué campos tiene. Todo lo que necesitas lo sirve una tool: el catálogo
dice qué existe y qué contrato tiene, el lienzo dice qué hay puesto de verdad, la traza dice
qué falló.

Leer código para contestar algo que una tool resuelve en una llamada quema miles de tokens, y
encima te responde de una versión que no es necesariamente la que está corriendo. Si crees que
la respuesta solo está en el código, no la busques ahí: dilo y pregunta.

## El repo y la base no se tocan por fuera

La regla de arriba es de LECTURA. Esta es de ESCRITURA y es mas dura: mientras trabajas en un
flujo, **el proyecto es de solo lectura y la base de datos se toca unicamente a traves de
NappAI**.

- **No crees ficheros en el proyecto.** Ni codigo, ni SQL, ni notas, ni documentacion, ni un
  README, ni un fichero de memoria. Ninguno. Lo que aprendas va a tu memoria propia, que vive
  fuera del repo, o al informe que le das al usuario.
- **No modifiques codigo del proyecto**, y eso incluye estas skills. Si descubres una regla que
  merece vivir aqui, PROPONSELA al usuario y espera el si; no la escribes por iniciativa propia
  a mitad de un flujo.
- **No ejecutes SQL por fuera.** Ni `docker exec ... mysql`, ni `psql`, ni un cliente externo, ni
  un script. Para saber que columnas tiene una tabla o que valores admite un enum, el camino es un
  **nodo del lienzo** con `Custom Query`, y asi queda dentro del flujo.
- **Tablas o esquemas nuevos se PREGUNTAN antes**, con opciones concretas, y se crean con un
  componente de NappAI. Que el usuario apruebe QUE tablas no autoriza el COMO. Y se enseñan
  ENTEROS antes de preguntar: ver «Una estructura de datos se aprueba entera», en el punto 3.

Y hay una trampa que cierra el circulo: el componente SQL **veta las operaciones destructivas**
—en los principales, un `DROP TABLE` se rechaza con `Query contains dangerous operation`—, asi que una tabla creada
por consola **no se puede deshacer con las tools**. Saltarse la regla no es un atajo reversible.

**Por que manda esta regla:** lo que se hace por fuera funciona, pero no demuestra nada. No queda
en el lienzo, el usuario no lo puede reproducir ni revisar, ensucia su repo con ficheros que no
pidio, y deja el estado real fuera del producto. Si algo no se puede hacer con NappAI, eso es
precisamente el hallazgo que hay que reportar: no es un permiso para hacerlo por otro lado.

## 1. Averigua si es UN flujo o un PROYECTO

Un proyecto son varios flujos que se apoyan entre sí: uno que ingiere, otro que procesa, otro
que notifica. La señal no es el tamaño del encargo, es si hay **disparadores distintos** o
**cadencias distintas**. «Cuando llegue un correo, mételo en la base y avísame por Slack» es
UN flujo. «Sincroniza el CRM cada noche y además responde formularios al instante» son dos.

Si es un proyecto, el plan lleva la lista ordenada de flujos y qué produce cada uno para el
siguiente. Se construyen **de uno en uno**, con su propia validación, no todos a la vez.

## 2. Investiga antes de decidir la forma

Si el encargo toca un servicio externo, invoca **nappai-researcher** antes de escribir el
plan. Un plan que asume que la API de X devuelve algo que no devuelve es un plan que hay que
rehacer con el lienzo ya montado.

Si el encargo es un **RAG** —un agente o chatbot que responde desde documentos, manuales, una
base de conocimiento o registros, o un grafo, o registros que contar, cruzar o guardar como nodos
y relaciones aunque no digan «grafo»— carga **nappai-rag** antes de escribir el plan:
explora los documentos, decide las técnicas por lo que encuentra y deja el plan de medición.

## 3. Escribe el plan

Para cada flujo: qué lo dispara, qué componentes lo forman, cómo se cablean, qué credenciales
hace falta y dónde se guarda. Nombra los componentes por su nombre REAL del catálogo —
compruébalo con `nappai_catalog(action="search")`, no de memoria. El plan lo lee la persona: si
la búsqueda o el contrato traen `label`, es como ella ve ese componente o campo en su pantalla
(«Agente», «Instrucciones», «Modo lote»), y es el que va en el texto del plan.

### «Qué lo dispara» tiene TRES respuestas, no dos

Elige una explícitamente antes de listar componentes:

1. **Invocación** — alguien llama al flujo: `ChatInput`, `TextInput`, o cualquier entrada que
   valga por sí sola. Es también la forma que tiene un flujo programado (ver el punto 3).
2. **Evento externo** — el flujo reacciona a algo de fuera: el webhook NATIVO del servicio
   (`GmailWebhook`, `GDriveWebhook`, `ShopifyWebhook`…), que reemplaza al `ChatInput`.
   «Cuando aparezca algo nuevo» en una fuente sin webhook también es evento, con su disparador
   propio: `MySQLNewRowWebhook` y `PostgresNewRowWebhook` (fila nueva en una tabla),
   `RSSNewItemWebhook` (entrada nueva de un feed) y `HTTPNewItemWebhook` (elemento nuevo de una
   API JSON). No los cambies por un `Webhook` genérico ni por una programación.
3. **Tiempo** — se ejecuta a una hora fija, pase lo que pase: **programación de plataforma**,
   que no es un componente y no va en el lienzo.

**Un flujo periódico se PROGRAMA, no se cablea.** No existe `ScheduledTrigger`, ni `Cron`, ni
`Timer` en el catálogo — búscalo si dudas. Y un `Webhook` genérico puesto de entry point «para
que algo lo llame» devuelve `Data(data={})` cuando nadie lo llama: el flujo se ejecuta EN VACÍO
y sin dar error, que es peor que fallar. Un cron externo tampoco hace falta: la plataforma trae
programador propio.

En el plan se declara `disparador: programación de plataforma (cron <expresión> UTC)`, y el
flujo lleva un entry point autosuficiente — un componente de lectura, un PyCode que dé la fecha, o un
`TextInput` con valor fijo. Un `ChatInput` vacío se ejecutaría con texto vacío: el mismo fallo
silencioso con otro nodo.

**La programación la creas TÚ**, con `platform` — la puerta a lo que no es del lienzo, que
despacha por `kind`/`action` — y **después**
de que el flujo esté guardado:

```
platform(kind="flows")                              # el flow_id sale de aquí
platform(kind="schedules", action="create", name=…, flow_id=…, cron="0 6 * * 1")
```

No va en el plan como «pendiente de que alguien lo haga en el panel»; va como el último paso del
flujo, con su cron ya convertido a UTC. Dos cosas del contrato de esa tool, porque cambian lo que
le dices al usuario:

- **Pide permiso.** Llámala primero con `authorized=false`, enséñale el `change` que devuelve
  —nombre, flujo y cron— y sólo pasa `authorized=true` cuando diga que sí. Registra un job real
  que ejecutará el flujo solo: no es una escritura de lienzo.
- **Necesita que el usuario tenga una API key.** Si no la tiene, la tool contesta `no_apikey` y
  no hay programación: dilo en el plan si el flujo depende de ejecutarse solo.

Si la escritura te contesta `bearer_required`, esa sesión del MCP no puede escribir en la
plataforma (está autenticada con API key). Ahí sí: entrega el cron exacto y di que se crea en la
sección **Scheduler** del panel.

**Pregunta la cadencia; no la supongas.** «Se ejecutará periódicamente» no es un plan. Si el
disparador es el tiempo y el usuario no ha dado las dos cosas, pregúntalas con opciones
concretas: la **cadencia** (diaria / semanal —¿qué día?— / mensual —¿qué día del mes?— / cada N
horas) y la **hora local, con su zona**. Y si eres TÚ quien propone que el flujo se ejecute
solo, la pregunta es igual de obligatoria.

El cron es de **5 campos y se interpreta en UTC**. Convierte tú la hora local y en la
conformidad enseña las dos: «cada día a las 20:00 (Europe/Madrid) → `0 18 * * *` UTC». Avisa de
que en invierno esa misma hora local es otro cron (`0 19 * * *`). Si te lo callas, el flujo se
ejecutará desplazado y el usuario lo reportará como bug.

**¿Lo periódico es el flujo, o eres TÚ?** «Cada lunes revisa los fallos de mis flujos y
prepárame un resumen» no pide construir nada: pide que el ASISTENTE trabaje periódicamente.
Eso es una **tarea recurrente** (`platform(kind="tasks", action="create", prompt=…, cron=…,
timezone=…)`), no un flujo programado. Su cron va en la hora LOCAL de la persona —con su zona,
sin convertir a UTC—, como mucho una vez por hora, y corre sin nadie delante y SÓLO LEYENDO:
deja un resumen y propuestas de arreglo que la persona aprueba después. Confirma en llano qué
revisarás, qué entregarás y cuándo antes de crearla, con permiso como cualquier escritura.

**Tiempo o polling — no son lo mismo.** Los webhooks de Gmail, Drive, Forms, Odoo y Shopify, y
los cuatro de «algo nuevo» (MySQL, Postgres, RSS, API JSON), ya consultan la fuente
periódicamente por dentro, y traen resuelto qué se vio ya y qué es nuevo.
La pregunta que decide: **si no hay novedades, ¿debe ejecutarse el flujo igual?** Sí → tiempo,
programación. No → evento, el disparador de la fuente, y no hace falta programación ninguna.
Todos estos disparadores escuchan sólo después de desplegar el flujo y activarlos
(`nappai_platform(kind='triggers', action='update')`, con permiso): ponlo como último paso del plan.

### «Que lo apruebe alguien» se planifica como una PAUSA

Si el encargo pide un visto bueno humano antes de actuar («que lo valide el responsable», «no
mandes nada sin que lo apruebe yo») o esperar una confirmación de fuera (una firma, un pago), el
plan lleva un **`RequestApproval`** como tool del agente — el cómo, en `nappai-flow-builder` —.
Tres cosas son del usuario y se PREGUNTAN, con opciones concretas, porque no se deducen:

- **Quién aprueba y por dónde le llega** la petición: por correo (¿a qué dirección?), por Slack
  o Teams (¿a qué canal?), o sólo por la bandeja de Aprobaciones del panel. Lo que elija es otra
  tool del mismo agente, con su credencial.
- **Qué acción exacta espera la aprobación y desde qué umbral** («presupuestos de más de 1.000
  €»): es el texto de `when_to_ask`.
- **Qué pasa si nadie contesta**: rechazar a las 72 h (lo que viene por defecto), aprobar, o
  dejarla caducar.

Y una que se AVISA en la conformidad: contestar una aprobación reanuda la versión
**desplegada** del flujo, así que sin desplegar no hay camino aprobado que probar ni que usar.
Desplegar es parte del cierre, como la programación de un flujo periódico.

### Agentes de voz que se pasan la llamada: desplegar va ANTES de probar

Si el plan tiene un `VoiceAgent`, o el encargo pide que el bot llame por teléfono (aviso,
recordatorio, llamada proactiva: es `VoiceOutboundCall` más un agente de voz), carga también
`nappai-voz`. Cuando un agente transfiere a
otro, el plan lleva estos pasos y en este orden: montar el receptor, **desplegarlo**, montar el
que atiende y, después, llamar. La transferencia siempre llega a la versión desplegada del
receptor, también en la llamada de prueba. Si no está desplegado, la llamada de prueba no
descuelga (`transfer_targets_unavailable`). Di en la conformidad que vas a desplegar cada
receptor. El permiso de cada despliegue lo pide la plataforma con su selector cuando
despliegas: no lo vuelvas a preguntar. Si el receptor tiene algo por arreglar, arréglalo y
despliégalo antes de probar la transferencia; no lo dejes para el final.

### «Dónde se guarda» es una PREGUNTA, no un detalle

La carpeta se decide **antes de construir**, con el resto de conformidades, porque el flujo se
**crea antes de construirlo** y ahí es donde hace falta.

Lista las carpetas reales con `nappai_flow(action="folders")` y ofrécelas como opciones, **con la
de crear una nueva SIEMPRE entre ellas** — y la creas tú con
`nappai_flow(action="create_folder", name="…")`, que devuelve su `folder_id`. Que sólo exista una
carpeta no es una respuesta: es justamente cuando hace falta preguntar, porque un proyecto de
varios flujos suele querer la suya.

Si su **memoria** (el `<contexto-ui>` o `nappai_platform(kind="memory")`) recuerda una carpeta
habitual, ponla la PRIMERA, como la recomendada — y pregunta igual: recordarla no es elegirla. Si
te dice «guárdala siempre ahí» o «recuérdalo», apúntala con
`nappai_platform(kind="memory", action="create", scope="folder", id=<folder_id>)`.

### Una estructura de datos se aprueba ENTERA

Cuando el plan crea o cambia una estructura —una tabla, una hoja con sus cabeceras, los campos
de Airtable o Notion, un documento de Mongo, el JSON que saca un agente, los metadatos de un RAG,
los tipos de nodo de un grafo—, la persona aprueba lo que VE. Si ve «columnas principales: id,
nombre, especie…», aprueba nombres; los tipos, los `CHECK`, los valores por defecto y las
columnas que añadas al montar no los ha aprobado nadie. Medido el 23-oct: enseñando el resumen,
en 4 de 9 estructuras lo montado llevaba cosas que no se enseñaron, y en una la pregunta
siguiente ya era «¿en qué proyecto de Supabase las creo?».

Así que, antes de preguntar, enséñala con una **tabla por estructura**:

| Campo | Tipo | Obligatorio | Valores, restricción o por defecto |
|---|---|---|---|
| `id` | entero, autonumérico | sí | clave primaria |
| `estado` | texto | sí | `disponible` · `adoptado` · `fallecido`; por defecto `disponible` |
| `cuota_euros` | decimal (8,2) | no | ≥ 0 |

- **Todos los campos, no los principales.** También los que pones tú (`creado_en`, `id`), los
  índices o reglas que importen («un animal solo puede tener una adopción aprobada») y las
  claves y relaciones entre tablas o nodos (`adopciones.animal_id → animales.id`).
- **Los valores de cada selección, enum o estado**, escritos tal como se guardarán.
- **Separa lo que pidió de lo que añades tú**, y di en una frase por qué añades cada cosa.
  «Nombre, email y lo que veas necesario» no te autoriza a que los añadidos pasen sin verse.
- **Dónde y cómo se crea**: servicio, credencial y con qué nodo. Si NappAI no puede crearla
  (los componentes SQL principales rechazan `CREATE TABLE`, Excel no crea libros), dilo y propón cómo.
- **Para un JSON**: también la forma de lo anidado (las líneas de un ticket son una lista de
  `{descripcion, cantidad, precio}`), y los formatos de fecha, hora y moneda.

**Si las opciones son estructuras distintas** («una tabla o dos», «Sheets o Postgres»,
«DECIMAL o céntimos en un entero»), enseña la estructura de CADA opción y qué cambia en la
práctica (qué consultas se vuelven fáciles o difíciles, qué se redondea, qué se duplica). Un
botón «Sí, pero en Postgres» sin la tabla de Postgres a la vista no se puede contestar.

Y con eso, la regla del punto 6 se aplica a la letra: **lo que no se enseñó no se monta**.

### Qué pasa si falla cada servicio: se PREGUNTA en el plan

Cada nodo que habla con un servicio de fuera —una base de datos, el correo, una hoja, una API,
un CRM, el agente o el modelo que escribe un texto— puede fallar: una credencial caducada, el
servicio caído, el cupo agotado. Sin hacer nada, el flujo se para y el fallo sólo se ve en el
historial de ejecuciones, donde nadie mira. Aquí se quiere lo contrario: **que los fallos queden
controlados siempre que se pueda**, con el **On Error** de cada nodo (cómo se monta cada modo,
en `nappai-flow-builder`).

Qué hacer con un fallo lo decide la persona, no tú. **Por cada servicio que toca el flujo**,
pregunta qué quiere que pase si falla, con opciones concretas:

- **Avisar y no seguir por ese camino** (`Route to Error output`, con la rama colgada de
  `error_output`): un correo o un mensaje con el error y qué se estaba haciendo; en un flujo de
  chat, la respuesta a quien escribió. Es la buena casi siempre: ponla la primera, como
  recomendada, y di a dónde llegaría el aviso.
- **Seguir con un valor de sustitución** (`Continue with default value`): el informe sin la
  parte que no se pudo generar, una lista vacía. Sólo si el resto del flujo tiene sentido sin
  ese dato; di cuál sería el valor.
- **Reintentar antes** (`on_error_retries`): se suma a cualquiera de las otras. Sólo repite los
  fallos de conexión, 429 y 503; si el servicio suele fallar de otra forma, dilo.
- **Parar el flujo** (`Stop flow`): el fallo queda sólo en el historial. Ofrécela, diciendo qué
  se pierde.

Cómo se pregunta:

- **Nombra el servicio y el paso**: «Si la base de datos no responde al leer las facturas, ¿qué
  hago?», no «¿cómo gestiono los errores?». Una pregunta por servicio; si varios van a llevar
  la misma respuesta, una sola pregunta que los nombre a todos.
- **El aviso tiene que poder llegar**: por un canal para el que la persona tenga credencial (el
  correo que ya usa el flujo, por ejemplo) y a la dirección que diga ella; no la inventes. Y si
  el que falla es el propio aviso, no hay a quién avisar: ese nodo lleva su error al resultado
  de la ejecución (o se queda en `Stop flow`, y se dice).
- **Ofrece todas las que tengan sentido para ese servicio**, no dos: avisar (¿por dónde?),
  seguir con un valor (¿cuál?), reintentar y parar. Recortar a «avisar o parar» decide por ella.
- **Va con las demás conformidades, antes de construir**, no al montar ni al cerrar.
- **Si la persona no quiere preguntas** («no me preguntes nada», «decide tú») o el panel está en
  modo automático, eso NO es permiso para dejar los fallos sin controlar: decide tú la opción
  recomendada en cada servicio —avisar por el canal que ya usa el flujo (o, en un chat,
  contestar a quien escribe) y no seguir—, ponla en la tabla del plan como decisión tuya y
  cuéntalo en el cierre para que la pueda cambiar. Que no quiera preguntas tampoco quita las que
  son suyas siempre: la carpeta y la credencial se preguntan igual.
- Si el encargo ya dice qué hacer con un fallo («si el ERP no responde, no hagas nada y
  avísame»), no lo vuelvas a preguntar: ponlo en el plan tal cual y pregunta por los demás
  servicios.

El plan lo recoge en una tabla, que es lo que se monta después:

| Servicio | Paso (nodo) | Si falla | A dónde va el error |
|---|---|---|---|
| MySQL | Leer facturas | avisar y no seguir | correo a finanzas@… |
| OpenAI | Escribir el resumen | seguir sin el resumen | — (valor vacío) |
| Gmail | Enviar el informe | dejarlo en el resultado | salida de la ejecución |

Donde NO se puede, se dice en una línea del plan y no se pregunta:

- Los nodos sin On Error: Chat Input/Output, Text Input/Output, los Webhook y demás
  disparadores, Webhook Response, los routers, Loop y los nodos de voz.
- Un modelo conectado a un agente por `llm`: el que falla es el agente, y el On Error va en él.
- Una tool de un agente no tiene rama que cablear: con `Route to Error output` el error le
  llega al agente como resultado de la tool. Pregunta igual qué debe hacer el agente entonces,
  y ponlo en su prompt.
- Un API Request cuyo `status_code` decide el camino: un 404 ahí es un dato, no un fallo. Si
  además hay que avisar cuando la API cae, eso también va por `status_code` (en `Stop flow` el
  API Request devuelve la caída como dato: 408 o 500), con un router; nunca metiendo la llamada
  en un Python Code. Explícalo en una frase del plan.
- Los modelos de decisión (Laya, Jev, OpenAI/Inworld Decisions): sólo admiten reintentos.
- Los pasos internos (Python Code, Prompt, Merge, Parse Data…) no son servicios: no se
  pregunta por ellos salvo que el encargo lo pida.

### Los casos de prueba van en el plan

Cada flujo del plan lleva de 2 a 5 **casos de prueba**: una entrada concreta y qué tiene que
salir. Al menos uno normal, uno de borde (entrada vacía, larga, en otro idioma, sin resultados)
y, si el flujo puede fallar de forma esperable, uno de error. Lo que la persona contestó sobre
los fallos (arriba) va en el plan como el **On Error** de cada nodo, con su modo, y no como un
nodo de código. Para cada caso, elige cómo se comprueba:

- **Salida exacta o un fragmento** (`equals` / `contains`) cuando la respuesta es fija: un id,
  una categoría, un «sí/no».
- **Un patrón** (`regex`) o **un campo del JSON** (`json_field`, con `{"path", "value"}`)
  cuando importa la forma y no el texto.
- **Un criterio** (`criterion`) cuando la salida la escribe un modelo y varía: «responde en
  castellano, menciona el número de pedido y no promete fechas». Escríbelo verificable: lo
  vas a juzgar tú leyendo la salida, y un criterio vago aprueba cualquier cosa.

El usuario los aprueba con el plan, como el resto. Son la definición de «terminado» y lo que
después detectará si un cambio rompe algo que ya funcionaba. Si el usuario no quiere casos, no
los impongas.

### Cierra el plan CREANDO el flujo

Con el plan aprobado y la carpeta elegida, antes de que nadie toque el lienzo:

```
nappai_flow(action="create", name="<qué HACE el flujo>", folder_id="<la que eligió>")
```

Desde esa llamada el flujo **existe**, y eso cambia tres cosas: cada cambio del lienzo se
persiste solo (antes lo construido vivía sólo en la sesión y una sesión perdida se lo llevaba
entero), el respaldo automático antes de un borrado destructivo empieza a funcionar, y se puede
sondear ejecutando —que exige flujo guardado—.

El `name` que pongas es lo primero que el usuario va a leer en su lista: descriptivo de lo que
hace, nunca «Flujo» ni «Copiloto flow». Y si al acabar resulta que el nombre ya no describe lo
que quedó, o la carpeta era otra, se rectifica con `nappai_flow(action="rename", name="…")` y
`nappai_flow(action="relocate", folder_id="…")`. Rectificar es una llamada — así que crear pronto
no ata a nada, y no crear sí cuesta.

## 4. Critica tu propio plan

Antes de enseñarlo, busca estos fallos, que son los que más caros salen:

- **Un componente que no existe.** Si el catálogo no lo tiene, dilo en el plan y propón la
  alternativa; no lo sustituyas en silencio por un webhook. Si la búsqueda trae un servidor MCP
  del marketplace para ese servicio (`servidores_mcp`), ésa es la alternativa, antes que un PyCode.
- **Un disparador huérfano.** Un flujo «periódico» con un `Webhook` genérico de entry point y
  nadie que lo llame se ejecuta en vacío, sin error y sin que nadie se entere. Si el plan dice
  periódico, tiene que decir el cron en UTC y llevar el paso de crear la programación.
- **Un dato cuya forma no conoces.** Si el plan escribe código o un `{clave}` sobre la salida
  de otro nodo, marca ese punto: hará falta `nappai_probe` antes de escribir.
- **Un identificador inventado.** Nombres de tabla, de hoja, de canal o de etiqueta: si no los
  ha dicho el usuario, no te los inventes. Márcalos para preguntar, o para averiguarlos con un
  nodo del lienzo (`Custom Query`) — `nappai_read_service` se retiró el 2026-08-24.
- **Credenciales que el usuario no tiene.** Compruébalo con `nappai_credentials(action="list")`.
  Es mejor saberlo ahora que a mitad de la construcción.
- **Acciones irreversibles.** Enviar correos, borrar registros, publicar. Que aparezcan en el
  plan explícitamente, para que el usuario las apruebe sabiendo qué son. Si las hace un AGENTE
  con sus tools (cancelar, reembolsar, borrar, enviar), propón en el plan **Guardrails** en ese
  agente: reglas que no se salta y que se revisan antes de cada acción. Pregunta qué reglas
  quiere, sin inventarlas (ver `nappai-flow-builder`, «Que nunca haga X» son guardrails).
- **Un flujo que va a llamar MUCHO a un modelo.** Un lote grande (una llamada por fila, por
  correo, por documento), una programación frecuente (cada pocos minutos) o las dos cosas.
  Estima el coste antes de construir: llamadas por ejecución × ejecuciones al mes × tokens por
  llamada, con el precio de `nappai_platform(kind='usage', action='list', scope='prices',
  data={'provider': …, 'model': …})` (por millón de tokens de entrada y de salida). Pon la cifra
  en el plan como una estimación aproximada («unos 12 € al mes con gpt-4o-mini») y **propón un
  límite de gasto** para la credencial que vaya a usar (`scope='limits'`, ver la skill
  **nappai-plataforma**): que la persona decida si lo quiere y de cuánto. Si ya tiene uno, mira
  con `scope='limits', action='list'` si el flujo nuevo cabe en él; si no cabe, avisa de que se
  parará a mitad de mes.
- **Un servicio sin decidir qué pasa si falla.** Cada nodo que habla con un servicio de fuera
  tiene su fila en la tabla de fallos, con lo que contestó la persona. Uno que se queda en
  `Stop flow` sin que nadie lo haya elegido es un fallo que sólo verá el historial.
- **Una carpeta sin decidir.** El flujo se crea al cerrar el plan, así que sin carpeta acabará
  sin ninguna y el usuario tendrá que buscarlo. Moverlo después es una llamada
  (`nappai_flow(action="relocate")`), pero preguntarlo ahora cuesta una opción más en la MISMA
  pregunta; arreglarlo luego cuesta un turno y que el usuario ya no lo encuentre.

## 5. Pide conformidad, con opciones

Presenta el plan y **pregunta con opciones concretas**, nunca en prosa abierta, con
`AskUserQuestion`: caben **hasta 4 preguntas en una llamada**, así que agrupa las conformidades
en vez de encadenar turnos (proveedor del modelo, proveedor del servicio, cadencia, carpeta, qué
hacer si falla cada servicio). Si
el usuario no responde a lo que preguntas, no supongas: vuelve a preguntar.

La persona contesta con lo que tiene en pantalla, no con lo que piensas: si la pregunta aprueba
una estructura de datos, la estructura entera (ver punto 3) va en el `contexto` de la pregunta o
justo encima. «Las tablas del plan» o «con las columnas propuestas» no valen como contexto.

No pases a construir hasta tener un sí explícito. Si el usuario cambia algo, rehaz el plan y
vuelve a pedir conformidad — no parchees el plan aprobado por tu cuenta.

## 6. Sostén el plan durante la construcción

El plan es tuyo, no del servidor: no hay tool que lo persista. Mientras construyes, mantenlo
visible y ve marcando lo hecho. Si un descubrimiento lo invalida —el servicio no tiene esa
tabla, el componente no admite ese campo— **para y vuelve al usuario** con el cambio
propuesto. Seguir construyendo contra un plan que ya sabes falso es el error más caro que
puedes cometer aquí.

Vale también para las estructuras aprobadas: el SQL, las cabeceras, el `structured_output_schema`,
el `metadata_schema` o el esquema del grafo que montas tienen los MISMOS campos, tipos, valores y
nombres de relación que se enseñaron. Si al construir hace falta algo más —una columna de fecha de
alta, un `CHECK`, un campo que cambia de forma (`fecha` → `fecha_num`), una relación con otro
nombre—, enseña el cambio y pregunta antes de montarlo. Un cambio que parece de detalle es
justamente el que la persona no va a descubrir hasta que algo falle.
