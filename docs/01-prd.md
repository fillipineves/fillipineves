# Etapa 1 — PRD Completo
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22  
**Autor:** Arquitetura SAP TM  
**Status:** Aprovado para desenvolvimento

---

## 1. Visão do produto

### 1.1 Problema que resolve

Empresas com SAP TM Basic License não possuem acesso ao Planning Cockpit nativo do SAP TM Premium. O planejador precisa:

- Abrir a VT01 para criar remessas
- Abrir o /SCMTMS/MON_FU para visualizar Freight Units
- Abrir o /SCMTMS/FRTORD_MONO para criar Freight Orders manualmente
- Consultar tabelas separadas para ver capacidade de veículos
- Anotar motoristas em planilhas externas

Isso gera retrabalho, erros operacionais e baixa produtividade.

### 1.2 Solução proposta

Um único aplicativo SAP Fiori que centraliza:

1. Seleção de documentos (remessas, ordens)
2. Visualização de Freight Units vinculadas
3. Atribuição de veículo e motorista
4. Criação automática da Freight Order
5. Consulta e rastreamento do que foi planejado

### 1.3 Declaração de valor

> "Com o TM Planning Cockpit Lite, o planejador executa em 3 cliques o que hoje leva 15 minutos em 5 transações diferentes."

---

## 2. Stakeholders

| Papel | Responsabilidade |
|---|---|
| Analista de transporte | Usuário principal — executa o planejamento diário |
| Planejador logístico | Configura parâmetros e monitora execução |
| Coordenador de logística | Acompanha FOs e custos |
| Torre de controle | Monitora status em tempo real |
| Administrador SAP | Configura autorizações e parâmetros |

---

## 3. Escopo do produto

### 3.1 Dentro do escopo

- Módulo 1: Configurações administrativas
- Módulo 2: Cadastro de veículos e motoristas
- Módulo 3: Planejamento (seleção → validação → criação FO)
- Módulo 4: Consulta de FOs planejadas com detalhe completo
- Integração com objetos standard SAP TM (Freight Unit, Freight Order)
- Busca de custos diretamente da FO standard (sem tabela Z)
- Log de auditoria completo de cada ação

### 3.2 Fora do escopo (versão 1.0)

- Otimização automática de rotas
- Rastreamento GPS de veículos
- Integração com transportadoras externas via EDI
- Módulo financeiro / contas a pagar transportadora
- App mobile nativo (iOS/Android)
- Planejamento de retorno (backhaul)

---

## 4. Requisitos funcionais por módulo

---

### MÓDULO 1 — CONFIGURAÇÕES

#### RF-01: Parâmetro "Planejamento por"
**Descrição:** Administrador define qual documento-base será utilizado no planejamento.  
**Opções:**
- Ordem de venda (Sales Order)
- Remessa (Outbound/Inbound Delivery)
- Freight Unit (diretamente)

**Regra:** Apenas uma opção pode estar ativa por vez.  
**Persistência:** Tabela Z — ZTMPC_CONFIG  
**Prioridade:** Alta

#### RF-02: Tipos de documento aceitos
**Descrição:** Lista configurável dos tipos de documento que o cockpit irá processar.  
**Opções:**
- Outbound Delivery (remessa de saída)
- Inbound Delivery (remessa de entrada)
- STO (Stock Transfer Order — transferência entre plantas)
- Sales Order (ordem de venda)

**Regra:** Múltiplos tipos podem estar ativos simultaneamente.  
**Persistência:** Tabela Z — ZTMPC_DOCTYPE  
**Prioridade:** Alta

#### RF-03: Configuração de local de expedição
**Descrição:** Define como o sistema identifica a origem do transporte.  
**Opções:**
- Plant (centro SAP)
- Shipping Point (ponto de expedição)

**Regra:** Cada configuração pode apontar para Plant ou Shipping Point, nunca ambos.  
**Persistência:** Tabela Z — ZTMPC_CONFIG  
**Prioridade:** Alta

#### RF-04: Configuração de local de recebimento
**Descrição:** Define como o sistema identifica o destino do transporte.  
**Opções:**
- Cliente (sold-to / ship-to party)
- Planta (plant de destino)
- Centro de distribuição (DC)

**Persistência:** Tabela Z — ZTMPC_CONFIG  
**Prioridade:** Alta

#### RF-05: Tipo de busca de documentos
**Descrição:** Define qual campo de data é usado para filtrar documentos na tela de planejamento.  
**Opções:**
- Data de criação
- Data de entrega (requested delivery date)
- Data de saída (goods issue date)
- Data de carregamento (loading date)

**Persistência:** Tabela Z — ZTMPC_CONFIG  
**Prioridade:** Média

#### RF-06: Salvar e ativar configuração
**Descrição:** Botão "Salvar" persiste as configurações. Apenas um conjunto de configurações pode estar ativo.  
**Comportamento:** Sistema exibe mensagem de confirmação de sucesso ou erro.  
**Prioridade:** Alta

---

### MÓDULO 2 — CADASTROS

#### RF-07: Cadastro de veículos
**Descrição:** Manter cadastro de veículos disponíveis para planejamento.

**Campos obrigatórios:**
- Vehicle ID (chave — geração automática por número externo)
- Placa (alfanumérico, máx. 10 caracteres)
- Tipo de veículo (referência a tipo padrão)
- Capacidade de peso (decimal, em kg)
- Capacidade de volume (decimal, em m³)

**Campos opcionais:**
- Transportadora (carrier — referência a BP SAP)
- Observação

**Campo de controle:**
- Status: Ativo / Inativo

**Persistência:** Tabela Z — ZTMPC_VEHICLE  
**Prioridade:** Alta

#### RF-08: Cadastro de motoristas
**Descrição:** Manter cadastro de motoristas disponíveis para planejamento.

**Campos obrigatórios:**
- Driver ID (chave — geração automática)
- Nome completo
- Documento (CPF para Brasil)
- CNH (número da habilitação)

**Campos opcionais:**
- Telefone
- Transportadora

**Campo de controle:**
- Status: Ativo / Inativo

**Persistência:** Tabela Z — ZTMPC_DRIVER  
**Prioridade:** Alta

#### RF-09: Listagem e pesquisa
**Descrição:** Telas de listagem com filtros por status e pesquisa por campo chave ou texto.  
**Prioridade:** Alta

#### RF-10: Soft delete
**Descrição:** Registros não são excluídos fisicamente. Utilizar campo STATUS = 'I' (Inativo).  
**Motivo:** Preservar histórico de planejamentos anteriores.  
**Prioridade:** Alta

---

### MÓDULO 3 — PLANEJAMENTO

#### RF-11: Filtros de busca de documentos
**Descrição:** Painel de filtros para localizar documentos a planejar.

**Filtros disponíveis:**
- Tipo de documento (conforme configuração do módulo 1)
- Local de expedição (plant ou shipping point)
- Local de recebimento (cliente, planta ou DC)
- Data (campo conforme configuração do módulo 1)
- Transportadora (carrier)
- Cliente (sold-to party)

**Comportamento:** Busca só executa após clicar "Pesquisar". Sem busca automática ao abrir.  
**Prioridade:** Alta

#### RF-12: Tabela principal de documentos
**Descrição:** Exibe documentos encontrados com informações-chave e checkbox de seleção.

**Colunas:**
- Seleção (checkbox)
- Documento (número da remessa / ordem)
- Cliente
- Origem
- Destino
- Peso (kg)
- Volume (m³)
- Freight Unit (número FU vinculada)
- Status documento

**Comportamento:**
- Ordenação por coluna
- Multi-seleção por checkbox
- Indicador visual se FU já está planejada (ícone ou cor)

**Prioridade:** Alta

#### RF-13: Painel lateral — Veículo
**Descrição:** Área à direita da tela para seleção/informação do veículo.

**Campos exibidos:**
- Placa (campo de pesquisa com F4-Help)
- Tipo de veículo (preenchimento automático ao selecionar placa)
- Capacidade de peso (kg) — preenchimento automático
- Capacidade de volume (m³) — preenchimento automático

**Prioridade:** Alta

#### RF-14: Painel lateral — Motorista
**Descrição:** Área para informação do motorista.

**Campos exibidos:**
- Driver ID (campo de pesquisa com F4-Help)
- Nome (preenchimento automático)
- Documento/CPF (preenchimento automático)

**Prioridade:** Alta

#### RF-15: Indicadores de capacidade
**Descrição:** Painel de KPIs mostrando utilização do veículo selecionado.

**Indicadores:**
- Peso total selecionado (kg)
- Volume total selecionado (m³)
- Capacidade de peso utilizada (%)
- Capacidade de volume utilizada (%)
- Semáforo de capacidade:
  - Verde: até 80%
  - Amarelo: 80% a 95%
  - Vermelho: acima de 95%

**Comportamento:** Atualização em tempo real conforme documentos são selecionados.  
**Prioridade:** Alta

#### RF-16: Ação PLANEJAR
**Descrição:** Botão principal que executa o fluxo completo de criação da Freight Order.

**Pré-condições para habilitar o botão:**
- Pelo menos 1 documento selecionado
- Veículo informado
- Motorista informado

**Fluxo de execução (detalhado no RF-17 ao RF-22):**
1. Buscar Freight Units vinculadas aos documentos selecionados
2. Validar Freight Units
3. Validar capacidade
4. Criar Freight Order
5. Atribuir Freight Units à FO
6. Gravar veículo e motorista na FO e nas tabelas Z
7. Registrar log de cada etapa

**Comportamento de UX:**
- Exibir indicador de progresso (busy indicator)
- Exibir mensagem de sucesso com número da FO criada
- Em caso de erro, exibir mensagem descritiva e manter seleção

**Prioridade:** Crítica

#### RF-17: Validação — Freight Unit existe
**Descrição:** Para cada documento selecionado, verificar se existe Freight Unit vinculada no SAP TM.  
**Erro:** "Documento {X} não possui Freight Unit vinculada."  
**Ação:** Bloquear criação. Exibir lista de documentos com erro.  
**Prioridade:** Crítica

#### RF-18: Validação — Freight Unit já planejada
**Descrição:** Verificar se a Freight Unit já está atribuída a outra Freight Order ativa.  
**Erro:** "Freight Unit {X} já está planejada na FO {Y}."  
**Ação:** Bloquear criação. Permitir que usuário desmarque o documento.  
**Prioridade:** Crítica

#### RF-19: Validação — Veículo informado
**Descrição:** Verificar se campo Placa foi preenchido.  
**Erro:** "Informe o veículo antes de planejar."  
**Prioridade:** Alta

#### RF-20: Validação — Motorista informado
**Descrição:** Verificar se campo Driver ID foi preenchido.  
**Erro:** "Informe o motorista antes de planejar."  
**Prioridade:** Alta

#### RF-21: Validação — Capacidade disponível
**Descrição:** Verificar se peso + volume dos documentos selecionados não excedem capacidade do veículo.  
**Comportamento:** Alerta (não bloqueante) se ultrapassar 95%. Bloqueante se ultrapassar 100%.  
**Mensagem:** "Capacidade do veículo excedida. Peso: {atual}kg / {máximo}kg."  
**Prioridade:** Alta

#### RF-22: Criação da Freight Order
**Descrição:** Criar Freight Order no SAP TM via BOPF.

**Dados da FO criada:**
- Tipo de FO: conforme configuração padrão do TM
- Freight Units atribuídas
- Carrier (transportadora do veículo selecionado)
- Campos estendidos: placa, motorista

**Persistência Z:**
- ZTM_PLAN_HDR: registro de cabeçalho do planejamento
- ZTM_PLAN_ITEM: itens (uma linha por FU/remessa)
- ZTM_PLAN_LOG: log de cada etapa

**Prioridade:** Crítica

---

### MÓDULO 4 — FOs PLANEJADAS

#### RF-23: Filtros de pesquisa de FOs
**Descrição:** Painel de filtros para consulta das Freight Orders criadas pelo cockpit.

**Filtros:**
- Número FO
- Data criação (de / até)
- Status FO
- Transportadora
- Placa
- Motorista
- Local de expedição
- Local de recebimento
- Cliente
- Remessa (delivery)
- Nota fiscal
- Status planejamento (campo Z)

**Prioridade:** Alta

#### RF-24: Tabela principal de FOs
**Descrição:** Lista de FOs com colunas-chave.

**Colunas:**
- FO Number (link para detalhe)
- TOR ID
- Data criação
- Criado por
- Transportadora
- Placa
- Motorista
- Origem
- Destino
- Peso total (kg)
- Volume total (m³)
- Status FO
- Status planejamento
- Custo total frete
- Moeda

**Prioridade:** Alta

#### RF-25: Object Page — Aba 1: Dados Gerais
**Descrição:** Visão geral da Freight Order.

**Campos:**
- FO Number
- TOR ID
- Tipo FO
- Status FO
- Data criação
- Criado por (usuário SAP)
- Transportadora
- Placa
- Motorista
- Origem
- Destino
- Peso total (kg)
- Volume total (m³)
- Quantidade de FUs
- Quantidade de remessas
- Quantidade de notas fiscais

**Prioridade:** Alta

#### RF-26: Object Page — Aba 2: Itens/Documentos
**Descrição:** Detalhe dos documentos incluídos na FO.

**Colunas:**
- Freight Unit
- Remessa
- Ordem de venda
- Nota fiscal
- Cliente
- Material
- Descrição do material
- Quantidade
- Peso (kg)
- Volume (m³)
- Origem
- Destino
- Status entrega

**Comportamento:** Expansível por nota fiscal (drill-down).  
**Prioridade:** Alta

#### RF-27: Object Page — Aba 3: Custos de frete
**Descrição:** Exibir custos calculados diretamente dos objetos standard da Freight Order SAP TM.

**Fonte de dados:** BOPF da Freight Order / API standard TM — sem tabela Z.

**Colunas:**
- Charge Type (tipo de encargo)
- Descrição do custo
- Valor
- Moeda
- Base de cálculo
- Transportadora
- Status do cálculo
- Data do cálculo

**Exemplos de charge types:**
- Frete base
- Pedágio
- GRIS (Gerenciamento de Risco)
- Ad Valorem (seguro sobre valor)
- Taxa adicional

**Regra técnica:** Dados não são persistidos em tabela Z. Sempre buscados em tempo real da FO standard.  
**Prioridade:** Média

#### RF-28: Object Page — Aba 4: Logs do planejamento
**Descrição:** Histórico completo de cada etapa da criação da FO pelo cockpit.

**Colunas:**
- PLAN_ID
- Etapa
- Status (sucesso / erro / aviso)
- Mensagem descritiva
- Usuário SAP
- Data/hora

**Exemplos de etapas registradas:**
- Documentos selecionados pelo usuário
- Freight Units encontradas
- Validação de FU já planejada
- Validação de capacidade
- Freight Order criada
- Freight Units atribuídas à FO
- Veículo/motorista gravados
- Cálculo de frete executado
- Erro encontrado (com mensagem técnica)

**Prioridade:** Alta

---

## 5. Requisitos não funcionais

### RNF-01: Performance
- Tela de planejamento deve carregar em até 3 segundos com 500 documentos
- Criação da FO deve completar em até 10 segundos para lotes de até 50 FUs
- Consulta de FOs planejadas deve retornar em até 5 segundos

### RNF-02: Responsividade
- Layout responsivo para desktop (1280px+) e tablet (768px+)
- Componentes SAP Fiori 3 (Horizon theme)

### RNF-03: Segurança e autorização
- Controle de acesso por objeto de autorização Z
- Separação de papéis: visualização vs. execução do planejamento
- Log de auditoria de todas as ações de planejamento

### RNF-04: Upgrade safety
- Nenhum BADI/enhancement point de objetos core SAP será modificado diretamente
- Uso de APIs e BAPIs standard documentadas
- Tabelas Z prefixadas com ZTMPC_

### RNF-05: Idioma
- Interface em português (pt_BR) com suporte a inglês (en)
- Textos gerenciados via objeto de texto SAP (SE63)

### RNF-06: Disponibilidade
- Aplicativo disponível dentro do SAP Fiori Launchpad standard
- Sem dependência de servidores externos

---

## 6. Fluxo principal de uso (Happy Path)

```
USUÁRIO ABRE O APP
        ↓
[MÓDULO 1] Admin já configurou parâmetros
        ↓
[MÓDULO 3] Planejador abre tela de Planejamento
        ↓
Preenche filtros → Clica "Pesquisar"
        ↓
Sistema exibe documentos na tabela
        ↓
Planejador seleciona documentos (checkbox)
        ↓
Seleciona Placa do veículo (F4-Help)
        ↓
Sistema preenche capacidades automaticamente
        ↓
Indicador mostra: Peso 78% ✓ Volume 65% ✓ (Verde)
        ↓
Seleciona Motorista (F4-Help)
        ↓
Clica botão [PLANEJAR]
        ↓
Sistema executa validações (barra de progresso)
        ↓
Sistema cria Freight Order no SAP TM
        ↓
Sistema grava ZTM_PLAN_HDR + ZTM_PLAN_ITEM + ZTM_PLAN_LOG
        ↓
Mensagem: "Freight Order FO-0000123456 criada com sucesso."
        ↓
[MÓDULO 4] FO aparece na consulta de FOs Planejadas
        ↓
Planejador abre detalhe → Aba Custos → vê encargos calculados
        ↓
FIM
```

---

## 7. Fluxo de erro (Unhappy Path)

```
Planejador seleciona documentos e clica [PLANEJAR]
        ↓
Validação falha: "FU-0000456 já está planejada na FO-0000999"
        ↓
Sistema exibe lista de documentos com erro
        ↓
Planejador desmarca o documento com erro
        ↓
Clica [PLANEJAR] novamente
        ↓
Sucesso
        ↓
Log registra: etapa "Validação FU já planejada" → STATUS=WARN + mensagem
```

---

## 8. Critérios de aceite por módulo

### Módulo 1 — Configurações
- [ ] Administrador consegue salvar configuração sem erros
- [ ] Configuração persiste após logoff/logon
- [ ] Apenas um tipo de "planejamento por" ativo por vez
- [ ] Alteração de configuração reflete imediatamente no módulo 3

### Módulo 2 — Cadastros
- [ ] Veículo cadastrado aparece no F4-Help do módulo 3
- [ ] Veículo inativo não aparece no F4-Help
- [ ] Motorista cadastrado aparece no F4-Help do módulo 3
- [ ] Campos obrigatórios validados na tela
- [ ] Soft delete funciona (status = Inativo, registro não excluído)

### Módulo 3 — Planejamento
- [ ] Filtros retornam documentos corretos
- [ ] Semáforo muda de cor conforme percentual de capacidade
- [ ] Botão PLANEJAR desabilitado sem veículo/motorista/seleção
- [ ] Validação de FU inexistente bloqueia criação com mensagem clara
- [ ] Validação de FU já planejada bloqueia com identificação da FO existente
- [ ] FO criada aparece no SAP TM standard (/SCMTMS/FRTORD_MONO)
- [ ] Registros gravados em ZTM_PLAN_HDR, ZTM_PLAN_ITEM, ZTM_PLAN_LOG
- [ ] Mensagem de sucesso exibe número da FO

### Módulo 4 — FOs Planejadas
- [ ] FO criada pelo cockpit aparece na listagem
- [ ] Todos os filtros funcionam corretamente
- [ ] Aba Dados Gerais exibe informações corretas
- [ ] Aba Itens exibe FUs e remessas vinculadas
- [ ] Aba Custos exibe encargos da FO standard (sem dados Z)
- [ ] Aba Logs exibe todas as etapas registradas

---

## 9. Dependências técnicas

| Dependência | Tipo | Impacto se ausente |
|---|---|---|
| SAP S/4HANA 2022+ com TM Embedded | Obrigatório | App não funciona |
| Licença SAP TM Basic | Obrigatório | Sem acesso a FU/FO |
| Fiori Launchpad configurado | Obrigatório | App não é acessível |
| Business Partner configurado para carriers | Obrigatório | Transportadora não aparece |
| Freight Unit ativada no customizing TM | Obrigatório | Criação FO falha |
| BOPF ativo para Freight Order | Obrigatório | Criação FO falha |

---

## 10. Glossário

| Termo | Significado |
|---|---|
| FO | Freight Order — Ordem de frete do SAP TM |
| FU | Freight Unit — Unidade de frete do SAP TM |
| TOR | Transportation Order — Ordem de transporte |
| BOPF | Business Object Processing Framework — framework SAP para lógica de negócio |
| CDS | Core Data Services — camada de views semânticas sobre tabelas ABAP |
| OData | Open Data Protocol — protocolo REST usado pelo Fiori |
| SAPUI5 | Framework de frontend SAP baseado em JavaScript/OpenUI5 |
| Carrier | Transportadora cadastrada como Business Partner no SAP |
| Plant | Centro (unidade de produção/armazenagem) no SAP |
| Shipping Point | Ponto de expedição no SAP SD |
| Soft delete | Desativação lógica de registro sem exclusão física |
| F4-Help | Janela de pesquisa/ajuda de campo no SAP (value help) |
