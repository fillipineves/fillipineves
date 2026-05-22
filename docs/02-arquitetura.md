# Etapa 2 — Arquitetura Técnica SAP
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Visão geral da arquitetura

```
┌─────────────────────────────────────────────────────────────────┐
│                     SAP Fiori Launchpad                         │
│              (Browser — Chrome / Edge / Safari)                 │
└─────────────────────────┬───────────────────────────────────────┘
                          │ HTTP/HTTPS
                          │ OData V2 (JSON/XML)
┌─────────────────────────▼───────────────────────────────────────┐
│                   SAP Gateway (ICF)                             │
│              /sap/opu/odata/sap/ZTMPC_*                         │
└──────┬──────────────────┬──────────────────┬────────────────────┘
       │                  │                  │
       ▼                  ▼                  ▼
┌──────────────┐  ┌───────────────┐  ┌───────────────────────────┐
│  CDS Views   │  │ ABAP Classes  │  │   BOPF Actions            │
│  (Leitura)   │  │ (Regras neg.) │  │   (Criação FO/FU)         │
└──────┬───────┘  └───────┬───────┘  └────────────┬──────────────┘
       │                  │                        │
       ▼                  ▼                        ▼
┌─────────────────────────────────────────────────────────────────┐
│                   Tabelas Z (DDIC)                              │
│  ZTMPC_CONFIG │ ZTMPC_VEHICLE │ ZTMPC_DRIVER                   │
│  ZTM_PLAN_HDR │ ZTM_PLAN_ITEM │ ZTM_PLAN_LOG                   │
└─────────────────────────────────────────────────────────────────┘
                          │
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│              SAP TM Standard Objects                            │
│  /SCMTMS/D_TOR  (Freight Order)                                │
│  /SCMTMS/D_TU   (Freight Unit)                                 │
│  /SCMTMS/D_FMLY (Freight Order Item)                          │
└─────────────────────────────────────────────────────────────────┘
```

---

## 2. Camadas da arquitetura

### 2.1 Camada de Apresentação (Frontend)

**Tecnologia:** SAPUI5 5.x + Fiori Elements (onde aplicável)

**Componentes por módulo:**

| Módulo | Padrão Fiori | Justificativa |
|---|---|---|
| Configurações | List Report + Object Page | Tela simples de configuração, padrão Fiori Elements |
| Cadastro Veículos | List Report + Object Page | CRUD simples, gerado por Fiori Elements |
| Cadastro Motoristas | List Report + Object Page | CRUD simples, gerado por Fiori Elements |
| Planejamento | Custom SAPUI5 | Painel lateral + semáforo + botão de ação customizado |
| FOs Planejadas | List Report + Object Page | Consulta + Object Page com 4 abas |

**Por que Fiori Elements para alguns módulos?**
Fiori Elements gera automaticamente telas CRUD a partir de anotações CDS. Isso reduz código JavaScript em ~70%. Usamos Custom SAPUI5 apenas onde o Fiori Elements não consegue entregar (como o painel lateral com indicadores dinâmicos do módulo 3).

---

### 2.2 Camada de Serviços (OData)

**Protocolo:** OData V2 (compatibilidade com SAP Gateway 7.5x)

**Por que OData V2 e não V4?**
- SAP Fiori Elements para S/4HANA 2022 ainda é amplamente baseado em V2
- Gateway V2 tem maior compatibilidade com backends embedded TM
- V4 será estratégia para versão futura

**Serviços planejados:**

| Service Name | Entidades principais | Módulo |
|---|---|---|
| ZTMPC_CONFIG_SRV | ConfigSet, DocTypeSet | Módulo 1 |
| ZTMPC_MASTER_SRV | VehicleSet, DriverSet | Módulo 2 |
| ZTMPC_PLAN_SRV | DocumentSet, PlanningSet | Módulo 3 |
| ZTMPC_FO_SRV | FOSet, FOItemSet, FOCostSet, FOLogSet | Módulo 4 |

---

### 2.3 Camada de Negócio (ABAP Classes)

**Padrão:** ABAP OO com interfaces e injeção de dependências simples

**Classes principais:**

```
ZCL_TMPC_CONFIG_HANDLER      ← Leitura/gravação de configurações
ZCL_TMPC_VEHICLE_HANDLER     ← CRUD de veículos
ZCL_TMPC_DRIVER_HANDLER      ← CRUD de motoristas
ZCL_TMPC_PLAN_ORCHESTRATOR   ← Orquestrador do fluxo PLANEJAR (classe principal)
ZCL_TMPC_FU_FINDER           ← Busca Freight Units por documentos
ZCL_TMPC_FU_VALIDATOR        ← Validações de FU
ZCL_TMPC_CAPACITY_CHECKER    ← Verificação de capacidade do veículo
ZCL_TMPC_FO_CREATOR          ← Criação de FO via BOPF
ZCL_TMPC_FU_ASSIGNER         ← Atribuição de FUs à FO
ZCL_TMPC_PLAN_LOG_WRITER     ← Gravação de logs em ZTM_PLAN_LOG
ZCL_TMPC_FO_READER           ← Leitura de FOs do módulo 4
ZCL_TMPC_COST_READER         ← Leitura de custos standard da FO
```

**Por que classes separadas e não uma única classe?**
Princípio de responsabilidade única (SRP). Cada classe tem um objetivo claro. Facilita testes unitários e manutenção futura.

---

### 2.4 Camada BOPF

**O que é BOPF?**
Business Object Processing Framework é o framework SAP para manipular objetos de negócio complexos. O SAP TM usa BOPF para Freight Orders e Freight Units. Para criar/atualizar esses objetos, **obrigatoriamente** utilizamos a API do BOPF — não escrevemos direto nas tabelas.

**Business Objects utilizados:**

| BO Name | Namespace | Operação |
|---|---|---|
| /SCMTMS/TOR | /SCMTMS/ | Criar Freight Order, atualizar status, gravar carrier/resource |
| /SCMTMS/TU | /SCMTMS/ | Ler Freight Units, verificar status de planejamento |

**Actions BOPF customizadas (Z):**

```
ZTMPC_TOR_CREATE_ACTION    ← Ação customizada para criar FO com defaults do cockpit
ZTMPC_TOR_ASSIGN_FU_ACTION ← Ação para atribuir lista de FUs à FO
ZTMPC_TOR_SET_RESOURCE_ACT ← Ação para gravar veículo/motorista na FO
```

---

### 2.5 Camada de Dados (DDIC + CDS)

**Tabelas Z proprietárias:**

```
ZTMPC_CONFIG    ← Configurações do cockpit
ZTMPC_DOCTYPE   ← Tipos de documento ativos
ZTMPC_VEHICLE   ← Cadastro de veículos
ZTMPC_DRIVER    ← Cadastro de motoristas
ZTM_PLAN_HDR    ← Cabeçalho do planejamento
ZTM_PLAN_ITEM   ← Itens do planejamento
ZTM_PLAN_LOG    ← Log de auditoria
```

**Tabelas SAP TM standard lidas (somente leitura):**

```
/SCMTMS/D_TOR      ← Freight Order header
/SCMTMS/D_TORITEM  ← Freight Order items
/SCMTMS/D_TU       ← Freight Unit header
/SCMTMS/D_TUITEM   ← Freight Unit items
/SCMTMS/D_FRCHTCHR ← Freight charges (custos)
LIKP               ← Outbound Delivery header
LIPS               ← Outbound Delivery items
VBAK               ← Sales Order header
VBAP               ← Sales Order items
```

---

## 3. Fluxo técnico detalhado — Botão PLANEJAR

```
FRONTEND (SAPUI5)
│
│  POST /sap/opu/odata/sap/ZTMPC_PLAN_SRV/ExecutePlanningSet
│  Body: { documents: [...], vehicleId: "VH001", driverId: "DR001" }
│
▼
GATEWAY (OData DPC_EXT)
│  ZCL_ZTMPC_PLAN_SRV_DPC_EXT → EXECUTEPLANNING_CREATE_ENTITY
│
▼
ZCL_TMPC_PLAN_ORCHESTRATOR → EXECUTE( )
│
├─► ZCL_TMPC_FU_FINDER → FIND_FU_BY_DOCUMENTS( )
│       Lee /SCMTMS/D_TU filtrando por referência de documento
│       Retorna tabela: LT_FREIGHT_UNITS
│       Log: "X Freight Units encontradas"
│
├─► ZCL_TMPC_FU_VALIDATOR → VALIDATE( LT_FREIGHT_UNITS )
│       Verifica:
│       ① FU existe → ASSERT LT_FREIGHT_UNITS NOT EMPTY
│       ② FU já planejada → lê /SCMTMS/D_TOR BOPF status
│       Retorna: LT_ERRORS (vazia = OK)
│       Log: resultado de cada validação
│
├─► ZCL_TMPC_CAPACITY_CHECKER → CHECK( VEHICLE_ID, LT_FU_WEIGHTS )
│       Busca capacidade de ZTMPC_VEHICLE
│       Soma pesos/volumes das FUs
│       Retorna: porcentagem utilizada + semáforo
│       Log: "Capacidade: 78% peso / 65% volume"
│
├─► ZCL_TMPC_FO_CREATOR → CREATE_FO( )
│       Monta estrutura IS_TOR_DATA
│       Chama BOPF: /SCMTMS/CL_TOR_BDT_HELPER=>CREATE_TOR( )
│       Retorna: LV_FO_NUMBER
│       Log: "FO FO-0000123456 criada"
│
├─► ZCL_TMPC_FU_ASSIGNER → ASSIGN( LV_FO_NUMBER, LT_FREIGHT_UNITS )
│       Chama BOPF action /SCMTMS/TOR~ASSIGN_TU
│       Log: "X FUs atribuídas à FO"
│
├─► Grava veículo/motorista na FO (campos ZTMPC extension)
│       Chama BOPF: UPDATE com estrutura de extensão Z
│       Log: "Veículo VH001 / Motorista DR001 gravados"
│
├─► ZCL_TMPC_PLAN_LOG_WRITER → WRITE_HDR( )
│       INSERT INTO ZTM_PLAN_HDR
│
├─► ZCL_TMPC_PLAN_LOG_WRITER → WRITE_ITEMS( )
│       INSERT INTO ZTM_PLAN_ITEM (uma linha por FU)
│
└─► ZCL_TMPC_PLAN_LOG_WRITER → WRITE_LOGS( )
        INSERT INTO ZTM_PLAN_LOG (uma linha por etapa)
        COMMIT WORK
        
▼
GATEWAY retorna: { foNumber: "FO-0000123456", status: "FO_CREATED" }
│
▼
FRONTEND exibe: "Freight Order FO-0000123456 criada com sucesso."
```

---

## 4. Estratégia de performance

### 4.1 Problema de performance típico em TM

Tabelas como `/SCMTMS/D_TU` e `/SCMTMS/D_TOR` podem ter milhões de registros. Sem estratégia, as queries vão estourar timeout.

### 4.2 Medidas adotadas

| Medida | Implementação | Onde aplica |
|---|---|---|
| Filtros obrigatórios | CDS com parâmetros obrigatórios de data | Módulo 3 |
| Paginação | OData $top/$skip | Módulos 3 e 4 |
| Índices Z | Criar ZTMPC_PLAN_HDR com índices por FO_NUMBER, STATUS, CREATED_AT | Módulo 4 |
| Leitura lazy | Custos carregados apenas ao abrir Aba 3 | Módulo 4 |
| Buffer de CDS | @AbapCatalog.buffering ativo para configs | Módulo 1 |
| BOPF em lote | Atribuição de FUs em chamada única (bulk) | Módulo 3 |

### 4.3 Limites operacionais recomendados

| Operação | Limite recomendado |
|---|---|
| Documentos na tela de planejamento | 500 por página |
| FUs por planejamento (por execução) | 50 FUs |
| FOs na consulta | 200 por página |

---

## 5. Estratégia de extensibilidade

### 5.1 Pontos de extensão previstos

O cockpit expõe BAdIs próprios (Z) para que clientes possam adicionar validações sem modificar o código-base:

```
ZBADI_TMPC_CUSTOM_VALIDATION   ← Validação adicional antes de criar FO
ZBADI_TMPC_POST_FO_CREATE      ← Ação pós-criação (ex: enviar email)
ZBADI_TMPC_DOC_FILTER          ← Filtro adicional de documentos
```

**Como funciona na prática:**
O `ZCL_TMPC_PLAN_ORCHESTRATOR` chama o BAdI antes e depois de cada etapa crítica. Se o cliente não implementar o BAdI, o comportamento default é executado normalmente (fallthrough).

### 5.2 Tabela de configuração como extensão

A tabela `ZTMPC_CONFIG` foi projetada para receber novos campos sem impacto. Novos parâmetros são adicionados como linhas (chave = PARAM_NAME + valor = PARAM_VALUE), não como colunas.

---

## 6. Estratégia upgrade-safe

### 6.1 Riscos de upgrade no SAP TM

Upgrades do SAP S/4HANA podem:
- Renomear campos internos de tabelas /SCMTMS/
- Alterar APIs BOPF
- Quebrar BAdIs customizados que estendem objetos standard

### 6.2 Medidas de proteção

| Risco | Medida |
|---|---|
| Acesso direto a tabelas /SCMTMS/ | Somente via CDS Views — nunca SELECT direto |
| Chamadas BOPF hardcoded | Encapsuladas em ZCL_TMPC_FO_CREATOR com interface |
| Enhancement points em objetos core | Proibido — usar BAdIs Z próprios |
| Campos custom em FO | Usar extensão via BOPF customer include, não modificação |
| Dependência de objetos obsoletos | Checar SAP Note antes de usar API |

### 6.3 Regra de ouro

> Todo acesso a objeto standard SAP TM passa por uma classe Z intermediária. Nunca o OData chama diretamente uma API BOPF standard.

---

## 7. Autorizações

### 7.1 Objeto de autorização Z

**Nome:** ZTMPC_AUT

**Campos:**

| Campo | Descrição | Valores |
|---|---|---|
| ACTVT | Atividade | 01=Criar, 02=Editar, 03=Exibir, 06=Deletar |
| ZTMPC_MOD | Módulo | CONF, MAST, PLAN, FO |

### 7.2 Papéis sugeridos

| Role | Módulo | Atividade |
|---|---|---|
| Z_TMPC_ADMIN | CONF, MAST | 01,02,03,06 |
| Z_TMPC_PLANNER | PLAN, FO | 01,03 |
| Z_TMPC_VIEWER | FO | 03 |

### 7.3 Verificação em código

```abap
AUTHORITY-CHECK OBJECT 'ZTMPC_AUT'
  ID 'ZTMPC_MOD' FIELD 'PLAN'
  ID 'ACTVT'     FIELD '01'.
IF sy-subrc <> 0.
  RAISE EXCEPTION TYPE zcx_tmpc_authorization.
ENDIF.
```

---

## 8. Tratamento de erros

### 8.1 Hierarquia de exceções Z

```
ZCX_TMPC_BASE                  ← Exceção base do cockpit
├── ZCX_TMPC_AUTHORIZATION     ← Falta de autorização
├── ZCX_TMPC_VALIDATION        ← Falha de validação de negócio
│   ├── ZCX_TMPC_FU_NOT_FOUND  ← FU não existe para documento
│   ├── ZCX_TMPC_FU_PLANNED    ← FU já planejada
│   └── ZCX_TMPC_CAP_EXCEEDED  ← Capacidade excedida
├── ZCX_TMPC_BOPF_ERROR        ← Erro retornado pelo BOPF
└── ZCX_TMPC_TECHNICAL         ← Erro técnico inesperado
```

### 8.2 Tratamento no OData

O DPC_EXT captura todas as exceções ZCX_TMPC_BASE e converte para HTTP status codes e mensagens OData-friendly:

```
ZCX_TMPC_VALIDATION  → HTTP 400 + mensagem descritiva em pt_BR
ZCX_TMPC_BOPF_ERROR  → HTTP 500 + mensagem técnica no log
ZCX_TMPC_AUTHORIZATION → HTTP 403
```

### 8.3 Princípio de tratamento

- **Validações de negócio:** retornam mensagem amigável ao usuário, nunca dump
- **Erros técnicos:** gravados em ZTM_PLAN_LOG + log SM21 + mensagem genérica ao usuário
- **Erros BOPF:** rollback completo da transação antes de responder

---

## 9. Estrutura de pacotes ABAP

```
ZTMPC (pacote raiz)
├── ZTMPC_DDIC       ← Tabelas, estruturas, tipos de dados
├── ZTMPC_CDS        ← CDS Views
├── ZTMPC_ODATA      ← Gateway services (DPC, MPC)
├── ZTMPC_ABAP       ← Classes de negócio
├── ZTMPC_BOPF       ← BOPF actions e determinações
├── ZTMPC_BADI       ← BAdI definitions e implementations
├── ZTMPC_AUTH       ← Objetos de autorização e roles
└── ZTMPC_UI         ← BSP Application / UI5 App (se on-premise)
```

**Por que pacotes separados?**
Permite transportes granulares. Se corrigir apenas uma classe ABAP, só o pacote ZTMPC_ABAP entra no transporte — sem arrastar CDS ou UI.

---

## 10. Sequência de objetos para desenvolvimento

Seguir esta sequência obrigatória (cada item depende do anterior):

```
Fase 1 — Base de dados
  → Criar tabelas Z (DDIC)
  → Criar domínios e tipos de dados Z

Fase 2 — CDS
  → CDS das tabelas Z
  → CDS das tabelas TM standard
  → CDS de composição (joins)

Fase 3 — OData
  → Criar service definition (SEGW ou RAP)
  → Implementar DPC_EXT e MPC_EXT
  → Ativar e testar no /IWFND/TEST_SERVICE

Fase 4 — Negócio ABAP
  → Criar exceções ZCX_*
  → Criar interfaces ZIF_*
  → Criar classes ZCL_* (do mais simples ao mais complexo)

Fase 5 — BOPF
  → Criar actions Z no BO /SCMTMS/TOR
  → Implementar lógica nas classes de action

Fase 6 — Frontend
  → Criar projeto SAPUI5 no SAP Web IDE / BAS
  → Módulo 1 (mais simples — Fiori Elements)
  → Módulo 2 (CRUD — Fiori Elements)
  → Módulo 4 (consulta — Fiori Elements + custom tabs)
  → Módulo 3 (mais complexo — Custom SAPUI5)

Fase 7 — Integração e testes
  → Testes unitários ABAP (ABAP Unit)
  → Testes de integração OData
  → Testes de aceitação UI
```
