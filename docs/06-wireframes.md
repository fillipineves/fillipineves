# Etapa 6 — Wireframes Fiori
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Navegação geral do app

```
SAP Fiori Launchpad
└── TM Planning Cockpit Lite (tile)
    │
    ├── [1] Configurações           → /Config
    ├── [2] Veículos                → /Vehicles
    ├── [3] Motoristas              → /Drivers
    ├── [4] Planejamento            → /Planning       ← tela principal
    └── [5] FOs Planejadas          → /FreightOrders
            └── Detalhe FO          → /FreightOrders/{planId}
                ├── Aba: Dados Gerais
                ├── Aba: Itens/Documentos
                ├── Aba: Custos de frete
                └── Aba: Logs
```

---

## 2. Tile no Fiori Launchpad

```
┌─────────────────────────────────┐
│  🚛                             │
│                                 │
│  TM Planning Cockpit Lite       │
│  Planejamento de Transporte     │
│                                 │
│  [Grupo: Logística de Transporte]│
└─────────────────────────────────┘
```

---

## 3. Módulo 1 — Configurações

### 3.1 Layout

```
┌────────────────────────────────────────────────────────────────────────────┐
│ ← Configurações do Cockpit                                    [Salvar]     │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐  │
│  │ PARÂMETROS DE PLANEJAMENTO                                          │  │
│  ├─────────────────────────────────────────────────────────────────────┤  │
│  │  Planejamento por:    ○ Ordem de Venda  ● Remessa  ○ Freight Unit  │  │
│  │                                                                     │  │
│  │  Local de Expedição:  ○ Plant           ● Shipping Point            │  │
│  │                                                                     │  │
│  │  Local de Recebimento: ● Cliente  ○ Planta  ○ Centro Distribuição  │  │
│  │                                                                     │  │
│  │  Tipo de Busca:       ○ Data Criação  ● Data Entrega               │  │
│  │                       ○ Data Saída    ○ Data Carregamento          │  │
│  └─────────────────────────────────────────────────────────────────────┘  │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐  │
│  │ TIPOS DE DOCUMENTO ATIVOS                                           │  │
│  ├─────────────────────────────────────────────────────────────────────┤  │
│  │  [✓] Outbound Delivery    Remessa de saída                          │  │
│  │  [✓] Inbound Delivery     Remessa de entrada                        │  │
│  │  [✓] STO                  Transferência entre plantas               │  │
│  │  [ ] Sales Order          Ordem de venda                            │  │
│  └─────────────────────────────────────────────────────────────────────┘  │
│                                                                            │
│  ┌─────────────────────────────────────────────────────────────────────┐  │
│  │ LIMITES DE CAPACIDADE                                               │  │
│  ├─────────────────────────────────────────────────────────────────────┤  │
│  │  Alerta (amarelo) a partir de:   [  80  ] %                         │  │
│  │  Bloqueio a partir de:           [ 100  ] %                         │  │
│  └─────────────────────────────────────────────────────────────────────┘  │
│                                                                            │
│                                            Última alteração: FJNEVES      │
│                                            22/05/2026 14:30               │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 4. Módulo 2 — Cadastro de Veículos

### 4.1 Lista de veículos

```
┌────────────────────────────────────────────────────────────────────────────┐
│ Veículos                                               [+ Novo Veículo]   │
├────────────────────────────────────────────────────────────────────────────┤
│ Filtros Rápidos:  Placa [____________]  Transportadora [____________]       │
│                   Status [ Ativo ▼ ]                   [Buscar] [Limpar]   │
├──────────┬───────────┬────────────┬──────────────┬───────────┬──────────┤  │
│ ID       │ Placa     │ Tipo       │ Cap. Peso kg │ Cap. Vol  │ Status   │  │
├──────────┼───────────┼────────────┼──────────────┼───────────┼──────────┤  │
│ VH001    │ ABC-1234  │ Carreta    │ 41.000 kg    │ 110 m³    │ 🟢 Ativo │  │
│ VH002    │ DEF-5678  │ Toco       │  6.000 kg    │  18 m³    │ 🟢 Ativo │  │
│ VH003    │ GHI-9012  │ Van        │  3.500 kg    │  12 m³    │ 🔴 Inativo│ │
└──────────┴───────────┴────────────┴──────────────┴───────────┴──────────┘  │
│ 3 registros encontrados                                   [< 1 >]          │
└────────────────────────────────────────────────────────────────────────────┘
```

### 4.2 Formulário de novo veículo (Dialog/Object Page)

```
┌──────────────────────────────────────────────────────────┐
│ Novo Veículo                               [✓ Salvar] [✗]│
├──────────────────────────────────────────────────────────┤
│                                                          │
│  ID Veículo:      [AUTO-GERADO]    *                    │
│  Placa:           [___________]    *                    │
│  Tipo Veículo:    [  Carreta ▼ ]   *                    │
│                                                          │
│  ─── Capacidades ───────────────────────────────────    │
│  Cap. Peso (kg):  [__________]    *                    │
│  Cap. Volume (m³):[__________]    *                    │
│                                                          │
│  ─── Transportadora ────────────────────────────────    │
│  Transportadora:  [____________________] 🔍            │
│                                                          │
│  ─── Observações ───────────────────────────────────    │
│  Observação:      [________________________________]   │
│                                                          │
│  Status:          ● Ativo  ○ Inativo                   │
│                                                          │
│  * Campo obrigatório                                    │
└──────────────────────────────────────────────────────────┘
```

---

## 5. Módulo 3 — Planejamento (Tela Principal)

Esta é a tela mais complexa do app. Layout de duas colunas.

```
┌────────────────────────────────────────────────────────────────────────────────────┐
│ Planejamento de Transporte                                                         │
├────────────────────────────────────────────────────────────────────────────────────┤
│                                                                                    │
│  ┌── FILTROS ──────────────────────────────────────────────────────────────────┐   │
│  │ Tipo Doc: [Remessa ▼]  Expedição: [0001 🔍]  Recebimento: [___________🔍]  │   │
│  │ Data de: [22/05/26]  até: [29/05/26]  Transportadora: [_______🔍]          │   │
│  │ Cliente: [____________🔍]                        [🔍 Pesquisar] [↺ Limpar]  │   │
│  └─────────────────────────────────────────────────────────────────────────────┘   │
│                                                                                    │
│  ┌── DOCUMENTOS (48 encontrados) ──────────────────────────────────┐ ┌─────────┐  │
│  │ [☐] Documento   Cliente        Orig.  Dest.  Peso    Vol.  FU   │ │ VEÍCULO │  │
│  ├────┼─────────────┼──────────────┼──────┼──────┼───────┼────┼───┤ ├─────────┤  │
│  │[☑] │80000001234  │Empresa ABC   │0001  │RJ    │1.500kg│4m³ │✓  │ │Placa:   │  │
│  │[☑] │80000001235  │Empresa ABC   │0001  │RJ    │2.200kg│6m³ │✓  │ │[ABC-1234│  │
│  │[☐] │80000001236  │Empresa XYZ   │0001  │SP    │  800kg│2m³ │✓  │ │       🔍│  │
│  │[☑] │80000001237  │Empresa DEF   │0001  │RJ    │1.200kg│3m³ │⚠️ │ │         │  │
│  │[☐] │80000001238  │Empresa GHI   │0001  │MG    │3.400kg│9m³ │✓  │ │Tipo:    │  │
│  │    │             │              │      │      │       │    │   │ │ Carreta │  │
│  │    │             │              │      │      │       │    │   │ │         │  │
│  │ 3 selecionados                  │      │      │       │    │   │ │Cap. Peso│  │
│  │                  [< 1 2 3 ... >]│      │      │       │    │   │ │41.000 kg│  │
│  └────────────────────────────────────────────────────────────────┘ │         │  │
│                                                                      │Cap. Vol.│  │
│  Legenda:  ✓ FU disponível  ⚠️ FU já planejada                      │ 110 m³  │  │
│                                                                      ├─────────┤  │
│                                                                      │MOTORISTA│  │
│                                                                      ├─────────┤  │
│                                                                      │Driver:  │  │
│                                                                      │[DR001 🔍│  │
│                                                                      │         │  │
│                                                                      │Nome:    │  │
│                                                                      │João S.  │  │
│                                                                      │         │  │
│                                                                      │Doc:     │  │
│                                                                      │123.456  │  │
│                                                                      ├─────────┤  │
│                                                                      │CAPACID. │  │
│                                                                      ├─────────┤  │
│                                                                      │Peso:    │  │
│                                                                      │4.900 kg │  │
│                                                                      │████░░░░ │  │
│                                                                      │  12% 🟢 │  │
│                                                                      │         │  │
│                                                                      │Volume:  │  │
│                                                                      │  13 m³  │  │
│                                                                      │████░░░░ │  │
│                                                                      │  12% 🟢 │  │
│                                                                      │         │  │
│                                                                      │[PLANEJAR│  │
│                                                                      │   ►    ]│  │
│                                                                      └─────────┘  │
└────────────────────────────────────────────────────────────────────────────────────┘
```

### 5.1 Semáforo de capacidade — Estados visuais

```
Estado VERDE (< 80%):
┌─────────────────┐
│  Peso total:    │
│  4.900 kg       │
│  ████████░░░░░░ │  ← barra verde
│  12% utilizado  │
│  🟢              │
└─────────────────┘

Estado AMARELO (80–95%):
┌─────────────────┐
│  Peso total:    │
│  34.000 kg      │
│  ████████████░░ │  ← barra amarela
│  83% utilizado  │
│  🟡              │
└─────────────────┘

Estado VERMELHO (> 95%):
┌─────────────────┐
│  Peso total:    │
│  39.500 kg      │
│  ████████████████│  ← barra vermelha
│  96% utilizado  │
│  🔴              │
└─────────────────┘
```

### 5.2 Dialog de progresso — Executando PLANEJAR

```
┌──────────────────────────────────────────────┐
│  Criando Freight Order...                    │
│                                              │
│  ✅ Freight Units localizadas (3 FUs)        │
│  ✅ Validação de duplicidade concluída       │
│  ✅ Capacidade verificada: 12% utilizado     │
│  ⏳ Criando Freight Order no SAP TM...       │
│     ○──────────────────────────              │
│                                              │
│  Por favor, aguarde.                         │
└──────────────────────────────────────────────┘
```

### 5.3 Mensagem de sucesso

```
┌──────────────────────────────────────────────────────┐
│  ✅ Planejamento concluído com sucesso!               │
│                                                      │
│  Freight Order criada: FO-0000123456                 │
│  Freight Units atribuídas: 3                         │
│  Veículo: ABC-1234   Motorista: João Silva           │
│                                                      │
│           [Ver FO]        [Novo Planejamento]        │
└──────────────────────────────────────────────────────┘
```

### 5.4 Mensagem de erro

```
┌──────────────────────────────────────────────────────┐
│  ⚠️ Atenção: Planejamento não concluído               │
│                                                      │
│  Os documentos abaixo não puderam ser planejados:    │
│                                                      │
│  • 80000001237 — FU já planejada na FO-0000099 ⚠️    │
│                                                      │
│  Desmarque os documentos com erro e tente novamente. │
│                                                      │
│           [OK — Entendido]                           │
└──────────────────────────────────────────────────────┘
```

---

## 6. Módulo 4 — FOs Planejadas

### 6.1 Lista de FOs

```
┌────────────────────────────────────────────────────────────────────────────┐
│ Freight Orders Planejadas                                                  │
├────────────────────────────────────────────────────────────────────────────┤
│ Filtros:                                                                   │
│ FO: [___________]  Data: [01/05/26] - [31/05/26]  Status FO: [____▼]      │
│ Transportadora: [_________🔍]  Placa: [_______]  Motorista: [__________]  │
│ Cliente: [_______🔍]  Remessa: [________]  NF: [_________]                │
│ Status Planej: [____▼]                           [🔍 Buscar] [↺ Limpar]   │
├────────────────────────────────────────────────────────────────────────────┤
│ FO Number    │Transportadora│Placa    │Motorista  │Orig.│Dest.│Peso  │Cost.│
├──────────────┼──────────────┼─────────┼───────────┼─────┼─────┼──────┼─────┤
│ FO-0000123456│ Fast Cargo   │ABC-1234 │João Silva │0001 │RJ   │4.9T  │R$580│
│ FO-0000123455│ Rápido Trans │DEF-5678 │Maria Souza│0001 │SP   │5.8T  │R$620│
│ FO-0000123454│ Fast Cargo   │ABC-1234 │João Silva │0001 │MG   │3.2T  │R$420│
└──────────────┴──────────────┴─────────┴───────────┴─────┴─────┴──────┴─────┘
│ 3 FOs encontradas                                    [< 1 >] [Exportar CSV]│
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 7. Módulo 4 — Object Page da FO

### 7.1 Cabeçalho da Object Page

```
┌────────────────────────────────────────────────────────────────────────────┐
│ ← Freight Orders Planejadas                                                │
├────────────────────────────────────────────────────────────────────────────┤
│                                                                            │
│  FO-0000123456              Status: 🟢 FU_ASSIGNED                        │
│  Fast Cargo Transportes     ABC-1234 | João Silva                          │
│  Origem: Centro 0001 → Destino: Cliente CUST001 (Rio de Janeiro)           │
│                                                                            │
│  Peso: 4.900 kg | Volume: 13 m³ | Custo: R$ 580,00                        │
│                                                                            │
├────────────────────────────────────────────────────────────────────────────┤
│  [Dados Gerais] [Itens/Documentos] [Custos de Frete] [Logs do Planejamento]│
└────────────────────────────────────────────────────────────────────────────┘
```

### 7.2 Aba 1 — Dados Gerais

```
┌────────────────────────────────────────────────────────────────────────────┐
│ DADOS DA FREIGHT ORDER                                                     │
├────────────────────────────────────────────────────────────────────────────┤
│  FO Number:          FO-0000123456          TOR ID: TOR-999888777          │
│  Tipo FO:            FRTORD                 Status FO:  Confirmado         │
│  Data Criação:       22/05/2026 14:35       Criado por: FJNEVES            │
│                                                                            │
├────────────────────────────────────────────────────────────────────────────┤
│ TRANSPORTE                                                                 │
├────────────────────────────────────────────────────────────────────────────┤
│  Transportadora:     Fast Cargo Transportes (1000234)                      │
│  Placa:              ABC-1234                                              │
│  Motorista:          João Silva (DR001)                                    │
│                                                                            │
├────────────────────────────────────────────────────────────────────────────┤
│ ROTA                                                                       │
├────────────────────────────────────────────────────────────────────────────┤
│  Origem:             Centro 0001 - São Paulo                               │
│  Destino:            CUST001 - Rio de Janeiro                              │
│                                                                            │
├────────────────────────────────────────────────────────────────────────────┤
│ TOTAIS                                                                     │
├────────────────────────────────────────────────────────────────────────────┤
│  Peso total:         4.900 kg               Volume total:  13 m³          │
│  Qtde. FUs:          3                      Qtde. remessas: 3             │
│  Qtde. NFs:          5                      Custo total:   R$ 580,00      │
└────────────────────────────────────────────────────────────────────────────┘
```

### 7.3 Aba 2 — Itens/Documentos

```
┌────────────────────────────────────────────────────────────────────────────┐
│ DOCUMENTOS DA FREIGHT ORDER (3 remessas)                                   │
├──────────────┬──────────────┬─────────┬────────┬──────┬────────┬──────────┤
│ Freight Unit │ Remessa      │ Ord. V. │ NF     │ Peso │ Volume │ Status   │
├──────────────┼──────────────┼─────────┼────────┼──────┼────────┼──────────┤
│ FU-00001     │ 80000001234  │ 1234567 │ 001234 │1.5T  │  4 m³  │ ✅ Entregue│
│ FU-00002     │ 80000001235  │ 1234568 │ 001235 │2.2T  │  6 m³  │ ⏳ Trânsito│
│              │              │         │ 001236 │      │        │           │
│ FU-00003     │ 80000001237  │ 1234570 │ 001238 │1.2T  │  3 m³  │ ⏳ Trânsito│
└──────────────┴──────────────┴─────────┴────────┴──────┴────────┴──────────┘
```

### 7.4 Aba 3 — Custos de Frete

```
┌────────────────────────────────────────────────────────────────────────────┐
│ CUSTOS DE FRETE (dados da FO standard — sem persistência Z)                │
├─────────────────────┬──────────────────────┬────────────┬──────────────────┤
│ Tipo Encargo        │ Descrição            │ Valor      │ Base Cálculo     │
├─────────────────────┼──────────────────────┼────────────┼──────────────────┤
│ FRETE               │ Frete base           │ R$ 450,00  │ Por peso/km      │
│ PEDAGIO             │ Pedágio              │ R$  45,00  │ Por rota         │
│ GRIS                │ Ger. de Risco        │ R$  52,00  │ % sobre NF value │
│ ADVALOREM           │ Ad Valorem (seguro)  │ R$  33,00  │ % sobre NF value │
├─────────────────────┼──────────────────────┼────────────┼──────────────────┤
│ TOTAL               │                      │ R$ 580,00  │                  │
└─────────────────────┴──────────────────────┴────────────┴──────────────────┘
│ Status cálculo: Calculado     Data: 22/05/2026 14:36    Transportadora: Fast Cargo │
└────────────────────────────────────────────────────────────────────────────┘
```

### 7.5 Aba 4 — Logs do Planejamento

```
┌────────────────────────────────────────────────────────────────────────────┐
│ HISTÓRICO DE PLANEJAMENTO                                                  │
├─────┬────────────────────────┬───────┬────────────────────────────┬────────┤
│ #   │ Etapa                  │ Status│ Mensagem                   │ Data   │
├─────┼────────────────────────┼───────┼────────────────────────────┼────────┤
│  1  │ Documentos selecionados│ ℹ️    │ 3 documentos selecionados  │14:35:01│
│  2  │ Busca Freight Units    │ ✅    │ 3 FUs encontradas          │14:35:01│
│  3  │ Validação FU planejada │ ✅    │ Nenhuma FU duplicada       │14:35:02│
│  4  │ Verificação capacidade │ ✅    │ Peso: 12% / Volume: 12%    │14:35:02│
│  5  │ Criação Freight Order  │ ✅    │ FO FO-0000123456 criada    │14:35:03│
│  6  │ Atribuição FUs         │ ✅    │ 3 FUs atribuídas à FO      │14:35:04│
│  7  │ Gravação veículo/motor │ ✅    │ ABC-1234 / João Silva gravados│14:35:04│
│  8  │ Gravação tabelas Z     │ ✅    │ ZTM_PLAN_HDR + ITEM gravados│14:35:04│
│  9  │ Cálculo de frete       │ ✅    │ Custos calculados: R$580,00│14:35:05│
└─────┴────────────────────────┴───────┴────────────────────────────┴────────┘
│ PLAN_ID: TMPC20260522143500000000001    Usuário: FJNEVES                   │
└────────────────────────────────────────────────────────────────────────────┘
```

---

## 8. Estados do semáforo — Componente SAPUI5

```
Mapeamento de status → ObjectStatus SAPUI5:

ZDO_TMPC_STATUS    Cor SAPUI5          Ícone
────────────────────────────────────────────────
DRAFT              None (cinza)        sap-icon://edit
VALIDATED          Information (azul)  sap-icon://accept
FO_CREATED         Success (verde)     sap-icon://create
FU_ASSIGNED        Success (verde)     sap-icon://complete
ERROR              Error (vermelho)    sap-icon://error
CANCELLED          Warning (amarelo)   sap-icon://cancel

Semáforo capacidade:
< 80%              Success             sap-icon://status-positive
80-95%             Warning             sap-icon://status-critical
> 95%              Error               sap-icon://status-negative
```

---

## 9. Responsive layout

```
Desktop (>= 1280px):
┌─────────────────────────┬──────────────┐
│  Tabela documentos (75%)│ Painel (25%) │
└─────────────────────────┴──────────────┘

Tablet (768px - 1279px):
┌────────────────────────────────────────┐
│  Tabela documentos (100%)              │
└────────────────────────────────────────┘
┌────────────────────────────────────────┐
│  Painel veículo/motorista (100%)       │
└────────────────────────────────────────┘

Mobile (< 768px):
Não suportado nesta versão.
Exibir banner: "Use um desktop ou tablet."
```

---

## 10. Guia de componentes SAPUI5 por área

| Área | Componente SAPUI5 |
|---|---|
| Filtros | sap.ui.comp.smartfilterbar.SmartFilterBar |
| Tabela principal | sap.ui.table.Table (com seleção múltipla) |
| Painel lateral | sap.m.Panel |
| Campo placa/motorista | sap.m.Input com ValueHelpDialog |
| Semáforo | sap.m.ObjectStatus + sap.m.ProgressIndicator |
| Botão PLANEJAR | sap.m.Button (type: Emphasized) |
| Dialog progresso | sap.m.Dialog + sap.m.BusyIndicator |
| Mensagem sucesso | sap.m.MessageBox.success |
| Mensagem erro | sap.m.MessageBox.warning |
| Object Page | sap.f.DynamicPage + sap.m.IconTabBar |
| Aba itens | sap.ui.table.Table |
| Aba custos | sap.m.Table |
| Aba logs | sap.m.Table com ObjectStatus por linha |
| Status colorido | sap.m.ObjectStatus (state: Success/Warning/Error) |
