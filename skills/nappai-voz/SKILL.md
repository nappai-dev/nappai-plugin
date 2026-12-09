---
name: nappai-voz
description: Agentes de VOZ de NappAI de cara al usuario — montar un agente que atiende llamadas, una centralita de varios agentes que se transfieren la llamada, un flujo que LLAMA por teléfono (llamada saliente, `VoiceOutboundCall`), desplegarlos, PUBLICARLOS (webrtc / sip), probarlos y leer sus llamadas. Úsala SIEMPRE que el flujo tenga o vaya a tener un VoiceAgent, o que pidan «agente de voz», «que atienda el teléfono», «centralita», «que pase la llamada a…», «que el bot llame», «llamada saliente», «outbound», «llamada proactiva», «avisar / recordar por teléfono», «campaña de llamadas», «publica el agente», «número de teléfono» o «trunk».
---

# Agentes de voz: montar, desplegar, publicar, probar

Un flujo con `VoiceAgent` no se «ejecuta»: **atiende llamadas**. El lienzo dice QUIÉN es el
agente (prompt, voz, herramientas). Cómo le llega una llamada (web o teléfono, qué número, qué
trunk) se decide al **publicarlo**, y no en el lienzo.

El agente también puede **llamar él**: otro flujo marca con el componente `VoiceOutboundCall`
(«Outbound Call») y el agente de voz lleva la conversación. Si el encargo dice que el bot llama,
avisa, recuerda o hace seguimiento por teléfono, es eso; está en
[Llamadas salientes](#llamadas-salientes-el-agente-llama). No digas que no se puede.

## Las tres reglas que no se ven en el lienzo

1. **Un flujo = UN agente de voz.** Sólo contesta el primer `VoiceAgent`; un segundo en el mismo
   lienzo no contesta nunca y no da error en ninguna parte. Una centralita de N agentes son N
   flujos.
2. **El destino de un `VoiceTransfer` es otro FLUJO, no un nodo**: `destination_type="voice_agent"`
   y `agent_flow` = nombre del flujo receptor, elegido de las opciones reales. Entre los dos
   agentes no hay ninguna arista.
3. **Lo que contesta es la versión DESPLEGADA**, la del receptor de una transferencia también.
   Un receptor sólo guardado corta la llamada a mitad con «ese agente no está disponible».

## El orden

1. Monta y guarda **el que RECIBE** primero (`nappai_flow(action=create)` con un nombre que se
   entienda, porque es el que se elige como destino).
2. **Despliégalo**: `nappai_platform(kind='versions', action='publish')` sobre ESE flujo. El
   `name` de la versión tiene como mucho 20 caracteres y no se repite en el flujo («v1»,
   «v2-voz»); lo demás va en `description`.
   `versions` actúa sobre el flujo ABIERTO, así que hazlo antes de crear el siguiente.
3. Monta **el que ATIENDE**, con su `VoiceTransfer` colgado del puerto `tools` y `agent_flow` = el
   receptor. Si la transferencia va en los dos sentidos, la vuelta se configura al final.
   Si el agente tiene tools que **escriben, borran, cancelan, pagan o envían**, propón
   **Guardrails** (abajo) antes de desplegar.
4. Despliega también el que atiende.
5. **Publica** (`nappai_platform(kind='voice', action='update', flow_id=…, channels=[…])`):
   - `channels=['webrtc']` basta para el playground y el widget web: no hay nada que aprovisionar.
   - `['sip']` es teléfono real: necesita `trunk_name` (de `trunks_disponibles` en
     `kind='voice', action='list'`) y números. Los pones tú con `data={'phone_numbers':
     ['+34…']}` (sustituyen a los de antes), o se usan los de la consola o el nodo. No te
     inventes ninguno: los números los da la persona; si no hay, pregunta.
   - Lo que no pases (trunks, números) **se conserva** de la consola.
   - Si vuelve con `reason='transfer_targets_unavailable'`, hay receptores sin desplegar (o
     inexistentes): despliega los que nombra y vuelve a publicar.
   - Los receptores no necesitan número, porque se llega a ellos por transferencia. Publícalos
     por `webrtc` si el usuario quiere probarlos sueltos.

**No llames hasta haber hecho los pasos 1 a 4.** Qué necesita cada prueba:

| Para probar… | Hace falta antes |
|---|---|
| el agente que atiende (saludo, respuestas, sus tools) | estar guardado: la llamada corre su BORRADOR |
| una transferencia | el RECEPTOR **desplegado**, con su `VoiceAgent` en la versión desplegada |
| un cambio en el receptor, escuchado tras la transferencia | volver a **desplegar** el receptor |
| el playground o el widget del usuario | el que atiende publicado por `webrtc` |
| una llamada de teléfono real | el que atiende publicado por `sip`, con trunk y número |

Si un receptor está sin desplegar, `nappai_probe(mode='call')` **no descuelga**: vuelve con
`reason='transfer_targets_unavailable'` y la lista de receptores. Despliégalos y
vuelve a llamar. Que un receptor tenga algo por arreglar no es motivo para no desplegarlo:
arréglalo primero y luego despliégalo. Si el usuario no quiere desplegarlo, díselo: la
transferencia no se puede probar hasta que lo esté.

Desplegar y publicar cambian la cuenta del usuario: la plataforma le enseña su selector
Aceptar/Rechazar con el cambio, y ese selector es el permiso. No lo preguntes también por el chat.

Cada vez que toques un flujo de voz, vuelve a desplegarlo antes de cerrar. Si no lo despliegas,
dilo en tu informe: es la diferencia entre un cambio que existe y un cambio que se oye.

## Guardrails: lo que el agente no hace nunca en una llamada

`VoiceAgent` y `VoiceAgent Realtime` traen Guardrails, igual que los agentes de texto
(`nappai-flow-builder`, «Que nunca haga X» son guardrails). Antes de cada tool, un modelo revisor
mira si la acción rompe una regla. Si la rompe, la acción no se hace y el agente se lo dice a
quien llama. Las reglas **se preguntan, no se inventan**: ofrece dos o tres concretas sacadas de
sus tools («¿cancelar pedidos sólo por teléfono con un agente humano?», «¿no transferir a ventas
después de las 18:00?»), más «ninguna» y «otra». Si el encargo ya dice «nunca…», esa es la regla.

Diferencias con el de texto:

- Campos: `enable_guardrails`, `guardrail_rules` (una por línea), `guardrail_on_failure` y el
  conector `guardrail_model`. **No hay `guardrail_refusal`**: el agente dice la negativa con sus
  palabras.
- **Sólo se revisan las ACCIONES**, nunca lo que dice quien llama. Un turno sin tools no cuesta
  nada.
- El revisor tiene **2 s**. Conecta un modelo pequeño y rápido, con razonamiento bajo, a
  `guardrail_model`. En `VoiceAgent`, si lo dejas vacío revisa su propio modelo, más lento
  (≈1 s por tool).
- En **`VoiceAgent Realtime` el `guardrail_model` es OBLIGATORIO**: el modelo realtime no puede
  revisar, y publicar falla sin él. Pregunta qué modelo y qué credencial usar.
- `guardrail_on_failure = "Refuse the request"` sólo si la regla no se puede saltar nunca, ni con
  el revisor caído.

**Pruébalo llamando** (abajo). Pide justo lo prohibido («quiero cancelar el pedido 123»). Lo
correcto es que en `events` NO aparezca la tool y que `agent_said` sea la negativa. Luego pide
algo permitido, para ver que la regla no bloquea de más. Si el revisor falla (credencial, modelo),
la llamada sigue y su nodo sale en rojo en el lienzo y en Ejecuciones con «Guardrail check
failed».

## Llamadas salientes: el agente llama

Una llamada saliente son **dos flujos**:

1. **El agente de voz**: un flujo con `VoiceAgent`, igual que uno que atiende llamadas (prompt,
   voz, tools, `VoiceTransfer` para pasar a una persona, `VoiceHangup`). Su prompt tiene que
   contar con que llama él: se presenta, dice por qué llama y no espera que le pidan nada.
2. **El que marca**: un flujo con `VoiceOutboundCall`. Lo que decide CUÁNDO llamar es su
   disparador: a mano (`TextInput` o `ChatInput`), un webhook (el sistema del cliente avisa de un
   vuelo cancelado o de una inspección que vence), una fila nueva en una base de datos o una
   programación (`nappai_platform(kind='schedules')`; no hay componente de reloj). El componente
   también puede ir como **tool** de un agente de texto, que decide a quién llamar.

Búscalo con `nappai_catalog(action="search", query="outbound call")` y lee su contrato con
`action="get"`. Los campos que importan:

| Campo | Qué es |
|---|---|
| `agent_flow` | El flujo del agente de voz (1), elegido de las opciones reales |
| `destination` | Número en formato internacional (`+34600000000`) o URI SIP. Suele llegar por arista o `{clave}` del disparador |
| `call_context` | Qué tiene que saber el agente: a quién llama, por qué y los datos del caso (vencimiento, vuelo, defectos). Lo recibe antes de hablar |
| `first_message` | La frase exacta al descolgar. Vacío: su saludo |
| `wait_for_answer` | Activado (por defecto): el flujo espera el resultado. Desactivado: sigue al empezar a marcar (`status='dialing'`) |
| `caller_number`, `ring_timeout` | Número que ve el destinatario y segundos de timbre (45) |

La salida `call` devuelve `status`: `answered`, `busy`, `no_answer` o `failed`, además de
`reason` y `call_id`. **Ramifica por ella**: si no contesta, reintentar más tarde, mandar un
correo o un SMS, o escalar a una persona. Ese es el «si no responde, escala» de los casos de
seguridad del viajero. Un buzón de voz cuenta como `answered`, pero el informe lo distingue:
con `detect_voicemail` (encendido por defecto) y un modelo en `llm`, `voicemail` es `true` y la
llamada se cuelga (o deja `voicemail_message`). Ramifica también por `voicemail`.

Lo que necesita para marcar, en este orden:

1. El agente (1) **desplegado** (`kind='versions', action='publish'`): la llamada corre la
   versión desplegada, nunca el borrador.
2. Un **trunk de salida**: el operador con el que se llama. Míralo en
   `nappai_platform(kind='voice', action='list')` → `trunks_salida_disponibles`. Si hay uno, se
   usa; si hay varios, publica el agente con `outbound_trunk=<nombre>`
   (`kind='voice', action='update'`). Si no hay ninguno, **no se puede llamar** hasta crearlo:
   con `nappai_platform(kind='trunks', action='create', scope='outbound', data={name, address,
   numbers, auth_username, auth_password, transport})` (o en la consola, «Outbound trunks»).
   Los datos son del OPERADOR de la persona (dirección SIP, usuario, contraseña, números): pídeselos,
   no te los inventes, y créalo sólo si te lo pide.
3. Los fallos de configuración salen como error del nodo, con su motivo («There is no outbound
   SIP trunk yet…», «…is not a phone number in international format…»).

**Probarlo es llamar de verdad**: ejecutar el flujo que marca hace sonar un teléfono real y
cuesta dinero. Pide permiso como en cualquier `run` y pide al usuario un número suyo. La
conversación del agente se puede probar antes con `nappai_probe(mode='call')`, como cualquier
agente de voz: pásale en la frase el contexto que le daría `call_context`. Lo que pasó en la
llamada saliente se lee después con `nappai_platform(kind='calls')`, igual que una entrante.

## Probarlo: LLÁMALO

Un agente de voz se prueba **hablando con él**, y lo haces tú:

1. `nappai_probe(mode='call')` descuelga. Corre el BORRADOR del lienzo, como el playground, y
   te devuelve el saludo en `agent_said`. La primera vez pide permiso, como `run`: sus tools
   son reales.
2. `nappai_probe(mode='call', input_value='Hola, quiero hablar con facturación')`: le dices
   esa frase con una voz sintética y él la oye por su propio STT. Vuelve:
   - `agent_said`: lo que contestó, en texto;
   - `agent_heard`: lo que su STT entendió de ti;
   - `events`: las tools que ejecutó y la `transfer` si pasó la llamada a otro agente.
3. Sigue la conversación con más `mode='call'`, cada una con lo siguiente que diría un cliente.
   Con `input_value` vacío solo escuchas: úsalo si el agente sigue trabajando (`still_working`)
   o tardó en arrancar (`no_response`).
4. `nappai_probe(mode='hangup')` cuelga y te da la transcripción completa.

Cómo leerlo:
- **`agent_heard` distinto de lo que dijiste**: el problema es el oído (STT, idioma, VAD), no
  el prompt. Repite la frase más clara antes de tocar nada.
- **Una transferencia** sale en `events` (`transfer` → a quién). Desde ahí `agent_said` es lo
  que dice el receptor, que corre su versión DESPLEGADA.
- **Un fallo** (`call_dropped`, `call_failed`) termina la llamada con su motivo.
- **Prueba el camino que pidió el usuario**: si debe transferir, pide lo que dispara la
  transferencia; si debe colgar, despídete y comprueba `ended`. Una prueba que solo saluda no
  prueba nada.
- Escribe como habla un cliente: frases cortas, sin listas ni símbolos, en el idioma del agente.

`nappai_probe(mode='run')` NO conversa: solo comprueba que las tools se resuelven y trae el
bloque `voice` (si está desplegado o publicado, si hay destinos rotos y qué falta en `pending`).
Un `final_output` vacío ahí no es un fallo.

Lo que pasó en las llamadas que hizo el USUARIO (playground o teléfono) se lee con
`nappai_platform(kind='calls', action='list', flow_id=…)` y `action='get', id=…`. El listado
filtra en la plataforma: `since`/`until`, `data.direction` (inbound|outbound), `data.channel`
(phone|web|playground) y `data.offset` con el `next_offset` que devuelve. Los MINUTOS (lo de la
página «Consumo de llamadas») son `kind='voice', action='get', scope='usage'`: sin `flow_id`,
los de toda la cuenta.

## Pasar la llamada a una persona (Sala de llamadas)

Un `VoiceTransfer` con `destination_type='human_desk'` llama a quien atiende desde la Sala de
llamadas del dashboard: a cualquiera conectado, a un GRUPO (Soporte, Ventas…) o a una extensión.
Para que funcione tiene que existir el grupo y alguien en él: míralo con
`nappai_platform(kind='desk', action='list')`. Si falta, créalo tú (`action='create', name=…`)
y pon a la persona que diga el usuario (`action='update', id=<su email>, data={'groups': […],
'extension': '101'}`). Las dos piden permiso. A quién se pone y con qué extensión lo decide el
usuario: pregunta, no lo deduzcas.

## Al cerrar

Di cuántos flujos hay y cómo se llama cada uno, cuál atiende las llamadas, qué está desplegado y
publicado (y por qué canal), y lo que quede pendiente: un número, un trunk, un receptor sin
desplegar. La transferencia a un **teléfono** (`destination_type='phone'`) necesita además un
trunk de salida (`transfer_trunk`) y sólo funciona en llamadas de teléfono, no en el playground.
Con llamadas salientes, di también qué flujo marca, qué lo dispara y por qué trunk sale.
