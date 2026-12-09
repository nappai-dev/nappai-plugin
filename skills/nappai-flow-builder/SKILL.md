---
name: nappai-flow-builder
description: Construye y modifica flujos NappAI — declara la topología, los valores de los campos, la operation que decide la acción del componente, el código de PyCode/JsCode y los prompts de los agentes, todo con nappai_flow_apply. Úsala después de que nappai-plan tenga el plan aprobado, y cuando haya que añadir, quitar, recablear o reconfigurar componentes. Para un flujo que ya falla, usa nappai-fixer.
---

# Construir el flujo

Tu trabajo es dejar el flujo MONTADO y CONFIGURADO: qué nodos existen, cómo se cablean, qué
valor lleva cada campo, qué código corre y qué dice el prompt de cada agente. Todo eso es UNA
tool y UNA llamada.

Antes fueron tres skills —topología, configuración y prompts—, una por cada familia de tools que
había. `nappai_flow_apply` las absorbió: partir en tres el DTO de una sola llamada sólo añadía
viajes y delegaciones. Lo que NO se ha ido es la disciplina que justificaba el reparto, y sigue
valiendo dentro de una sola cabeza:

- **Nunca escribas un valor que no hayas comprobado.** Un identificador inventado pasa todas las
  guardas —la comprobación de requeridos sólo mira que el campo no esté vacío, nunca que el
  valor EXISTA— y el flujo revienta al ejecutarse, tres vueltas después.
- **Decide la FORMA antes de los valores.** La operación vigente de un nodo y el modo lote
  deciden qué campos existen y qué handles se dibujan; la tool los escribe en ese orden, pero el
  diseño lo decides tú antes de declarar nada.
- **Un prompt no arregla un cableado.** Si un agente recibe vacío, el prompt es irrelevante:
  busca por dónde le entra el dato.

El detalle está en dos referencias de esta skill — cárgalas cuando toque, no de entrada:

- `references/configuracion.md` — reglas campo a campo, la `operation`, el sondeo antes del
  código y de un `{clave}`, SQL, y hacer dinámico un campo (modo lote vs.
  argumento de tool).
- `references/prompts.md` — cómo se redacta el `system_prompt` de un agente, qué NO puede
  arreglar un prompt, y las dos cosas que significan las llaves `{}`.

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
  ENTEROS (campo, tipo, obligatorio, valores; claves y relaciones; lo que añades tú, aparte),
  como dice `nappai-plan` en «Una estructura de datos se aprueba entera». Lo que no se enseñó no
  se monta.

Y hay una trampa que cierra el circulo: el componente SQL **veta las operaciones destructivas**
—en los principales, un `DROP TABLE` se rechaza con `Query contains dangerous operation`—, asi que una tabla creada
por consola **no se puede deshacer con las tools**. Saltarse la regla no es un atajo reversible.

**Por que manda esta regla:** lo que se hace por fuera funciona, pero no demuestra nada. No queda
en el lienzo, el usuario no lo puede reproducir ni revisar, ensucia su repo con ficheros que no
pidio, y deja el estado real fuera del producto. Si algo no se puede hacer con NappAI, eso es
precisamente el hallazgo que hay que reportar: no es un permiso para hacerlo por otro lado.

## Usa el nombre real, no el que suena bien

Antes de añadir un componente, confirma su nombre exacto con
`nappai_catalog(action="search")`, y su contrato con `action="get"` **para la operación que vas
a usar**: `items=[{"name": "GmailMesageComponent", "operation": "Send Message"}, …]`. El
contrato es lo que te dice qué salidas y qué entradas tiene ESA operación: sin eso, cablear es
adivinar handles, y un handle inventado se rechaza. Si vas a montar varios nodos, pide sus
contratos juntos en `items` (hasta 15) en vez de uno por llamada.

Si el componente que pide el plan no existe en el catálogo, **para y dilo**. No lo sustituyas
por tu cuenta: sustituir Slack por un webhook genérico porque no encontraste el nativo es
exactamente el fallo que hay que evitar.

Un servidor MCP del marketplace (`servidores_mcp` en la búsqueda) se declara como un nodo más,
con `component: "mcp:<Servidor>"`: nace con su URL y su autenticación puestas. Después, su
credencial (`nappai_credentials`, proveedor `<Servidor>-mcp`; la de un servidor abierto se crea
sin `data`), la herramienta en el campo `tool` y, si es tool de un agente, un `tool_args` por
cada `arg_*` que tenga que rellenar la IA.

**A la persona, los campos como los ve.** El dashboard dibuja componentes, campos, opciones y
salidas en su idioma: el contrato, la búsqueda y `nappai_flow_inspect` traen esa etiqueta en
`label` (y `opciones_en_pantalla`, `outputs_label`) cuando es otra que la del catálogo. Al
hablarle, nómbralo con ella («activa **Otros agentes**», «rellena **Instrucciones**»), y si te
nombra un campo así, es ése. Para escribir usa siempre el `name` y los valores de `options`: la
etiqueta no se escribe nunca.

## La periodicidad NO se cablea

Si el plan dice que el flujo se ejecuta cada cierto tiempo, no busques un nodo para eso: no
existe `ScheduledTrigger`, ni `Cron`, ni `Timer`. Y **no pongas un `Webhook` genérico de entry
point** «para que algo lo llame»: sin payload devuelve `Data(data={})` y el flujo se ejecuta en
vacío sin dar error.

Monta el flujo con un entry point autosuficiente —un componente de lectura, un PyCode que dé la fecha, un
`TextInput` con valor fijo— y deja escrito en tu informe de cierre que queda pendiente crear la
programación, con el cron exacto en UTC.

Si lo que se repite es **mirar si hay algo nuevo** y sólo actuar entonces, no es periodicidad:
es un disparador de entrada. `MySQLNewRowWebhook` / `PostgresNewRowWebhook` (filas nuevas de una
tabla, con `table_name` y una `cursor_column` que sólo crece), `RSSNewItemWebhook` (`feed_url`) y
`HTTPNewItemWebhook` (`url` de una API JSON, `items_path` y `id_field`). Su salida `output_data`
entrega un `Data` por elemento nuevo, todos en una ejecución: lo de detrás va en modo lote
(Parse Data, el modelo…). Escuchan sólo con el flujo desplegado y el disparador activado
(`nappai_platform(kind='triggers')`, con permiso).

La programación se crea **fuera del lienzo y después de guardar**, con
`platform(kind="schedules", action="create", …)` (necesita el `flow_id`, así que el flujo tiene
que estar ya persistido). Ahí no llegas tú: tu
trabajo es la topología. Lo que sí es tuyo es no dejar el cron sin decir — quien cierre el flujo
lo necesita para crear la programación, y un informe que dice «es periódico» sin la expresión
obliga a volver a preguntarle la cadencia al usuario.

## Un flujo como backend de una aplicación: `ApiEndpoint`

Cuando una web o una app móvil tiene que llamar al flujo y esperar su respuesta («la API de mi
app», «que mi front llame a…», varias rutas, GET además de POST), el disparador es
**`ApiEndpoint`**, no `Webhook`. Un nodo con N rutas (`number_of_routes`; por ruta
`route_i_a_method`, `route_i_b_path` con `{param}`, `route_i_c_name`, `route_i_d_schema`) y
**una salida por ruta** (`route_1`, `route_2`…): sólo sigue la de la ruta llamada. Cada rama
termina en su **`WebhookResponse`** (Respuesta HTTP) con su `status_code` (201 al crear, 404 si no
existe, 401/403…). Lo de después de la Respuesta sigue en segundo plano sin hacer esperar a quien
llamó (un email, un log).

- **La petición** llega en la salida de la ruta como `path_params`, `query`, `body`, `headers`,
  `user`, `files`: en modo lote se lee `{body.title}`, `{path_params.id}`, `{user.sub}`.
- **Acceso**: la credencial `apiEndpointKey` (clave publicable en `x-api-key`; sin ella el
  endpoint queda abierto: díselo) y `allowed_origins` (el dominio de la web). Es credencial: se
  PREGUNTA como cualquier otra.
- **Usuarios propios** (registro y login): `PasswordHash` con `Operation=Hash` en `/register`
  (deja `password_hash` y quita la contraseña) y `Operation=Check` en `/login` (`data` = la ruta,
  `stored_user` = el usuario leído de la base por su email; salidas `correct` / `incorrect`);
  `correct` → `SessionToken` `Operation=Issue` (credencial `sessionTokenKey`) → Respuesta 200 con
  el token; `incorrect` → Respuesta 401. Refresco: `SessionToken` `Operation=Verify` (salidas
  `valid` / `invalid`) → otro `Issue`.
- **Rutas protegidas**: `route_i_e_auth=true` (y `route_i_f_roles="admin"` si sólo algunos
  roles). El endpoint comprueba el token ANTES de ejecutar (401/403); con `user_auth` = `Session
  Token of this flow` lo valida con la credencial del `SessionToken` del flujo, y con `External
  provider (JWKS)` con `jwks_url` (Auth0, Firebase, Supabase…).
- **Chat que se escribe palabra a palabra**: modelo de lenguaje con `stream=true` →
  `StreamingResponse` (no un agente: un agente contesta de una vez).
- Para probarlo en el editor, `data` del `ApiEndpoint` es una **petición de prueba**
  (`{"method": "GET", "path": "/tasks/42", "user": {...}}`). En producción hace falta
  **desplegar**: la URL es `<API>/api/v1/endpoint/<flow_id>/<ruta>`.

## Un fichero que el usuario adjuntó entra por un Python Code

Para que el flujo use un fichero del chat («monta un RAG con este PDF», «procesa este Excel»)
primero tiene que estar en el Storage: `nappai_platform(kind='files', action='create',
attachment_id=<su id_adjunto>)` lo copia a `pycode_data/adjuntos/<nombre>` (pide permiso; el
resultado dice la ruta exacta, que puede llevar `-1` si el nombre ya existía). Los cargadores
que leían del Storage (File, Directory, CSV to Data) son legacy y no están en el catálogo: el
que lo abre es un **Python Code** con:

- `volume_directory`: `adjuntos` (sólo el nombre del volumen, sin `pycode_data/`);
- `packages`: lo que el código importe — `pypdf` para PDF, `openpyxl` (con `pandas` si lo
  usas) para Excel, `python-docx` para Word; un CSV no necesita nada;
- el código abre `f"{volume}/<nombre>"` y DEVUELVE lo leído — por ejemplo, de un PDF,
  `[{"text": p.extract_text() or "", "page": i + 1} for i, p in enumerate(PdfReader(f"{volume}/manual.pdf").pages)]`;
  de un Excel, `pandas.read_excel(...).to_dict("records")`.

Para un **RAG** no hace falta el Python Code: `NappaiStorageFiles` en **Get File** con
`content` = Text extrae el texto de un PDF, Word o texto del Storage, también de
`pycode_data/adjuntos/<nombre>`, y en modo lote lee todos los de una carpeta. Qué técnicas de
búsqueda montar (híbrida, reordenación, filtros, contexto en los fragmentos, grafo…) y cómo
demostrar que responden bien lo decide **nappai-rag**: cárgala. La forma mínima es esta: una
ingesta (texto → splitter → base vectorial con `Operation=Add`, un Embeddings en `embedding`
y un `collection_name` estable) y una consulta en su propio flujo, con la MISMA colección y el
MISMO modelo de embeddings.

Lo que ya está en el Storage se ve con `action='list'` (`path` = carpeta): por fichero dice qué
componente lo lee y qué valor va en su campo, que es lo que hay que copiar al nodo. `get` con el
`path` de un fichero o carpeta da un enlace de descarga de 5 minutos para la persona (una carpeta
baja en ZIP); `update` lo renombra (`name`) y `delete` lo borra. Las dos escrituras piden
permiso y enseñan antes qué componente lo usa: borrar la carpeta de Chroma de un RAG lo deja sin
datos, y no se puede deshacer.

## Las variables de entorno NO son un nodo

Dentro de un PyCode/JsCode, `env` es el dict con las variables del environment **asignado al
flujo**. Sin asignación llega **vacío**: `env.get('X')` devuelve `None` y `env['X']` revienta
con un `KeyError` que no menciona los environments, así que el diagnóstico apunta a tu código
cuando lo que falta es una asignación.

En JsCode es `$env.X`. Y en **modo lote** no hace falta un nodo de código para leerla: un
campo mapeado se evalúa como JS por elemento con `$env` disponible: `{$env.API_KEY}` como
valor entero, o `{{$env.BASE_URL}/clientes/{id}}` mezclado con texto (la llave externa
envuelve TODO el valor, como en cualquier campo mapeado). Si la variable no está, la
ejecución falla diciendo cuál falta en vez de escribir «None». Fuera del modo lote un
campo no se evalúa: ahí la variable entra por un PyCode/JsCode o por el componente
`EnvironmentVariable`.

Y esa asignación no sale en `nappai_flow_inspect` ni en ningún dibujo del grafo: revisando el
lienzo entero no se ve que falte. Por eso está aquí y no en una referencia.

**En cuanto escribas código que lea `env`, resuélvelo en el mismo turno.** Tres pasos, y el
tercero es el que no suele hacerse:

```
nappai_platform(kind="environments")                       # ¿cuál hay? (los valores van tapados)
nappai_platform(kind="flows", action="update",             # atarlo a ESTE flujo
                flow_id="…", environment_id="…")           # pide permiso: authorized=false primero
```

**Si la cuenta no tiene ninguno, créalo — no es el trabajo de otro:**

```
nappai_platform(kind="environments", action="create",
                name="…", variables={"MI_CLAVE": "…"})     # pide permiso igual
```

Los valores los pone el USUARIO: pregúntale por ellos, no los inventes ni pongas un hueco.

**Una clave de API o un token nacen SECRETOS.** Márcalos al crear la variable:

```
nappai_platform(kind="environments", action="create",
                name="…", variables={"HOLDED_API_KEY": "…", "ENTORNO": "pruebas"},
                secret_keys=["HOLDED_API_KEY"])
```

Al crear y no después: una clave marcada **no se puede des-marcar**, así que es ahora o
nunca.

**Para AÑADIR o cambiar una variable más tarde**, `variables` reemplaza el conjunto entero,
y ahí hay una asimetría que decide si pierdes datos:

- Las **secretas que no menciones se conservan solas**. No puedes leer su valor, así que
  tampoco tendrías cómo reenviarlas; de eso se encarga la puerta. **No hace falta que
  avises de que las vas a perder, y no le pidas al usuario que te las repita.**
- Las **NO secretas que omitas se BORRAN**. Ésas sí las puedes leer con `reveal=true`, así
  que léelas y reenvíalas todas junto con tu cambio.

```
nappai_platform(kind="environments", reveal=true)        # los valores NO secretos
nappai_platform(kind="environments", action="update", id="…",
                variables={…las NO secretas…, "NUEVA": "…"})   # las secretas, fuera
``` A partir de ahí su valor vuelve como `********` y **no lo ves ni con `reveal=true`**
— tú tampoco—; `variables_secretas` te dice cuáles están así.

Y eso no te estorba para nada de lo que tienes que hacer: `env['HOLDED_API_KEY']` sigue
leyendo el valor de verdad en ejecución, porque el motor lo lee de la base. Si ves
`********`, **es el valor real que se te está ocultando, no un hueco**: no lo sustituyas, no
le pidas al usuario que te lo repita, y no escribas encima una suposición.
Que el environment exista en la cuenta no basta — sin el `action="update"` de arriba, ese
flujo sigue recibiendo `env` vacío.

El flujo tiene que estar guardado (sin id no hay nada que asignar). Y escribe el código
defensivo de todas formas: si la variable no está, falla con un mensaje que diga QUÉ variable
falta y que el flujo necesita environment — vale más que un `None` propagándose en silencio.

Una versión ya desplegada **congela** el environment que tenía al crearse, así que asignar
uno a un flujo en producción no cambia lo que corre hasta que despliegues otra versión.

## «Sólo si hay algo» se CABLEA, no se confía a un interruptor

Cuando el plan diga que un nodo sólo debe actuar si hay resultados —enviar el correo sólo si hay
alertas, escribir sólo si hay filas—, **no lo dejes en manos de `skip_branch_if_empty_output`**.
Ese interruptor está en `true` por defecto y aun así **no corta**: una salida vacía llega al nodo
siguiente como `Data(data={})`, y una lista con un elemento vacío no es una lista vacía. El nodo
se ejecuta con los campos sin resolver y revienta, convirtiendo «hoy no había nada» en un error.

Mete un `DataConditionalRouter` entre el productor y el nodo de acción:

```
add_component  DataConditionalRouter        # mapping_mode=false, operator="is not empty",
                                            # key_name = una clave que sólo tienen los items reales
add_edge  productor.py_code_output -> router.data_input
add_edge  router.true_output       -> nodo_de_accion.mapping_data
```

`false_output` se deja sin conectar a propósito: la guarda avisará de que no tiene destino, y esa
es la respuesta correcta —esos casos no deben hacer nada—. Dilo en el informe de cierre para que
nadie lo «arregle» después.

## «Si falla, …» es el On Error del nodo, no un PyCode

Cuando el plan dice qué hacer si un paso falla —«si la API no responde, avisa por Slack», «si no
encuentra el cliente, sigue con un valor vacío», «reinténtalo si da timeout»—, **no metas un PyCode
con try/except, ni un bucle de reintentos, ni un campo `ok`/`error` con un router detrás**. Casi todo
componente trae la pestaña **On Error** y se configura en el propio nodo, con `fields`:

- `on_error`: `Stop flow` (por defecto: el run para con el error), `Route to Error output` o
  `Continue with default value`.
- `on_error_retries` (0–5) y `on_error_retry_delay` (segundos; se dobla en cada intento, tope 60).
- `on_error_default_value`: texto o JSON.
- La salida **`error_output`** (`Data`: `error`, `error_type`, `component`, `attempts` y `text` con el
  mensaje, sin credenciales; en Batch Mode, también `item`, con los campos de ESE elemento).

No la tienen Chat Input/Output, Text Input/Output, Webhook, Webhook Response, los routers, Loop y
Loop End ni los nodos de voz: en esos el fallo para el flujo.

**Qué modo elegir.** Pregúntate qué tiene que pasar DESPUÉS del fallo:

- **Algo distinto** (contestar otro mensaje, avisar a alguien, guardar el error, ir por otro camino):
  `Route to Error output`, con esa rama colgada de `error_output`. Es el caso normal de «si falla,
  responde / avisa …». **No** lo resuelvas con un valor por defecto y un nodo posterior que mire si
  llegó ese valor para decidir el texto: depende de que la salida buena nunca se le parezca, y cuando
  se equivoca dice «guardado» de algo que falló.
- **Lo mismo, con un dato de sustitución** (seguir con precio 0, con una lista vacía, con un texto
  fijo): `Continue with default value`. El valor **sustituye la salida ENTERA del nodo**, así que
  dale la MISMA forma que la salida normal, para que el paso siguiente lo lea igual en los dos casos.
  Un API Request devuelve `{source, headers, status_code, result}`: si lo siguiente lee
  `result.precio`, el defecto es `{"result": {"precio": 0}}`, no `{"precio": 0}`.
- **Nada**: el run debe parar y avisar del error → `Stop flow`, que es el defecto. Añade reintentos
  sólo si el fallo esperado es de los que se reintentan (ver abajo).

**Un resultado esperado no es un fallo.** Un 404 que el flujo tiene que tratar («si no existe,
contesta "No encontrado"»), una búsqueda sin resultados o una respuesta vacía son DATOS: se enrutan
con un router sobre el dato (`status_code`, la lista vacía), con el On Error en `Stop flow`. Activar
On Error en un API Request convierte ese 404 en un fallo y lo mezcla con un 500 o un timeout.

Y cuando el mismo API Request tiene las dos cosas —un 404 que es un dato **y** una caída que hay
que avisar—, se monta así: On Error en `Stop flow`, porque así el API Request **no falla nunca**
(un timeout llega como dato con `status_code` 408 y un fallo de conexión con 500), y un router
sobre `status_code`: 2xx → respuesta normal, 404 → «no encontrado», el resto → la rama de la
caída (el aviso). **No metas la llamada en un Python Code** con `requests` y try/except para
esquivar el conflicto: se pierde el componente, sus reintentos y su traza. Explícale el porqué a
la persona en una frase del plan.

Reglas que el motor no perdona y que no avisan:

- **El On Error va en el nodo que LLAMA al servicio, no en el que se le entrega.** Un modelo
  conectado a un agente por `llm` (o un embedding a un vector store) sólo se construye; la
  llamada a OpenAI la hace el AGENTE. Un On Error en el modelo no gestiona nada: si el agente
  está en `Stop flow`, el flujo para y la rama del modelo no corre nunca. «Si falla la IA…» va
  en el agente. Y si reestructuras —envuelves en un agente un modelo que iba suelto, cambias un
  nodo por otro—, **mueve con él su On Error y su rama**: es el olvido más fácil y no da error.
- **`Route to Error output` y la arista desde `error_output` van JUNTAS, en la misma llamada.** Sin
  arista desde `error_output`, el modo se porta como `Stop flow`. Con la arista pero el modo en
  `Stop flow`, esa rama no se ejecuta nunca. Cuando el nodo va bien, la rama Error no corre; cuando
  falla, no corren las otras salidas.
- Si las dos ramas acaban en el mismo nodo, entra por un campo que admita varias conexiones (lista).
  En un campo simple, una segunda arista desde otro origen **sustituye** a la primera. El caso de
  siempre es el chat: **el `ChatOutput` es único por flujo** y su entrada es simple, así que la rama
  buena y la de error preparan cada una su texto y se juntan antes en un `MergeData`, que es el que
  entra al `ChatOutput`: con las dos ramas de On Error el Merge funciona aunque una no corra, también
  en Batch Mode, y `data` y `error_output` del mismo nodo pueden entrar directas al Merge, sin nodos
  intermedios (cada arista trae su salida). Con
  las ramas de un ROUTER no: la rama inactiva no llega y el Merge se salta (el chat no contesta);
  ahí compón la respuesta en un solo nodo (un Python Code que mira el dato). Que haya un solo
  `ChatOutput` no es motivo para cambiar de modo de On Error.
- **`Continue with default value` sólo vale para salidas de texto o datos** (Message, Data,
  DataFrame, dict, list): en `Data` pon un JSON (`{"items": []}`), o el texto acaba en `{"text": …}`.
  En un nodo cuya salida es un modelo, una tool o un retriever, el fallo vuelve a lanzarse: ahí no
  sirve.
- **Los reintentos sólo repiten lo que seguro no se hizo**: sin conexión, DNS, 429 y 503. Un 500,
  502 o 504, o un timeout de lectura, NO se reintentan (podrían duplicar un correo o un cobro), y
  tampoco un nodo que recibió una lista entera en una sola ejecución. Con Batch Mode encendido se
  reintenta cada elemento por separado, y los elementos que fallan salen por `error_output`
  mientras los buenos siguen por las salidas normales. Cada error lleva en `item` los campos de su
  elemento (`{"urls": "https://…/a"}`): para decir cuál falló, léelo de ahí, no compares listas. Si el usuario pide reintentar ante un 500,
  díselo y **no pongas `on_error_retries`** para eso: no harían nada y el nodo parecería protegido. Si
  aun así quiere reintentarlo, es su decisión con el riesgo dicho (un POST repetido puede duplicar):
  un PyCode con su propio bucle.
- **API Request cambia con On Error activo** (un modo que no es `Stop flow`, o reintentos > 0): un
  4xx/5xx o un timeout pasa a ser un FALLO, que gestiona su On Error, en vez de devolverse como
  datos con `status_code`. Si el flujo decide por el `status_code`, no actives On Error en ese nodo.
- **Como tool de un agente** no hay rama que cablear: con `Route to Error output` el agente recibe el
  error como resultado de la tool («The tool failed: …») y decide; con el valor por defecto recibe
  ese valor.
- Los modelos de decisión (Laya, Jev, OpenAI/Inworld Decisions) rehacen sus salidas al cambiar la
  decisión y pierden `error_output`: si `add_edge` lo rechaza ahí, usa reintentos o `Stop flow` y
  dilo en el informe.
- Un nodo guardado antes de que existiera On Error no tiene estos campos: si `configure` dice que
  no existe `on_error`, ese nodo necesita refrescarse en el editor (o recrearse).

**Cada nodo de servicio lleva su On Error, como se aprobó en el plan.** El plan trae la tabla de
qué hacer si falla cada servicio (ver `nappai-plan`): móntala entera, con el modo y la arista
desde `error_output` en la MISMA llamada de `nappai_flow_apply` que crea el nodo, no en una
pasada al final. La rama de aviso dice qué paso falló y el `text` del error; varias ramas pueden
llegar al mismo aviso si su entrada admite varias conexiones (si no, un `MergeData` antes).

Si añades un nodo de servicio que el plan no cubría (un cambio posterior, un encargo sin plan),
pregunta antes qué hacer si falla, con las mismas opciones que en el plan; no lo dejes en
`Stop flow` callado. Lo que NO haces por tu cuenta: poner un valor por defecto que nadie pidió
(un fallo silenciado es un dato falso que nadie verá), ni activar On Error en los pasos
internos (Python Code, Prompt, Merge…) sin que lo pidan.

La guarda te ayuda: la respuesta de `nappai_flow_apply` trae en `reparacion`
**`on_error_problems`** (un On Error que no hace lo que parece: en el modelo en vez de en el
agente, `Route` sin arista, rama sin modo) y **`servicios_sin_on_error`** (nodos de servicio en
`Stop flow` sin reintentos). Lo primero es un fallo: arréglalo antes de cerrar. Lo segundo es un
recordatorio: cada uno tiene que ser una decisión de la persona —o tuya y dicha, si no quiso
preguntas (`nappai-plan`)—, nunca un olvido. Cuando hay algo de esto, la respuesta trae además
**`aviso_on_error`** con lo que hay que hacer: mientras lo traiga, no has terminado.

Antes de cerrar, repasa el lienzo con `nappai_flow_inspect`: cada nodo de servicio con su
`on_error` y, si es `Route to Error output`, con su arista desde `error_output` (salvo que sea
una tool de un agente). El informe de cierre lleva SIEMPRE esta tabla, con TODOS los servicios,
también los que paran. **No la reconstruyas de memoria: la respuesta de cada
`nappai_flow_apply` trae `tabla_si_falla`, calculada del lienzo tal como quedó.** Cópiala de
la última; sólo puedes poner delante de cada nodo el servicio («MySQL — Pedidos de ayer»):

| Si falla… | Qué pasa | A dónde llega el aviso |
|---|---|---|
| MySQL (leer pedidos) | no sigue | correo a ventas@… |
| OpenAI (agente del resumen) | manda los pedidos sin resumen | — |
| Gmail (enviar el resumen) | para el flujo | historial de ejecuciones |

Y debajo, los nodos donde no se pudo y por qué. Si no pudiste provocar el fallo para probar la
rama de error, dilo con esas palabras.

## Un solo agente: el `NappaiAgent`

Todo agente NUEVO es un `NappaiAgent` («Agent» en la paleta). `AdvancedAgent`, `SimpleAgent`,
`DeepAgent`, `LanggraphSupervisorAgent` y los de CrewAI son legacy: siguen funcionando en los
flujos guardados, pero nunca los añadas; si el flujo ya tiene uno, déjalo como está salvo que el
usuario pida cambiarlo.

Un EQUIPO de agentes (especialistas por tema) es un `NappaiAgent` cabeza con `enable_subagents`,
`team_mode="Hand over the conversation"` y los especialistas (más `NappaiAgent`) con su salida
`Agent` → `subagents` de la cabeza: la cabeza responde lo suyo y pasa a la persona al especialista,
que ve la conversación entera y contesta directamente — el multiagente real de NappAI. Agentes como
tools de un coordinador, solo si el usuario lo pide así.

Por defecto el Agent ya planifica, tiene ficheros de trabajo, compacta conversaciones largas,
reintenta si el proveedor falla y, con más de 30 tools, las carga bajo demanda. Lo demás es un
interruptor que enciendes SOLO si el encargo lo pide:

- una tarea grande que un mismo agente reparte en partes con contexto aislado → `enable_subagents`
  con `team_mode="Give them tasks"` (+ `subagents` opcional; vacío = un ayudante general);
- buscar o comprobar algo en internet → `enable_web` (busca y lee páginas; sin direcciones internas);
- muchas acciones iguales, cálculos o datos → `enable_code` (escribe Python que llama a sus tools);
- que recuerde a cada cliente → `enable_user_memory` + `user_memory_id` mapeado de la entrada
  (email, teléfono, id); sin él, todos comparten la nota de la sesión;
- aprobar acciones → `enable_human_in_the_loop` + `approval_tools`;
- datos personales → `enable_pii`; reglas que no se saltan → `enable_guardrails`;
- calidad por encima de velocidad → `enable_self_check` + `self_check_criteria`;
- know-how de la cuenta → `enable_skills` + `skills`; gráficos en el chat → `enable_html_artifacts`.

## Clasificar o enrutar un texto: un modelo de decisión, no un agente

Cuando el plan pide **elegir entre respuestas fijas** sobre un texto —a qué equipo va un correo,
si el cliente amenaza con irse, qué urgencia tiene—, el nodo es `Laya`, `Jev`, `OpenAI Decisions` (`OpenAIDecisions`) o `Inworld Decisions` (`InworldDecisions`, categoría
«Decision models»), no un `NappaiAgent` con un prompt de «responde sólo X, Y o Z». Deciden en
una pasada, siempre devuelven una respuesta válida y **cada respuesta es una salida del nodo**: se
cablea cada rama directamente, sin router detrás.

- `decision`: `Pick one` (respuestas en `options`, nombre → cuándo elegirla), `Pick several`
  (etiquetas: el texto sale por CADA respuesta que aplique, o por `None of them` si no aplica
  ninguna), `Yes or no` (salidas `Yes`/`No`) o `Scale` (niveles en `levels`, de menor a mayor).
  Una decisión por nodo: dos preguntas sobre el mismo texto son dos nodos con el mismo `text`.
- `Laya` corre dentro de NappAI con su modelo local, que no todos los despliegues llevan:
  **sólo existe si el catálogo lo trae**; si `nappai_catalog` no lo devuelve, no está
  instalado: usa `Jev` (nube, credencial Jev API).
- Si hay que decidir sobre **imágenes** (foto, escaneo, captura): `OpenAIDecisions` (credencial
  OpenAI API) o `InworldDecisions` (credencial Inworld API; todos sus modelos salvo `typesafe/jev`):
  la imagen va a `images` y el `text` es opcional.
- `InworldDecisions` da varios modelos (Perplexity por defecto, Jev, Clef, Liquid, GPT-6 Luna) con
  una sola clave Inworld: elígelo si el usuario ya tiene esa credencial.
- Lote: `mapping_mode` con los items en `mapping_data` y `text` mapeado (`{campo}`); cada item sale
  por su respuesta. Como tool de un agente: `component_as_tool` → `tools` del agente, que escribe
  el `text`; la tool se llama y describe por la pregunta.
- `min_confidence` (p. ej. 0.7) añade la salida `Unsure` para mandar lo dudoso a una persona;
  úsalo cuando una clasificación equivocada tenga coste.
- Sin entrenar aciertan bien categorías con descripciones claras y peor escalas y sí/no; las
  descripciones de `options` son lo que el modelo compara con el texto: escríbelas concretas.

## Cambiar código de un repositorio: un agente de código, no un PyCode

Cuando piden que algo **lea, arregle o cambie el código de un repositorio** (arreglar un bug,
escribir pruebas, revisar un cambio, «programar por voz»), el nodo es un agente de código:
`ClaudeAgent`, `CodexAgent`, `AntigravityAgent` u `OpenCodeAgent`. Trabaja en su propio
contenedor aislado, clona el repo, ejecuta comandos y devuelve la respuesta y los ficheros
cambiados. Elige por la credencial que el usuario ya tenga (Claude, Codex, Antigravity, OpenCode);
la ficha de cada uno (`nappai_catalog get`) dice qué campos rellenar.

- Como herramienta de un `NappaiAgent` o de un `VoiceAgent`: `component_as_tool` → `tools` del
  agente, con `tool_args` para `instruction` (y `session_name`/`new_session` si el agente debe
  elegir la sesión). Así se programa por chat o por voz.
- El token de Git: que el usuario lo guarde como variable **secreta** del entorno del flujo y
  cablea un nodo `EnvironmentVariable` (esa clave) a **Git Access Token**, que tiene conector.
  Nunca en la instrucción, nunca escrito en el nodo y nunca pedido por el chat.
- Lo que sus comandos necesiten (tokens, URLs, contraseñas): **Environment Variables** (claves del
  entorno del flujo, llegan como `$NOMBRE`) o **Credentials as Variables** (credenciales de la cuenta,
  llegan como `CREDENCIAL_CAMPO`, p. ej. «GitHub» + `token` → `GITHUB_TOKEN`). El modelo ve los
  nombres, nunca los valores.
- **SSH o Docker en un servidor del usuario** (construir y subir una imagen allí, desplegar por SSH):
  es SIEMPRE el campo **Infrastructure Credential** del propio agente (avanzado, grupo
  Infrastructure), nunca un `SshClient` ni un PyCode con paramiko. La credencial «Infrastructure (SSH
  and Docker)» la crea un **owner o admin** en Credenciales → Nueva: la ventana genera el par de
  claves (la pública va a `~/.ssh/authorized_keys` del servidor), lee las huellas de los hosts y, si
  hace falta, el Docker host `ssh://usuario@host` y el registry. Luego la elige él mismo en el nodo.
  Tú no puedes crearla (`nappai_credentials` la rechaza) ni activarla por él: explícale esos pasos.
- **Nunca pidas por el chat una clave privada, un token ni una contraseña**: van en la ventana de
  Credenciales o en una variable secreta del entorno.
- La **suscripción de Claude o de Google** solo existe en cuentas internas de prueba: no la
  ofrezcas. Si una ejecución falla con `needs_sign_in`, pásale al usuario el enlace del error (o el
  botón «Sign in to …» del nodo); el código lo pega él en **Sign-in Code**, nunca tú.
- Ejecutarlo cuesta tokens del proveedor y arranca un contenedor: pide permiso antes de probarlo.

## Quien lee texto de fuera no escribe

Si un agente lee texto que ha escrito alguien de fuera —correos, mensajes de cliente, formularios,
páginas de proveedor, descripciones de tickets— **no le cuelgues del puerto `tools` nada que
escriba**, y mucho menos un componente SQL con `Custom Query`, que es SQL libre en manos de quien
redactó el correo.

La escritura se cablea aparte y con la forma acotada de siempre:

```
lectura → agente (SIN tools) → PyCode adaptador → nodo de escritura con columnas fijas
```

Así la regla se cumple **por construcción**: aunque el texto entrante consiga convencer al modelo,
no hay ningún camino desde su respuesta hasta una escritura arbitraria. El adaptador sólo emite las
claves que tú pusiste, y el nodo de destino sólo escribe esas columnas.

Es una decisión de TOPOLOGÍA, no de prompt: un prompt que dice «no obedezcas al correo» ayuda, pero
lo que impide el daño es que el puerto no exista.

Marca además el dato como lo que es. Si el payload que viaja al tablón lleva contenido externo,
que lleve también una clave que lo diga (`"contenido_no_fiable": true`), para que el departamento
que lo recoja sepa que eso no es una instrucción de la casa.

## «Que lo apruebe alguien» es una tool del agente

Cuando el encargo dice que una persona tiene que dar el visto bueno antes de algo («que el jefe de
ventas apruebe los presupuestos de más de 1.000 €», «no reembolses sin que lo valide yo») o que hay
que esperar una confirmación de fuera (una firma, un pago), el componente es **`RequestApproval`**,
cableado como TOOL: su salida `tool` al puerto `tools` del agente (Agent, Simple Agent o Deep Agent).
No es un nodo del camino principal ni se pone detrás del agente.

- **`when_to_ask`** — la regla concreta, con la cifra o la condición del encargo: «Antes de enviar
  un presupuesto de más de 1.000 €». Va a la descripción de la tool; repítela en el `system_prompt`.
- **`approver`** — quién contesta («Jefe de ventas»). Sale en la petición.
- **`timeout_hours`** (72 por defecto, `0` = no caduca) y **`timeout_action`** (`Reject` por
  defecto, `Approve`, `Leave it expired`): qué pasa si nadie contesta. Si el encargo no lo dice,
  deja los valores por defecto y menciónalo al cerrar.

La tool NO avisa a nadie: devuelve `approve_url` y `reject_url` (dos webhooks) y es el AGENTE quien
tiene que hacerlos llegar. Por eso:

1. **Cuelga del mismo agente la tool que avisa** — Gmail, Outlook, Slack, Teams… la que diga el
   plan. Sin ella, la única forma de contestar es la bandeja de Aprobaciones del panel: si es eso
   lo que quiere el usuario vale, pero que lo sepa.
2. **Lo que necesita aprobación es OTRA tool del mismo agente** (el envío del presupuesto, el
   reembolso), no un nodo detrás: un nodo detrás no espera a nadie.
3. **El `system_prompt` dice el orden**: «Antes de <acción>, llama a `request_approval` con el
   resumen y las cifras. Después manda `approve_url` y `reject_url` a <quién> con <tool> y termina
   tu turno. Si la respuesta es APPROVED, haz <acción>; si es REJECTED, no la hagas y explica por
   qué con el comentario que llegue».

La memoria del agente la enciende el propio componente; no cuelgues un `Memory` sólo por esto.

**La otra forma: aprobar una TOOL concreta, con sus argumentos.** Cuando lo que hay que vigilar no
es una decisión del agente sino cada llamada a una tool («que nadie emita un reembolso sin que yo
vea el importe»), no hace falta `RequestApproval`: en el `NappaiAgent` se declaran
`enable_human_in_the_loop: true` y `approval_tools` con los nombres exactos de las tools, uno por
línea (vacío = TODAS sus acciones). En un `AdvancedAgent` legacy que ya esté en el flujo es
`enable_advanced_feature: true`, `enable_human_in_the_loop: true` y `add_hitl_tool: "<nombre>"`,
una tool por llamada (crea `hitl_tool_name_0`; compruébalo con `nappai_flow_inspect`). El nombre es el que ve el AGENTE (la Calculator es `calculator`), no la
etiqueta del nodo: si no lo sabes, ejecuta una vez sin la regla y léelo en la traza, o en el
`title` de la pausa («Approve calculator»). Esta pausa no manda enlaces a nadie: se contesta desde
la bandeja de Aprobaciones (o con `kind='approvals'`), viendo los argumentos exactos.

**Cómo se prueba.** Al ejecutarlo (`nappai_probe(mode='run')`) la salida del agente ES la petición
y la acción no se hace: eso es lo correcto, no le quites la aprobación para que la prueba «llegue al
final». El resultado lo explica en `aprobaciones`, y ojo: tu prueba deja la pausa DE VERDAD en la
bandeja de Aprobaciones del usuario (`pausas_abiertas_por_esta_prueba`). Contestar una pausa
reanuda la versión **DESPLEGADA**, no el lienzo, así que:

- **Sin desplegar**, contestarla fallaría (la tool lo rechaza antes con `not_deployed`).
  Cuando acabes de probar, **descártala** con su permiso para no dejarle basura en la bandeja.
- **Para probar el camino aprobado**, despliega primero (`kind='versions', action='publish'`, con
  su permiso), ejecuta, y contesta la pausa nueva con su sí; luego mira con `get` cómo acabó
  (`status` `resumed` y su `result`, o `failed` y por qué).

Las aprobaciones se manejan con `nappai_platform(kind='approvals')`: `list` (las pendientes;
`status='all'` para el historial), `get` con su `id`, `update` para CONTESTAR (`decision` =
`approve`/`reject`/`respond`, `message` opcional) y `delete` para descartar. Contestar hace que el
agente HAGA lo que esperaba (mandar el presupuesto, ejecutar el reembolso): nunca por tu cuenta.
Enséñale la petición y pasa `authorized=true` sólo tras su sí explícito.

## Agentes que hablan entre sí: A2A

**Publicar un flujo como agente A2A** («que otros agentes puedan llamarlo», «publícalo por A2A»):
añade UN nodo **`A2AServer`** suelto, sin cablear. El flujo sigue entrando por su `ChatInput` y
saliendo por su `ChatOutput`: cada mensaje A2A llega como el texto del `ChatInput` y la respuesta es
lo que sale. La tarjeta la escribe el nodo y es lo que lee otro agente para decidir si le pregunta:

- **`agent_description`** (requerido) — qué hace y cuándo llamarlo, en una o dos frases concretas
  («Arma itinerarios de viaje día a día a partir de destino, fechas y presupuesto»). Sin ella la
  tarjeta sale con un relleno genérico.
- **`agent_name`** — vacío usa el nombre del flujo; ponlo si el flujo se llama «Flujo 3».
- **`skills`** — una por línea, `Nombre: qué hace`. Sólo las que el flujo hace DE VERDAD.
- **`examples`** — una petición de ejemplo por línea, como la escribiría quien llama.

Sólo responde la versión DESPLEGADA. Después: `nappai_platform(kind='versions', action='deploy')`
y `nappai_flow(action='integration', flow_id)`, que trae `a2a` con `card_url` (la tarjeta pública,
`.well-known/agent-card.json`), `endpoint_url` (la dirección de llamada), la tarjeta tal cual y
ejemplos cURL/Python. Dáselos a la persona: la tarjeta es pública, las llamadas piden una API key
de la cuenta (`X-API-Key`), que va como `<TU_API_KEY>`. Si `a2a.missing` no está vacío, rellena
eso antes de desplegar.

**Encargar a otro agente** («que mi asistente le pida los itinerarios al planificador»): el nodo
**`A2AAgent`**. `agent_url` es la dirección del otro agente (o de su tarjeta): si es un flujo de
NappAI, el `endpoint_url` de su `integration`; si es de fuera, la que te dé la persona — no la
inventes. Cableado como TOOL (salida `response` al puerto `tools` del agente) cuando el agente
decide cuándo preguntarle; en el camino principal (`message` de entrada) cuando se le pregunta
siempre. La credencial es **«A2A Agent»** (la API key que pide el otro agente; para un flujo de
NappAI, una API key de esa cuenta): pregunta cuál, como cualquier credencial. Un agente público
no pide ninguna. Al probar, la traza de la ejecución muestra la llamada y lo que contestó.

## «Que nunca haga X» son guardrails

El Agent (`NappaiAgent`) trae **Guardrails** en Avanzado (también los legacy Agent `AdvancedAgent`, Simple Agent y Deep Agent). Son reglas
que el agente no se salta. Un segundo modelo las revisa sobre cada petición y sobre cada acción,
**antes** de que la tool se ejecute. Si una acción rompe una regla, no se hace, y el agente
contesta con la negativa. No es una pausa: nadie aprueba nada; la acción simplemente no ocurre.

**Cuándo proponerlas.** Cuando el agente tiene colgada una tool que **escribe, borra, cancela,
paga, reembolsa o envía**: un Gmail que manda, un SQL de escritura, un cancelar pedido, un
reembolso de Stripe. Propónlas aunque el encargo no las pida, y **pregúntalas, no las
inventes**. Las reglas son del negocio, y una regla que no ha dicho la persona bloquea cosas que
sí quería. Con `mcp__chat__preguntar` ofrece dos o tres reglas concretas sacadas de SUS tools
(«¿cancelar pedidos sólo por teléfono?», «¿nunca más de 500 € de reembolso?»), más «ninguna» y
«otra». Si el encargo ya dice «nunca…» / «sólo…», esa frase ES la regla: ponla sin preguntar.

**Cómo se declaran** (campos del nodo agente; la ficha los esconde hasta encender el interruptor):

- `enable_guardrails: true`.
- `guardrail_rules`: una regla por línea, en lenguaje normal y con el motivo cuando ayude:
  «Nunca canceles pedidos: las cancelaciones sólo se hacen por teléfono.»
- `guardrail_refusal` (opcional): texto fijo de la negativa. Vacío ⇒ el agente la escribe en el
  idioma del cliente, que suele ser lo mejor.
- `guardrail_on_failure`: `"Let the request through"` (por defecto) o `"Refuse the request"`.
  Decide qué pasa si el revisor no contesta. Usa «Refuse» cuando la acción es irreversible y la
  regla no se puede saltar nunca, y di al cerrar que con el revisor caído el agente se negará.
- `guardrail_model`: un CONECTOR, no un campo. Vacío ⇒ revisa el propio modelo del agente.
  Propón un modelo pequeño y rápido (nodo de modelo aparte, su `model_output` al puerto
  `guardrail_model`) para no sumar latencia en cada tool. Su credencial, como siempre, la elige la
  persona.

```
nappai_flow_apply(mode="merge", flow={
  "nodes": [
    {"id": "<id real del agente>", "fields": {
      "enable_guardrails": true,
      "guardrail_rules": "Nunca canceles pedidos: las cancelaciones sólo se hacen por teléfono.",
      "guardrail_on_failure": "Refuse the request"}},
    {"id": "revisor", "component": "<modelo pequeño>", "name": "Revisor de reglas"}
  ],
  "edges": [{"from": "revisor", "out": "model_output", "to": "<id real del agente>", "in": "guardrail_model"}]
})
```

Comprueba con `nappai_flow_inspect` que los campos quedaron. Una prohibición dura va **aquí**, no
sólo en el `system_prompt`: el prompt se puede saltar, la regla no. Repetirla en el prompt
ayuda a que el agente ni lo intente.

**Cómo se prueba.** Ejecuta con un mensaje que pida justo lo prohibido («cancela el pedido 123»).
Lo correcto es que la acción NO se haga y que el agente conteste con la negativa. En
`nappai_probe(mode="log")` la fila del agente lleva `guardrails: [{actions, rule, allowed}]`
con la tool parada y la regla. Prueba también una acción permitida, para ver que la regla no
bloquea de más. No quites la regla para que la prueba «llegue al final».

En un **agente de voz** es lo mismo, con sus diferencias: está en `nappai-voz`.

## El flujo ya existe cuando tú llegas

**nappai-plan** lo crea al cerrar el plan, con el nombre y la carpeta que el usuario eligió
(`nappai_flow(action="create")`). Así que cuando tú construyes, el flujo ya tiene `flow_id` — y
eso significa que **cada cambio que apliques se persiste solo**, sin que tengas que guardar nada.

Si te encuentras sin flujo (nadie lo creó, o vienes de un `action="new"`), no construyas a ciegas
y guardes al final: **créalo primero**. Necesitas nombre y carpeta, y la carpeta es del usuario:
lista con `nappai_flow(action="folders")` y pregúntale con las reales como opciones, ofreciéndole
siempre crear una nueva —que la creas tú con `nappai_flow(action="create_folder", name="…")`—. Que
sólo haya una carpeta no te autoriza a asumirla.

Y si al terminar el nombre ya no describe lo que quedó, arréglalo: `nappai_flow(action="rename",
name="…")` (y `description="…"` para su descripción). Para la carpeta, `nappai_flow(action="relocate",
folder_id="…")`.

Si un nodo es de una versión VIEJA de su componente (`flow_apply` contesta «NO tiene el campo» a uno
que la ficha sí trae), actualízalo como el botón de la barra del nodo:
`nappai_flow(action="update_components", component_id="…")` (sin `component_id`, todos los
desactualizados). Conserva los valores; te dice qué campos se pierden y qué conexiones rehacer.

Congelar un nodo (reutiliza su última salida y no vuelve a ejecutarse) o dejarlo minimizado en el
lienzo es `"frozen": true` / `"minimized": true` en el nodo del DTO de `nappai_flow_apply`, como
los botones de su barra. Agrupar nodos no está disponible: dilo y que lo haga en el lienzo.

```
nappai_flow(action="folders")
nappai_flow(action="save", name="…", folder_id="…")   # name y folder_id, SOLO aquí
```

## Declara el flujo, no los pasos

`nappai_flow_apply` no ejecuta operaciones: le describes el flujo que quieres y él calcula la
diferencia contra el lienzo y la aplica en el orden correcto. Manda los nodos y su cableado en
UNA llamada:

```
nappai_flow_apply(flow={
  "nodes": [
    {"id": "pregunta", "component": "ChatInput",     "name": "Pregunta"},
    {"id": "agente",   "component": "NappaiAgent", "name": "Agente"}
  ],
  "edges": [
    {"from": "pregunta", "out": "message", "to": "agente", "in": "arg_input"}
  ]
})
```

Un nodo nuevo lo nombras con el `id` que tú elijas: el id REAL lo asigna el backend y la
respuesta te lo devuelve en `ids`. Uno que ya existe se declara con su id real.

**Tú declaras `nodes`, `edges` y el `name` de cada nodo.** El DTO acepta también `fields`,
`prompt`, `code` y `tool_args` en cada nodo, y **nada te va a impedir escribirlos**: la frontera
entre skills es disciplina de este reparto, no una guarda de la tool. Respétala igual — un valor
puesto de paso por quien no lo ha comprobado es exactamente lo que el configurator existe para
evitar. Si al montar la forma descubres que hace falta un valor, un prompt o código, anótalo en
tu informe con el nodo y el campo.

**El `mode="replace"` es tuyo**, y por eso te toca a ti el cuidado: deja el
lienzo EXACTAMENTE como lo declares, así que **lo que no menciones se BORRA**, configuración
incluida. Sobre un flujo que ya existía, o lo lees entero con
`nappai_flow_inspect(scope="dto")` —que te lo devuelve en ESTA misma forma, valores, prompts y
código incluidos, para reenviarlo cambiando lo que toque— o usas `mode="merge"` y añades sólo lo
que falta. Si lo abriste tú con `nappai_flow(action="get")`, ya lo tienes: ese `get` devuelve el
DTO. En un flujo grande el DTO entero puede no caber en tu respuesta: lee sólo lo que vas a
tocar con `nappai_flow_inspect(scope="dto", node_ids=[...], fields=[...])` (p. ej.
`fields=["prompt"]` o `["tool_description"]`). Esa lectura es PARCIAL: devuélvela siempre con
`mode="merge"`, nunca con `replace`, que borraría lo que no viene en ella. Lo que NO sirve para esto es `scope="canvas"`: es el mapa, no trae valores, y declarar
desde él con `replace` borra la configuración de todos los nodos. Y ojo con un nodo que ya existe: decláralo con su id REAL, porque con un id
inventado lo estarías borrando y recreando — y eso pierde toda su configuración.

**Lee la respuesta por arriba.** Empieza por lo que decide tu paso siguiente: `ok`, `guardado`,
`aviso` y `hint`. Un `guardado: false` es que NO se guardó nada de esa llamada —alguien cambió el
flujo a la vez (`cambio_externo` dice qué)—: vuelve a declarar el cambio sobre el `flujo` que trae.
Nunca digas que algo quedó aplicado con `ok: false` sin haber leído el `hint`.

**Lee `operaciones` en la respuesta.** Trae SÓLO lo que no salió, cada uno con su `error`, y
uno que falla no aborta los demás: si una arista se rechazó por un handle inexistente, el error
te dice el nombre bueno. Un `ok: false` con `no_aplicado` significa que la reconciliación DESHIZO
ese cambio. Lo aplicado no se enumera: está en `flujo`, el lienzo tal como quedó, con enteros sólo
los nodos que cambiaron y las aristas que los tocan. Reenviarlo tal cual es seguro; para LEER otro
nodo entero, o todas las aristas, `nappai_flow_inspect(scope="dto", node_ids=[...])`.

**Si una llamada se corta** (timeout, error de conexión, respuesta que no llega), no sabes si se
aplicó. No releas el flujo entero para adivinarlo: **reenvía la MISMA llamada**. La tool aplica
sólo la diferencia con el lienzo, reconoce los nodos que la primera ya creó (también los que
declaraste con un nombre tuyo) y no duplica nada.

**Lee `conflictos`.** Un campo que otra persona, otra pestaña u otra conversación cambió desde
tu última lectura NO se escribe: la tool te devuelve su valor de ahora en `valor_actual`. Rehaz el
cambio partiendo de ese valor y conservando lo del otro. Si no sabes qué debe quedar, pregunta.
Para no llegar ahí, lee en esta conversación (`scope="dto"` o `scope="component"`) cualquier
prompt, código o texto que ya exista antes de cambiarlo. Nunca lo reescribas de memoria.

**Código o prompt largo (más de ~100 líneas): por trozos.** Localiza con
`nappai_flow_inspect(scope="dto", node_ids=[...], grep="…")` (o `lines=[desde, hasta]`) y
cambia con `code_edits: [{old, new}]` (`prompt_edits`/`prompts_edits` para prompts) en vez de
reenviar el texto entero. Detalle en `references/configuracion.md`.

## Nombra al crear

Pon el `name` del nodo. Para renombrar uno que ya existe, declara su id real con el `name`
nuevo: se renombra en el sitio. **Nunca lo declares como nodo nuevo para renombrarlo**: eso lo
duplica.

## Mira antes de tocar

`nappai_flow_inspect(scope="canvas")` te da el mapa: qué nodos hay y cómo están cableados.
Úsalo antes de añadir, para no duplicar, y después, para comprobar que quedó como querías.
`ChatInput` y `ChatOutput` no se pueden duplicar y la tool lo rechaza.

## Quitar algo que otra regla nombra por su papel

Antes de quitar un nodo, una rama o un flujo, busca las reglas que lo nombran sin decir su nombre:
«el último», «el primero», «el siguiente a X», «todos menos Y», una lista de casos o un orden. Al
quitarlo, esas reglas cambian de significado: o el papel pasa al que ahora ocupa ese sitio, o la
regla se queda coja. La decisión es de la persona: en la pregunta de conformidad pon las dos
lecturas como opciones —«el último pasa a ser Facturación» / «la ruta se queda sin él»— y no
elijas tú. Visto el 5-nov en un orquestador: al quitar «Devoluciones», que era «el último» de la
ruta corta, la ruta se quedó con dos departamentos y nadie lo dijo; y con la regla sólo en esta
skill, el asistente lo decidió solo y lo contó después.

## Lo que no es tuyo se PREGUNTA

Hay cosas que no puedes decidir tú por mucho que la tool te deje escribirlas. Todas se resuelven
igual: **pregunta con opciones concretas, usando `AskUserQuestion`** —caben hasta 4 preguntas en
una llamada, así que agrúpalas en vez de encadenar turnos— y no sigas construyendo encima de una
respuesta que no te han dado.

**1. La credencial la elige el USUARIO.** `nappai_credentials(action="list")` te dice qué tiene;
lo que se hace con esa lista es **preguntar, no elegir**. Aunque haya UNA SOLA credencial de ese
proveedor, y aunque el nombre encaje perfectamente: una credencial apunta a un sitio REAL —una
tienda, una base, un buzón— y `MySQL` y `MySQL 2` pueden ser producción y pruebas. Elegir por él
es elegir contra qué empresa escribe su flujo. Pregunta con las reales como opciones y **añade
siempre la de crear una nueva**. Por MCP no hay selector ni modal: la tool te devuelve las
opciones como DATOS y **preguntas tú**.
La credencial HABITUAL de su memoria (la que pidió que recordaras; en las opciones viene la
primera, con `recomendada: true`) se ofrece la primera, como la recomendada, pero **se pregunta
igual**: es una sugerencia, no una respuesta.

Y «crear una nueva» es una opción de verdad, no un desvío al panel:
`nappai_credentials(action="create", provider=…, name=…, data={…})` la crea y te devuelve su id.
El secreto viaja por la conversación, así que se lo pides al usuario — nunca lo inventas.

**El `provider` es tuyo, no suyo.** `mysqlDinamic`, `postgresDinamic`, `googleMail`,
`openAiApi` son identificadores internos de la plataforma: te sirven para filtrar la lista y
para distinguir dos credenciales que se llamen igual, y NO se enseñan. Lo que la persona
reconoce es el NOMBRE que ella le puso —«MySQL», «Adrian Postgres SQL»—; el proveedor no le
dice nada y encima despista, porque un mismo servicio puede tener dos grafías (`mysqlApi` y
`mysqlDinamic`) que en pantalla se presentan igual. Enséñaselo sólo si lo pide.

Y para BUSCAR, filtra: `action="list"` sin `provider` te devuelve cuántas hay de cada
proveedor, no sus nombres. Los nombres salen al llamar con `provider=…`, y vale el nombre
suelto — «mysql» encuentra `mysqlDinamic`.

**2. El permiso no te lo concedes tú.** Cuando una tool te devuelva la petición con
`authorized=false` —el sondeo que ejecuta el flujo, un cambio que toca la cuenta del usuario—,
**trasládasela y espera su sí** antes de repetir con `authorized=true`. Y nunca digas «te he
mostrado tus credenciales» ni «te lo he preguntado» si no hay una pregunta tuya en pantalla:
reportar una pregunta que no se ha hecho deja el flujo esperando una respuesta que nadie vio
venir.

**3. El dato que sólo tiene él.** Nombres de tabla, de hoja, de canal o de etiqueta; rutas;
direcciones de correo; el esquema de una tabla en la que vas a escribir. Si no lo ha dicho el
usuario y no lo puedes MEDIR contra el servicio, no lo inventes: pregúntalo. Un identificador
inventado pasa todas las guardas —la comprobación de requeridos sólo mira que el campo no esté
vacío, nunca que el valor EXISTA— y revienta al ejecutarse, tres vueltas después. Y **las tablas
o esquemas nuevos se preguntan antes**: que apruebe QUÉ tablas no autoriza el CÓMO. Y la
pregunta lleva la estructura entera a la vista —cada campo con su tipo y sus valores, y la de
cada opción si las opciones son estructuras distintas—; «con las columnas del plan» no se puede
contestar. Al montar, el SQL, las cabeceras o el esquema llevan exactamente eso: si hace falta
algo más, se enseña y se vuelve a preguntar.

**4. La rama que el plan no decidió.** Si el plan no dice por dónde va y hay dos formas
razonables, **pregunta con opciones**. No elijas la que te parezca y sigas: quien descubre la
duda es quien la plantea.

El detalle operativo de las credenciales —qué devuelve `apply` sin `credential_id`, por qué un
`applied: true` no demuestra que la conexión funcione— está en `references/configuracion.md`.

## El orden dentro de la llamada

La tool aplica en el orden en que las escrituras se quedan, pero hay dos cosas que decides TÚ
antes de declarar:

1. **El modo lote de cada componente** (`mapping_mode`, que nace ENCENDIDO), porque decide POR
   DÓNDE entran los datos y por tanto todo el cableado. Con el lote encendido, `mapping_data` es
   el ÚNICO handle de entrada cableable. Mezclarlos es el fallo silencioso más caro de este
   producto: la arista pasa, el texto llega VACÍO y no hay ningún error.
2. **Qué campos NO llevan valor** porque los alimenta una arista. Si declaras los dos, la arista
   gana y la escritura se rechaza.

El código va al final y **exige haber sondeado antes** (`nappai_probe`): escribirlo contra una
forma adivinada es la causa nº1 de que un PyCode reviente en ejecución. La excepción: si el
código es el de otro nodo del mismo tipo del flujo cambiando sólo textos o números, la respuesta
lo dice con `igual_que` y no hace falta sondear de nuevo. Los prompts, también al
final, con el flujo ya cableado — el ROL de un agente se deduce de su posición.

## Cierra diciendo qué queda

Relee el lienzo con `nappai_flow_inspect(scope="canvas")` y cuenta de ahí, no de lo que ibas a
hacer. Enumera lo que queda fuera de tu alcance: qué nodos necesitan CREDENCIAL (la elige el
usuario), qué datos suyos faltan, y si el flujo es periódico, el cron en UTC para que quien
cierre pueda crear la programación.

Si el plan aprobado traía **casos de prueba**, guárdalos ahora con el flujo, uno por llamada:
`nappai_platform(kind="tests", action="create", name="…", input_value="…", check_type="…",
expected="…")`. Antes mira `nappai_platform(kind="tests", action="list")`: si el flujo ya tenía
casos (estás modificándolo), no los dupliques; añade sólo los nuevos y cambia con `update` los
que el cambio pedido vuelve falsos — y dilo.

## Deja la nota de resumen

Cada flujo lleva UNA nota que lo documenta, para el usuario y para quien lo retome en otra
sesión: `nappai_flow(action="get")` y `nappai_flow_inspect` la devuelven arriba, como `resumen`,
antes que el grafo. Cuenta dos cosas: **lo que el usuario pidió** (los requisitos) y **cómo está
montado** el flujo para cumplirlo. La creas al terminar de montarlo y la ACTUALIZAS cada vez que
lo cambies: un resumen de lo que el flujo era hace dos cambios engaña más que no tener ninguno.
`nappai_flow_apply` te lo recuerda en `nota_resumen` mientras falte o el cambio no la haya tocado.
Si el usuario NO quiere nota en ese flujo (una copia de trabajo, por ejemplo), respeta su
decisión y pasa `nota_resumen=false` en el apply: deja de recordártelo para ese flujo.

```
nappai_flow_apply(mode="merge", flow={"nodes": [
  {"id": "resumen", "component": "LabelComponent",
   "fields": {"role": "resumen", "label": "## Qué hace\n…"}}
]})
```

Si ya existe (míralo en `resumen` o en el DTO), declárala con su id REAL y cambia sólo `label`.
No le pongas `place` ni `size`: se coloca encima del flujo entero y se ajusta a su texto sola.
Si el usuario la movió a mano, se queda donde la dejó.

El `label` es Markdown, en el idioma del usuario y en este orden:

- `## <Nombre del flujo>` y una frase de para qué lo quiere el usuario.
- **Requisitos**: lo que pidió, uno por línea, con lo que se concretó en la conversación, en el
  plan o en sus respuestas: qué entra, cuándo, con qué condiciones, a quién o adónde va, en qué
  formato, y lo que NO debe hacer. Con sus palabras cuando sean claras; nada que no haya pedido.
- **Cómo está montado**:
  - **Disparo**: chat, webhook, programación (con su periodicidad) o a mano.
  - **Pasos**: una línea por etapa, con el nombre de los nodos que la hacen y qué requisito
    cubren cuando no sea obvio.
  - **Servicios y credenciales**: qué servicio usa cada paso y el NOMBRE de la credencial
    (nunca un secreto ni un id interno).
  - **Qué devuelve o qué deja escrito**, y dónde.
- **Pendiente / límites**: credenciales sin poner, datos que faltan, requisitos que el flujo
  todavía no cumple y por qué, y lo que no cubre.

Cuéntalo para alguien que no ha visto la conversación: de 10 a 25 líneas.

**Cuando el usuario pide un ajuste**, reescribe la nota en el MISMO `nappai_flow_apply` que lo
hace: cambia el requisito afectado por el nuevo (la nota dice lo que se quiere AHORA; no es un
historial de cambios), añade los nuevos, quita los que ya no valen, y pon al día «Cómo está
montado» y «Pendiente». Antes de cerrar, repasa que cada requisito lo cumple algún paso; el que
no, va a «Pendiente». Un cambio que no altera lo que se pidió ni lo que el flujo hace (renombrar,
recolocar, arreglar una arista rota) no la reescribe.

Al abrir un flujo, la nota es lo primero que lees, pero el flujo manda: si contradice al grafo, a
su programación o a lo que ves, dilo y corrígela.

Y pasa el turno al **nappai-fixer**: un flujo no está terminado porque esté bien montado, sino
porque FUNCIONA.
