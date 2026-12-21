# Resumo do Modelo de Dados (Star Schema)

Para a documentação completa do Data Warehouse, diagramas Mermaid, estratégia SCD Tipo 2 e fluxo de refresh do Power BI, consulte [`documentacao_dw.md`](documentacao_dw.md).

## Tabelas
- **Dimensões:** `DIM_TEMPO`, `DIM_GEOGRAFIA` (candidata a SCD Tipo 2)
- **Fatos:** `FATO_EFICACIA`, `FATO_INEFICACIA`, `FATO_GEOLOCALIZACAO`, `FATO_PEND`
