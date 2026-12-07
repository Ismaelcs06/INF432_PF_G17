import os
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def obtener_engine():

    servidor = os.getenv("OLIST_SERVER", "localhost")
    base_datos = os.getenv("OLIST_DATABASE", "OlistDW")

    conexion = URL.create(
        "mssql+pyodbc",
        host=servidor,
        database=base_datos,
        query={
            "driver": "ODBC Driver 18 for SQL Server",
            "Trusted_Connection": "yes",
            "Encrypt": "yes",
            "TrustServerCertificate": "yes"
        }
    )

    return create_engine(conexion)


def probar_conexion():

    engine = obtener_engine()

    with engine.connect() as conn:
        resultado = conn.execute(
            text("SELECT DB_NAME() AS base_datos")
        )

        print("Conexión exitosa:", resultado.scalar())

    engine.dispose()


if __name__ == "__main__":
    probar_conexion()