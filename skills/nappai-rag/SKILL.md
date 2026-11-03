---
name: nappai-rag
description: Diseña un RAG de NappAI a partir de la base de conocimiento real del usuario — la explora, elige y combina las técnicas de recuperación (híbrida, reordenación, filtros por metadatos, Self Query, Multi Query, compresión, padre-hijo, contexto en los fragmentos, grafo Neo4j) por las señales que encuentra, monta la ingesta y el agente, y demuestra con casos de prueba y RAG Evaluator que la versión elegida responde mejor que la básica. Úsala SIEMPRE que pidan un RAG, un agente o chatbot que responda desde documentos, manuales, una base de conocimiento, PDFs o registros, «que pregunten a…», o un grafo / GraphRAG / Neo4j, o registros que haya que contar o cruzar o guardar como nodos y relaciones (incidencias por técnico, pedidos por cliente, «el código de error como nodo») aunque no digan «grafo»; cárgala junto a nappai-plan, antes de cerrar el plan.
---

# Montar un RAG que elige sus técnicas

Un RAG básico (trocear, vectorizar, buscar los cinco más parecidos) acierta la respuesta entre
los cinco primeros resultados en torno al 83 % de las preguntas. El otro 17 % no se reparte al
azar: son siempre las mismas clases de pregunta. Hay códigos exactos que el vector no
distingue, el mismo código significa cosas distintas según la marca, hay párrafos que no dicen
de qué máquina hablan y hay recuentos que ningún fragmento contiene. Cada técnica de esta skill
arregla una de esas clases y cuesta algo: llamadas a un modelo, segundos por pregunta o
complejidad que alguien tendrá que mantener.

Tu trabajo es elegir las técnicas que **esta** base y **estas** preguntas necesitan, ni una
más, y **demostrarlo midiendo**. No sirve elegir por intuición ni apilar todo «por si acaso».
Las cifras de esta skill se midieron en NappAI con una base de prueba de 9 documentos y 40
preguntas. Te sirven para podar candidatos y estimar costes, pero no sustituyen a medir con los
datos del usuario.

Esta skill decide QUÉ montar. Cómo se escribe en el lienzo sigue siendo `nappai-flow-builder`,
y cerrar con la ejecución es `nappai-fixer`.

## 1. Explora la base antes de proponer nada

No propongas técnicas sin haber visto los documentos. Lo que hay que mirar está en el Storage
del usuario y se mira **con nodos y `nappai_probe`**, nunca leyendo ficheros por fuera. El
proyecto es de solo lectura y los datos se tocan a través de NappAI.

1. **Dónde están.** Pregunta la carpeta si no la ha dicho. Si los ha adjuntado al chat, primero
   cópialos al Storage con `nappai_platform(kind="files", action="create", attachment_id=…)`.
   `nappai_platform(kind="files", action="list", path=…)` enseña qué hay.
2. **Empieza la ingesta por sus dos primeros nodos**, que sirven además para el flujo final.
   Un `NappaiStorageFiles` en **List Files** (`folder_path`) va al handle `mapping_data` de otro
   `NappaiStorageFiles` en **Get File** con el modo lote activado, `selection_mode` = By Path,
   `file_path` = `{path}` y `content` = Text. Sondea el segundo con
   `nappai_probe(mode="execute", component_id=…, include_output=true)` (pide permiso). Así ves
   el texto real de cada documento.
3. **Anota el perfil de la base**, en pocas líneas, y enséñaselo al usuario:
   - cuántos documentos hay, de qué tipos (manual, política, informe, FAQ, ficha, contrato…) y
     su longitud aproximada;
   - si hay **códigos o referencias** (piezas, errores, SKU, expedientes) y si el mismo código
     se repite en documentos de distinta marca o producto;
   - si los documentos son de **varias marcas, productos, clientes o periodos**, y si eso está
     en el nombre del fichero, en el texto o en ninguna parte;
   - si hay **párrafos que no nombran su sujeto** («este código indica…», «en el apartado
     anterior…») o informes con la misma estructura que no repiten su mes;
   - si hay **procedimientos largos** paso a paso;
   - si hay **registros con relaciones** (incidencias con cliente, técnico y estado; pedidos con
     cliente y producto) o tablas;
   - el idioma.
4. **Pregunta por las preguntas.** Pide 5–10 preguntas reales que harán sus usuarios. Si no las
   tiene, propón tú los tipos que esperas a partir del encargo, del tipo «códigos de error y
   piezas», y pide que los confirme. Lo que se pregunta decide tanto como lo que hay en los
   documentos: una base llena de códigos donde nadie pregunta por código no necesita búsqueda
   por palabras.

El usuario no tiene por qué saber qué es BM25. Cuéntale lo que has visto en sus términos: «tus
manuales comparten códigos de error entre marcas: el E07 aparece en las tres».

## 2. De la señal a la técnica

La base por defecto es la que mejor relación calidad/coste dio para manuales, políticas y FAQs:

- **Ingesta:** fragmentos de 700–800 caracteres con 100–150 de solape, embeddings
  **FastEmbed Embeddings (Local)** con su modelo por defecto (sin clave, sin coste, bueno en
  español) y una base vectorial. Usa **Qdrant** si el usuario tiene servidor; si no, **FAISS**
  o **Chroma**, que guardan en su Storage. Si vas a filtrar por un campo `array` (códigos,
  productos), FAISS y no Chroma: Chroma guarda las listas como texto y no encuentra un valor
  suelto.
- **Pregunta:** la base en `Retriever` con 20 resultados → **Local Rerank** con 5. Reordenar
  subió la respuesta al primer puesto del 60 % al 77 % de las preguntas, por ~1,2 s y sin
  modelo de lenguaje.

Sobre esa base, cada técnica entra **solo si hay su señal**:

| Señal en el perfil o en las preguntas | Técnica | Qué ganó en la medición | Coste añadido |
|---|---|---|---|
| Preguntan por **códigos o referencias exactas** (JT-777, INC-2608-07) | **Híbrida:** `BM25RetrieverComponent` + la base en un `EnsembleRetriever` con `weights` `0.5, 0.5`, y Local Rerank detrás | Códigos entre los 5 primeros: del 88 % al 100 % | Ninguna llamada; milisegundos (BM25 lee la colección en cada pregunta: lento con colecciones muy grandes) |
| **Párrafos que no dicen de qué hablan**; el mismo código en varias marcas; informes iguales sin su mes | **`ContextualTextSplitter`** en la ingesta | Entre los 5 primeros del 83 % al 93 %; con híbrida + Rerank, **80 % primero y 100 % entre los 5** | 1 llamada por fragmento SOLO en la ingesta (80 fragmentos ≈ 80 llamadas, ~25 s); nada al preguntar |
| El mismo término significa cosas distintas **según una etiqueta** (marca, producto, cliente) y el valor se sabe de antemano o lo da la pregunta | **`MetadataTagger`** en la ingesta + **Filter by Metadata** de la base: `Manual` si el valor es fijo; `Dynamic` con el valor en modo herramienta para que lo escriba el agente | Preguntas con filtro entre los 5 primeros: del 33 % al 100 % (fijo) o al 83 % (lo escribe el agente) | Tagger: 1 llamada corta por fragmento en la ingesta. Filtro: nada |
| La pregunta trae un **filtro escondido** («las Vellani en julio») y hay varios campos combinables | **`SelfQueryRetriever`** con el MISMO `metadata_schema` del Tagger, `enum` con los valores tal como se guardaron y esos valores repetidos en la `description` (el Tagger no lee `enum`) | Preguntas con filtro: del 33 % al 83 % entre los 5 primeros | 1 llamada por pregunta (~1 s). Si el filtro falla, busca sin él |
| Preguntan **con otras palabras** que los documentos | **`MultiQueryRetriever`** (3 versiones + la original) | Primero: del 80 % al 90–100 % en ese tipo | 1 llamada por pregunta (~1,2 s) |
| Llegan **demasiados fragmentos** y el agente se pierde o el contexto cuesta | **`ContextualCompressionRetriever`** con `LLMChainFilter` | Primero: del 75 % al 88 % | 1 llamada por resultado, en paralelo (~1 s). Prioridad baja: Rerank suele bastar |
| **Procedimientos largos** que el fragmento corta | **`MultiVectorRetriever`**: un nodo en **Prepare Chunks** (ingesta), otro en **Search** (pregunta) | El agente lee la sección entera (2.000 car.) en vez de trozos; no encuentra más | Sin llamadas; ~3 veces más texto por búsqueda |
| **Relaciones o recuentos**: quién, cuántas, cuáles abiertas, el que más | **Grafo con `Neo4jGraphRAG`** (sección 4) o SQL si ya están en una base | 0 de 6 → **5 de 6** con Text2Cypher | 1 llamada por pregunta (~1,1 s); exige un Neo4j |
| Preguntas **sin respuesta** en los documentos que el agente contesta inventando | `min_score` (Minimum Relevance) de Local Rerank a 0,01 + instrucción de decir «no lo sé» | Rechazó 2 de 4 sin perder ninguna buena | Ninguno. Un umbral de parecido entre vectores NO sirve para esto |

Reglas que valen para cualquier combinación:

- **Una técnica por señal, y la señal tiene que estar en el perfil.** Si no hay códigos, no hay
  híbrida. Si no hay marcas ni periodos, no hay Tagger ni Self Query. Multi Query y Compression
  cuestan una llamada por pregunta para siempre: no entran sin una pregunta real que lo pida.
- **Un campo que puede tener varios valores por fragmento (códigos, productos) va como
  `array`.** Declarado como `string`, el modelo se queda con uno y el filtro falla. Los que
  mejor filtran tienen un solo valor por documento: marca, tipo, mes.
- **Mismo modelo de embeddings en la ingesta y en la pregunta**, siempre. Si lo cambias, hay
  que volver a ingerir todo.
- **Los modelos de lenguaje de la ingesta pueden ser rápidos y baratos** (Contextual, Tagger).
  El del agente que responde, mejor uno capaz. Cuál usar y con qué credencial lo decide el
  usuario. Si tiene un modelo local (Ollama), ofrécelo: la ingesta con contexto hace una
  llamada por fragmento. Con un modelo local pon **Parallel Requests** (`max_concurrency`, 5
  por defecto) **a 1** en Contextual Text Splitter, Metadata Tagger y el Build Graph de
  Neo4jGraphRAG: cada llamada de Contextual lleva el documento entero y cinco a la vez saturan
  la máquina del usuario.

## 3. Cómo se cablea

**Ingesta** (un flujo que se ejecuta una vez y otra cada vez que cambien los documentos):

```
Storage Files (List Files) ─mapping_data→ Storage Files (Get File, lote, {path}, Text)
  → ContextualTextSplitter.data_inputs  (o RecursiveCharacterTextSplitter.data_input)
  → MetadataTagger.data_inputs          (solo si hay filtros)
  → <Base>.ingest_data con Operation=Add  ← FastEmbed en `embedding`
```

Con padre-hijo, en lugar del splitter va `MultiVectorRetriever` en **Prepare Chunks**, con su
salida **Chunks** a la base. El **Collection Name** o **Index Name** es estable y descriptivo:
la consulta lo repite letra por letra.

**Pregunta** (otro flujo, el que usan las personas):

- **Cada nodo de base vectorial entrega UNA sola salida conectada:** `base_retriever`,
  `search_results` (herramienta) y `vector_store` son excluyentes. La híbrida necesita
  **dos nodos de la misma colección, los dos en `Retriever`**: uno cuyo `base_retriever` va al
  Ensemble y otro cuyo `vector_store` va al `parent_vectorstore` de BM25. En `Add` (la operación
  por defecto) el nodo exige `ingest_data`.
- Híbrida:
  - el `retriever` de BM25 y el `base_retriever` de la base van a `base_retrievers` del
    Ensemble, por ese orden, con `weights` `0.5, 0.5`;
  - el `retriever` del Ensemble va a `base_retriever` de LocalRerank (`top_n` 5);
  - los candidatos los ponen las dos ramas: BM25 con `top_k` 20 (por defecto 5) y la base con
    `number_of_results` 20. El `number_of_results` del Ensemble solo recorta su salida
    `search_results`; no limita el `retriever` que va a LocalRerank.
- **Como herramienta de un agente**, la salida es la `search_results_out` de LocalRerank, o la
  `search_results` de un retriever. Dale **Tool Name** y una **Tool Description** que diga QUÉ
  contiene, por ejemplo «Busca en los manuales: errores, reparaciones, piezas, mantenimiento y
  garantía». Es lo que lee el agente para decidir.
- **Self Query** se da al agente por su salida propia **Tool** (`tool`), con `tool_name` y
  `tool_description`, no por el interruptor genérico de herramienta. Su `parent_vectorstore` es
  el `vector_store` de un nodo de la base en `Retriever`.
- Un filtro que escribe el agente: un nodo de la base con **Filter by Metadata** en `Dynamic` y
  el **Metadata Filter (JSON)** en modo herramienta. Si el campo es fijo y solo cambia el valor,
  es más fiable una fila `Manual` con **Field** fijo y **Value** en modo herramienta.
  Con un campo `array`, `Equal` coincide si la lista tiene ese valor (FAISS, Qdrant, PGVector).
  `Contains` busca un trozo de texto (`E0` casaría con `E07`): no lo uses para códigos. Chroma no
  ofrece `Contains` y guarda las listas como texto, y Neo4j no mira dentro de listas.

Antes de escribir, pide los contratos de todos estos componentes en UNA llamada:
`nappai_catalog(action="get", items=[{"name": "Qdrant", "operation": "Retriever"}, {"name": "LocalRerank"}, …])`.
Ahí están los nombres reales de cada campo y handle. Lo de arriba es la forma, no un sustituto
del contrato.

## 4. Cuando los datos tienen relaciones: grafo con Neo4j

Un RAG de fragmentos ve trozos sueltos. No sabe contar ni cruzar: una incidencia abierta en
julio y cerrada en agosto aparece en dos informes y se cuenta mal. Si las preguntas son
«¿cuántas…?», «¿qué … tiene X?», «¿cuál tiene más…?», «¿quién lleva…?», propón un grafo. Si
esos datos ya viven en una base SQL del usuario, una consulta SQL como herramienta puede bastar.
Ofrécele las dos opciones.

Al revés también: **si te piden un grafo y lo que van a preguntar no cuenta ni cruza datos**
(manuales, políticas, FAQ: «cómo se purga la caldera», «qué significa el E07»), no lo montes sin
más. Pide 3–5 preguntas reales y dile que para eso un grafo aporta poco frente a buscar en los
fragmentos (§2), y cuesta un Neo4j y un esquema que mantener. Si entre esas preguntas hay
recuentos o relaciones (qué técnico, cuántas por cliente), entonces sí: grafo para esas y
fragmentos para el resto, en el mismo agente.

Todo se hace con `Neo4jGraphRAG`, un nodo por operación:

1. **Diseña el esquema CON el usuario antes de guardar nada.** Acordad qué tipos de nodo hay,
   cuál es la clave de cada uno, qué relaciones los unen y qué valores admite un estado.
   Propónselo en una línea por relación:
   `(Incidencia)-[:ASIGNADA_A]->(Tecnico)`, y debajo cada tipo de nodo con TODAS sus
   propiedades, su tipo y los valores válidos: `Averia(codigo: texto, clave · fecha: fecha
   AAAA-MM-DD · estado: abierta | reparada)`. Si una consulta va a contar solo una parte (solo
   las averías «reparada»), dilo también. No inventes los nombres de las columnas: sondea el
   fichero o la tabla y usa los reales. Lo que se monta (`patterns`, `node_types`, las
   relaciones de Add Records) usa esos MISMOS nombres: si cambias uno, enséñalo y pregunta.
2. **Guardar:**
   - **Filas que ya tienen campos** (JSON o CSV del Storage, una tabla): **Add Records**.
     `node_label`, `key_property` y `relationships`, una línea por relación:
     `cliente -> DE_CLIENTE -> Cliente.nombre`, con las columnas extra entre paréntesis
     (`modelo -> EN_MAQUINA -> Maquina.modelo (marca)`). No usa IA, es exacto y repetible. Si
     las filas tienen una columna de **texto libre** (descripción, avería, notas), conecta un
     FastEmbed en `embedding` y pon esa columna en `text_property`: así crea el índice vectorial
     además del de palabras. Sin él no hay **Hybrid + Graph** (paso 4), que necesita los dos.
     Usa el mismo FastEmbed en la carga y en la consulta.
   - **Texto con un formato fijo** (informes con la misma cabecera por incidencia, exportaciones):
     sacar las filas con un `PyCode` y cargarlas con Add Records es exacto y no gasta modelo.
     Dilo y elígelo. Build Graph es para texto sin forma fija.
   - **Texto** (informes, partes, correos): **Build Graph** con esquema completo:
     - `patterns` con las relaciones;
     - `node_types` con las propiedades (la primera es la clave) y los valores válidos, por
       ejemplo `Incidencia(codigo, fecha, estado: abierta | cerrada)`;
     - una línea en `instructions` con las normas de escritura.

     Sin esquema salen 48 tipos de nodo para 4 reales. `save_chunks` guarda además los pasajes
     enlazados a sus entidades.
3. **Enséñale el resultado con Graph Schema** (`nappai_probe` sobre ese nodo): etiquetas con
   cuántos nodos tiene cada una, propiedades con sus valores reales y relaciones. Comprobad
   juntos que es el grafo que queríais antes de montar el agente.
4. **El agente, con tres herramientas** de tres nodos sobre la misma credencial:
   - **Cypher Query** para las preguntas que se repiten. Escribe tú la consulta fija, de solo
     lectura, con huecos `$tecnico`, `$estado`; cada hueco es un argumento que rellena el
     agente. Usa los nombres que dio Graph Schema. El agente escribe el valor como lo dice la
     persona («Lucia», «lucía ortega»), así que:
     - en la **Tool Description** pon, para cada hueco, los valores tal como están guardados,
       con sus tildes (`tecnico`: Javier Ruiz · Lucía Ortega · …), sacados de Graph Schema;
     - en la consulta compara sin mayúsculas: `WHERE toLower(t.nombre) = toLower($tecnico)`.
       Neo4j no quita tildes: lo que lo resuelve es la lista de valores.
   - **Hybrid + Graph** con `retrieval_query` vacía, para «¿ha pasado antes algo parecido?»:
     cada resultado llega con su cliente, técnico y máquina. Va siempre que los registros
     tengan texto libre (paso 2: FastEmbed en la carga). Si no lo tienen, no hay nada parecido
     que buscar: monta las otras dos y díselo a la persona.
   - **Text2Cypher** para lo que no se puede prever (recuentos, rankings), con 2–4 `examples`
     `Pregunta: … / Cypher: …` escritos con los valores reales (`'abierta'`, no `'Abierta'`) y
     que cubran contar con filtro, recorrer dos relaciones, fechas y «el que más».
   - Añade **Graph Schema** como cuarta herramienta si el agente tiene que descubrir el grafo.

   El System Prompt dice cuándo usar cada una y que **un resultado vacío o un cero es la
   respuesta** («no hay»): como mucho un reintento tras mirar el esquema. «Si vuelve vacía,
   prueba otra vez» deja al agente en bucle con una pregunta sin datos, y con un modelo local
   que razona (qwen3, deepseek-r1) cada vuelta tarda medio minuto y el turno no acaba nunca.
   Con esos modelos, pon además un tope al agente: `enable_advanced_feature` →
   `enable_model_call_limit` con `model_run_limit` 8 y `model_thread_limit` 0 (por defecto 10
   por conversación: con memoria, el agente dejaría de responder a la undécima llamada). `Max
   Iterations` no limita nada. Y desactiva `reasoning` en el nodo de Ollama: su `Timeout` no
   corta la llamada. Text2Cypher, Cypher Query y Graph Schema son de solo lectura.
5. **La credencial `neo4jApi` la elige el usuario**, con el selector de credenciales de la
   plataforma, como cualquier otra: una por turno, y no está puesta hasta ver `applied`. Las
   que tiene son las que devuelve la plataforma en ese momento: no digas cuántas hay ni cuál
   vas a usar sin haberlas listado. Si no tiene ninguna, dile que la cree (dirección `neo4j://…` o `neo4j+s://…`, usuario y
   contraseña). Para un agente que atiende a clientes, recomiéndale un usuario de Neo4j de solo
   lectura.

El mismo agente puede tener a la vez la búsqueda en documentos y las herramientas del grafo: es
el asistente técnico completo.

## 5. El agente que responde

- **`LanggraphRAGAgent`** (RAG Agent) cuando la respuesta tiene que salir solo de los
  documentos, citar sus fuentes y decir «no lo he encontrado» en vez de inventar:
  - los retrievers van a `retrievers`;
  - `enable_document_grading`, `enable_hallucination_check` y `enable_answer_check` se quedan
    activados;
  - `enable_web_search` se queda apagado salvo que lo pida;
  - `show_sources_footer` activado;
  - `metadata_schema`, si hay etiquetas: con él el propio RAG Agent escribe el filtro de cada
    pregunta, sin campos en modo herramienta. Antes de montarlo, enséñalo en una tabla —campo,
    tipo, valores del `enum`, para qué filtro sirve— justo encima de la pregunta del plan, no
    perdido en la prosa de antes. Lo montado lleva esos campos: si uno cambia de forma
    (`fecha` → `fecha_num` AAAAMMDD para poder comparar) o desaparece, enséñalo y pregunta. En un retriever sin filtro nativo (Ensemble,
    Local Rerank) lo aplica después de buscar, sobre los resultados que llegan, y si ninguno
    cumple busca sin filtro;
  - `system_prompt` (Additional Instructions) dice en nombre de quién habla y qué responder
    cuando no encuentra nada. Si el perfil mostró un término que **cambia según una etiqueta**
    (el mismo código en varias marcas), dice también qué hacer cuando la pregunta no trae esa
    etiqueta: preguntarla, o responder por separado para cada valor nombrándolo. Nunca elegir
    uno en silencio.
- **`Agent`** con las búsquedas como herramientas cuando combina fuentes (documentos + grafo o
  SQL) o tiene que elegir entre herramientas. Su System Prompt nombra cada herramienta y cuándo
  usarla, y termina con «Responde solo con lo que devuelven tus herramientas; si no está, dilo y
  no lo inventes».
- **Memoria:** pregúntale si la gente hará preguntas encadenadas («¿y cuánto cuesta?»), como
  una opción más de la conformidad del plan. No la actives por tu cuenta: guarda las
  conversaciones de la gente y es decisión suya.

## 6. Mide antes de dar nada por bueno

Elegir por señales es una hipótesis. La prueba es comparar, con las mismas preguntas, la
versión básica con la mejorada, añadiendo **una técnica cada vez**.

1. **El juego de preguntas.** De 20 a 40 preguntas, repartidas por los tipos del perfil:
   - otras palabras;
   - código exacto;
   - con filtro;
   - fragmento sin contexto;
   - recuento;
   - si un término cambia según una etiqueta, 1–2 **ambiguas**, sin esa etiqueta («una máquina me
     da E07»), con el criterio «pregunta la marca o responde para cada una nombrándola»;
   - y siempre 3–4 **sin respuesta** en los documentos.

   Escríbelas a partir del texto que sondeaste, con la respuesta correcta y la **frase clave**
   que una buena respuesta tiene que contener (la pieza, el código, la cifra). Las del usuario
   van primero. Enséñale la lista y deja que la corrija: él sabe qué cuenta como acierto.
2. **Guárdalas como casos de prueba del flujo de consulta:**
   `nappai_platform(kind="tests", action="create", name=…, input_value=<pregunta>, check_type="contains", expected=<frase clave>)`.
   Para las que no tienen una frase única, `check_type="criterion"` con el criterio en
   `expected`. Para las preguntas sin respuesta, el criterio es «dice que no tiene el dato y no
   inventa». El `name` lleva el tipo delante
   («código · JT-777»), para poder contar aciertos por tipo.
   - **Lo esperado sale de los datos completos, no de la muestra que sondeaste.** Una lista
     («las abiertas de Lucía») o un recuento se calcula sobre todo el conjunto: en un grafo, con
     el propio Cypher Query o Text2Cypher ya cargados; en documentos, leyendo el fichero entero.
     Una lista esperada incompleta da por buena una respuesta a la que le falta un elemento.
   - **Una lista se comprueba entera:** un `regex` (distingue mayúsculas: empieza por `(?i)`)
     o un `criterion` que exija TODOS los elementos, no un `contains` del primero. Y no juzgues un `criterion` leyendo una salida
     recortada: si la ves cortada, dilo y compruébalo de otra forma.
3. **Mide la base:** monta primero la versión básica (sección 2) y ejecuta
   `nappai_probe(mode="suite")`. Juzga los `criterion` con
   `nappai_platform(kind="tests", action="judge", id=<id del resultado>, passed=…, reason=…)` y
   anota los aciertos por tipo.
4. **Añade UNA técnica y vuelve a medir** con `mode="suite"`. La suite marca `regresiones`
   (casos que pasaban y ya no):
   - la técnica se queda solo si sube los aciertos de su tipo **sin regresiones**;
   - si no aporta, quítala y dilo;
   - si empata, gana la más barata.

   Una técnica de ingesta (Contextual, Tagger) requiere volver a ingerir: hazlo en una
   **colección nueva**, para poder volver a la anterior sin coste.
5. **RAG Evaluator para la nota fina.** Un flujo aparte de evaluación:
   - un `PyCode` devuelve una fila por pregunta con `question`, `answer` (la salida que dio la
     suite) y `reference` (la respuesta correcta);
   - **el `context` hay que reconstruirlo:** la suite no devuelve los fragmentos. En el mismo
     flujo, repite para cada fila la búsqueda de esa versión (los mismos nodos de búsqueda en
     modo lote, con la pregunta de la fila) y júntala a la fila. Sin contexto no hay fidelidad
     ni calidad de búsqueda: esas métricas no se calculan y faltan en `scores`;
   - esas filas van a `rows` de `RAGEvaluator`, con el juez en `llm`. **El juez tiene que ser
     un modelo capaz** (el usuario elige proveedor y credencial). Un modelo local pequeño
     (qwen3:8b) da notas sin sentido: solo da por correcta la respuesta que copia la de
     referencia. Si es lo único que hay, dilo y no presentes sus notas como prueba;
   - léelo con `nappai_probe`: `scores` da las medias, `graded_rows` el detalle.

   Una `correctness` ≥ 0,9 cuenta como acierto. Hazlo con la base y con la versión final, con
   las MISMAS filas y el MISMO juez. Si la diferencia es pequeña, repítelo: el juez varía algo
   de una vez a otra.
6. **Informa con una tabla** de qué técnica entró, por qué (la señal), cuánto mejoró (aciertos
   por tipo, base → final, y las notas de RAG Evaluator) y cuánto cuesta (llamadas en la
   ingesta, llamadas y segundos por pregunta). Añade una línea con lo que **no** pusiste y por
   qué.

Los casos se quedan guardados con el flujo: cualquier cambio posterior se vuelve a medir con
`mode="suite"`, y publicar avisa si algo dejó de pasar.

## 7. Lo que es del usuario, se pregunta

Se le preguntan siempre:

- la carpeta de sus documentos;
- la carpeta donde se guardan los flujos;
- cada credencial: servidor Qdrant, Neo4j, modelo de lenguaje;
- el esquema del grafo;
- si quiere memoria;
- qué cuenta como respuesta correcta.

Las preguntas van con opciones concretas, y las credenciales por su selector, una por turno.
Lo que no se le pregunta es qué técnica usar: eso lo decides tú, lo mides y se lo explicas.
