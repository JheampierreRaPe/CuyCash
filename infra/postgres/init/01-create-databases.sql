-- Bases de datos por servicio (patrón database-per-service, ADR-003).
-- Este script corre SOLO en el primer arranque (volumen pg_data vacío).

CREATE DATABASE identity_db;
CREATE DATABASE accounts_db;
CREATE DATABASE transfers_db;
CREATE DATABASE loans_db;
CREATE DATABASE wallet_db;
CREATE DATABASE ledger_db;
CREATE DATABASE risk_db;
CREATE DATABASE notifications_db;
CREATE DATABASE benefits_db;
