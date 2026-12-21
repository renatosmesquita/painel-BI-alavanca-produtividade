# Painel Executivo - Alavanca Produtividade

Projeto de Business Intelligence e Data Warehouse para acompanhamento de **Eficácia**, **Ineficácia**, **Produtividade**, **Cumprimento da Esteira** e **Geolocalização** (últimos 90 dias).

## Estrutura do Repositório

```text
painel-alavanca-produtividade/
├── sql/
│   ├── dim_tempo.sql               # Extração explícita da DIM_TEMPO (sem SELECT *)
│   ├── dim_geografia.sql           # Extração explícita da DIM_GEOGRAFIA (sem SELECT *)
│   ├── ddl_dim_geografia_scd2.sql  # DDL SQL Server de referência para SCD Tipo 2
│   ├── fato_eficacia.sql           # Extração explícita da FATO_EFICACIA (sem SELECT *)
│   ├── fato_ineficacia.sql         # Extração explícita da FATO_INEFICACIA (sem SELECT *)
│   ├── fato_geolocalizacao_90d.sql # Extração explícita dos últimos 90 dias (sem SELECT *)
│   └── fato_pend.sql               # Extração explícita da FATO_PEND (sem SELECT *)
├── dax/
│   └── medidas.dax                 # Medidas DAX do modelo (Eficácia, Ineficácia, Volumes e MoM)
├── docs/
│   ├── documentacao_dw.md          # Modelagem Dimensional, Mermaid, SCD Tipo 2 e Fluxo de Refresh
│   └── modelo_dados.md             # Resumo rápido do modelo dimensional
├── powerbi/
│   └── .gitkeep                    # Pasta reservada para o arquivo .pbix/.pbit
├── .gitignore
├── LICENSE
└── README.md
```

## Visão Geral do Dashboard

O painel está dividido em duas páginas principais:
1. **Painel Executivo**:
   - Filtros por **Produto** (`DTH`, `FIXO`, `FTTH`), **Serviço** (`MUD`, `OUTROS`, `REP`) e **Mês**.
   - **Cumprimento da Eficácia (%)**: evolução mensal e comparativo entre diretorias (`RNO`, `RBA`, `RPR`, `RNE`, `RRJ`, `RRS`).
   - **Ineficácia (%)**: comparativo entre diretorias.
   - **Produto**: desempenho por produto (`OUTROS`, `FTTH`, `COBRE`).
   - **Produtividade**: comparativo entre filiais e comparativo mês anterior.
   - **Cumprimento da Esteira (%)**: evolução diária.
   - **Pareto Causas**: principais causas de ineficácia.
2. **Análise**:
   - Detalhamento analítico e drill-through das ocorrências e pendências.

## Consultas SQL (Sem `SELECT *`)

Todas as tabelas do modelo possuem scripts individuais com colunas explícitas na pasta `sql/`. O script principal da base móvel de geolocalização (`sql/fato_geolocalizacao_90d.sql`) aplica o filtro dos últimos 90 dias:

```sql
SELECT
    AGENDAMENTO,
    DATA,
    MATRICULA_TECNICO,
    [MOTIVO PENDÊNCIA],
    PRODUTO,
    SETOR,
    STATUS,
    TIPO_PENDENCIA,
    TIPO_PENDENCIAMENTO,
    TIPO_SERVICO,
    TOTAL
FROM MIS..BASE_CALCULADA_CO_DIGITAL_GEOLOCALIZACAO
WHERE DATA >= GETDATE() - 90;
```

## Documentação do DW, SCD Tipo 2 e Refresh

Consulte [`docs/documentacao_dw.md`](docs/documentacao_dw.md) para:
- Diagrama Entidade-Relacionamento (**Mermaid**) renderizado nativamente no GitHub;
- Estratégia e fluxo de carga **SCD Tipo 2** para `DIM_GEOGRAFIA`;
- Fluxo de **carga incremental em batch e refresh do Power BI**;
- DDL de referência em SQL Server ([`sql/ddl_dim_geografia_scd2.sql`](sql/ddl_dim_geografia_scd2.sql)).

## Como Usar

1. Clone o repositório:
   ```bash
   git clone https://github.com/SEU-USUARIO/painel-alavanca-produtividade.git
   ```
2. Utilize os scripts em `sql/` no SQL Server / Power Query para alimentar as 6 tabelas do modelo.
3. Consulte `docs/documentacao_dw.md` para configurar os relacionamentos no Power BI.
4. Importe ou replique as medidas descritas em `dax/medidas.dax`.
