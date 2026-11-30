
-- ============================================
-- USD/CLP ECONOMIC INTELLIGENCE
-- DATA WAREHOUSE - VERSION 1.0
-- ============================================

-- 1. DIMENSION: FECHA
CREATE TABLE IF NOT EXISTS dim_fecha (
    fecha DATE PRIMARY KEY,
    anio SMALLINT NOT NULL,
    mes SMALLINT NOT NULL,
    dia SMALLINT NOT NULL,
    trimestre SMALLINT NOT NULL,
    nombre_mes VARCHAR(15) NOT NULL,
    dia_semana SMALLINT NOT NULL,
    es_fin_de_semana BOOLEAN NOT NULL
);

-- 2. DIMENSION: FUENTE
CREATE TABLE IF NOT EXISTS dim_fuente (
    fuente_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_fuente VARCHAR(100) NOT NULL,
    url_fuente TEXT,
    endpoint TEXT,
    descripcion TEXT,
    activa BOOLEAN DEFAULT TRUE,
    fecha_registro TIMESTAMP WITH TIME ZONE
        DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_dim_fuente_nombre UNIQUE (nombre_fuente)
);

-- 3. FACT: TIPO DE CAMBIO
CREATE TABLE IF NOT EXISTS fact_tipo_cambio (
    tipo_cambio_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha DATE NOT NULL REFERENCES dim_fecha(fecha),
    fuente_id INTEGER NOT NULL REFERENCES dim_fuente(fuente_id),
    codigo_serie VARCHAR(50) NOT NULL,
    frecuencia VARCHAR(20) NOT NULL,
    valor NUMERIC(18, 6) NOT NULL,
    estado_observacion VARCHAR(30),
    fecha_carga TIMESTAMP WITH TIME ZONE
        DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT uq_tipo_cambio UNIQUE (
        fecha, fuente_id, codigo_serie
    ),

    CONSTRAINT ck_frecuencia CHECK (
        frecuencia IN ('DIARIA', 'MENSUAL')
    ),

    CONSTRAINT ck_valor_positivo CHECK (valor > 0)
);

-- 4. FACT: EJECUCIONES ETL
CREATE TABLE IF NOT EXISTS fact_ejecuciones (
    ejecucion_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre_proceso VARCHAR(100) NOT NULL,
    fecha_inicio TIMESTAMP WITH TIME ZONE NOT NULL,
    fecha_fin TIMESTAMP WITH TIME ZONE,
    estado VARCHAR(20) NOT NULL,
    registros_leidos INTEGER DEFAULT 0,
    registros_insertados INTEGER DEFAULT 0,
    registros_actualizados INTEGER DEFAULT 0,
    mensaje_error TEXT,

    CONSTRAINT ck_estado_ejecucion CHECK (
        estado IN ('INICIADA', 'EXITOSA', 'FALLIDA')
    )
);

-- 5. FACT: PROYECCIONES
CREATE TABLE IF NOT EXISTS fact_proyecciones (
    proyeccion_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    fecha_generacion TIMESTAMP WITH TIME ZONE
        DEFAULT CURRENT_TIMESTAMP,
    fecha_objetivo DATE NOT NULL,
    modelo VARCHAR(100) NOT NULL,
    horizonte_dias INTEGER NOT NULL,
    valor_estimado NUMERIC(18, 6) NOT NULL,
    valor_minimo NUMERIC(18, 6),
    valor_maximo NUMERIC(18, 6),
    metrica_error NUMERIC(18, 6),

    CONSTRAINT ck_horizonte CHECK (horizonte_dias > 0)
);

-- ÍNDICES PARA CONSULTAS ANALÍTICAS
CREATE INDEX IF NOT EXISTS idx_tipo_cambio_fecha
    ON fact_tipo_cambio(fecha);

CREATE INDEX IF NOT EXISTS idx_tipo_cambio_fuente
    ON fact_tipo_cambio(fuente_id);

CREATE INDEX IF NOT EXISTS idx_proyecciones_fecha
    ON fact_proyecciones(fecha_objetivo);
