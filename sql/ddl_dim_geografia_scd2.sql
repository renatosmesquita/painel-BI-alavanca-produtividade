-- DDL de Referência (SQL Server) para DIM_GEOGRAFIA com SCD Tipo 2
CREATE TABLE dbo.DIM_GEOGRAFIA (
    SK_GEOGRAFIA        INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    SIGLA_GRA           VARCHAR(50)       NOT NULL, -- Business Key
    DIR                 VARCHAR(20)       NULL,
    DIST_TEAM           VARCHAR(50)       NULL,
    EMPRESA             VARCHAR(100)      NULL,
    UF                  CHAR(2)           NULL,
    -- Colunas de controle SCD Tipo 2
    DT_INICIO_VIGENCIA  DATE              NOT NULL,
    DT_FIM_VIGENCIA     DATE              NULL,
    FLG_ATUAL           BIT               NOT NULL DEFAULT 1
);

CREATE INDEX IX_DIM_GEOGRAFIA_BK_ATUAL
    ON dbo.DIM_GEOGRAFIA (SIGLA_GRA, FLG_ATUAL);
