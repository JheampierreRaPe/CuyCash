# ARCHITECTURE.md — Banca Online Integral

> Describe cómo se relacionan los servicios entre sí. Para el detalle de cada request/response, ver `API_CONTRACTS.md`. Para el porqué de cada decisión, ver `DECISIONS.md`.

---

## 1. Inventario de microservicios

| # | Servicio | Repo | Puerto (local) | Base de datos | Épicas / HU que cubre |
|---|---|---|---|---|---|
| 0 | `face-recognition-service` | `bo-face-recognition` *(ya existe)* | 8000 | sin BD (stateless) | Soporte de HU01 |
| 1 | `identity-service` | `bo-identity-service` | 8002 | `identity_db` | HU01, HU02, HU03, HU04 |
| 2 | `accounts-service` | `bo-accounts-service` | 8003 | `accounts_db` | HU05, HU24 |
| 3 | `transfers-service` | `bo-transfers-service` | 8004 | `transfers_db` | HU06, HU07, HU08 |
| 4 | `loans-service` | `bo-loans-service` | 8005 | `loans_db` | HU09, HU10, HU11, HU12 |
| 5 | `wallet-service` | `bo-wallet-service` | 8006 | `wallet_db` | HU13, HU14, HU15, HU16 |
| 6 | `ledger-service` | `bo-ledger-service` | 8007 | `ledger_db` | HU17, HU18, HU19 |
| 7 | `risk-compliance-service` | `bo-risk-compliance-service` | 8008 | `risk_db` | HU20, HU21, HU23 |
| 8 | `notifications-service` | `bo-notifications-service` | 8009 | `notifications_db` | HU22 |
| 9 | `benefits-service` | `bo-benefits-service` | 8010 | `benefits_db` | HU25, HU26, HU27, HU28 |

Todos los repos de servicios nuevos usan el prefijo `bo-` (Banca Online) por convención. Cada repo incluye su propio `Dockerfile` + `SERVICE.md`.

Infraestructura compartida (repo `cuy-cash`, carpeta `/infra` — ver ADR-011):
- `docker-compose.yml` — levanta todos los servicios + PostgreSQL + RabbitMQ para desarrollo local/staging.
- Definición de la red interna de Docker para que los servicios se resuelvan por nombre (`http://accounts-service:8003`, etc.).

---

## 2. Principio arquitectónico: sin API Gateway

Se decidió **no usar un API Gateway** (ver `DECISIONS.md` ADR-004). Esto implica:

- El frontend llama **directamente** a cada microservicio que necesite (ej. `accounts-service` para saldos, `transfers-service` para transferencias).
- Cada microservicio es responsable de **validar el JWT del cliente por su cuenta** (no hay un punto central que ya lo valide antes).
- No hay un único dominio/URL pública; el frontend debe conocer la URL base de cada servicio (gestionado por configuración, ej. variables de entorno del frontend).
- **Riesgo aceptado explícitamente**: si más adelante se necesita rate-limiting, logging centralizado o CORS unificado, cada servicio debe implementarlo por su cuenta (o se reconsidera esta decisión — ver ADR-004 para el criterio de cuándo revisar esto).

---

## 3. Comunicación entre servicios

Se usa un **enfoque híbrido**: REST síncrono para lo que necesita respuesta inmediata, RabbitMQ para lo asíncrono.

### 3.1 Síncrono (REST/HTTP + JSON)

Se usa cuando el servicio que llama **necesita la respuesta antes de continuar** (autorizar algo, validar algo, leer un dato).

| Origen | Destino | Motivo |
|---|---|---|
| `transfers-service` | `ledger-service` | Validar saldo/límites y ejecutar el asiento contable antes de confirmar la transferencia al cliente. |
| `transfers-service` | `accounts-service` | Verificar que la cuenta origen/destino existe y está activa. |
| `wallet-service` | `ledger-service` | Autorizar y contabilizar un pago QR. |
| `loans-service` | `ledger-service` | Ejecutar el desembolso aprobado. |
| `benefits-service` | `accounts-service` / `ledger-service` | Ejecutar cambio de divisas, pago de servicios y distribución de sueldo. |
| `identity-service` | `face-recognition-service` | Validar reconocimiento facial + liveness durante el registro. |
| Cualquier servicio | `identity-service` | Validar un JWT recibido (endpoint de introspección, ver `API_CONTRACTS.md`). |
| Sistema del equipo homólogo | `transfers-service` | Recepción de transferencia interbancaria entrante + consulta de estado (polling de respaldo). |

### 3.2 Asíncrono (RabbitMQ)

Se usa cuando el servicio que emite el evento **no necesita esperar** una respuesta, y cuando la confiabilidad (reintentos, colas muertas) importa más que la latencia.

| Exchange / Evento | Publicador | Consumidores | Propósito |
|---|---|---|---|
| `ledger.movement.completed` | `ledger-service` | `notifications-service`, `risk-compliance-service` | Cada vez que se contabiliza un movimiento, se notifica al cliente y se evalúa contra reglas antifraude. |
| `ledger.movement.rejected` | `ledger-service` | `notifications-service` | Informar al cliente que una operación fue rechazada (saldo insuficiente, límite, duplicado). |
| `loans.status.changed` | `loans-service` | `notifications-service` | Avisar al cliente cuando su préstamo cambia de estado (aprobado, observado, rechazado, desembolsado). |
| `risk.alert.raised` | `risk-compliance-service` | `notifications-service` | Alertar sobre una operación marcada como sospechosa. |
| `payroll.deposit.detected` | `accounts-service` | `benefits-service` | Disparar la distribución automática de sueldo (HU28) cuando se detecta un depósito marcado como salario. |
| `reconciliation.discrepancy.found` | `ledger-service` | `risk-compliance-service`, `notifications-service` (a un analista, no al cliente) | Alertar cuando la conciliación (HU19) encuentra una diferencia entre sistemas. |

Cada consumidor debe implementar manejo de duplicados (idempotencia) porque RabbitMQ, en configuración estándar, garantiza *at-least-once delivery*, no *exactly-once*.

---

## 4. Autenticación

### 4.1 Cliente final → servicios
- `identity-service` emite un **JWT de corta duración** al autenticarse (HU02).
- El frontend adjunta el JWT en el header `Authorization: Bearer <token>` en cada llamada a cualquier microservicio.
- Cada microservicio valida el JWT de forma independiente (firma + expiración). Para evitar duplicar la clave de firma en cada servicio de forma insegura, se recomienda que `identity-service` exponga un endpoint interno de introspección (`POST /internal/tokens/introspect`) que los demás servicios pueden usar como alternativa a validar la firma localmente — **el equipo debe decidir cuál de las dos usar** (ver `DECISIONS.md` ADR-008, abierto).

### 4.2 Servicio → servicio
- Se usa una **API key interna simple** por servicio, enviada en el header `X-Internal-Api-Key`.
- Cada servicio mantiene una lista de API keys válidas (variable de entorno), una por cada servicio que tiene permitido llamarlo.
- Esto es independiente del JWT del cliente: una llamada servicio-a-servicio no lleva el JWT del cliente final salvo que se esté propagando el contexto de usuario (en ese caso, se reenvía el JWT original además de la API key interna).

---

## 5. Ambientes

| Ambiente | Propósito | Infraestructura |
|---|---|---|
| **Local** | Desarrollo individual de cada integrante | `docker-compose up` en la máquina de cada dev, con datos de prueba propios. |
| **Staging compartido** | Integración entre servicios de todo el equipo, y punto de conexión con el equipo homólogo para probar la transferencia interbancaria | Un solo `docker-compose` desplegado en una máquina/VM compartida (a definir dónde se aloja — pendiente, ver `DECISIONS.md` ADR-009). |

No se maneja ambiente de "producción" real — el ambiente de staging compartido funciona también como ambiente de demostración final.

---

## 6. Flujos de referencia (cómo se relacionan los servicios en la práctica)

### 6.1 Registro de cliente (HU01)
```
Cliente → identity-service: POST /auth/register (datos + foto DNI + secuencia de frames de liveness en base64)
identity-service → face-recognition-service: POST /api/v1/identity/verify-full
            (multipart: document_image + liveness_frames; header X-API-Key — ver API_CONTRACTS.md §2)
face-recognition-service → identity-service: resultado (overall_result: bool + detalle por check:
            documento, liveness, consistencia, match biométrico)
identity-service → accounts-service: POST /internal/accounts (crear cuenta inicial del nuevo cliente)
identity-service → Cliente: perfil creado + token de sesión
```

### 6.2 Transferencia a terceros (HU07)
```
Cliente → transfers-service: POST /transfers
transfers-service → accounts-service: GET /internal/accounts/{id} (validar cuenta origen/destino)
transfers-service → ledger-service: POST /internal/movements (operation_id, débito, crédito)
ledger-service: valida saldo/límites/duplicidad → aplica partida doble (transacción atómica) → responde OK/rechazo
ledger-service → RabbitMQ: publica ledger.movement.completed (o .rejected)
notifications-service ← RabbitMQ: consume evento → notifica al cliente
risk-compliance-service ← RabbitMQ: consume evento → evalúa reglas antifraude
transfers-service → Cliente: confirmación
```

### 6.3 Transferencia interbancaria (HU07, con el equipo homólogo)
```
Cliente → transfers-service: POST /transfers (tipo: interbancaria)
transfers-service → ledger-service: reserva el monto (movimiento "pendiente")
transfers-service → [Sistema del equipo homólogo]: POST /interbank/transfers (contrato aún por definir)
[Sistema del equipo homólogo] → transfers-service: webhook de confirmación o rechazo
   (respaldo: transfers-service hace polling de estado si el webhook no llega en X segundos)
transfers-service → ledger-service: confirma o revierte el movimiento pendiente
ledger-service → RabbitMQ: publica evento correspondiente
```
> ⚠️ Este flujo es una **propuesta**, no un contrato acordado. Ver `DECISIONS.md` ADR-010.

### 6.4 Distribución automática de sueldo (HU28)
```
accounts-service: detecta depósito marcado como "salario" en la cuenta principal
accounts-service → RabbitMQ: publica payroll.deposit.detected
benefits-service ← RabbitMQ: consume evento → obtiene la regla de distribución del cliente
benefits-service → ledger-service: POST /internal/movements (uno por cada cuenta destino, mismo operation_id base + sufijo)
ledger-service: aplica cada movimiento (o revierte todos si alguna cuenta destino no existe — atomicidad a nivel de la regla completa)
ledger-service → RabbitMQ: publica eventos de resultado
notifications-service ← RabbitMQ: informa al cliente el resultado de la distribución
```

---

## 7. Diagrama de alto nivel (texto)

```
                        ┌───────────────────────┐
                        │   Frontend (Cliente)   │
                        └───────────┬────────────┘
                                    │ REST + JWT (sin gateway)
        ┌───────────────┬──────────┼──────────┬───────────────┬──────────────┐
        ▼               ▼          ▼          ▼               ▼              ▼
 identity-service accounts-service transfers  loans-service wallet-service benefits-service
        │               │       -service        │               │              │
        │               │          │             │               │              │
        └───────┬───────┴────┬─────┴──────┬──────┴───────┬───────┴──────────────┘
                 │            │            │              │
                 ▼            ▼            ▼              ▼
          face-recognition   REST síncrono a ledger-service (motor + libro mayor)
             -service                       │
                                             ▼
                                      PostgreSQL (ledger_db)
                                             │
                                    RabbitMQ (eventos)
                          ┌──────────────────┼───────────────────┐
                          ▼                  ▼                   ▼
                notifications-service  risk-compliance     benefits-service
                                          -service          (payroll.deposit.detected)
```

Cada microservicio tiene su propia base de datos PostgreSQL (no representada individualmente en el diagrama por espacio) y su propio contenedor Docker.
