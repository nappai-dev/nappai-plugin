# El mapa de la cuenta: qué depende de qué

Léelo antes de cambiar una pieza compartida. Cada flecha es «usa» o «depende de». Al lado de
cada relación va la lectura que te la da sin encadenar llamadas.

## Flujo

```
Flujo ─┬─ carpeta                               flows get → folder
       ├─ versiones ── versión en PRODUCCIÓN    flows get → versions.production
       ├─ entorno asignado                      flows get → flow.environment_id
       ├─ credenciales (por nodo)               flows get → credentials[].nodes
       ├─ casos de prueba                       tests list (flow_id)
       ├─ programaciones ── API key             flows get → schedules[].api_key_id
       ├─ agente de voz ── troncales, números   flows get → voice · voice get
       ├─ ficheros del Storage que lee          files list (dice qué componente lee cada uno)
       ├─ conversaciones y evaluaciones         flows get → conversations, evaluation
       └─ usuarios con acceso                   flows get → access · nappai_flow access
```

Qué se rompe al tocarlo:

- **Lo que se ejecuta es la versión DESPLEGADA, no el lienzo.** Programaciones, llamadas por
  API, webhooks y voz usan la de producción. Cambiar el lienzo no cambia nada de eso hasta
  volver a desplegar; `versions diff` te dice qué cambiaría.
- **La versión desplegada congela su entorno.** Cambiar el entorno de un flujo en producción
  necesita una versión nueva desplegada.
- **Duplicar un flujo no copia** sus programaciones, versiones, casos de prueba, accesos ni
  publicación de voz. La copia nace sin desplegar.

## Credencial

```
Credencial ─┬─ valores base
            └─ valores por entorno ── entorno
      ↑ la usan los nodos de N flujos           flows get → credentials[].nodes
```

- Cambiar sus valores afecta a TODOS los flujos que la usan, en su próxima ejecución, incluido
  lo desplegado. Dilo antes de cambiarla.
- Los valores de un entorno pisan a los base sólo cuando el flujo corre con ese entorno.

## Programación

```
Programación ── flujo (su versión EN PRODUCCIÓN)
             └─ API key con la que se lanza     schedules get → api_key
```

- **Sin versión desplegada, una programación no hace nada**, y no avisa.
- **No toques la API key de una programación sin decirlo.** Regenerarla, restringir sus IPs u
  orígenes o activar su seguridad deja la programación fallando en la siguiente ejecución.
  `api_keys get` → `used_by_schedules`.

## API key

```
API key ─┬─ programaciones                      api_keys list/get → used_by_schedules
         └─ consumidores que la plataforma NO ve: snippets, widget de chat o voz,
            clientes MCP, integraciones externas
```

Regenerarla corta a todos a la vez. Siempre preguntando (ver SKILL.md).

## Despliegue

```
Despliegue ── versión ── entorno (congelado en la versión)
          └─ casos de prueba (se ejecutan antes y avisan en `casos_de_prueba`)
```

## Entorno

```
Entorno ─┬─ variables (las SECRETAS no se pueden leer ni copiar)
         ├─ flujos que lo tienen asignado
         └─ valores por entorno de las credenciales
```

Cambiar una variable afecta a todos los flujos que tienen asignado ese entorno. Las versiones
ya desplegadas no cambian: congelaron el suyo.

## Agente de voz

```
Agente de voz (flujo con VoiceAgent) ─┬─ versión desplegada (lo que atiende)
                                      ├─ publicación: canales, troncal de entrada, números
                                      ├─ troncal de salida / de transferencia
                                      ├─ avatar
                                      └─ llamadas (historial)        calls list/get
```

Lo detalla la skill `nappai-voz`.

## Plantilla, equipo y plan

```
Plantilla ──(duplicate)──> flujo nuevo en la carpeta que elija la persona
Equipo ── miembros (rol) ── plan de la cuenta ── límites (flujos, ejecuciones, Storage, miembros)
```

- Invitar a más miembros de los que permite el plan se rechaza con `max_members_reached`.
- Los límites del plan y lo consumido: `subscription get` → `limits`, `usage`.
- No confundas los límites del PLAN con los límites de GASTO de una credencial: éstos los pone
  un administrador (`usage` `scope='limits'`), miden dinero o unidades de un proveedor y, con
  `action='stop'`, paran los nodos que usan esa credencial. Una credencial con límite «parar»
  afecta a TODOS los flujos que la usan: antes de cambiarla en un flujo o de subir su límite,
  `usage get scope='credentials' id=<credencial>` dice qué flujos la usan.
- El rol decide lo que el asistente puede hacer por esa persona: nunca más que ella en la
  interfaz (`account get` → `assistant.role`).
