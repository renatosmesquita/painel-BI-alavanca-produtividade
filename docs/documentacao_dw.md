# Modelagem Dimensional e Estratégia SCD Tipo 2 — Alavanca Produtividade

Esta documentação descreve a arquitetura dimensional (**Star Schema**), o diagrama Entidade-Relacionamento em **Mermaid** (renderizado nativamente no GitHub), a estratégia de **SCD Tipo 2 (Slowly Changing Dimension)**, o fluxo de **Carga Incremental & Refresh no Power BI**, o dicionário de tabelas/colunas e as boas práticas de extração SQL do modelo **Painel Executivo - Alavanca Produtividade**.

---

## 1. Diagrama Entidade-Relacionamento (Mermaid — nativo no GitHub)

O modelo segue a arquitetura **Star Schema** (Esquema Estrela), com **2 dimensões** (`DIM_TEMPO`, `DIM_GEOGRAFIA`) e **4 tabelas fato** (`FATO_EFICACIA`, `FATO_INEFICACIA`, `FATO_GEOLOCALIZACAO`, `FATO_PEND`). As linhas pontilhadas representam relacionamentos **inativos** no Power BI (usados com `USERELATIONSHIP`).

```mermaid
erDiagram
    DIM_TEMPO {
        int COD_DATA PK "Chave AAAAMMDD"
        date DES_DATA "Data completa"
        int cod_ano_mes "Ex: 202511"
        int COD_MES "Número do mês"
        int COD_DIA "Dia do mês"
        string DES_MES_ABREV "Sigla do mês"
    }

    DIM_GEOGRAFIA {
        int SK_GEOGRAFIA PK "Surrogate Key (se SCD 2)"
        string SIGLA_GRA "Business Key (Setor/GRA)"
        string DIR "Diretoria (RNO, RBA, etc.)"
        string DIST_TEAM "Distrito / Equipe"
        string EMPRESA "Empresa / Prestadora"
        string UF "Estado"
        date DT_INICIO_VIGENCIA "SCD 2"
        date DT_FIM_VIGENCIA "SCD 2"
        bit FLG_ATUAL "SCD 2 (1=Atual, 0=Hist.)"
    }

    FATO_EFICACIA {
        int COD_DATA FK
        int SK_GEOGRAFIA_BA FK "Ativo (SETOR_BA)"
        int SK_GEOGRAFIA_TEC FK "Inativo (SETOR_TEC)"
        string MATRICULATECNICO
        string PRODUTO
        string PRODUTO2
        string SERVICO
        int NUM "Volume eficaz"
        int DEN "Volume elegível"
    }

    FATO_INEFICACIA {
        int COD_DATA FK
        int SK_GEOGRAFIA_BA FK "Ativo (SETOR_BA)"
        int SK_GEOGRAFIA_TEC FK "Inativo (SETOR_TEC)"
        string MATRICULATECNICO
        string PRODUTO
        string SERVICO
        string CAUSA "Causa raiz (Pareto)"
        int NUM "Volume ineficaz"
        int DEN "Volume total"
    }

    FATO_GEOLOCALIZACAO {
        date DATA FK
        int SK_GEOGRAFIA FK "SETOR"
        string MATRICULA_TECNICO
        string PRODUTO
        string TIPO_SERVICO
        string STATUS
        string TIPO_PENDENCIA
        string TIPO_PENDENCIAMENTO
        string MOTIVO_PENDENCIA
        string AGENDAMENTO
        int TOTAL
    }

    FATO_PEND {
        date DATA FK
        int SK_GEOGRAFIA FK "SETOR"
        string MATRICULA_TECNICO
        string PRODUTO
        string TIPO_SERVICO
        string STATUS_GEOLOCALIZACAO
        string TIPO_PENDENCIA
        string MOTIVO_PENDENCIA
        string ORIGEM_ENCERRAMENTO
        string ORIGEM_ENCERRAMENTO_RED
        string EXPURGO_PEND
        string FUNCIONALIDADE_REDIRECIONAMENTO
        int TOTAL
    }

    DIM_TEMPO ||--o{ FATO_EFICACIA : "COD_DATA (Ativo)"
    DIM_TEMPO ||--o{ FATO_INEFICACIA : "COD_DATA (Ativo)"
    DIM_TEMPO ||--o{ FATO_GEOLOCALIZACAO : "DES_DATA = DATA (Ativo)"
    DIM_TEMPO ||--o{ FATO_PEND : "DES_DATA = DATA (Ativo)"

    DIM_GEOGRAFIA ||--o{ FATO_EFICACIA : "SETOR_BA (Ativo)"
    DIM_GEOGRAFIA ||..o{ FATO_EFICACIA : "SETOR_TEC (Inativo)"
    DIM_GEOGRAFIA ||--o{ FATO_INEFICACIA : "SETOR_BA (Ativo)"
    DIM_GEOGRAFIA ||..o{ FATO_INEFICACIA : "SETOR_TEC (Inativo)"
    DIM_GEOGRAFIA ||--o{ FATO_GEOLOCALIZACAO : "SETOR (Ativo)"
    DIM_GEOGRAFIA ||--o{ FATO_PEND : "SETOR (Ativo)"
```

---

## 2. Onde entra o SCD Tipo 2 (Slowly Changing Dimension)?

O **SCD Tipo 2** preserva o histórico completo de alterações criando uma **nova linha** na dimensão toda vez que um atributo descritivo muda, mantendo a versão anterior fechada com data de fim de vigência.

### 2.1 `DIM_GEOGRAFIA` (Principal candidata)
* **Por que aplicar:** Em operações de telecom/campo, um setor (`SIGLA_GRA`) pode mudar de **Diretoria (`DIR`)**, de **Equipe/Distrito (`DIST_TEAM`)** ou de **Empresa/Prestadora (`EMPRESA`)** ao longo do tempo.
* **Sem SCD 2:** Se uma prestadora ou diretoria mudar em dezembro, todo o histórico de meses anteriores (ex.: `SET 2025`, `OUT 2025`) é reclassificado retroativamente para a nova diretoria/empresa, distorcendo o comparativo mensal e o fechamento de SLA.
* **Com SCD 2:** As fatos gravam a `SK_GEOGRAFIA` (chave substituta) vigente na data do evento. Assim, os números de outubro permanecem atribuídos à diretoria/empresa da época, e os novos registros entram na nova versão.

### 2.2 Opcional (evolução futura): `DIM_TECNICO`
* Hoje `MATRICULATECNICO` / `MATRICULA_TECNICO` está diretamente nas fatos. Caso seja necessário rastrear mudança de setor (`SETOR_TEC`), supervisão ou empresa do técnico sem alterar o passado, o ideal é criar uma `DIM_TECNICO` aplicando **SCD Tipo 2**.

### 2.3 Onde **não** aplicar SCD 2
* **`DIM_TEMPO`:** Dimensão estática/imutável (datas não mudam de mês ou dia).
* **Tabelas Fato (`FATO_*`):** Registram eventos/transações no tempo; nunca recebem SCD 2 (o histórico é natural pela coluna `COD_DATA` / `DATA`).

---

## 3. Fluxo de Carga (SCD Tipo 2) em Mermaid

```mermaid
flowchart TD
    A[Origem: MIS / Staging] --> B{Chave natural SIGLA_GRA existe em DIM_GEOGRAFIA?}
    B -- Não --> C[INSERT nova linha com SK nova, DT_INICIO = Hoje, DT_FIM = NULL, FLG_ATUAL = 1]
    B -- Sim --> D{DIR, DIST_TEAM ou EMPRESA mudou?}
    D -- Não --> E[Nenhuma ação / mantém registro atual]
    D -- Sim --> F[UPDATE registro antigo: DT_FIM = Ontem, FLG_ATUAL = 0]
    F --> G[INSERT nova linha: nova SK, DT_INICIO = Hoje, DT_FIM = NULL, FLG_ATUAL = 1]
```

### Exemplo de dados na `DIM_GEOGRAFIA` com SCD Tipo 2

| `SK_GEOGRAFIA` | `SIGLA_GRA` | `DIR` | `EMPRESA` | `UF` | `DT_INICIO_VIGENCIA` | `DT_FIM_VIGENCIA` | `FLG_ATUAL` |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `101` | `BBL` | `RNE` | `EMPRESA_A` | `CE` | `2025-01-01` | `2025-10-31` | `0` |
| `205` | `BBL` | `RNO` | `EMPRESA_B` | `CE` | `2025-11-01` | `NULL` | `1` |

* Na carga da fato em **outubro/2025**, o lookup busca `WHERE SIGLA_GRA = 'BBL' AND DATA BETWEEN DT_INICIO_VIGENCIA AND COALESCE(DT_FIM_VIGENCIA, '9999-12-31')` e grava `SK_GEOGRAFIA = 101`.
* Na carga em **novembro/2025**, o lookup grava `SK_GEOGRAFIA = 205`.
* Para relatórios que precisam apenas da estrutura organizacional **atual**, filtra-se `FLG_ATUAL = 1`.

---

## 4. DDL de Referência (SQL Server) para `DIM_GEOGRAFIA` com SCD 2

```sql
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
```

*(Script também disponível em [`sql/ddl_dim_geografia_scd2.sql`](../sql/ddl_dim_geografia_scd2.sql).)*

> **Dica para o Power BI:** Ao adotar SCD 2, substitua o relacionamento entre `DIM_GEOGRAFIA` e as tabelas fato para usar a chave substituta (`SK_GEOGRAFIA`), mantendo o filtro `1:*` de direção única. Se o relacionamento for feito por `SIGLA_GRA` diretamente com mais de uma versão ativa/inativa na dimensão, o Power BI acusará erro de chave duplicada no lado `1`.

---

## 5. Fluxo de Carga Incremental e Refresh no Power BI

A arquitetura prioriza **carga incremental em batch** (mais simples, econômica e estável para o DW), utilizando a janela móvel de **90 dias** para a `FATO_GEOLOCALIZACAO` e consultas explícitas (sem `SELECT *`) para todas as tabelas.

```mermaid
flowchart LR
    subgraph Origem["1. Origem (SQL Server - MIS)"]
        S1["DIM_TEMPO / DIM_GEOGRAFIA"]
        S2["FATO_EFICACIA / FATO_INEFICACIA / FATO_PEND"]
        S3["BASE_CALCULADA_CO_DIGITAL_GEOLOCALIZACAO<br/>(WHERE DATA >= GETDATE() - 90)"]
    end

    subgraph ETL["2. Extração Batch (SQL Explícito)"]
        E1["dim_*.sql (Full)"]
        E2["fato_*.sql (Batch)"]
        E3["fato_geolocalizacao_90d.sql<br/>(Janela móvel 90 dias)"]
    end

    subgraph PBI["3. Power BI (Dataset & Refresh)"]
        P1["Power Query / On-premises Gateway"]
        P2["Modelo Star Schema (VertiPaq)"]
        P3["Medidas DAX (MEDIDAS)"]
        P4["Painel Executivo & Análise"]
    end

    S1 --> E1 --> P1
    S2 --> E2 --> P1
    S3 --> E3 --> P1
    P1 --> P2 --> P3 --> P4
```

### Política Recomendada de Atualização (Refresh)
| Tabela | Tipo de Carga | Janela / Filtro | Observação |
| :--- | :--- | :--- | :--- |
| `DIM_TEMPO` | Full Refresh | Histórico completo | Tabela pequena e estática |
| `DIM_GEOGRAFIA` | Full / SCD 2 | `SIGLA_GRA` (ou `SK_GEOGRAFIA`) | Atualizar antes das fatos |
| `FATO_GEOLOCALIZACAO` | Batch (Janela Móvel) | `DATA >= GETDATE() - 90` | Reduz tempo de refresh e memória no VertiPaq |
| `FATO_EFICACIA` | Batch / Incremental | Partição por `COD_DATA` | Reprocessar últimos meses se houver ajuste retroativo |
| `FATO_INEFICACIA` | Batch / Incremental | Partição por `COD_DATA` | Mesma janela da `FATO_EFICACIA` |
| `FATO_PEND` | Batch / Incremental | Partição por `DATA` | Reprocessar apenas o período recente em aberto |
