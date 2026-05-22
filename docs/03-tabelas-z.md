# Etapa 3 — Modelo Tabelas Z (DDIC)
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## Convenção de nomenclatura

| Prefixo | Uso |
|---|---|
| ZTMPC_ | Tabelas mestres do cockpit (config, veículo, motorista) |
| ZTM_PLAN_ | Tabelas transacionais de planejamento |
| ZDT_TMPC_ | Tipos de dados (data elements) |
| ZDO_TMPC_ | Domínios |

---

## 1. Domínios (Domains)

Antes das tabelas, criar os domínios que definem os valores permitidos nos campos.

### ZDO_TMPC_STATUS

```
Domínio:      ZDO_TMPC_STATUS
Descrição:    Status do planejamento TM Cockpit
Tipo dado:    CHAR
Comprimento:  12
Valores fixos:
  DRAFT      → Rascunho
  VALIDATED  → Validado
  FO_CREATED → FO Criada
  FU_ASSIGNED→ FUs Atribuídas
  ERROR      → Erro
  CANCELLED  → Cancelado
```

### ZDO_TMPC_LOG_STATUS

```
Domínio:      ZDO_TMPC_LOG_STATUS
Descrição:    Status de etapa de log
Tipo dado:    CHAR
Comprimento:  1
Valores fixos:
  S → Sucesso
  W → Aviso
  E → Erro
  I → Informação
```

### ZDO_TMPC_PLAN_BY

```
Domínio:      ZDO_TMPC_PLAN_BY
Descrição:    Tipo de documento base para planejamento
Tipo dado:    CHAR
Comprimento:  2
Valores fixos:
  SO → Sales Order
  DL → Delivery (remessa)
  FU → Freight Unit
```

### ZDO_TMPC_LOC_TYPE

```
Domínio:      ZDO_TMPC_LOC_TYPE
Descrição:    Tipo de local (expedição/recebimento)
Tipo dado:    CHAR
Comprimento:  2
Valores fixos:
  PL → Plant (centro)
  SP → Shipping Point
  CU → Customer (cliente)
  DC → Distribution Center
```

### ZDO_TMPC_SRCH_TYPE

```
Domínio:      ZDO_TMPC_SRCH_TYPE
Descrição:    Tipo de data para busca de documentos
Tipo dado:    CHAR
Comprimento:  2
Valores fixos:
  CD → Data criação
  DD → Data entrega
  GI → Data saída (goods issue)
  LD → Data carregamento
```

### ZDO_TMPC_VH_STATUS

```
Domínio:      ZDO_TMPC_VH_STATUS
Descrição:    Status de veículo/motorista
Tipo dado:    CHAR
Comprimento:  1
Valores fixos:
  A → Ativo
  I → Inativo
```

---

## 2. Data Elements

```
ZDE_TMPC_PLAN_ID    CHAR 22  "ID único do planejamento"
ZDE_TMPC_VEHICLE_ID CHAR 10  "ID do veículo"
ZDE_TMPC_PLATE      CHAR 10  "Placa do veículo"
ZDE_TMPC_DRIVER_ID  CHAR 10  "ID do motorista"
ZDE_TMPC_CAPACITY_W QUAN     "Capacidade peso (kg)"
ZDE_TMPC_CAPACITY_V QUAN     "Capacidade volume (m³)"
ZDE_TMPC_NF_NUMBER  CHAR 9   "Número nota fiscal"
ZDE_TMPC_NF_SERIES  CHAR 3   "Série nota fiscal"
ZDE_TMPC_PLAN_STEP  CHAR 50  "Descrição etapa log"
ZDE_TMPC_LOG_MSG    CHAR 255 "Mensagem de log"
```

---

## 3. Tabelas Z — Detalhamento completo

---

### 3.1 ZTMPC_CONFIG — Configurações do cockpit

**Finalidade:** Armazenar parâmetros administrativos do cockpit.

**Tipo de tabela:** Configuração transparente (tipo C no DDIC)

**Chave primária:** MANDT + PARAM_NAME

```
┌─────────────────┬──────────────┬────────────────────────────────────────┐
│ Campo           │ Tipo/Domínio │ Descrição                              │
├─────────────────┼──────────────┼────────────────────────────────────────┤
│ MANDT    (KEY)  │ MANDT        │ Mandante                               │
│ PARAM_NAME(KEY) │ CHAR 30      │ Nome do parâmetro                      │
│ PARAM_VALUE     │ CHAR 50      │ Valor do parâmetro                     │
│ PARAM_DESC      │ CHAR 100     │ Descrição do parâmetro                 │
│ CHANGED_BY      │ UNAME        │ Usuário que alterou                    │
│ CHANGED_AT      │ TIMESTAMP    │ Data/hora da alteração                 │
└─────────────────┴──────────────┴────────────────────────────────────────┘
```

**Linhas esperadas (exemplos):**

```
PARAM_NAME          │ PARAM_VALUE │ PARAM_DESC
────────────────────┼─────────────┼──────────────────────────
PLANNING_BY         │ DL          │ Planejamento por remessa
SOURCE_LOC_TYPE     │ SP          │ Origem: Shipping Point
DEST_LOC_TYPE       │ CU          │ Destino: Cliente
SEARCH_DATE_TYPE    │ DD          │ Busca por data de entrega
MAX_CAPACITY_WARN   │ 80          │ % para alerta amarelo
MAX_CAPACITY_BLOCK  │ 100         │ % para bloqueio
```

**Por que usar linhas e não colunas para parâmetros?**
Modelo chave-valor (EAV) permite adicionar novos parâmetros sem ALTER TABLE, garantindo upgrade safety.

---

### 3.2 ZTMPC_DOCTYPE — Tipos de documento ativos

**Finalidade:** Lista de tipos de documento que o cockpit processa.

**Tipo de tabela:** Configuração transparente

**Chave primária:** MANDT + DOCTYPE

```
┌──────────────────┬──────────────┬──────────────────────────────────────┐
│ Campo            │ Tipo/Domínio │ Descrição                            │
├──────────────────┼──────────────┼──────────────────────────────────────┤
│ MANDT      (KEY) │ MANDT        │ Mandante                             │
│ DOCTYPE    (KEY) │ CHAR 4       │ Tipo de documento SAP                │
│ DESCRIPTION      │ CHAR 50      │ Descrição                            │
│ ACTIVE           │ BOOLE        │ Ativo (X) / Inativo (' ')            │
│ CHANGED_BY       │ UNAME        │ Usuário que alterou                  │
│ CHANGED_AT       │ TIMESTAMP    │ Data/hora da alteração               │
└──────────────────┴──────────────┴──────────────────────────────────────┘
```

**Exemplos de linhas:**

```
DOCTYPE │ DESCRIPTION            │ ACTIVE
────────┼────────────────────────┼───────
OUTBD   │ Outbound Delivery      │ X
INBND   │ Inbound Delivery       │ X
STO     │ Stock Transfer Order   │ X
SORD    │ Sales Order            │ ' '
```

---

### 3.3 ZTMPC_VEHICLE — Cadastro de veículos

**Finalidade:** Repositório dos veículos disponíveis para planejamento.

**Tipo de tabela:** Tabela de aplicação (tipo A)

**Chave primária:** MANDT + VEHICLE_ID

```
┌──────────────────┬──────────────────────┬──────────────────────────────┐
│ Campo            │ Tipo/Domínio         │ Descrição                    │
├──────────────────┼──────────────────────┼──────────────────────────────┤
│ MANDT      (KEY) │ MANDT                │ Mandante                     │
│ VEHICLE_ID (KEY) │ ZDE_TMPC_VEHICLE_ID  │ ID único do veículo          │
│ PLATE            │ ZDE_TMPC_PLATE       │ Placa (ex: ABC-1234)         │
│ VEHICLE_TYPE     │ CHAR 4               │ Tipo veículo (ref. tabela Z) │
│ CAPACITY_WEIGHT  │ ZDE_TMPC_CAPACITY_W  │ Capacidade peso kg           │
│ CAPACITY_VOLUME  │ ZDE_TMPC_CAPACITY_V  │ Capacidade volume m³         │
│ CARRIER_ID       │ BU_PARTNER           │ ID Business Partner carrier  │
│ CARRIER_NAME     │ CHAR 80              │ Nome transportadora          │
│ OBSERVATIONS     │ CHAR 255             │ Observações                  │
│ STATUS           │ ZDO_TMPC_VH_STATUS   │ A=Ativo / I=Inativo          │
│ CREATED_BY       │ UNAME                │ Usuário criador              │
│ CREATED_AT       │ TIMESTAMP            │ Data/hora criação            │
│ CHANGED_BY       │ UNAME                │ Usuário que alterou          │
│ CHANGED_AT       │ TIMESTAMP            │ Data/hora alteração          │
└──────────────────┴──────────────────────┴──────────────────────────────┘
```

**Índices secundários:**

```
Índice ZTMPC_VEHICLE~001: MANDT + STATUS (busca de veículos ativos)
Índice ZTMPC_VEHICLE~002: MANDT + PLATE  (busca por placa)
Índice ZTMPC_VEHICLE~003: MANDT + CARRIER_ID (busca por transportadora)
```

---

### 3.4 ZTMPC_DRIVER — Cadastro de motoristas

**Finalidade:** Repositório dos motoristas disponíveis.

**Tipo de tabela:** Tabela de aplicação (tipo A)

**Chave primária:** MANDT + DRIVER_ID

```
┌──────────────────┬──────────────────────┬──────────────────────────────┐
│ Campo            │ Tipo/Domínio         │ Descrição                    │
├──────────────────┼──────────────────────┼──────────────────────────────┤
│ MANDT      (KEY) │ MANDT                │ Mandante                     │
│ DRIVER_ID  (KEY) │ ZDE_TMPC_DRIVER_ID   │ ID único do motorista        │
│ FULL_NAME        │ CHAR 80              │ Nome completo                │
│ DOCUMENT         │ CHAR 14              │ CPF (formato: XXX.XXX.XXX-XX)│
│ PHONE            │ CHAR 20              │ Telefone com DDD             │
│ CNH              │ CHAR 11              │ Número da CNH                │
│ CNH_CATEGORY     │ CHAR 2               │ Categoria CNH (A,B,C,D,E)   │
│ CNH_EXPIRY       │ DATS                 │ Validade da CNH              │
│ CARRIER_ID       │ BU_PARTNER           │ ID Business Partner carrier  │
│ CARRIER_NAME     │ CHAR 80              │ Nome transportadora          │
│ STATUS           │ ZDO_TMPC_VH_STATUS   │ A=Ativo / I=Inativo          │
│ CREATED_BY       │ UNAME                │ Usuário criador              │
│ CREATED_AT       │ TIMESTAMP            │ Data/hora criação            │
│ CHANGED_BY       │ UNAME                │ Usuário que alterou          │
│ CHANGED_AT       │ TIMESTAMP            │ Data/hora alteração          │
└──────────────────┴──────────────────────┴──────────────────────────────┘
```

**Índices secundários:**

```
Índice ZTMPC_DRIVER~001: MANDT + STATUS
Índice ZTMPC_DRIVER~002: MANDT + CARRIER_ID
Índice ZTMPC_DRIVER~003: MANDT + DOCUMENT (unicidade CPF — verificar em código)
```

---

### 3.5 ZTM_PLAN_HDR — Cabeçalho do planejamento

**Finalidade:** Registro principal de cada execução do botão PLANEJAR. Uma linha por FO criada pelo cockpit.

**Tipo de tabela:** Tabela de aplicação (tipo A)

**Chave primária:** MANDT + PLAN_ID

```
┌────────────────────────┬─────────────────────┬─────────────────────────┐
│ Campo                  │ Tipo/Domínio        │ Descrição               │
├────────────────────────┼─────────────────────┼─────────────────────────┤
│ MANDT           (KEY)  │ MANDT               │ Mandante                │
│ PLAN_ID         (KEY)  │ ZDE_TMPC_PLAN_ID    │ ID único do planejamento│
│ TOR_ID                 │ CHAR 35             │ ID interno TOR no TM    │
│ FO_NUMBER              │ CHAR 35             │ Número externo FO       │
│ VEHICLE_ID             │ ZDE_TMPC_VEHICLE_ID │ Veículo utilizado       │
│ PLATE                  │ ZDE_TMPC_PLATE      │ Placa do veículo        │
│ DRIVER_ID              │ ZDE_TMPC_DRIVER_ID  │ Motorista               │
│ DRIVER_NAME            │ CHAR 80             │ Nome do motorista       │
│ CARRIER_ID             │ BU_PARTNER          │ Transportadora          │
│ CARRIER_NAME           │ CHAR 80             │ Nome transportadora     │
│ SOURCE_LOCATION        │ CHAR 35             │ Local de origem         │
│ DESTINATION_LOCATION   │ CHAR 35             │ Local de destino        │
│ TOTAL_WEIGHT           │ QUAN                │ Peso total (kg)         │
│ TOTAL_VOLUME           │ QUAN                │ Volume total (m³)       │
│ TOTAL_FREIGHT_COST     │ CURR                │ Custo total do frete    │
│ CURRENCY               │ WAERS               │ Moeda do custo          │
│ FO_STATUS              │ CHAR 4              │ Status FO no SAP TM     │
│ STATUS                 │ ZDO_TMPC_STATUS     │ Status do planejamento Z│
│ CREATED_BY             │ UNAME               │ Usuário criador         │
│ CREATED_AT             │ TIMESTAMP           │ Data/hora criação       │
│ CHANGED_BY             │ UNAME               │ Usuário que alterou     │
│ CHANGED_AT             │ TIMESTAMP           │ Data/hora alteração     │
└────────────────────────┴─────────────────────┴─────────────────────────┘
```

**Índices secundários:**

```
ZTM_PLAN_HDR~001: MANDT + FO_NUMBER       (busca por FO)
ZTM_PLAN_HDR~002: MANDT + STATUS          (filtro por status Z)
ZTM_PLAN_HDR~003: MANDT + CREATED_BY      (busca por usuário)
ZTM_PLAN_HDR~004: MANDT + VEHICLE_ID      (busca por veículo)
ZTM_PLAN_HDR~005: MANDT + DRIVER_ID       (busca por motorista)
ZTM_PLAN_HDR~006: MANDT + CARRIER_ID      (busca por transportadora)
ZTM_PLAN_HDR~007: MANDT + CREATED_AT      (busca por data — mais usado)
```

**Geração do PLAN_ID:**
```abap
" Formato: TMPC + YYYYMMDDHHMMSS + 8 dígitos numéricos sequenciais
" Exemplo: TMPC20260522143022000000001
DATA lv_timestamp TYPE TIMESTAMP.
GET TIME STAMP FIELD lv_timestamp.
lv_plan_id = 'TMPC' && lv_timestamp && lv_seq.
```

---

### 3.6 ZTM_PLAN_ITEM — Itens do planejamento

**Finalidade:** Detalhe de cada documento/FU incluída em um planejamento.

**Tipo de tabela:** Tabela de aplicação (tipo A)

**Chave primária:** MANDT + PLAN_ID + ITEM_NUM

```
┌────────────────────────┬─────────────────────┬─────────────────────────┐
│ Campo                  │ Tipo/Domínio        │ Descrição               │
├────────────────────────┼─────────────────────┼─────────────────────────┤
│ MANDT           (KEY)  │ MANDT               │ Mandante                │
│ PLAN_ID         (KEY)  │ ZDE_TMPC_PLAN_ID    │ ID do planejamento pai  │
│ ITEM_NUM        (KEY)  │ NUMC 6              │ Número do item          │
│ DELIVERY               │ CHAR 10             │ Número da remessa       │
│ SALES_ORDER            │ CHAR 10             │ Número da ordem de venda│
│ NF_NUMBER              │ ZDE_TMPC_NF_NUMBER  │ Número da nota fiscal   │
│ NF_SERIES              │ ZDE_TMPC_NF_SERIES  │ Série da nota fiscal    │
│ FU_NUMBER              │ CHAR 35             │ Número da Freight Unit  │
│ MATERIAL               │ MATNR               │ Número do material      │
│ MATERIAL_DESC          │ CHAR 40             │ Descrição do material   │
│ QUANTITY               │ QUAN                │ Quantidade              │
│ QUANTITY_UNIT          │ MEINS               │ Unidade de medida       │
│ WEIGHT                 │ QUAN                │ Peso (kg)               │
│ VOLUME                 │ QUAN                │ Volume (m³)             │
│ CUSTOMER               │ CHAR 10             │ Cliente (sold-to)       │
│ CUSTOMER_NAME          │ CHAR 80             │ Nome do cliente         │
│ SOURCE_LOCATION        │ CHAR 35             │ Origem                  │
│ DESTINATION_LOCATION   │ CHAR 35             │ Destino                 │
│ DELIVERY_STATUS        │ CHAR 2              │ Status da remessa SD    │
│ STATUS                 │ ZDO_TMPC_STATUS     │ Status do item Z        │
└────────────────────────┴─────────────────────┴─────────────────────────┘
```

**Índices secundários:**

```
ZTM_PLAN_ITEM~001: MANDT + PLAN_ID             (join com HDR — obrigatório)
ZTM_PLAN_ITEM~002: MANDT + DELIVERY            (busca por remessa)
ZTM_PLAN_ITEM~003: MANDT + FU_NUMBER           (busca por FU)
ZTM_PLAN_ITEM~004: MANDT + NF_NUMBER + NF_SERIES (busca por NF)
ZTM_PLAN_ITEM~005: MANDT + SALES_ORDER         (busca por ordem)
```

---

### 3.7 ZTM_PLAN_LOG — Log de auditoria

**Finalidade:** Registro detalhado de cada etapa executada durante o planejamento.

**Tipo de tabela:** Tabela de aplicação (tipo A)

**Chave primária:** MANDT + PLAN_ID + LOG_NUM

```
┌────────────────────────┬─────────────────────┬─────────────────────────┐
│ Campo                  │ Tipo/Domínio        │ Descrição               │
├────────────────────────┼─────────────────────┼─────────────────────────┤
│ MANDT           (KEY)  │ MANDT               │ Mandante                │
│ PLAN_ID         (KEY)  │ ZDE_TMPC_PLAN_ID    │ ID do planejamento      │
│ LOG_NUM         (KEY)  │ NUMC 6              │ Número sequencial do log│
│ STEP                   │ ZDE_TMPC_PLAN_STEP  │ Identificador da etapa  │
│ STEP_DESC              │ CHAR 100            │ Descrição legível       │
│ STATUS                 │ ZDO_TMPC_LOG_STATUS │ S/W/E/I                 │
│ MESSAGE                │ ZDE_TMPC_LOG_MSG    │ Mensagem descritiva     │
│ TECH_MESSAGE           │ CHAR 512            │ Mensagem técnica (debug)│
│ CREATED_BY             │ UNAME               │ Usuário                 │
│ CREATED_AT             │ TIMESTAMP           │ Data/hora               │
└────────────────────────┴─────────────────────┴─────────────────────────┘
```

**Etapas padrão (STEP):**

```
STEP                  │ STEP_DESC
──────────────────────┼────────────────────────────────────────
DOC_SELECTED          │ Documentos selecionados pelo usuário
FU_SEARCH             │ Busca de Freight Units
FU_VALIDATE_EXISTS    │ Validação: FU existe
FU_VALIDATE_PLANNED   │ Validação: FU já planejada
CAPACITY_CHECK        │ Verificação de capacidade do veículo
FO_CREATE             │ Criação da Freight Order
FU_ASSIGN             │ Atribuição de FUs à FO
RESOURCE_SAVE         │ Gravação de veículo e motorista
HDR_SAVE              │ Gravação do cabeçalho Z
ITEM_SAVE             │ Gravação dos itens Z
LOG_SAVE              │ Finalização do log
ERROR                 │ Erro não tratado
```

**Índices secundários:**

```
ZTM_PLAN_LOG~001: MANDT + PLAN_ID            (join com HDR)
ZTM_PLAN_LOG~002: MANDT + PLAN_ID + STATUS   (busca por erros)
```

---

## 4. Estrutura de numeração do PLAN_ID

**Tabela de numeração:** ZTMPC_NUMRANGE

```
┌──────────────┬──────────┬─────────────────────────┐
│ Campo        │ Tipo     │ Descrição               │
├──────────────┼──────────┼─────────────────────────┤
│ MANDT  (KEY) │ MANDT    │ Mandante                │
│ OBJECT (KEY) │ CHAR 10  │ Objeto de numeração     │
│ CURRENT_NUM  │ NUMC 10  │ Número atual            │
└──────────────┴──────────┴─────────────────────────┘
```

**Alternativa recomendada:** Usar objeto de numeração SAP padrão via `NUMBER_GET_NEXT` com objeto `ZTMPC_PL`.

---

## 5. Diagrama de relacionamento entre tabelas

```
ZTMPC_CONFIG         ZTMPC_DOCTYPE
(1 registro por      (N registros por
 parâmetro)           tipo de doc)

ZTMPC_VEHICLE ─────────────────────────────┐
(cadastro master)                           │
                                            │ Vehicle_ID
ZTMPC_DRIVER  ─────────────────────────────┤
(cadastro master)                           │
                                            │ Driver_ID
                                            ▼
ZTM_PLAN_HDR ←─────────── chave PLAN_ID ──────────────┐
(1 por FO criada)                                      │
      │                                                │
      │ 1:N via PLAN_ID                               │ 1:N
      ▼                                                ▼
ZTM_PLAN_ITEM                               ZTM_PLAN_LOG
(N itens por FO)                            (N logs por FO)

      │ FU_NUMBER (referência)
      ▼
/SCMTMS/D_TU          (tabela SAP TM — somente leitura)
      │
      │ TOR_ID (referência)
      ▼
/SCMTMS/D_TOR         (tabela SAP TM — somente leitura/criação via BOPF)
```

---

## 6. Script de criação — Código ABAP para DDL comentado

Os objetos DDIC são criados via **SE11 (Dictionary)** no SAP, não via script SQL. Abaixo está a representação técnica para guiar a criação:

### 6.1 ZTM_PLAN_HDR

```
Tabela:           ZTM_PLAN_HDR
Categoria:        TRANSP (tabela transparente)
Classe entrega:   A (dados de aplicação)
Manutenção:       Permitida com restrições
Log de alterações: Sim (CLOG = X)

Enhance Category: #NOT_EXTENSIBLE (usar include CI_ZTM_PLAN_HDR para extensões)
```

### 6.2 Include de extensão (Customer Include)

Cada tabela transacional deve ter um include vazio para extensão do cliente:

```
ZTM_PLAN_HDR   → Include: CI_ZTM_PLAN_HDR
ZTM_PLAN_ITEM  → Include: CI_ZTM_PLAN_ITEM
ZTM_PLAN_LOG   → Include: CI_ZTM_PLAN_LOG
ZTMPC_VEHICLE  → Include: CI_ZTMPC_VEHICLE
ZTMPC_DRIVER   → Include: CI_ZTMPC_DRIVER
```

**Por que Customer Include?**
Permite que o cliente adicione campos customizados sem modificar a tabela base, preservando a possibilidade de upgrade.

---

## 7. Tabela auxiliar — ZTMPC_VEHICLE_TYPE

**Finalidade:** Tipos de veículo disponíveis para seleção no cadastro.

```
┌──────────────────┬────────────┬────────────────────────────────┐
│ Campo            │ Tipo       │ Descrição                      │
├──────────────────┼────────────┼────────────────────────────────┤
│ MANDT      (KEY) │ MANDT      │ Mandante                       │
│ VEHICLE_TYPE(KEY)│ CHAR 4     │ Código do tipo                 │
│ DESCRIPTION      │ CHAR 50    │ Descrição                      │
│ MAX_WEIGHT       │ QUAN       │ Peso máximo padrão do tipo     │
│ MAX_VOLUME       │ QUAN       │ Volume máximo padrão do tipo   │
│ ACTIVE           │ BOOLE      │ Ativo                          │
└──────────────────┴────────────┴────────────────────────────────┘

Exemplos:
TRUCK  → Caminhão padrão     → 30.000 kg / 80 m³
VAN    → Van                 → 3.500 kg  / 12 m³
TOCO   → Caminhão toco       → 6.000 kg  / 18 m³
TRUCK3 → Carreta             → 41.000 kg / 110 m³
BITREM → Bitrem              → 57.000 kg / 160 m³
```

---

## 8. Checklist de criação no SAP

Para cada tabela, realizar na ordem:

```
[ ] 1. Criar domínios (SE11 → Domínio)
[ ] 2. Criar data elements (SE11 → Tipo de dados)
[ ] 3. Criar tabela (SE11 → Objeto banco de dados → Tabela)
[ ] 4. Criar índices secundários (SE11 → Tabela → Índices)
[ ] 5. Criar Customer Include vazio (SE11 → Estrutura)
[ ] 6. Ativar todos os objetos
[ ] 7. Verificar no SE16N (sem dados) → tabela existe no DB
[ ] 8. Incluir no pacote ZTMPC_DDIC
[ ] 9. Criar request de transporte
```
