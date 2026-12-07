/*
    INF432 - Proyecto G17
    Crea la base y los esquemas de capas si todavía no existen.
    Ejecutar en SQL Server Management Studio con permisos para crear bases.
*/

IF DB_ID(N'OlistDW') IS NULL
BEGIN
    CREATE DATABASE [OlistDW];
END;
GO

USE [OlistDW];
GO

IF SCHEMA_ID(N'bronze') IS NULL
    EXEC(N'CREATE SCHEMA [bronze] AUTHORIZATION [dbo];');
GO

IF SCHEMA_ID(N'silver') IS NULL
    EXEC(N'CREATE SCHEMA [silver] AUTHORIZATION [dbo];');
GO

IF SCHEMA_ID(N'gold') IS NULL
    EXEC(N'CREATE SCHEMA [gold] AUTHORIZATION [dbo];');
GO

IF SCHEMA_ID(N'etl') IS NULL
    EXEC(N'CREATE SCHEMA [etl] AUTHORIZATION [dbo];');
GO

PRINT N'OlistDW y los esquemas bronze, silver, gold y etl están listos.';
GO
