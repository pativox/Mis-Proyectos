
import os
import requests
import pandas as pd

from typing import Optional
from pandas.tseries.offsets import DateOffset


class BancoCentralExtractor:
    """
    Extractor de datos del Banco Central de Chile.
    Obtiene series históricas desde la API BDE.
    """

    API_URL = (
        "https://si3.bcentral.cl/"
        "SieteRestWS/SieteRestWS.ashx"
    )

    def __init__(self, token: Optional[str] = None):
        self.token = token or os.getenv("BCCH_API_TOKEN")

        if not self.token:
            raise ValueError(
                "No se encontró BCCH_API_TOKEN."
            )

    def extraer_serie(
        self,
        codigo_serie: str,
        fecha_inicio: str,
        fecha_fin: str
    ) -> pd.DataFrame:
        """
        Extrae una serie desde la API del Banco Central.
        """

        params = {
            "token": self.token,
            "function": "GetSeries",
            "timeseries": codigo_serie,
            "firstdate": fecha_inicio,
            "lastdate": fecha_fin
        }

        response = requests.get(
            self.API_URL,
            params=params,
            timeout=60
        )

        response.raise_for_status()

        data = response.json()

        if str(data.get("Codigo")) != "0":
            raise RuntimeError(
                f"Error Banco Central: "
                f"{data.get('Descripcion')}"
            )

        serie = data.get("Series", {})
        observaciones = serie.get("Obs") or []

        if not observaciones:
            return pd.DataFrame(
                columns=["fecha", "valor", "estado"]
            )

        df = pd.DataFrame(observaciones)

        df = df.rename(columns={
            "indexDateString": "fecha",
            "value": "valor",
            "statusCode": "estado"
        })

        df["fecha"] = pd.to_datetime(
            df["fecha"],
            format="%d-%m-%Y",
            errors="coerce"
        )

        df["valor"] = pd.to_numeric(
            df["valor"],
            errors="coerce"
        )

        df["estado"] = df["estado"].astype("string")

        if df["fecha"].isna().any():
            raise ValueError(
                "La API devolvió fechas inválidas."
            )

        if df["fecha"].duplicated().any():
            raise ValueError(
                "La API devolvió fechas duplicadas."
            )

        df = (
            df.sort_values("fecha")
            .reset_index(drop=True)
        )

        return df

    def extraer_por_periodos(
        self,
        codigo_serie: str,
        fecha_inicio: str,
        fecha_fin: str,
        meses_por_bloque: int = 12
    ) -> pd.DataFrame:
        """
        Extrae una serie histórica en bloques mensuales.
        """

        inicio = pd.Timestamp(fecha_inicio)
        fin = pd.Timestamp(fecha_fin)

        if inicio > fin:
            raise ValueError(
                "La fecha inicial no puede superar "
                "la fecha final."
            )

        if meses_por_bloque < 1:
            raise ValueError(
                "meses_por_bloque debe ser mayor que cero."
            )

        resultados = []
        fecha_actual = inicio

        while fecha_actual <= fin:

            fecha_bloque_fin = min(
                fecha_actual + DateOffset(
                    months=meses_por_bloque
                ) - pd.Timedelta(days=1),
                fin
            )

            print(
                f"Consultando {codigo_serie}: "
                f"{fecha_actual.date()} a "
                f"{fecha_bloque_fin.date()}"
            )

            df_bloque = self.extraer_serie(
                codigo_serie=codigo_serie,
                fecha_inicio=fecha_actual.strftime(
                    "%Y-%m-%d"
                ),
                fecha_fin=fecha_bloque_fin.strftime(
                    "%Y-%m-%d"
                )
            )

            resultados.append(df_bloque)

            fecha_actual = (
                fecha_bloque_fin + pd.Timedelta(days=1)
            )

        if not resultados:
            return pd.DataFrame(
                columns=["fecha", "valor", "estado"]
            )

        df_historico = pd.concat(
            resultados,
            ignore_index=True
        )

        df_historico = (
            df_historico
            .sort_values("fecha")
            .reset_index(drop=True)
        )

        if df_historico["fecha"].duplicated().any():
            raise ValueError(
                "Se encontraron fechas duplicadas "
                "en la extracción histórica."
            )

        return df_historico
