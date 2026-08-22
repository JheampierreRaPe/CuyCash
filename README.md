# cuy-cash — Banca Online Integral

Repo central del proyecto: **documentación transversal + infraestructura compartida**.
Los microservicios y la app móvil viven en sus propios repos GitHub (ADR-006, multi-repo).

## Estructura

```
cuy-cash/
├── documentacion/        # Toda la documentación del proyecto
│   ├── PROJECT_CONTEXT.md            # ← empezar por aquí
│   ├── ARCHITECTURE.md               # servicios, comunicación, flujos
│   ├── API_CONTRACTS.md              # contratos de endpoints
│   ├── DECISIONS.md                  # ADRs (decisiones de arquitectura)
│   ├── DESIGN_SYSTEM.md              # identidad visual de la app Flutter
│   ├── Acta_Constitucion_Banca_Online.docx
│   └── Historias_Usuario_Banca_Online.xlsx
└── infra/
    ├── docker-compose.yml            # levanta todo el ecosistema
    ├── .env.example
    └── postgres/init/                # crea las BD de cada servicio al primer arranque
```

## Cómo levantar el ecosistema

Requisitos: Docker Desktop. Los repos de los servicios deben estar clonados **al lado** de este repo:

```
integrador 2/
├── cuy-cash/                                  ← este repo
└── microservicio reconocimiento facial/facial-kyc-service/   ← repo del servicio facial
```

```bash
cd infra
copy .env.example .env      # (Linux/macOS: cp .env.example .env)
# editar .env con valores reales
docker compose up -d --build
```

## Servicios actualmente en el compose

| Servicio | URL local | Notas |
|---|---|---|
| `face-recognition-service` | http://localhost:8000/docs | Swagger; auth vía header `X-API-Key` |
| PostgreSQL 16 | localhost:5432 | 9 bases creadas (`identity_db`, `ledger_db`, ...) |
| RabbitMQ | http://localhost:15672 | UI de management (AMQP en 5672) |

> La primera vez, el build descarga los pesos del modelo ArcFace (requiere internet).
> El servicio facial necesita ~2-4 GB de RAM disponibles para Docker.

## Cómo agregar un microservicio al ecosistema (regla 11 del proyecto)

1. Clona el repo del servicio como carpeta hermana de este repo.
2. Agrégalo a `infra/docker-compose.yml`: build, puerto según `documentacion/ARCHITECTURE.md`, red `cuycash-net`, healthcheck y nombre de contenedor = nombre del servicio.
3. Agrega sus variables a `infra/.env.example` (sin valores reales).
4. Verifica: `docker compose up -d --build` y que su `/health` responda.

## Regla de oro

Nada de código de negocio vive en este repo: solo documentación e infraestructura.
Toda decisión arquitectónica nueva → agregar un ADR en `documentacion/DECISIONS.md`.
