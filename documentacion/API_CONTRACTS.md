# API_CONTRACTS.md — Banca Online Integral

> Contratos de alto nivel: qué recibe y qué devuelve cada servicio en sus endpoints **expuestos a otros servicios o al frontend**. El detalle exhaustivo (validaciones internas, esquema de base de datos, endpoints puramente internos) va en el `SERVICE.md` de cada microservicio.
>
> Convenciones generales:
> - Todas las respuestas son JSON.
> - Todo error sigue el formato: `{ "error_code": "STRING", "message": "texto", "details": {} }`.
> - Los endpoints bajo `/internal/*` requieren header `X-Internal-Api-Key`; los endpoints públicos (llamados por el frontend) requieren `Authorization: Bearer <jwt>`.
> - Toda operación que mueve dinero recibe un `operation_id` (UUID) generado por quien origina la solicitud, para garantizar idempotencia.

---

## 1. `identity-service` (puerto 8002)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/auth/register` | POST | `{ dni, nombres, apellidos, foto_dni, evidencia_liveness, telefono, correo }` | `201 { user_id, status: "activo" }` o `400` con motivo de rechazo |
| `/auth/login` | POST | `{ dni_o_usuario, factor_tipo: "pin"\|"biometria", factor_valor }` | `200 { access_token, expires_in, user_id }` o `401` |
| `/auth/recover` | POST | `{ dni, canal_verificacion, evidencia }` | `200 { recovery_token }` o `400` |
| `/roles/{user_id}` | GET | — (path param) | `200 { user_id, rol }` |
| `/roles/{user_id}` | PUT *(internal, admin)* | `{ rol }` | `200 { user_id, rol }` |
| `/internal/tokens/introspect` | POST | `{ token }` | `200 { valid: bool, user_id, rol, expires_at }` |

---

## 2. `face-recognition-service` (puerto 8000 — ya existente)

> ⚠️ Este servicio fue construido antes de definir las convenciones del proyecto y se integra **tal cual** (ADR-002). Desviaciones conocidas respecto al resto de servicios:
> - Usa el **puerto 8000**.
> - Autentica con header **`X-API-Key`** (no `X-Internal-Api-Key`).
> - Sus errores usan el formato por defecto de FastAPI (`{ "detail": "texto" }`), no el formato estándar de errores del proyecto.

Todos los endpoints requieren header `X-API-Key`.

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/health` | GET | — | `200 { status: "ok", service: "KYC Facial Recognition Microservice" }` |
| `/api/v1/document/validate` | POST | `multipart/form-data`, campo `file` (imagen del documento) | `200 { is_valid: bool, issues: [string], checks: { resolution, blur_score, brightness_score, face_detected } }` |
| `/api/v1/liveness/verify` | POST | JSON `{ frames_base64: [string] }` (~10-20 frames capturados en 2-3 s pidiendo parpadear) | `200 { is_live: bool, reason: string, blinks_detected: int, frames_analyzed: int, ear_series: [float\|null] }` |
| `/api/v1/identity/verify` | POST | `multipart/form-data`: campos `document_image` y `selfie_image` | `200 { is_match: bool, distance: float, threshold: float, confidence: float, model: string }` |
| `/api/v1/identity/verify-full` *(endpoint recomendado para HU01)* | POST | `multipart/form-data`: campo `document_image` (archivo) + campo `liveness_frames` (string JSON con array de frames base64) | `200 { document_validation, liveness, identity_consistency, face_match, overall_result: bool, overall_reason: string }` |

Notas:
- El registro (HU01) debe usar `/api/v1/identity/verify-full`: la selfie para el match biométrico **se extrae automáticamente del mejor frame de la secuencia de liveness** (no se recibe selfie separada), garantizando que quien hizo el liveness es la misma persona comparada contra el documento.
- `overall_result` es `true` solo si pasan los cuatro checks: documento válido, liveness superado, consistencia de identidad en la secuencia y match biométrico.
- Sin OCR de DNI ni validación contra RENIEC (el OCR no es parte del MVP; posible mejora futura).

---

## 3. `accounts-service` (puerto 8003)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/accounts` | POST | `{ user_id, tipo: "ahorros"\|"corriente"\|"dolares"\|"billetera", nombre }` | `201 { account_id, saldo_disponible: 0 }` o `400` si excede el máximo de cuentas |
| `/accounts` | GET | query `user_id` | `200 [ { account_id, tipo, saldo_disponible, saldo_retenido } ] ` |
| `/accounts/{id}/movements` | GET | query `desde`, `hasta` | `200 [ { movement_id, fecha, tipo, monto, descripcion } ]` |
| `/internal/accounts/{id}` | GET | — | `200 { account_id, user_id, estado, moneda, saldo_disponible }` (usado por otros servicios para validar existencia/estado) |
| `/internal/accounts/{id}/hold` | POST | `{ monto, operation_id }` | `200 { held: true }` (retiene saldo antes de confirmar un movimiento) |

**Evento publicado:** `payroll.deposit.detected` → `{ user_id, account_id, monto, fecha, operation_id }` (cuando detecta un depósito marcado como salario).

---

## 4. `transfers-service` (puerto 8004)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/transfers` | POST | `{ operation_id, cuenta_origen, tipo: "propia"\|"terceros"\|"interbancaria", destino: { cuenta_o_alias, banco_destino? }, monto, moneda }` | `202 { operation_id, estado: "procesando" }` |
| `/transfers/{operation_id}` | GET | — | `200 { operation_id, estado: "completada"\|"pendiente"\|"rechazada"\|"revertida", detalle }` |
| `/beneficiaries` | POST | `{ user_id, alias, cuenta_destino, banco }` | `201 { beneficiary_id }` |
| `/beneficiaries` | GET | query `user_id` | `200 [ { beneficiary_id, alias, cuenta_destino, banco, validado: bool } ]` |
| `/interbank/transfers` *(expuesto al equipo homólogo)* | POST | *(pendiente de acordar — ver sección 11 y `DECISIONS.md` ADR-010)* | *(pendiente)* |
| `/interbank/transfers/{id}/webhook` *(recibe confirmaciones del equipo homólogo)* | POST | *(pendiente)* | `200 { received: true }` |

---

## 5. `loans-service` (puerto 8005)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/loans/simulate` | POST | `{ monto, plazo_meses, tasa_anual? }` | `200 { cuota_mensual, costo_total_credito, tasa_aplicada }` |
| `/loans` | POST | `{ user_id, monto, plazo_meses, ingreso_declarado, deudas_actuales }` | `201 { loan_id, estado: "en_evaluacion" }` |
| `/loans/{id}` | GET | — | `200 { loan_id, estado, monto, plazo_meses, cronograma: [...] }` |
| `/internal/loans/{id}/decision` | POST *(usado por el motor de reglas interno del servicio, no expuesto a terceros)* | `{ decision: "aprobado"\|"observado"\|"rechazado", motivo }` | `200 { loan_id, estado }` |

**Evento publicado:** `loans.status.changed` → `{ loan_id, user_id, estado_anterior, estado_nuevo, motivo }`.

---

## 6. `wallet-service` (puerto 8006)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/wallet/topup` | POST | `{ user_id, monto, origen_cuenta }` | `200 { operation_id, saldo_billetera }` |
| `/wallet/withdraw` | POST | `{ user_id, monto, destino_cuenta }` | `200 { operation_id, saldo_billetera }` |
| `/qr/generate` | POST | `{ comercio_id, monto, moneda, referencia, vencimiento }` | `201 { qr_payload, qr_image_url }` |
| `/qr/read` | POST | `{ qr_payload }` | `200 { comercio, monto, moneda, vigente: bool }` |
| `/qr/pay` | POST | `{ operation_id, qr_payload, factor_verificacion }` | `200 { estado: "pagado" }` o `400` |

---

## 7. `ledger-service` (puerto 8007) — motor transaccional + libro mayor

Este es el servicio más crítico: **ningún otro servicio escribe saldos directamente**, todos pasan por acá.

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/internal/movements` | POST | `{ operation_id, debito: { cuenta_id, monto, moneda }, credito: { cuenta_id, monto, moneda }, tipo_operacion }` | `200 { operation_id, estado: "contabilizado" }` o `409` si `operation_id` ya existe (idempotencia) o `422` si no pasa validaciones (saldo, límites, riesgo) |
| `/internal/movements/{operation_id}` | GET | — | `200 { operation_id, estado, detalle_contable }` |
| `/internal/movements/{operation_id}/reverse` | POST | `{ motivo }` | `200 { operation_id, estado: "revertido" }` |
| `/reconciliation` | GET *(analista de operaciones)* | query `fecha` | `200 { diferencias: [...] }` |

**Eventos publicados:**
- `ledger.movement.completed` → `{ operation_id, cuenta_id, monto, tipo_operacion, fecha }`
- `ledger.movement.rejected` → `{ operation_id, motivo }`
- `reconciliation.discrepancy.found` → `{ fecha, sistema_a, sistema_b, diferencia }`

---

## 8. `risk-compliance-service` (puerto 8008)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/alerts` | GET *(analista de fraude)* | query `estado`, `fecha` | `200 [ { alert_id, operation_id, regla_disparada, estado } ]` |
| `/alerts/{id}/resolve` | POST | `{ resolucion: "confirmado_fraude"\|"falso_positivo", nota }` | `200 { alert_id, estado }` |
| `/compliance/traceability` | GET *(oficial de cumplimiento)* | query `user_id` o `operation_id` | `200 { historial: [...] }` |
| `/audit/logs` | GET *(auditor, solo lectura)* | query filtros | `200 [ { log_id, accion, actor, fecha, inmutable: true } ]` |

**Consume evento:** `ledger.movement.completed` → evalúa reglas (monto inusual, velocidad de operaciones, dispositivo nuevo) → si dispara, publica `risk.alert.raised`.

---

## 9. `notifications-service` (puerto 8009)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/notifications` | GET | query `user_id` | `200 [ { notification_id, tipo, mensaje, fecha, leido: bool } ]` |
| `/notifications/{id}/read` | PATCH | — | `200 { notification_id, leido: true }` |

**Consume eventos:** `ledger.movement.completed`, `ledger.movement.rejected`, `loans.status.changed`, `risk.alert.raised` → genera y almacena la notificación correspondiente.

---

## 10. `benefits-service` (puerto 8010)

| Endpoint | Método | Recibe | Devuelve |
|---|---|---|---|
| `/fx/quote` | GET | query `moneda_origen`, `moneda_destino`, `monto` | `200 { tasa, monto_convertido, fuente: "API externa" }` |
| `/fx/exchange` | POST | `{ operation_id, user_id, cuenta_origen, cuenta_destino, monto }` | `200 { operation_id, estado: "convertido" }` o `400` si la API de tipo de cambio no responde |
| `/savings-goals` | POST | `{ user_id, nombre, monto_objetivo, fecha_objetivo, cuenta_vinculada }` | `201 { goal_id, progreso: 0 }` |
| `/savings-goals` | GET | query `user_id` | `200 [ { goal_id, nombre, progreso, monto_objetivo } ]` |
| `/bill-payments/providers` | GET | — | `200 [ { provider_id, nombre, categoria } ]` |
| `/bill-payments` | POST | `{ operation_id, user_id, provider_id, monto, referencia }` | `200 { operation_id, estado: "pagado" }` |
| `/payroll-rules` | POST | `{ user_id, cuenta_origen, reglas: [ { cuenta_destino, tipo: "porcentaje"\|"monto_fijo", valor } ] }` | `201 { rule_id }` o `400` si la suma excede 100%/monto disponible |
| `/payroll-rules` | GET | query `user_id` | `200 [ { rule_id, cuenta_origen, reglas: [...] } ]` |

**Consume evento:** `payroll.deposit.detected` → aplica la regla de distribución del usuario → llama a `ledger-service` para ejecutar las transferencias internas.

---

## 11. Contrato con el sistema del equipo homólogo (interbancario)

> ⚠️ **Estado: propuesta, no acordado.** Ver `DECISIONS.md` ADR-010. Esta sección debe actualizarse en cuanto ambos equipos se reúnan.

**Propuesta de contrato saliente** (`transfers-service` → sistema homólogo):
```
POST /interbank/transfers
{
  "operation_id": "uuid",
  "cuenta_origen": "string",
  "cuenta_destino": "string",
  "monto": number,
  "moneda": "PEN",
  "referencia": "string"
}
```
Respuesta esperada: `202 { operation_id, estado: "recibido" }` o error con código estándar a definir.

**Propuesta de webhook entrante** (sistema homólogo → `transfers-service` en `/interbank/transfers/{id}/webhook`):
```
{
  "operation_id": "uuid",
  "estado": "confirmado" | "rechazado",
  "motivo": "string | null"
}
```

**Respaldo por polling**: si `transfers-service` no recibe el webhook en un tiempo configurable (propuesta: 30 segundos), debe consultar activamente `GET /interbank/transfers/{operation_id}` en el sistema homólogo antes de marcar la operación como pendiente indefinidamente.

**Pendiente de acordar con el otro equipo:**
- Nombres exactos de campos y formato de fechas.
- Código de error estándar para "cuenta destino no existe", "fondos insuficientes en origen", "banco receptor no disponible".
- Autenticación entre ambos sistemas (¿API key cruzada? ¿algo más?).
- Tiempo máximo de espera antes de revertir automáticamente.
