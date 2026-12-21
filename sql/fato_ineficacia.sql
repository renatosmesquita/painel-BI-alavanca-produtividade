-- Carga / Extração da Fato Ineficácia
-- Destino no modelo Power BI: FATO_INEFICACIA

SELECT
    CAUSA,
    COD_DATA,
    DEN,
    MATRICULATECNICO,
    NUM,
    PRODUTO,
    SERVICO,
    SETOR_BA,
    SETOR_TEC
FROM MIS..FATO_INEFICACIA;
