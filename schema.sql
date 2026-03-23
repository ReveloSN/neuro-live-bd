CREATE EXTENSION IF NOT EXISTS "pgcrypto";

DROP TABLE IF EXISTS auditoria_accesos CASCADE;
DROP TABLE IF EXISTS eventos_crisis CASCADE;
DROP TABLE IF EXISTS umbrales_activacion CASCADE;
DROP TABLE IF EXISTS lineas_base CASCADE;
DROP TABLE IF EXISTS telemetria_biometrica CASCADE;
DROP TABLE IF EXISTS vinculos_cuenta CASCADE;
DROP TABLE IF EXISTS tokens_vinculacion CASCADE;
DROP TABLE IF EXISTS consentimientos CASCADE;
DROP TABLE IF EXISTS dispositivos CASCADE;
DROP TABLE IF EXISTS usuarios CASCADE;
DROP TABLE IF EXISTS roles CASCADE;

CREATE TABLE roles (
    id BIGSERIAL PRIMARY KEY,
    nombre VARCHAR(30) NOT NULL UNIQUE,
    descripcion VARCHAR(255)
);

CREATE TABLE usuarios (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    rol_id BIGINT NOT NULL,
    nombre VARCHAR(120) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    foto_url TEXT,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    actualizado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_usuarios_roles
        FOREIGN KEY (rol_id) REFERENCES roles(id)
);

CREATE TABLE dispositivos (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    paciente_id UUID NOT NULL,
    mac_address VARCHAR(50) NOT NULL UNIQUE,
    nombre_dispositivo VARCHAR(100),
    estado VARCHAR(30) NOT NULL DEFAULT 'DESCONECTADO',
    ultimo_ping TIMESTAMP,
    creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_dispositivos_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id)
);

CREATE TABLE consentimientos (
    id BIGSERIAL PRIMARY KEY,
    paciente_id UUID NOT NULL,
    aceptado BOOLEAN NOT NULL,
    fecha_consentimiento TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version_texto VARCHAR(20) DEFAULT 'v1',
    observacion TEXT,
    CONSTRAINT fk_consentimientos_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id)
);

CREATE TABLE tokens_vinculacion (
    id BIGSERIAL PRIMARY KEY,
    paciente_id UUID NOT NULL,
    token VARCHAR(20) NOT NULL UNIQUE,
    expiracion TIMESTAMP NOT NULL,
    usado BOOLEAN NOT NULL DEFAULT FALSE,
    creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_tokens_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id)
);

CREATE TABLE vinculos_cuenta (
    id BIGSERIAL PRIMARY KEY,
    paciente_id UUID NOT NULL,
    usuario_vinculado_id UUID NOT NULL,
    tipo_vinculo VARCHAR(20) NOT NULL,
    fecha_vinculacion TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_vinculos_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id),
    CONSTRAINT fk_vinculos_usuario
        FOREIGN KEY (usuario_vinculado_id) REFERENCES usuarios(id),
    CONSTRAINT chk_tipo_vinculo
        CHECK (tipo_vinculo IN ('CUIDADOR', 'MEDICO'))
);

CREATE TABLE telemetria_biometrica (
    id BIGSERIAL PRIMARY KEY,
    paciente_id UUID NOT NULL,
    dispositivo_id UUID,
    bpm INTEGER,
    spo2 NUMERIC(5,2),
    dwell_time_ms NUMERIC(10,2),
    flight_time_ms NUMERIC(10,2),
    error_rate NUMERIC(5,2),
    fuente VARCHAR(20) NOT NULL DEFAULT 'MQTT',
    payload_extra JSONB,
    creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_telemetria_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id),
    CONSTRAINT fk_telemetria_dispositivo
        FOREIGN KEY (dispositivo_id) REFERENCES dispositivos(id)
);

CREATE TABLE lineas_base (
    id BIGSERIAL PRIMARY KEY,
    paciente_id UUID NOT NULL,
    bpm_promedio NUMERIC(6,2) NOT NULL,
    spo2_promedio NUMERIC(6,2) NOT NULL,
    dwell_time_promedio NUMERIC(10,2),
    flight_time_promedio NUMERIC(10,2),
    fecha_calculo TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    activa BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT fk_linea_base_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id)
);

CREATE TABLE umbrales_activacion (
    id BIGSERIAL PRIMARY KEY,
    paciente_id UUID NOT NULL,
    configurado_por UUID NOT NULL,
    bpm_min NUMERIC(6,2),
    bpm_max NUMERIC(6,2),
    spo2_min NUMERIC(6,2),
    error_rate_max NUMERIC(6,2),
    activo BOOLEAN NOT NULL DEFAULT TRUE,
    creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_umbrales_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id),
    CONSTRAINT fk_umbrales_usuario
        FOREIGN KEY (configurado_por) REFERENCES usuarios(id)
);

CREATE TABLE eventos_crisis (
    id BIGSERIAL PRIMARY KEY,
    paciente_id UUID NOT NULL,
    dispositivo_id UUID,
    nivel_alerta VARCHAR(20) NOT NULL,
    tipo_intervencion VARCHAR(50),
    sam_valencia INTEGER,
    sam_arousal INTEGER,
    descripcion TEXT,
    fecha_inicio TIMESTAMP NOT NULL,
    fecha_fin TIMESTAMP,
    creado_en TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_eventos_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id),
    CONSTRAINT fk_eventos_dispositivo
        FOREIGN KEY (dispositivo_id) REFERENCES dispositivos(id),
    CONSTRAINT chk_nivel_alerta
        CHECK (nivel_alerta IN ('VERDE', 'AMARILLO', 'ROJO')),
    CONSTRAINT chk_sam_valencia
        CHECK (sam_valencia IS NULL OR sam_valencia BETWEEN 1 AND 9),
    CONSTRAINT chk_sam_arousal
        CHECK (sam_arousal IS NULL OR sam_arousal BETWEEN 1 AND 9)
);

CREATE TABLE auditoria_accesos (
    id BIGSERIAL PRIMARY KEY,
    usuario_id UUID NOT NULL,
    paciente_id UUID NOT NULL,
    accion VARCHAR(100) NOT NULL,
    detalle TEXT,
    hash_evento VARCHAR(255),
    fecha_evento TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_auditoria_usuario
        FOREIGN KEY (usuario_id) REFERENCES usuarios(id),
    CONSTRAINT fk_auditoria_paciente
        FOREIGN KEY (paciente_id) REFERENCES usuarios(id)
);

CREATE INDEX idx_usuarios_email ON usuarios(email);
CREATE INDEX idx_dispositivos_paciente ON dispositivos(paciente_id);
CREATE INDEX idx_telemetria_paciente_fecha ON telemetria_biometrica(paciente_id, creado_en DESC);
CREATE INDEX idx_eventos_paciente_fecha ON eventos_crisis(paciente_id, fecha_inicio DESC);
CREATE INDEX idx_vinculos_paciente ON vinculos_cuenta(paciente_id);