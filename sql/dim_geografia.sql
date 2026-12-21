-- Carga / Extração da Dimensão Geografia
-- Destino no modelo Power BI: DIM_GEOGRAFIA

SELECT
    DIR,
    DIST_TEAM,
    EMPRESA,
    SIGLA_GRA,
    UF
FROM MIS..DIM_GEOGRAFIA;
