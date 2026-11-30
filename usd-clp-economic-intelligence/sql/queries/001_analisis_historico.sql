
-- =====================================================
-- USD/CLP ECONOMIC INTELLIGENCE
-- 001 - ANALISIS HISTORICO
-- =====================================================

-- 1. Resumen general de observaciones
SELECT
    frecuencia,
    codigo_serie,
    COUNT(*) AS total_registros,
    MIN(fecha) AS fecha_inicio,
    MAX(fecha) AS fecha_fin,
    ROUND(AVG(valor), 2) AS promedio,
    ROUND(MIN(valor), 2) AS valor_minimo,
    ROUND(MAX(valor), 2) AS valor_maximo
FROM fact_tipo_cambio
WHERE fuente_id = 1
GROUP BY
    frecuencia,
    codigo_serie
ORDER BY frecuencia;


-- =====================================================
-- 2. EVOLUCION ANUAL DEL DOLAR
-- =====================================================

SELECT
    EXTRACT(YEAR FROM fecha)::INTEGER AS anio,
    COUNT(*) AS total_observaciones,
    ROUND(AVG(valor), 2) AS promedio_anual,
    ROUND(MIN(valor), 2) AS minimo_anual,
    ROUND(MAX(valor), 2) AS maximo_anual,
    ROUND(
        (
            MAX(valor) - MIN(valor)
        ) / NULLIF(MIN(valor), 0) * 100,
        2
    ) AS variacion_rango_pct
FROM fact_tipo_cambio
WHERE frecuencia = 'DIARIA'
  AND fuente_id = 1
GROUP BY EXTRACT(YEAR FROM fecha)
ORDER BY anio;


-- =====================================================
-- 3. VARIACION INTERANUAL USD/CLP (YOY)
-- =====================================================

WITH promedio_anual AS (
    SELECT
        EXTRACT(YEAR FROM fecha)::INTEGER AS anio,
        AVG(valor) AS promedio_anual
    FROM fact_tipo_cambio
    WHERE frecuencia = 'DIARIA'
      AND fuente_id = 1
    GROUP BY EXTRACT(YEAR FROM fecha)
),

comparacion AS (
    SELECT
        anio,
        promedio_anual,
        LAG(promedio_anual) OVER (
            ORDER BY anio
        ) AS promedio_anio_anterior
    FROM promedio_anual
)

SELECT
    anio,
    ROUND(promedio_anio_anterior, 2)
        AS promedio_anio_anterior,
    ROUND(promedio_anual, 2)
        AS promedio_anual,

    ROUND(
        promedio_anual - promedio_anio_anterior,
        2
    ) AS variacion_pesos,

    ROUND(
        (
            promedio_anual - promedio_anio_anterior
        ) / NULLIF(promedio_anio_anterior, 0) * 100,
        2
    ) AS variacion_interanual_pct

FROM comparacion
ORDER BY anio;



-- =====================================================
-- 4. VOLATILIDAD ANUAL DEL USD/CLP
-- =====================================================

WITH cotizaciones AS (
    SELECT
        fecha,
        valor,
        LAG(valor) OVER (
            ORDER BY fecha
        ) AS valor_anterior
    FROM fact_tipo_cambio
    WHERE frecuencia = 'DIARIA'
      AND fuente_id = 1
),

rendimientos AS (
    SELECT
        EXTRACT(YEAR FROM fecha)::INTEGER AS anio,
        (
            (valor / NULLIF(valor_anterior, 0)) - 1
        ) * 100 AS retorno_diario_pct
    FROM cotizaciones
    WHERE valor_anterior IS NOT NULL
)

SELECT
    anio,
    COUNT(*) AS observaciones,
    ROUND(
        AVG(retorno_diario_pct)::NUMERIC,
        4
    ) AS retorno_diario_promedio_pct,

    ROUND(
        STDDEV_SAMP(retorno_diario_pct)::NUMERIC,
        4
    ) AS volatilidad_diaria_pct,

    ROUND(
        (
            STDDEV_SAMP(retorno_diario_pct)
            * SQRT(252)
        )::NUMERIC,
        2
    ) AS volatilidad_anualizada_pct

FROM rendimientos
GROUP BY anio
ORDER BY anio;


-- =====================================================
-- 5. VOLATILIDAD MOVIL DE 30 SESIONES
-- =====================================================

WITH cotizaciones AS (
    SELECT
        fecha,
        valor,
        LAG(valor) OVER (
            ORDER BY fecha
        ) AS valor_anterior
    FROM fact_tipo_cambio
    WHERE frecuencia = 'DIARIA'
      AND fuente_id = 1
),

rendimientos AS (
    SELECT
        fecha,
        (
            valor / NULLIF(valor_anterior, 0) - 1
        ) * 100 AS retorno_diario_pct
    FROM cotizaciones
    WHERE valor_anterior IS NOT NULL
),

volatilidad AS (
    SELECT
        fecha,
        retorno_diario_pct,

        STDDEV_SAMP(retorno_diario_pct) OVER (
            ORDER BY fecha
            ROWS BETWEEN 29 PRECEDING AND CURRENT ROW
        ) AS volatilidad_30_sesiones

    FROM rendimientos
)

SELECT
    fecha,
    ROUND(retorno_diario_pct::NUMERIC, 4)
        AS retorno_diario_pct,

    ROUND(volatilidad_30_sesiones::NUMERIC, 4)
        AS volatilidad_30_sesiones_pct,

    ROUND(
        (volatilidad_30_sesiones * SQRT(252))::NUMERIC,
        2
    ) AS volatilidad_anualizada_pct

FROM volatilidad
WHERE volatilidad_30_sesiones IS NOT NULL
ORDER BY fecha DESC
LIMIT 30;
