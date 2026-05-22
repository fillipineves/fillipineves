# Etapa 10 — Plano de Testes
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Estratégia de testes

```
Pirâmide de testes:

        /\
       /  \
      / E2E\      ← Testes manuais (aceitação de usuário)
     /──────\
    / Integr.\   ← Testes OData (Postman / /IWFND/GW_CLIENT)
   /──────────\
  / ABAP Unit  \ ← Testes unitários (ABAP Unit Framework)
 /──────────────\
```

### Níveis de teste

| Nível | Ferramenta | Responsável | Automação |
|---|---|---|---|
| Unitário ABAP | ABAP Unit (SE80/ADT) | Desenvolvedor | Sim (CI) |
| Integração OData | /IWFND/GW_CLIENT + Postman | Desenvolvedor | Parcial |
| Integração BOPF | Programa de teste Z | Desenvolvedor | Manual |
| Aceitação (UAT) | SAP GUI + Fiori Browser | Key User | Manual |
| E2E Fiori | Browser (Chrome/Edge) | QA + Usuário | Manual |

---

## 2. Testes unitários ABAP (ABAP Unit)

### 2.1 ZCL_TMPC_CONFIG_HANDLER — Test Class

```abap
CLASS zcl_tmpc_config_handler_test DEFINITION
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT
  FINAL.

  PRIVATE SECTION.
    DATA mo_handler TYPE REF TO zcl_tmpc_config_handler.

    METHODS setup.
    METHODS test_get_param_existing    FOR TESTING.
    METHODS test_get_param_missing     FOR TESTING.
    METHODS test_save_config_valid     FOR TESTING.
    METHODS test_save_config_empty_val FOR TESTING.
ENDCLASS.

CLASS zcl_tmpc_config_handler_test IMPLEMENTATION.

  METHOD setup.
    CREATE OBJECT mo_handler.
    " Inserir dados de teste (usar tabela de teste ou mock)
    INSERT ztmpc_config FROM VALUE #(
      mandt       = sy-mandt
      param_name  = 'UNIT_TEST_PARAM'
      param_value = 'TEST_VALUE'
    ).
  ENDMETHOD.

  METHOD test_get_param_existing.
    DATA(lv_result) = mo_handler->get_param( 'UNIT_TEST_PARAM' ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'TEST_VALUE'
      act = lv_result
      msg = 'Parâmetro existente deve retornar valor correto'
    ).
  ENDMETHOD.

  METHOD test_get_param_missing.
    DATA(lv_result) = mo_handler->get_param( 'PARAM_INEXISTENTE' ).
    cl_abap_unit_assert=>assert_initial(
      act = lv_result
      msg = 'Parâmetro inexistente deve retornar inicial'
    ).
  ENDMETHOD.

  METHOD test_save_config_valid.
    TRY.
      mo_handler->save_config( VALUE #(
        param_name  = 'UNIT_TEST_PARAM2'
        param_value = 'VALUE2'
        param_desc  = 'Teste'
      ) ).
      DATA(lv_saved) = mo_handler->get_param( 'UNIT_TEST_PARAM2' ).
      cl_abap_unit_assert=>assert_equals(
        exp = 'VALUE2'
        act = lv_saved
        msg = 'Configuração deve ser salva corretamente'
      ).
    CATCH zcx_tmpc_validation INTO DATA(lx_err).
      cl_abap_unit_assert=>fail( msg = |Exceção inesperada: { lx_err->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_save_config_empty_val.
    TRY.
      mo_handler->save_config( VALUE #(
        param_name  = 'UNIT_TEST_PARAM3'
        param_value = ''
      ) ).
      cl_abap_unit_assert=>fail( msg = 'Deveria lançar exceção para valor vazio' ).
    CATCH zcx_tmpc_validation.
      " Esperado — teste passa
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
```

---

### 2.2 ZCL_TMPC_CAPACITY_CHECKER — Test Class

```abap
CLASS zcl_tmpc_capacity_test DEFINITION
  FOR TESTING
  RISK LEVEL HARMLESS
  DURATION SHORT
  FINAL.

  PRIVATE SECTION.
    DATA mo_checker TYPE REF TO zcl_tmpc_capacity_checker.
    DATA ms_vehicle TYPE ztmpc_vehicle.
    DATA mt_fus     TYPE zcl_tmpc_fu_finder=>tt_freight_units.

    METHODS setup.
    METHODS test_capacity_green     FOR TESTING.
    METHODS test_capacity_yellow    FOR TESTING.
    METHODS test_capacity_red       FOR TESTING.
    METHODS test_capacity_exceeded  FOR TESTING.
ENDCLASS.

CLASS zcl_tmpc_capacity_test IMPLEMENTATION.

  METHOD setup.
    CREATE OBJECT mo_checker.
    ms_vehicle-capacity_weight = 41000.   " 41 ton
    ms_vehicle-capacity_volume = 110.     " 110 m³
  ENDMETHOD.

  METHOD test_capacity_green.
    " 12% utilizado → verde
    mt_fus = VALUE #(
      ( tu_id = 'FU001' weight = 5000 volume = 13 )
    ).
    DATA(ls_result) = mo_checker->check(
      is_vehicle       = ms_vehicle
      it_freight_units = mt_fus
    ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'G'
      act = ls_result-traffic_light
      msg = '12% deve ser verde'
    ).
  ENDMETHOD.

  METHOD test_capacity_yellow.
    " 83% utilizado → amarelo
    mt_fus = VALUE #(
      ( tu_id = 'FU001' weight = 34000 volume = 50 )
    ).
    DATA(ls_result) = mo_checker->check(
      is_vehicle       = ms_vehicle
      it_freight_units = mt_fus
    ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'Y'
      act = ls_result-traffic_light
      msg = '83% deve ser amarelo'
    ).
  ENDMETHOD.

  METHOD test_capacity_red.
    " 96% utilizado → vermelho
    mt_fus = VALUE #(
      ( tu_id = 'FU001' weight = 39500 volume = 90 )
    ).
    DATA(ls_result) = mo_checker->check(
      is_vehicle       = ms_vehicle
      it_freight_units = mt_fus
    ).
    cl_abap_unit_assert=>assert_equals(
      exp = 'R'
      act = ls_result-traffic_light
      msg = '96% deve ser vermelho'
    ).
  ENDMETHOD.

  METHOD test_capacity_exceeded.
    " 110% → percentual > 100
    mt_fus = VALUE #(
      ( tu_id = 'FU001' weight = 45000 volume = 120 )
    ).
    DATA(ls_result) = mo_checker->check(
      is_vehicle       = ms_vehicle
      it_freight_units = mt_fus
    ).
    cl_abap_unit_assert=>assert_true(
      act = xsdbool( ls_result-weight_pct > 100 )
      msg = 'Peso acima de 100% deve ser detectado'
    ).
  ENDMETHOD.

ENDCLASS.
```

---

## 3. Casos de teste — Módulo 1: Configurações

| ID | Caso de teste | Passos | Resultado esperado | Critério |
|---|---|---|---|---|
| CT-01 | Abrir tela de configurações | 1. Abrir app → menu Configurações | Tela exibe parâmetros salvos | Pass/Fail |
| CT-02 | Alterar "Planejamento por" | 1. Selecionar "Freight Unit" → Salvar | Configuração gravada em ZTMPC_CONFIG | Pass/Fail |
| CT-03 | Validar campo obrigatório | 1. Limpar valor de parâmetro → Salvar | Mensagem de erro exibida | Pass/Fail |
| CT-04 | Persistência após logoff | 1. Salvar → logoff → logon novamente | Configuração mantida | Pass/Fail |
| CT-05 | Ativar/desativar tipo de documento | 1. Desativar "STO" → Salvar | STO não aparece nos filtros do módulo 3 | Pass/Fail |

---

## 4. Casos de teste — Módulo 2: Cadastros

| ID | Caso de teste | Passos | Resultado esperado | Critério |
|---|---|---|---|---|
| CT-10 | Criar veículo com dados completos | 1. Novo Veículo → preencher campos → Salvar | Veículo criado com ID auto-gerado | Pass/Fail |
| CT-11 | Criar veículo sem placa | 1. Novo Veículo → deixar placa em branco → Salvar | Mensagem "Placa é obrigatória" | Pass/Fail |
| CT-12 | Criar veículo com placa duplicada | 1. Criar VH com placa ABC-1234 (já existente) | Mensagem "Placa já cadastrada" | Pass/Fail |
| CT-13 | Inativar veículo | 1. Selecionar VH → Inativar | Status = 'I', veículo não aparece no F4-Help | Pass/Fail |
| CT-14 | Criar motorista com CNH válida | 1. Novo Motorista → preencher → Salvar | Motorista criado | Pass/Fail |
| CT-15 | Criar motorista sem CPF | 1. Novo Motorista → deixar CPF vazio → Salvar | Mensagem "Documento é obrigatório" | Pass/Fail |
| CT-16 | F4-Help veículo no planejamento | 1. Módulo 3 → clicar ícone busca placa | Lista de veículos ativos exibida | Pass/Fail |

---

## 5. Casos de teste — Módulo 3: Planejamento

### 5.1 Casos de filtro e busca

| ID | Caso de teste | Resultado esperado |
|---|---|---|
| CT-20 | Abrir sem preencher filtros → Pesquisar | Mensagem: "Informe ao menos um filtro" |
| CT-21 | Filtrar por shipping point válido | Lista de remessas do shipping point |
| CT-22 | Filtrar por data de entrega | Apenas remessas com entrega no período |
| CT-23 | Filtrar por cliente inexistente | Lista vazia, sem erro |

### 5.2 Casos do semáforo de capacidade

| ID | Caso | Resultado esperado |
|---|---|---|
| CT-30 | Selecionar 5 remessas leves (12% cap.) | Barra verde, ícone verde |
| CT-31 | Selecionar remessas que enchem 85% | Barra amarela |
| CT-32 | Selecionar remessas que enchem 97% | Barra vermelha |
| CT-33 | Selecionar remessas que excedem 100% | Botão PLANEJAR bloqueado |

### 5.3 Casos do botão PLANEJAR

| ID | Caso | Resultado esperado |
|---|---|---|
| CT-40 | PLANEJAR sem seleção | Botão desabilitado |
| CT-41 | PLANEJAR sem veículo | Botão desabilitado |
| CT-42 | PLANEJAR sem motorista | Botão desabilitado |
| CT-43 | PLANEJAR happy path | FO criada, mensagem com número FO |
| CT-44 | PLANEJAR com FU inexistente | Mensagem: "Doc X não possui FU vinculada" |
| CT-45 | PLANEJAR com FU já planejada | Mensagem com número da FO existente |
| CT-46 | PLANEJAR com capacidade excedida | Mensagem bloqueante antes de executar |
| CT-47 | PLANEJAR com capacidade 96% | Aviso com opção de continuar |
| CT-48 | Verificar FO criada no /SCMTMS/ | FO aparece na transação TM standard |
| CT-49 | Verificar ZTM_PLAN_HDR gravado | Registro criado com status FU_ASSIGNED |
| CT-50 | Verificar ZTM_PLAN_ITEM gravado | Uma linha por FU selecionada |
| CT-51 | Verificar ZTM_PLAN_LOG gravado | Todas as etapas registradas |

---

## 6. Casos de teste — Módulo 4: FOs Planejadas

| ID | Caso | Resultado esperado |
|---|---|---|
| CT-60 | Abrir tela FOs Planejadas | Lista de FOs carrega |
| CT-61 | Filtrar por número de FO | Apenas a FO correta exibida |
| CT-62 | Filtrar por transportadora | FOs da transportadora listadas |
| CT-63 | Filtrar por placa | FOs com a placa listadas |
| CT-64 | Clicar em FO → Object Page | Object Page abre com dados corretos |
| CT-65 | Aba Dados Gerais | Todos os campos exibidos corretamente |
| CT-66 | Aba Itens/Documentos | FUs e remessas vinculadas listadas |
| CT-67 | Aba Custos de Frete | Custos da FO standard exibidos (sem Z) |
| CT-68 | Aba Logs | Todas as etapas do planejamento listadas |
| CT-69 | Log com erro | Status vermelho, mensagem de erro legível |

---

## 7. Casos de teste de segurança/autorização

| ID | Caso | Resultado esperado |
|---|---|---|
| CT-70 | Usuário sem role Z_TMPC_PLANNER tenta planejar | Mensagem 403 - Sem autorização |
| CT-71 | Usuário Z_TMPC_VIEWER tenta criar veículo | Botão "Novo" não exibido |
| CT-72 | Usuário Z_TMPC_VIEWER acessa FOs | Lista exibida somente leitura |
| CT-73 | Usuário sem role tenta acessar OData diretamente | HTTP 403 |

---

## 8. Casos de teste de performance

| ID | Caso | Resultado esperado |
|---|---|---|
| CT-80 | Busca com 500 remessas | Retorno em < 3 segundos |
| CT-81 | Planejamento com 50 FUs | Criação FO em < 10 segundos |
| CT-82 | Consulta FOs: 1000 registros | Retorno em < 5 segundos (com paginação) |
| CT-83 | Abertura do app no launchpad | Tile clicável em < 2 segundos |

---

## 9. Roteiro de teste de aceitação (UAT)

### Pré-requisitos
- Usuário de teste com role Z_TMPC_PLANNER
- Pelo menos 10 remessas abertas no sistema
- 2 veículos cadastrados (1 ativo, 1 inativo)
- 2 motoristas cadastrados (1 ativo)
- Freight Units geradas para as remessas

### Roteiro

```
Passo 1: Configuração
  □ Admin acessa Módulo 1 e define:
    - Planejamento por: Remessa
    - Expedição: Shipping Point
    - Tipo busca: Data entrega
  □ Admin salva → mensagem de sucesso

Passo 2: Cadastro
  □ Cadastrar novo veículo: placa ZZZ-9999, cap. 10.000 kg
  □ Veículo aparece na lista com status Ativo
  □ Cadastrar novo motorista: nome "Teste UAT", CPF 111.222.333-44
  □ Motorista aparece na lista

Passo 3: Planejamento — Happy Path
  □ Abrir módulo Planejamento
  □ Filtrar por shipping point e data
  □ Pesquisar → lista de remessas exibida
  □ Selecionar 3 remessas
  □ Buscar placa ZZZ-9999 no F4-Help → selecionar
  □ Verificar que capacidade atualiza (barra verde)
  □ Buscar motorista "Teste UAT" → selecionar
  □ Botão PLANEJAR habilitado
  □ Clicar PLANEJAR
  □ Dialog de progresso aparece
  □ Mensagem de sucesso com número FO
  □ Anotar número FO para próximos passos

Passo 4: Verificação standard
  □ Abrir /SCMTMS/FRTORD_MONO no SAP GUI
  □ Buscar FO criada → confirmar existência
  □ Verificar FUs atribuídas na FO
  □ Verificar carrier (transportadora) gravada

Passo 5: FOs Planejadas
  □ Abrir módulo FOs Planejadas
  □ Buscar pela FO criada no passo 3
  □ FO aparece na lista
  □ Clicar na FO → Object Page abre
  □ Aba Dados Gerais: validar campos
  □ Aba Itens: validar remessas e FUs
  □ Aba Custos: verificar valores de frete
  □ Aba Logs: verificar 8+ etapas registradas

Passo 6: Cenário de erro
  □ Selecionar remessa já planejada no passo 3
  □ Clicar PLANEJAR
  □ Mensagem de erro identifica a FU duplicada
  □ Usuário desmarca remessa → planeja novamente
  □ Novo planejamento tem sucesso
```

---

## 10. Critérios de aprovação (Definition of Done)

```
Unitários ABAP:
  [ ] 100% dos métodos públicos com test class
  [ ] 0 falhas nos testes (verde no ADT)
  [ ] Coverage mínimo: 80%

Integração OData:
  [ ] Todos os EntitySets respondem no GW_CLIENT
  [ ] Function Import ExecutePlanning retorna FO válida
  [ ] Erros retornam HTTP correto (400/403/500)

UAT:
  [ ] Todos os 51 casos de teste CT-40 a CT-69 passaram
  [ ] Casos de segurança CT-70 a CT-73 passaram
  [ ] Performance CT-80 a CT-83 dentro dos limites
  [ ] Sign-off do key user (assinatura)

Performance:
  [ ] Nenhum timeout nos testes de carga
  [ ] SM50 sem dumps durante os testes

Deploy:
  [ ] Transportado para QA sem erros
  [ ] Transportado para PRD sem erros
  [ ] Tile visível no Fiori Launchpad de PRD
```
