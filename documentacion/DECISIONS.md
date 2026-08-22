# DECISIONS.md — Banca Online Integral

> Registro de decisiones de arquitectura (estilo ADR — *Architecture Decision Record*). Cada entrada explica **qué** se decidió, **por qué**, y **qué alternativas se consideraron**. Antes de cambiar una decisión ya tomada, se debe agregar una nueva entrada que la reemplace — no se edita ni se borra el historial.

Estado posible de cada decisión: `Confirmada` · `Abierta / pendiente` · `Reemplazada`.

---

## ADR-001 — Estructura de backend: microservicios reales por dominio

**Estado:** Confirmada

**Decisión:** El backend se construye como microservicios reales separados por dominio de negocio (identidad, cuentas, transferencias, préstamos, billetera, motor+libro mayor, riesgo/cumplimiento, notificaciones, beneficios), en lugar de un backend modular único.

**Alternativas consideradas:**
- Backend modular (monolito bien separado internamente) — más simple de operar en 18 semanas, pero el equipo priorizó el valor de aprendizaje de trabajar con microservicios reales.
- Híbrido de 3-4 servicios grandes — descartado a favor de la separación completa por dominio.

**Justificación:** Alinea con el objetivo pedagógico del curso y con la necesidad real de integrarse con un sistema externo (el equipo homólogo), lo cual de todas formas obliga a pensar en límites de servicio bien definidos.

**Consecuencia:** Mayor complejidad operativa (10 repos, 10 bases de datos, coordinación de despliegue) — mitigada con Docker + docker-compose (ver ADR-005).

---

## ADR-002 — Stack de backend: Python + FastAPI

**Estado:** Confirmada

**Decisión:** Todos los microservicios nuevos se construyen en Python con FastAPI.

**Alternativas consideradas:** Node.js (Express/NestJS), Java (Spring Boot).

**Justificación:** Preferencia del equipo; FastAPI da tipado con Pydantic (útil para contratos de API claros) y es rápido de levantar para un proyecto de este tamaño.

**Nota:** `face-recognition-service` ya existe y puede estar en otro stack — no se migra, se integra tal cual vía su API REST.

---

## ADR-003 — Base de datos: PostgreSQL, una base por servicio

**Estado:** Confirmada

**Decisión:** Se usa PostgreSQL como motor de base de datos. Cada microservicio tiene su **propia base de datos** (patrón *database-per-service*), no un esquema compartido.

**Alternativas consideradas:** MySQL, MongoDB.

**Justificación:** PostgreSQL da garantías transaccionales sólidas (`BEGIN`/`COMMIT`/`ROLLBACK`), necesarias para el libro mayor con partida doble (HU18). El patrón de base por servicio refuerza el aislamiento entre microservicios: nadie puede acceder a los datos de otro servicio sin pasar por su API.

---

## ADR-004 — Sin API Gateway

**Estado:** Confirmada

**Decisión:** No se implementa un API Gateway centralizado. Cada microservicio expone su API directamente; el frontend y los demás servicios llaman a cada uno por su URL/puerto propio.

**Alternativas consideradas:** Gateway dedicado (Kong, NGINX, o uno propio en FastAPI) como punto único de entrada.

**Justificación:** Simplicidad para el plazo de 18 semanas y el tamaño del equipo; evita construir y mantener una pieza de infraestructura adicional.

**Consecuencia aceptada:** Cada servicio debe resolver por su cuenta la validación del JWT del cliente, y no hay un lugar central para rate-limiting o logging unificado. **Criterio de revisión:** si en algún sprint esto genera fricción real (duplicación de lógica de auth, dificultad para el frontend), se debe reabrir esta decisión con una nueva entrada ADR.

---

## ADR-005 — Comunicación entre servicios: REST síncrono + RabbitMQ asíncrono (híbrido)

**Estado:** Confirmada

**Decisión:** Se usa REST/HTTP síncrono para llamadas que necesitan respuesta inmediata (validar saldo, autorizar un pago), y RabbitMQ para eventos donde la respuesta inmediata no es necesaria (notificaciones, antifraude, conciliación, distribución de sueldo).

**Alternativas consideradas:**
- Solo REST síncrono para todo — más simple, pero acopla fuertemente servicios que no deberían esperarse entre sí (ej. que `ledger-service` tenga que esperar a que `notifications-service` responda antes de confirmar un movimiento).
- Solo eventos — descartado porque hay operaciones (como validar saldo antes de confirmar una transferencia) que sí necesitan respuesta inmediata.

**Justificación:** El enfoque híbrido fue sugerido directamente al usuario como recomendación, dado que RabbitMQ da reintentos y colas muertas (*dead-letter queues*), lo cual encaja con la necesidad de idempotencia ya definida como regla del proyecto.

**Pendiente de detallar (no bloqueante):** nombres exactos de exchanges/colas y política de reintentos — se puede definir en cada `SERVICE.md` conforme se construya cada servicio.

---

## ADR-006 — Control de versiones: multi-repo

**Estado:** Confirmada

**Decisión:** Cada microservicio vive en su propio repositorio Git (prefijo `bo-`), en lugar de un monorepo.

**Alternativas consideradas:** Monorepo con carpetas por servicio.

**Justificación:** Preferencia del equipo; facilita que cada integrante trabaje de forma más aislada en "su" servicio, a costa de coordinación manual extra para cambios que cruzan varios servicios (ej. cambios de contrato de API).

**Consecuencia:** Los `API_CONTRACTS.md` y `ARCHITECTURE.md` (documentos transversales) deben vivir en un repo separado (ej. `bo-docs` o `bo-infra`) accesible a todo el equipo, ya que no hay un monorepo natural donde colocarlos.

---

## ADR-007 — Contenerización: Docker + docker-compose

**Estado:** Confirmada

**Decisión:** Todos los servicios se contenerizan con Docker; se usa un `docker-compose.yml` para levantar el ecosistema completo (servicios + PostgreSQL + RabbitMQ) tanto en local como en el ambiente de staging compartido.

**Alternativas consideradas:** Sin contenedores, cada quien corriendo los servicios localmente — descartado porque con 10 servicios distintos la falta de un entorno reproducible sería un riesgo alto de "en mi máquina sí funciona".

---

## ADR-008 — Autenticación de servicio a servicio: API keys internas

**Estado:** Confirmada (parcial — ver nota)

**Decisión:** La comunicación servicio-a-servicio se autentica con API keys internas simples, enviadas en el header `X-Internal-Api-Key`. Cada servicio mantiene la lista de keys válidas (de los servicios que tienen permitido llamarlo) como variable de entorno.

**Alternativas consideradas:** JWT propio para llamadas internas — descartado por simplicidad, dado que ya existe JWT para el cliente final y no se quiso duplicar la complejidad de manejo de claves.

**⚠️ Punto abierto (no decidido aún):** cómo valida cada microservicio el JWT del cliente final, dado que no hay gateway que lo centralice. Recomendación registrada en `ARCHITECTURE.md` (sección 4.1): `identity-service` expone un endpoint de introspección de tokens que los demás servicios pueden usar, como alternativa a que cada uno valide la firma del JWT localmente. **El equipo debe confirmar cuál de las dos opciones usar** antes de implementar autenticación en el primer servicio que la necesite (Sprint 1).

---

## ADR-009 — Ambientes: local + staging compartido

**Estado:** Confirmada (con pendiente de infraestructura)

**Decisión:** Se manejan dos ambientes: local (cada integrante con su propio `docker-compose up`) y un ambiente de staging compartido, usado tanto para integración entre los propios microservicios como para la conexión con el sistema del equipo homólogo.

**Alternativas consideradas:** Solo local + demo final, sin staging compartido — descartado porque la integración interbancaria (HU07, HU19) necesita un punto estable donde ambos equipos puedan probar contra un ambiente que no cambie constantemente como el local de cada quien.

**⚠️ Pendiente:** dónde se aloja físicamente el ambiente de staging compartido (VM propia, servicio cloud gratuito, máquina de algún integrante). Debe resolverse antes de que el equipo homólogo necesite un endpoint estable para probar — recomendado no más allá del Sprint 2.

---

## ADR-010 — Contrato de transferencia interbancaria con el equipo homólogo

**Estado:** 🔴 Abierta / pendiente — **la más urgente de resolver**

**Decisión tomada hasta ahora:** Ninguna acordada formalmente con el otro equipo. Se dejó una **propuesta preliminar** documentada en `API_CONTRACTS.md` (sección 11): webhook de confirmación + polling de respaldo, con reversión si no hay respuesta en un tiempo configurable.

**Por qué es urgente:** Todo el flujo de conciliación (HU19) y transferencias a terceros/otro banco (HU07) depende de este contrato. Es la única pieza del proyecto que depende de un equipo externo fuera del control directo del equipo, y fue identificada desde el análisis inicial del backlog como el punto de mayor riesgo de todo el proyecto.

**Próximos pasos:**
1. Reunión de coordinación con el equipo homólogo (idealmente antes de que termine la fase de análisis/diseño, previo al Sprint 1).
2. Acordar: formato exacto de campos, códigos de error estándar, tiempo de espera antes de revertir, mecanismo de autenticación entre ambos sistemas.
3. Actualizar `API_CONTRACTS.md` sección 11 con el contrato ya acordado, y agregar una nueva entrada `ADR-011` documentando la decisión final (esta entrada pasará a estado `Reemplazada`).

---

## ADR-011 — Ubicación de la infraestructura compartida

**Estado:** Confirmada

**Decisión:** El `docker-compose.yml` global (y su configuración: `.env.example`, scripts de inicialización de PostgreSQL) vive en **este repo (`cuy-cash`), carpeta `/infra`**, junto con la documentación transversal. No se crea un repo `bo-infra` separado.

**Alternativas consideradas:**
- Repo `bo-infra` separado, solo con infraestructura — descartado por simplicidad: para un equipo académico, tener un punto único de entrada (clonar `cuy-cash` → leer docs → `docker compose up`) pesa más que la separación limpia de concerns.
- Compose dentro del repo de un microservicio — descartada rotundamente: acoplaría la orquestación del ecosistema completo a un solo servicio.

**Justificación:** Con multi-repo (ADR-006), alguien nuevo al proyecto necesita un lugar obvio desde donde entenderlo y levantarlo. `cuy-cash` ya concentra los documentos transversales; agregar `/infra` lo convierte en la puerta de entrada oficial sin crear un repo más que mantener.

**Consecuencia:** Este repo queda definido como "solo documentación + infraestructura, cero código de negocio". Los servicios se clonan como repos hermanos en el workspace local; el compose referencia sus rutas relativas (`../../<servicio>`).

---

## Historial de reemplazos

*(Vacío por ahora — se completará cuando alguna decisión de arriba sea reemplazada por una nueva.)*
