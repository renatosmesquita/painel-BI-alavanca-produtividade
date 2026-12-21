-- Carga / Extração da Dimensão Tempo
-- Destino no modelo Power BI: DIM_TEMPO

SELECT
    cod_ano_mes,
    COD_DATA,
    COD_DIA,
    COD_MES,
    DES_DATA,
    DES_MES_ABREV,
    [Mês Abrev.],
    Mesmod
FROM MIS..DIM_TEMPO;
