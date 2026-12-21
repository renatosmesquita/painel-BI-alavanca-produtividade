-- Carga / Extração da Fato Eficácia
-- Destino no modelo Power BI: FATO_EFICACIA

SELECT
    COD_DATA,
    DEN,
    MATRICULATECNICO,
    NUM,
    PRODUTO,
    PRODUTO2,
    SERVICO,
    SETOR_BA,
    SETOR_TEC
FROM MIS..FATO_EFICACIA;
