# PROJECT_CONTEXT.md — Banca Online Integral

> Documento de contexto general del proyecto. Debe leerse primero, antes que `ARCHITECTURE.md`, `API_CONTRACTS.md` o `DECISIONS.md`. Cualquier agente o desarrollador que se incorpore al proyecto debe partir de este archivo.

---

## 1. Objetivo

Construir una plataforma de **banca online integral** (proyecto académico, metodología Scrum, 18 semanas) que permita a un cliente:

- Registrarse validando su identidad (DNI + reconocimiento facial + prueba de vida).
- Autenticarse con un único factor de verificación (huella/Face ID en móvil, o PIN).
- Gestionar múltiples cuentas, ver saldos y movimientos.
- Transferir dinero a cuentas propias, a terceros, y **a otro banco real** (sistema construido por un equipo homólogo del mismo curso).
- Solicitar y gestionar préstamos digitales (simulación, solicitud, evaluación por reglas, desembolso, cuotas).
- Operar una billetera digital con pagos por código QR.
- Cambiar divisas, definir metas de ahorro, pagar servicios y distribuir automáticamente su sueldo entre cuentas.

Todo el dinero y las operaciones son **simulados** (no hay dinero real ni conexión a pasarelas de pago comerciales). El detalle de qué se incluye y qué no se incluye está formalizado en el `Acta de Constitución del Proyecto`.

---

## 2. Tecnologías

| Capa | Tecnología | Notas |
|---|---|---|
| Backend (servicios nuevos) | **Python — FastAPI** | Un servicio FastAPI por microservicio. |
| Base de datos | **PostgreSQL** | Un motor Postgres compartido en docker-compose, **una base de datos por servicio** (patrón *database-per-service*). |
| Mensajería asíncrona | **RabbitMQ** | Para eventos entre servicios que no requieren respuesta inmediata (ver `ARCHITECTURE.md`). |
| Comunicación síncrona | **REST / HTTP + JSON** | Llamadas directas servicio a servicio, sin gateway. |
| Autenticación entre servicios | **API keys internas** | Cada servicio valida un header `X-Internal-Api-Key` en llamadas de otros servicios. |
| Autenticación del cliente final | **JWT emitido por `identity-service`** | Cada servicio valida el JWT de forma independiente (no hay gateway que centralice esto — ver `DECISIONS.md` ADR-008, pendiente de confirmar por el equipo). |
| Contenedores | **Docker + docker-compose** | Cada microservicio con su propio `Dockerfile`; `docker-compose.yml` a nivel de repo raíz (o repo de infraestructura) para levantar todo el ecosistema en local/staging. |
| Control de versiones | **Multi-repo** (un repositorio Git por microservicio) | Ver `ARCHITECTURE.md` para el listado completo de repos. |
| Reconocimiento facial | Microservicio **ya existente**, desarrollado previamente por el equipo | Ver sección 3. |

---

## 3. Servicios existentes

| Servicio | Estado | Descripción |
|---|---|---|
| **face-recognition-service** | ✅ Ya desarrollado y funcionando | Reconocimiento facial + prueba de vida (liveness). Pendiente: transcripción (OCR) del DNI a texto para autocompletar datos del registro. No valida contra RENIEC (fuera de alcance). **Aclaración:** el OCR **no es una necesidad actual** ni forma parte del MVP; queda registrado únicamente como posible mejora futura. |

Todos los demás servicios (ver `ARCHITECTURE.md`) están en fase de diseño/construcción a partir de este documento.

---

## 4. Flujo general del sistema (alto nivel)

1. **Registro (HU01)**: el cliente sube su DNI y se somete a reconocimiento facial + liveness (`face-recognition-service`). `identity-service` orquesta el registro, guarda el perfil y activa la cuenta.
2. **Autenticación (HU02)**: el cliente inicia sesión con huella/Face ID (móvil) o PIN. `identity-service` emite un JWT de corta duración.
3. **Cuentas (HU05, HU24)**: el cliente puede tener varias cuentas (ahorros, corriente, dólares, billetera). `accounts-service` administra saldos y movimientos consultables.
4. **Transferencias (HU06-HU08)**: `transfers-service` orquesta transferencias propias, a terceros y a otro banco (interbancaria real con el equipo homólogo). Antes de mover dinero, siempre consulta a `ledger-service` (motor transaccional) para validar saldo, límites y duplicidad.
5. **Préstamos (HU09-HU12)**: `loans-service` simula, recibe solicitudes y aplica un motor de reglas de evaluación crediticia (no ML). Al aprobarse, dispara el desembolso a través de `ledger-service`.
6. **Billetera y QR (HU13-HU16)**: `wallet-service` administra la billetera (una cuenta más) y la generación/lectura/autorización de pagos QR.
7. **Motor transaccional y libro mayor (HU17-HU19)**: `ledger-service` es el corazón contable — valida cada operación, aplica partida doble de forma atómica, y concilia contra la billetera y contra el sistema del equipo homólogo.
8. **Riesgo y cumplimiento (HU20-HU21, HU23)**: `risk-compliance-service` evalúa reglas antifraude sobre eventos de `ledger-service` (vía cola), expone consultas de cumplimiento y mantiene el registro de auditoría de solo lectura.
9. **Notificaciones (HU22)**: `notifications-service` escucha eventos de otros servicios (vía cola) y envía constancias/alertas al cliente.
10. **Beneficios (HU25-HU28)**: `benefits-service` implementa cambio de divisas, metas de ahorro, pago de servicios y distribución automática de sueldo, apoyándose en `accounts-service` y `ledger-service`.

El detalle de qué se comunica de forma síncrona vs. asíncrona, y los contratos exactos, están en `ARCHITECTURE.md` y `API_CONTRACTS.md`.

---

## 5. Estado general del proyecto

| Elemento | Estado |
|---|---|
| Acta de Constitución del Proyecto | ✅ Aprobada |
| Backlog de historias de usuario (28 HU / 7 épicas) | ✅ Definido |
| Plan de sprints (6 sprints, 18 semanas) | ✅ Definido |
| `face-recognition-service` | ✅ Funcional (falta OCR de DNI) — *Aclaración: el OCR no es una necesidad actual ni parte del MVP; posible mejora futura.* |
| Arquitectura de microservicios | ✅ Definida en este set de documentos |
| Contrato de API con el equipo homólogo (transferencia interbancaria) | ⚠️ **Pendiente de coordinar** — ver `DECISIONS.md` ADR-010 |
| Resto de microservicios | 🔲 Por construir, siguiendo el Plan de Sprints |

---

## 6. Reglas principales del proyecto

Estas reglas aplican a **todos** los microservicios y deben respetarse sin excepción:

1. **Ningún servicio mueve dinero directamente.** Toda escritura contable pasa por `ledger-service` (motor transaccional + libro mayor). Ningún otro servicio actualiza saldos en su propia base de datos.
2. **Toda operación debe ser idempotente.** Cada solicitud de movimiento de dinero lleva un identificador único de operación (`operation_id`); si se repite, `ledger-service` debe detectar el duplicado y no procesarlo dos veces.
3. **Partida doble obligatoria.** Todo movimiento se registra como un débito y un crédito simultáneos, dentro de una única transacción de base de datos (todo o nada).
4. **Base de datos por servicio.** Ningún microservicio accede directamente a la base de datos de otro. Toda interacción entre servicios ocurre a través de su API (REST) o de eventos (RabbitMQ).
5. **Un solo factor de verificación por operación sensible**, nunca doble factor combinado (decisión ya tomada — ver Acta de Constitución).
6. **Nada de dinero real ni integraciones con pasarelas de pago comerciales.** El sistema es enteramente simulado, salvo la integración real con el equipo homólogo (que también es dinero simulado, pero cruza límites de sistema).
7. **Los registros de auditoría son de solo inserción.** Ningún servicio debe exponer una operación de `UPDATE` o `DELETE` sobre tablas de auditoría.
8. **Las claves y secretos (API keys internas, credenciales de base de datos) nunca se hardcodean.** Se gestionan por variables de entorno (`.env`, no versionado).
9. **Toda decisión de arquitectura relevante se documenta en `DECISIONS.md`** antes de implementarse, no después.
10. **Cada microservicio debe tener su propio `SERVICE.md`** con el detalle de su API interna, modelo de datos y lógica de negocio — este documento (`PROJECT_CONTEXT.md`) no reemplaza esa documentación puntual.
11. **Todo microservicio creado debe registrarse en el `docker-compose.yml` global** (`infra/docker-compose.yml` de este repo) antes de darse por terminado. Un microservicio que no figura en el compose no existe para el ecosistema. El registro mínimo obligatorio:
    - Servicio con su contexto de build o imagen.
    - Puerto del inventario definido en `ARCHITECTURE.md`.
    - Variables de entorno agregadas también a `infra/.env.example` (sin valores reales).
    - Conectado a la red `cuycash-net`.
    - Healthcheck (`GET /health` como mínimo).
    - Nombre de contenedor consistente con el nombre del servicio en `ARCHITECTURE.md`.
