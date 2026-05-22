# Etapa 8 — BOPF (Business Object Processing Framework)
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. O que é BOPF e por que o SAP TM o usa

O BOPF (Business Object Processing Framework) é o framework SAP para representar e manipular objetos de negócio complexos de forma consistente. No SAP TM, **Freight Orders** e **Freight Units** são Business Objects BOPF — isso significa que:

- Não escrevemos diretamente nas tabelas `/SCMTMS/D_TOR` ou `/SCMTMS/D_TU`
- Toda criação, leitura, atualização e exclusão passa pela API BOPF
- O BOPF garante consistência, validações e eventos de negócio

### Conceitos fundamentais do BOPF

```
Business Object (BO)
│
├── Nodes (Nós)       → representam entidades (ex: cabeçalho, itens)
│   ├── Root Node     → nó raiz (ex: /SCMTMS/TOR - Freight Order)
│   └── Child Nodes   → nós filhos (ex: FU atribuída, itens de custo)
│
├── Actions           → operações de negócio (ex: Criar FO, Atribuir FU)
│
├── Determinations    → lógica executada automaticamente (ex: calcular frete)
│
├── Validations       → verificações de consistência
│
└── Associations      → relacionamentos entre BOs
```

---

## 2. Business Objects SAP TM utilizados

| BO Name | Namespace | Nó raiz | Uso no cockpit |
|---|---|---|---|
| /SCMTMS/TOR | /SCMTMS/ | Freight Order | Criar FO, atribuir FUs, gravar recursos |
| /SCMTMS/TU | /SCMTMS/ | Freight Unit | Ler FUs, verificar status |

---

## 3. Estrutura do BO /SCMTMS/TOR (Freight Order)

```
/SCMTMS/TOR (root)
│   ↳ Campos: TOR_ID, TOR_TYPE, TOR_STATUS, CARRIER_ID, PLANNED_START, etc.
│
├── /SCMTMS/TOR~ITEM          → Itens da FO
│   └── Campos: ITEM_ID, FU_ID, QUANTITY, WEIGHT, etc.
│
├── /SCMTMS/TOR~CHARGE        → Custos (Freight Charges)
│   └── Campos: CHARGE_TYPE, AMOUNT, CURRENCY, etc.
│
├── /SCMTMS/TOR~RESOURCE      → Recursos (veículo, motorista)
│   └── Campos: RESOURCE_TYPE, RESOURCE_ID, etc.
│
└── /SCMTMS/TOR~PARTY         → Parceiros (carrier, consignee, shipper)
    └── Campos: PARTY_TYPE, PARTNER_ID, etc.
```

---

## 4. BOPF Actions customizadas — Design

Vamos criar 3 actions customizadas no BO /SCMTMS/TOR para encapsular a lógica do cockpit:

| Action Name | Nó | Descrição |
|---|---|---|
| ZTMPC_CREATE_FO | Root | Criar FO com parâmetros do cockpit |
| ZTMPC_ASSIGN_FUS | Root | Atribuir lista de FUs à FO |
| ZTMPC_SET_RESOURCE | Root | Gravar veículo e motorista na FO |

---

## 5. Implementação das Actions BOPF

### 5.1 Estrutura de uma Action BOPF

Toda Action BOPF é implementada em uma classe ABAP que implementa a interface `/BOBF/IF_FRW_ACTION`:

```abap
CLASS zcl_tmpc_action_create_fo DEFINITION
  PUBLIC
  INHERITING FROM /bobf/cl_frw_action_base
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /bobf/if_frw_action.

    ALIASES:
      execute FOR /bobf/if_frw_action~execute.
ENDCLASS.
```

### 5.2 ZCL_TMPC_ACTION_CREATE_FO — Criação da Freight Order

```abap
CLASS zcl_tmpc_action_create_fo DEFINITION
  PUBLIC
  INHERITING FROM /bobf/cl_frw_action_base
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /bobf/if_frw_action.

    " Estrutura de parâmetros de entrada da action
    TYPES: BEGIN OF ts_fo_create_params,
             tor_type    TYPE char4,       " Tipo de FO (ex: 'FRTORD')
             carrier_id  TYPE bu_partner,  " Transportadora
             vehicle_id  TYPE char10,      " Veículo Z
             plate       TYPE char10,      " Placa Z
             driver_id   TYPE char10,      " Motorista Z
             driver_name TYPE char80,      " Nome motorista Z
             plan_id     TYPE char22,      " PLAN_ID do cockpit
           END OF ts_fo_create_params.

    " Estrutura de retorno
    TYPES: BEGIN OF ts_fo_create_result,
             tor_id    TYPE char35,   " ID interno da FO criada
             fo_number TYPE char35,   " Número externo da FO
           END OF ts_fo_create_result.

ENDCLASS.

CLASS zcl_tmpc_action_create_fo IMPLEMENTATION.

  METHOD /bobf/if_frw_action~execute.
    " io_read   → para ler o estado atual do BO
    " io_modify → para modificar/criar o BO
    " it_parameters → parâmetros recebidos (tabela de keys + dados)

    DATA ls_params TYPE ts_fo_create_params.
    DATA ls_result TYPE ts_fo_create_result.

    " Ler parâmetros da action
    DATA(ls_param_row) = it_parameters[ 1 ].
    ls_params = CORRESPONDING #( ls_param_row-parameter ).

    " Montar estrutura de criação do TOR (Freight Order)
    DATA ls_tor_data TYPE /scmtms/s_tor_create.
    ls_tor_data-tor_type   = ls_params-tor_type.
    ls_tor_data-carrier_id = ls_params-carrier_id.

    " Criar FO via API BOPF
    DATA:
      lt_tor_key      TYPE /bobf/t_frw_key,
      lt_failed_key   TYPE /bobf/t_frw_key,
      lt_messages     TYPE /bobf/t_frw_message.

    io_modify->create(
      EXPORTING
        iv_node                 = /scmtms/if_tor_c=>sc_node-root
        is_data                 = ls_tor_data
      IMPORTING
        eo_message              = DATA(lo_message)
        et_failed_key           = lt_failed_key
        et_key                  = lt_tor_key
    ).

    IF lt_failed_key IS NOT INITIAL.
      " Criar mensagem de erro BOPF
      eo_message->publish(
        iv_message = 'Erro ao criar Freight Order via BOPF.'
        iv_kind    = /bobf/if_frw_message_type=>error
      ).
      RETURN.
    ENDIF.

    " Obter número da FO criada (leitura após criação)
    DATA ls_tor_root TYPE /scmtms/s_tor_root.
    io_read->retrieve(
      EXPORTING
        iv_node  = /scmtms/if_tor_c=>sc_node-root
        it_key   = lt_tor_key
      IMPORTING
        et_data  = DATA(lt_tor_roots)
    ).

    IF lt_tor_roots IS NOT INITIAL.
      DATA(ls_created_tor) = lt_tor_roots[ 1 ].
      ls_result-tor_id    = ls_created_tor-tor_id.
      ls_result-fo_number = ls_created_tor-tor_num.
    ENDIF.

    " Passar resultado via parâmetros de saída da action
    " (mapeado na definição da action no BOPF Workbench)
    et_data = VALUE #( ( result = CORRESPONDING #( ls_result ) ) ).

  ENDMETHOD.

ENDCLASS.
```

---

### 5.3 ZCL_TMPC_ACTION_ASSIGN_FUS — Atribuição de FUs

```abap
CLASS zcl_tmpc_action_assign_fus DEFINITION
  PUBLIC
  INHERITING FROM /bobf/cl_frw_action_base
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /bobf/if_frw_action.

    TYPES: BEGIN OF ts_fu_item,
             tu_id TYPE char35,
           END OF ts_fu_item,
           tt_fu_items TYPE STANDARD TABLE OF ts_fu_item.

    TYPES: BEGIN OF ts_assign_params,
             fu_list TYPE string,  " JSON com lista de TU_IDs
           END OF ts_assign_params.

ENDCLASS.

CLASS zcl_tmpc_action_assign_fus IMPLEMENTATION.

  METHOD /bobf/if_frw_action~execute.
    DATA ls_params TYPE ts_assign_params.
    DATA lt_fu_ids TYPE tt_fu_items.

    " Ler parâmetros
    ls_params = CORRESPONDING #( it_parameters[ 1 ]-parameter ).

    " Deserializar lista de FUs
    /ui2/cl_json=>deserialize(
      EXPORTING json = ls_params-fu_list
      CHANGING  data = lt_fu_ids
    ).

    " Obter chave da FO (root key vem em it_key)
    DATA(lv_fo_key) = it_key[ 1 ].

    " Criar itens na FO para cada FU
    DATA lt_fu_keys TYPE /bobf/t_frw_key.
    LOOP AT lt_fu_ids INTO DATA(ls_fu).

      " Montar estrutura do item FO
      DATA ls_fo_item TYPE /scmtms/s_tor_item.
      ls_fo_item-tu_id = ls_fu-tu_id.

      " Criar item no nó filho
      io_modify->create(
        EXPORTING
          iv_node        = /scmtms/if_tor_c=>sc_node-item
          iv_root_key    = lv_fo_key
          is_data        = ls_fo_item
        IMPORTING
          et_key         = DATA(lt_item_keys)
          et_failed_key  = DATA(lt_failed)
      ).

      IF lt_failed IS NOT INITIAL.
        eo_message->publish(
          iv_message = |Erro ao atribuir FU { ls_fu-tu_id } à FO.|
          iv_kind    = /bobf/if_frw_message_type=>error
        ).
      ENDIF.

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
```

---

### 5.4 ZCL_TMPC_ACTION_SET_RESOURCE — Veículo e motorista

```abap
CLASS zcl_tmpc_action_set_resource DEFINITION
  PUBLIC
  INHERITING FROM /bobf/cl_frw_action_base
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /bobf/if_frw_action.

    TYPES: BEGIN OF ts_resource_params,
             vehicle_id  TYPE char10,
             plate       TYPE char10,
             driver_id   TYPE char10,
             driver_name TYPE char80,
           END OF ts_resource_params.

ENDCLASS.

CLASS zcl_tmpc_action_set_resource IMPLEMENTATION.

  METHOD /bobf/if_frw_action~execute.
    DATA ls_params TYPE ts_resource_params.
    ls_params = CORRESPONDING #( it_parameters[ 1 ]-parameter ).

    DATA(lv_fo_key) = it_key[ 1 ].

    " Gravar recurso tipo VEHICLE no nó /SCMTMS/TOR~RESOURCE
    DATA ls_resource TYPE /scmtms/s_tor_resource.
    ls_resource-resource_type = 'VEHICLE'.
    ls_resource-resource_id   = ls_params-vehicle_id.
    ls_resource-ext_id        = ls_params-plate.

    io_modify->create(
      EXPORTING
        iv_node     = /scmtms/if_tor_c=>sc_node-resource
        iv_root_key = lv_fo_key
        is_data     = ls_resource
      IMPORTING
        et_failed_key = DATA(lt_failed_vehicle)
    ).

    " Gravar recurso tipo DRIVER
    DATA ls_driver_res TYPE /scmtms/s_tor_resource.
    ls_driver_res-resource_type = 'DRIVER'.
    ls_driver_res-resource_id   = ls_params-driver_id.
    ls_driver_res-ext_id        = ls_params-driver_name.

    io_modify->create(
      EXPORTING
        iv_node     = /scmtms/if_tor_c=>sc_node-resource
        iv_root_key = lv_fo_key
        is_data     = ls_driver_res
      IMPORTING
        et_failed_key = DATA(lt_failed_driver)
    ).

    IF lt_failed_vehicle IS NOT INITIAL OR lt_failed_driver IS NOT INITIAL.
      eo_message->publish(
        iv_message = 'Erro ao gravar recurso (veículo/motorista) na FO.'
        iv_kind    = /bobf/if_frw_message_type=>warning
      ).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
```

---

## 6. Classe encapsuladora: ZCL_TMPC_FO_CREATOR

Esta classe, chamada pelo Orchestrator, faz toda a interface com o BOPF de forma transparente. O Orchestrator não precisa conhecer os detalhes BOPF.

```abap
CLASS zcl_tmpc_fo_creator DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_fo_result,
             tor_id    TYPE char35,
             fo_number TYPE char35,
           END OF ts_fo_result.

    METHODS create
      IMPORTING
        is_vehicle TYPE ztmpc_vehicle
        is_driver  TYPE ztmpc_driver
        iv_plan_id TYPE char22
      RETURNING VALUE(rs_result) TYPE ts_fo_result
      RAISING   zcx_tmpc_bopf_error.

ENDCLASS.

CLASS zcl_tmpc_fo_creator IMPLEMENTATION.

  METHOD create.
    " Ler configuração de tipo de FO padrão
    DATA(lo_config) = NEW zcl_tmpc_config_handler( ).
    DATA(lv_fo_type) = lo_config->get_param( 'DEFAULT_FO_TYPE' ).
    IF lv_fo_type IS INITIAL.
      lv_fo_type = 'FRTORD'.  " default
    ENDIF.

    " Obter instância do Service Manager BOPF para TOR
    DATA(lo_svc_mgr) = /bobf/cl_frw_factory=>get_service_manager(
      /scmtms/if_tor_c=>sc_bo_key
    ).

    " Preparar chaves e contexto de transação
    DATA lo_txn TYPE REF TO /bobf/if_tra_transaction_mgr.
    lo_txn = /bobf/cl_tra_trans_mgr_factory=>get_transaction_manager( ).

    DATA(lo_change_ctx) = /bobf/cl_frw_factory=>get_change_context(
      /scmtms/if_tor_c=>sc_bo_key
    ).

    " Estrutura de criação do TOR
    DATA ls_tor TYPE /scmtms/s_tor_d_root.
    ls_tor-tor_type  = lv_fo_type.
    ls_tor-lifcycle_status = '01'.  " Planejado

    " Criar via BOPF
    DATA lt_create_key TYPE /bobf/t_frw_key.
    DATA lt_messages   TYPE /bobf/t_frw_message_t.
    DATA lt_failed     TYPE /bobf/t_frw_key.

    lo_svc_mgr->do_action(
      EXPORTING
        iv_act_key              = /scmtms/if_tor_c=>sc_action-root-create_tor
        it_key                  = lt_create_key
        io_change_context       = lo_change_ctx
      IMPORTING
        eo_message              = DATA(lo_msg)
        et_failed_key           = lt_failed
    ).

    IF lt_failed IS NOT INITIAL.
      DATA(lv_error_msg) = lo_msg->get_messages( )[ 1 ]-text.
      RAISE EXCEPTION TYPE zcx_tmpc_bopf_error
        EXPORTING iv_message = |Erro BOPF ao criar FO: { lv_error_msg }|.
    ENDIF.

    " Ler TOR_ID e número externo gerados
    DATA lt_tor_data TYPE /scmtms/t_tor_d_root.
    lo_svc_mgr->retrieve(
      EXPORTING
        iv_node  = /scmtms/if_tor_c=>sc_node-root
        it_key   = lt_create_key
      IMPORTING
        et_data  = lt_tor_data
    ).

    DATA(ls_created) = lt_tor_data[ 1 ].
    rs_result-tor_id    = ls_created-tor_id.
    rs_result-fo_number = ls_created-tor_num.

    " Gravar recursos (veículo e motorista) via action
    DATA(ls_resource_params) = VALUE zcl_tmpc_action_set_resource=>ts_resource_params(
      vehicle_id  = is_vehicle-vehicle_id
      plate       = is_vehicle-plate
      driver_id   = is_driver-driver_id
      driver_name = is_driver-full_name
    ).

    lo_svc_mgr->do_action(
      EXPORTING
        iv_act_key        = 'ZTMPC_SET_RESOURCE'
        it_key            = lt_create_key
        is_action_params  = CORRESPONDING #( ls_resource_params )
        io_change_context = lo_change_ctx
      IMPORTING
        et_failed_key     = lt_failed
    ).

    " Confirmar transação BOPF (não confundir com COMMIT WORK — o BOPF gerencia)
    lo_txn->save( ).

  ENDMETHOD.

ENDCLASS.
```

---

## 7. Classe encapsuladora: ZCL_TMPC_FU_ASSIGNER

```abap
CLASS zcl_tmpc_fu_assigner DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    METHODS assign
      IMPORTING
        iv_tor_id        TYPE char35
        it_freight_units TYPE zcl_tmpc_fu_finder=>tt_freight_units
      RAISING zcx_tmpc_bopf_error.

ENDCLASS.

CLASS zcl_tmpc_fu_assigner IMPLEMENTATION.

  METHOD assign.
    DATA(lo_svc_mgr) = /bobf/cl_frw_factory=>get_service_manager(
      /scmtms/if_tor_c=>sc_bo_key
    ).

    " Obter chave BOPF da FO criada a partir do TOR_ID
    DATA lt_fo_key TYPE /bobf/t_frw_key.
    lo_svc_mgr->retrieve_by_association(
      EXPORTING
        iv_node           = /scmtms/if_tor_c=>sc_node-root
        it_key            = VALUE #( ( key = iv_tor_id ) )
      IMPORTING
        et_key            = lt_fo_key
    ).

    " Serializar lista de FUs para parâmetro da action
    DATA lt_fu_ids TYPE zcl_tmpc_action_assign_fus=>tt_fu_items.
    LOOP AT it_freight_units INTO DATA(ls_fu).
      APPEND VALUE #( tu_id = ls_fu-tu_id ) TO lt_fu_ids.
    ENDLOOP.
    DATA(lv_fu_json) = /ui2/cl_json=>serialize( lt_fu_ids ).

    " Chamar action de atribuição
    DATA lt_failed TYPE /bobf/t_frw_key.
    lo_svc_mgr->do_action(
      EXPORTING
        iv_act_key        = 'ZTMPC_ASSIGN_FUS'
        it_key            = lt_fo_key
        is_action_params  = VALUE zcl_tmpc_action_assign_fus=>ts_assign_params(
          fu_list = lv_fu_json
        )
      IMPORTING
        et_failed_key     = lt_failed
    ).

    IF lt_failed IS NOT INITIAL.
      RAISE EXCEPTION TYPE zcx_tmpc_bopf_error
        EXPORTING iv_message = 'Erro ao atribuir Freight Units à FO.'.
    ENDIF.

  ENDMETHOD.

ENDCLASS.
```

---

## 8. Configuração das Actions no BOPF Workbench

Para registrar as actions customizadas, usar a transação **BOBF** (BOPF Workbench):

```
Transação: BOBF
BO: /SCMTMS/TOR
Nó: ROOT
Aba: Actions

→ Adicionar nova Action:
   Name:         ZTMPC_CREATE_FO
   Implementação: ZCL_TMPC_ACTION_CREATE_FO
   Descrição:    TM Cockpit - Criar Freight Order
   
→ Adicionar nova Action:
   Name:         ZTMPC_ASSIGN_FUS
   Implementação: ZCL_TMPC_ACTION_ASSIGN_FUS
   Descrição:    TM Cockpit - Atribuir Freight Units

→ Adicionar nova Action:
   Name:         ZTMPC_SET_RESOURCE
   Implementação: ZCL_TMPC_ACTION_SET_RESOURCE
   Descrição:    TM Cockpit - Gravar Veículo e Motorista
```

**IMPORTANTE:** Qualquer alteração no BO standard `/SCMTMS/TOR` exige:
- Namespace de desenvolvimento SAP ativo
- Pacote Z para as classes de implementação
- Lock do BO para edição (cuidado em produção)

---

## 9. Alternativa upgrade-safe: usar BAPIs/APIs standard TM

Se o cliente não permitir extensão do BO standard via BOBF Workbench, usar as APIs funcionais já disponíveis no SAP TM:

```abap
" Alternativa 1: Usar classe helper standard do TM
CALL METHOD /scmtms/cl_tor_bdt_helper=>create_tor
  EXPORTING
    is_tor_data  = ls_tor_create_data
  IMPORTING
    ev_tor_id    = lv_tor_id
    et_messages  = lt_messages.

" Alternativa 2: Usar BAPI standard (se disponível na versão)
CALL FUNCTION '/SCMTMS/BAPI_TOR_CREATE'
  EXPORTING
    is_tor_header = ls_header
  IMPORTING
    es_tor_key    = ls_key
    et_return     = lt_return.
```

**Recomendação:** Checar SAP Note para a versão exata do S/4HANA antes de decidir entre BOPF action, helper class ou BAPI.

---

## 10. Fluxo BOPF completo — Sequência de chamadas

```
ZCL_TMPC_PLAN_ORCHESTRATOR
│
├─► ZCL_TMPC_FO_CREATOR.create( )
│       │
│       ├─► /BOBF/CL_FRW_FACTORY=>GET_SERVICE_MANAGER( '/SCMTMS/TOR' )
│       │
│       ├─► lo_svc_mgr->do_action( 'CREATE_TOR' )    ← cria FO
│       │       └─► ZCL_TMPC_ACTION_CREATE_FO        ← nossa impl.
│       │
│       ├─► lo_svc_mgr->retrieve( ROOT )             ← lê TOR_ID e FO_NUMBER
│       │
│       ├─► lo_svc_mgr->do_action( 'ZTMPC_SET_RESOURCE' ) ← grava veículo/motorista
│       │       └─► ZCL_TMPC_ACTION_SET_RESOURCE     ← nossa impl.
│       │
│       └─► lo_txn->save( )                          ← confirma no BOPF
│
├─► ZCL_TMPC_FU_ASSIGNER.assign( )
│       │
│       ├─► /BOBF/CL_FRW_FACTORY=>GET_SERVICE_MANAGER( '/SCMTMS/TOR' )
│       │
│       └─► lo_svc_mgr->do_action( 'ZTMPC_ASSIGN_FUS' )  ← atribui FUs
│               └─► ZCL_TMPC_ACTION_ASSIGN_FUS       ← nossa impl.
│
└─► COMMIT WORK (após BOPF save)
```

---

## 11. Checklist BOPF

```
[ ] 1. Verificar versão TM e APIs disponíveis (SAP Note)
[ ] 2. Criar classes de action ZCL_TMPC_ACTION_* (SE24)
[ ] 3. Registrar actions no BOBF Workbench (transação BOBF)
[ ] 4. Ativar BO após alteração
[ ] 5. Criar ZCL_TMPC_FO_CREATOR e ZCL_TMPC_FU_ASSIGNER
[ ] 6. Testar criação de FO manualmente (programa de teste Z)
[ ] 7. Verificar FO criada na transação /SCMTMS/FRTORD_MONO
[ ] 8. Verificar FUs atribuídas na FO
[ ] 9. Verificar veículo e motorista gravados
[ ] 10. Testar rollback (simular erro e verificar que nenhuma FO foi criada)
[ ] 11. Incluir classes no pacote ZTMPC_BOPF
[ ] 12. Transportar
```
