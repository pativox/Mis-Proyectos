
-- ============================================
-- USD/CLP ECONOMIC INTELLIGENCE
-- LOAD DIMENSIONS
-- ============================================

-- DIMENSION FUENTE

INSERT INTO dim_fuente (
    nombre_fuente,
    url_fuente,
    endpoint,
    descripcion
)
VALUES
(
    'Banco Central de Chile',
    'https://si3.bcentral.cl/estadisticas/Principal1/Web_Services/index_API_sec1_es.htm',
    'BDE API - GetSeries',
    'Fuente oficial de series históricas de tipo de cambio USD/CLP.'
),
(
    'Indicadores.cl',
    'https://indicadores.cl',
    'API historico/dolar.json',
    'Fuente secundaria de datos históricos de tipo de cambio.'
)
ON CONFLICT (nombre_fuente) DO NOTHING;

-- DIMENSION FECHA

INSERT INTO dim_fecha (
    fecha,
    anio,
    mes,
    dia,
    trimestre,
    nombre_mes,
    dia_semana,
    es_fin_de_semana
)
SELECT
    fecha::DATE,
    EXTRACT(YEAR FROM fecha)::SMALLINT,
    EXTRACT(MONTH FROM fecha)::SMALLINT,
    EXTRACT(DAY FROM fecha)::SMALLINT,
    EXTRACT(QUARTER FROM fecha)::SMALLINT,
    TO_CHAR(fecha, 'TMMonth'),
    EXTRACT(ISODOW FROM fecha)::SMALLINT,
    EXTRACT(ISODOW FROM fecha) IN (6, 7)
FROM GENERATE_SERIES(
    DATE '1980-01-01',
    DATE '2030-12-31',
    INTERVAL '1 day'
) AS serie(fecha)
ON CONFLICT (fecha) DO NOTHING;
