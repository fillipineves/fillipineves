# Etapa 7 — Classes ABAP
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Visão geral das classes

```
Exceções (ZCX_*)
├── ZCX_TMPC_BASE
│   ├── ZCX_TMPC_AUTHORIZATION
│   ├── ZCX_TMPC_VALIDATION
│   │   ├── ZCX_TMPC_FU_NOT_FOUND
│   │   ├── ZCX_TMPC_FU_PLANNED
│   │   └── ZCX_TMPC_CAP_EXCEEDED
│   ├── ZCX_TMPC_BOPF_ERROR
│   └── ZCX_TMPC_TECHNICAL

Interfaces (ZIF_*)
├── ZIF_TMPC_HANDLER           ← interface base dos handlers
└── ZIF_TMPC_PLAN_STEP         ← interface para etapas do planejamento

Classes de negócio (ZCL_*)
├── ZCL_TMPC_CONFIG_HANDLER    ← Módulo 1: configurações
├── ZCL_TMPC_VEHICLE_HANDLER   ← Módulo 2: veículos
├── ZCL_TMPC_DRIVER_HANDLER    ← Módulo 2: motoristas
├── ZCL_TMPC_PLAN_ORCHESTRATOR ← Módulo 3: orquestrador PLANEJAR
├── ZCL_TMPC_FU_FINDER         ← Módulo 3: busca de FUs
├── ZCL_TMPC_FU_VALIDATOR      ← Módulo 3: validações
├── ZCL_TMPC_CAPACITY_CHECKER  ← Módulo 3: capacidade
├── ZCL_TMPC_FO_CREATOR        ← Módulo 3: criação FO (via BOPF)
├── ZCL_TMPC_FU_ASSIGNER       ← Módulo 3: atribuição FUs à FO
├── ZCL_TMPC_PLAN_LOG_WRITER   ← Módulo 3: gravação de logs
├── ZCL_TMPC_FO_READER         ← Módulo 4: leitura de FOs
├── ZCL_TMPC_COST_READER       ← Módulo 4: leitura de custos standard
└── ZCL_TMPC_ODATA_HELPER      ← Utilitário: extração de filtros OData
```

---

## 2. Exceções (ZCX_*)

### 2.1 ZCX_TMPC_BASE — Exceção base

```abap
CLASS zcx_tmpc_base DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_t100_message.
    INTERFACES if_t100_dyn_msg.

    ALIASES:
      msgid FOR if_t100_message~t100key-msgid,
      msgno FOR if_t100_message~t100key-msgno,
      attr1 FOR if_t100_message~t100key-attr1,
      attr2 FOR if_t100_message~t100key-attr2.

    DATA:
      mv_message TYPE string READ-ONLY,
      mv_detail  TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        iv_message TYPE string OPTIONAL
        iv_detail  TYPE string OPTIONAL
        !previous  TYPE REF TO cx_root OPTIONAL.

    METHODS get_text REDEFINITION.

ENDCLASS.

CLASS zcx_tmpc_base IMPLEMENTATION.
  METHOD constructor.
    super->constructor( previous = previous ).
    mv_message = iv_message.
    mv_detail  = iv_detail.
  ENDMETHOD.

  METHOD get_text.
    result = mv_message.
  ENDMETHOD.
ENDCLASS.
```

### 2.2 ZCX_TMPC_FU_NOT_FOUND

```abap
CLASS zcx_tmpc_fu_not_found DEFINITION
  PUBLIC
  INHERITING FROM zcx_tmpc_validation
  CREATE PUBLIC.

  PUBLIC SECTION.
    DATA mv_document TYPE char10 READ-ONLY.

    METHODS constructor
      IMPORTING
        iv_document TYPE char10
        !previous   TYPE REF TO cx_root OPTIONAL.
ENDCLASS.

CLASS zcx_tmpc_fu_not_found IMPLEMENTATION.
  METHOD constructor.
    mv_document = iv_document.
    super->constructor(
      iv_message = |Documento { iv_document } não possui Freight Unit vinculada.|
      previous   = previous
    ).
  ENDMETHOD.
ENDCLASS.
```

---

## 3. ZCL_TMPC_CONFIG_HANDLER — Configurações

```abap
CLASS zcl_tmpc_config_handler DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_config,
             param_name  TYPE char30,
             param_value TYPE char50,
             param_desc  TYPE char100,
           END OF ts_config,
           tt_config TYPE STANDARD TABLE OF ts_config WITH KEY param_name.

    METHODS get_all_configs
      RETURNING VALUE(rt_configs) TYPE tt_config.

    METHODS get_param
      IMPORTING iv_param_name       TYPE char30
      RETURNING VALUE(rv_param_value) TYPE char50.

    METHODS save_config
      IMPORTING is_config TYPE ts_config
      RAISING   zcx_tmpc_validation.

    METHODS save_all_configs
      IMPORTING it_configs TYPE tt_config
      RAISING   zcx_tmpc_validation.

ENDCLASS.

CLASS zcl_tmpc_config_handler IMPLEMENTATION.

  METHOD get_all_configs.
    SELECT param_name, param_value, param_desc
      FROM ztmpc_config
      INTO TABLE @rt_configs
      WHERE mandt = @sy-mandt.
  ENDMETHOD.

  METHOD get_param.
    SELECT SINGLE param_value
      FROM ztmpc_config
      INTO @rv_param_value
      WHERE mandt      = @sy-mandt
        AND param_name = @iv_param_name.
  ENDMETHOD.

  METHOD save_config.
    " Validar valor não vazio
    IF is_config-param_value IS INITIAL.
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = |Parâmetro { is_config-param_name } não pode ser vazio.|.
    ENDIF.

    MODIFY ztmpc_config FROM VALUE #(
      mandt       = sy-mandt
      param_name  = is_config-param_name
      param_value = is_config-param_value
      param_desc  = is_config-param_desc
      changed_by  = sy-uname
      changed_at  = cl_abap_context_info=>get_system_date( ) && cl_abap_context_info=>get_system_time( )
    ).

    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_tmpc_technical
        EXPORTING iv_message = 'Erro ao gravar configuração.'.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

  METHOD save_all_configs.
    LOOP AT it_configs INTO DATA(ls_config).
      save_config( ls_config ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
```

---

## 4. ZCL_TMPC_VEHICLE_HANDLER — Veículos

```abap
CLASS zcl_tmpc_vehicle_handler DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    METHODS get_list
      IMPORTING
        iv_status    TYPE char1    OPTIONAL
        iv_carrier   TYPE bu_partner OPTIONAL
        iv_plate     TYPE char10   OPTIONAL
      RETURNING VALUE(rt_vehicles) TYPE STANDARD TABLE.

    METHODS get_single
      IMPORTING iv_vehicle_id       TYPE char10
      RETURNING VALUE(rs_vehicle)   TYPE ztmpc_vehicle
      RAISING   zcx_tmpc_validation.

    METHODS create
      IMPORTING is_vehicle         TYPE ztmpc_vehicle
      RETURNING VALUE(rv_vehicle_id) TYPE char10
      RAISING   zcx_tmpc_validation.

    METHODS update
      IMPORTING is_vehicle TYPE ztmpc_vehicle
      RAISING   zcx_tmpc_validation.

    METHODS deactivate
      IMPORTING iv_vehicle_id TYPE char10
      RAISING   zcx_tmpc_validation.

  PRIVATE SECTION.
    METHODS validate_vehicle
      IMPORTING is_vehicle TYPE ztmpc_vehicle
      RAISING   zcx_tmpc_validation.

    METHODS generate_id
      RETURNING VALUE(rv_id) TYPE char10.

ENDCLASS.

CLASS zcl_tmpc_vehicle_handler IMPLEMENTATION.

  METHOD get_list.
    DATA lv_status TYPE char1.
    lv_status = COND #( WHEN iv_status IS INITIAL THEN 'A' ELSE iv_status ).

    SELECT *
      FROM ztmpc_vehicle
      INTO TABLE @rt_vehicles
      WHERE mandt    = @sy-mandt
        AND status   = @lv_status
        AND ( carrier_id = @iv_carrier OR @iv_carrier IS INITIAL )
        AND ( plate      = @iv_plate   OR @iv_plate   IS INITIAL ).
  ENDMETHOD.

  METHOD get_single.
    SELECT SINGLE *
      FROM ztmpc_vehicle
      INTO @rs_vehicle
      WHERE mandt      = @sy-mandt
        AND vehicle_id = @iv_vehicle_id.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = |Veículo { iv_vehicle_id } não encontrado.|.
    ENDIF.
  ENDMETHOD.

  METHOD create.
    validate_vehicle( is_vehicle ).

    DATA(ls_new) = is_vehicle.
    ls_new-mandt      = sy-mandt.
    ls_new-vehicle_id = generate_id( ).
    ls_new-status     = 'A'.
    ls_new-created_by = sy-uname.
    GET TIME STAMP FIELD ls_new-created_at.

    INSERT ztmpc_vehicle FROM ls_new.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_tmpc_technical
        EXPORTING iv_message = 'Erro ao inserir veículo.'.
    ENDIF.
    COMMIT WORK.
    rv_vehicle_id = ls_new-vehicle_id.
  ENDMETHOD.

  METHOD deactivate.
    UPDATE ztmpc_vehicle
      SET status     = 'I',
          changed_by = sy-uname
      WHERE mandt      = sy-mandt
        AND vehicle_id = iv_vehicle_id.
    COMMIT WORK.
  ENDMETHOD.

  METHOD validate_vehicle.
    IF is_vehicle-plate IS INITIAL.
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = 'Placa é obrigatória.'.
    ENDIF.
    IF is_vehicle-capacity_weight <= 0.
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = 'Capacidade de peso deve ser maior que zero.'.
    ENDIF.
    IF is_vehicle-capacity_volume <= 0.
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = 'Capacidade de volume deve ser maior que zero.'.
    ENDIF.
    " Verificar placa duplicada (apenas no create)
    SELECT COUNT(*) FROM ztmpc_vehicle
      WHERE mandt = @sy-mandt AND plate = @is_vehicle-plate AND status = 'A'.
    IF sy-dbcnt > 0.
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = |Placa { is_vehicle-plate } já cadastrada.|.
    ENDIF.
  ENDMETHOD.

  METHOD generate_id.
    " Gera ID sequencial via número range
    CALL FUNCTION 'NUMBER_GET_NEXT'
      EXPORTING
        nr_range_nr = '01'
        object      = 'ZTMPC_VH'
      IMPORTING
        number      = rv_id.
    rv_id = 'VH' && rv_id.
  ENDMETHOD.

ENDCLASS.
```

---

## 5. ZCL_TMPC_PLAN_ORCHESTRATOR — Orquestrador PLANEJAR

Esta é a classe principal. Coordena todas as etapas do fluxo.

```abap
CLASS zcl_tmpc_plan_orchestrator DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_input_document,
             document_number TYPE char10,
           END OF ts_input_document,
           tt_input_documents TYPE STANDARD TABLE OF ts_input_document
                              WITH KEY document_number.

    TYPES: BEGIN OF ts_result,
             success     TYPE abap_bool,
             fo_number   TYPE char35,
             plan_id     TYPE char22,
             message     TYPE string,
             error_count TYPE i,
           END OF ts_result.

    METHODS execute
      IMPORTING
        it_documents  TYPE tt_input_documents
        iv_vehicle_id TYPE char10
        iv_driver_id  TYPE char10
      RETURNING VALUE(rs_result) TYPE ts_result
      RAISING   zcx_tmpc_validation
                zcx_tmpc_bopf_error
                zcx_tmpc_technical.

  PRIVATE SECTION.

    DATA:
      mo_fu_finder   TYPE REF TO zcl_tmpc_fu_finder,
      mo_fu_validator TYPE REF TO zcl_tmpc_fu_validator,
      mo_cap_checker TYPE REF TO zcl_tmpc_capacity_checker,
      mo_fo_creator  TYPE REF TO zcl_tmpc_fo_creator,
      mo_fu_assigner TYPE REF TO zcl_tmpc_fu_assigner,
      mo_log_writer  TYPE REF TO zcl_tmpc_plan_log_writer,
      mv_plan_id     TYPE char22.

    METHODS initialize( ).
    METHODS generate_plan_id RETURNING VALUE(rv_id) TYPE char22.

ENDCLASS.

CLASS zcl_tmpc_plan_orchestrator IMPLEMENTATION.

  METHOD execute.
    " Gerar ID do planejamento
    mv_plan_id = generate_plan_id( ).

    " Instanciar colaboradores
    initialize( ).

    " ETAPA 1: Log inicial
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'DOC_SELECTED'
      iv_step_desc = 'Documentos selecionados'
      iv_status    = 'I'
      iv_message   = |{ lines( it_documents ) } documentos selecionados.|
    ).

    " ETAPA 2: Buscar Freight Units
    DATA lt_freight_units TYPE zcl_tmpc_fu_finder=>tt_freight_units.
    TRY.
      lt_freight_units = mo_fu_finder->find_by_documents( it_documents ).
      mo_log_writer->write(
        iv_plan_id   = mv_plan_id
        iv_step      = 'FU_SEARCH'
        iv_step_desc = 'Busca de Freight Units'
        iv_status    = 'S'
        iv_message   = |{ lines( lt_freight_units ) } FUs encontradas.|
      ).
    CATCH zcx_tmpc_fu_not_found INTO DATA(lx_fu_not_found).
      mo_log_writer->write(
        iv_plan_id    = mv_plan_id
        iv_step       = 'FU_SEARCH'
        iv_status     = 'E'
        iv_message    = lx_fu_not_found->get_text( )
        iv_tech_msg   = lx_fu_not_found->mv_detail
      ).
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = lx_fu_not_found->get_text( ).
    ENDTRY.

    " ETAPA 3: Validar FUs (duplicidade)
    TRY.
      mo_fu_validator->validate( lt_freight_units ).
      mo_log_writer->write(
        iv_plan_id   = mv_plan_id
        iv_step      = 'FU_VALIDATE_PLANNED'
        iv_status    = 'S'
        iv_message   = 'Nenhuma Freight Unit duplicada.'
      ).
    CATCH zcx_tmpc_fu_planned INTO DATA(lx_planned).
      mo_log_writer->write(
        iv_plan_id  = mv_plan_id
        iv_step     = 'FU_VALIDATE_PLANNED'
        iv_status   = 'E'
        iv_message  = lx_planned->get_text( )
      ).
      RAISE EXCEPTION lx_planned.
    ENDTRY.

    " ETAPA 4: Verificar capacidade
    DATA(ls_vehicle) = NEW zcl_tmpc_vehicle_handler( )->get_single( iv_vehicle_id ).
    DATA(ls_capacity) = mo_cap_checker->check(
      is_vehicle        = ls_vehicle
      it_freight_units  = lt_freight_units
    ).
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'CAPACITY_CHECK'
      iv_status    = COND #( WHEN ls_capacity-weight_pct > 95 THEN 'W' ELSE 'S' )
      iv_message   = |Peso: { ls_capacity-weight_pct }% / Volume: { ls_capacity-volume_pct }%.|
    ).

    IF ls_capacity-weight_pct > 100 OR ls_capacity-volume_pct > 100.
      RAISE EXCEPTION TYPE zcx_tmpc_cap_exceeded
        EXPORTING iv_message = 'Capacidade do veículo excedida.'.
    ENDIF.

    " ETAPA 5: Criar Freight Order
    DATA(lo_driver) = NEW zcl_tmpc_driver_handler( )->get_single( iv_driver_id ).
    DATA(ls_fo) = mo_fo_creator->create(
      is_vehicle  = ls_vehicle
      is_driver   = lo_driver
      iv_plan_id  = mv_plan_id
    ).
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'FO_CREATE'
      iv_status    = 'S'
      iv_message   = |FO { ls_fo-fo_number } criada.|
    ).

    " ETAPA 6: Atribuir FUs
    mo_fu_assigner->assign(
      iv_tor_id         = ls_fo-tor_id
      it_freight_units  = lt_freight_units
    ).
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'FU_ASSIGN'
      iv_status    = 'S'
      iv_message   = |{ lines( lt_freight_units ) } FUs atribuídas à FO.|
    ).

    " ETAPA 7: Gravar tabelas Z
    mo_log_writer->write_hdr(
      iv_plan_id    = mv_plan_id
      iv_tor_id     = ls_fo-tor_id
      iv_fo_number  = ls_fo-fo_number
      iv_vehicle_id = iv_vehicle_id
      iv_plate      = ls_vehicle-plate
      iv_driver_id  = iv_driver_id
      iv_driver_name = lo_driver-full_name
      iv_carrier_id  = ls_vehicle-carrier_id
      it_freight_units = lt_freight_units
    ).

    COMMIT WORK.

    rs_result = VALUE #(
      success   = abap_true
      fo_number = ls_fo-fo_number
      plan_id   = mv_plan_id
      message   = |Freight Order { ls_fo-fo_number } criada com sucesso.|
    ).
  ENDMETHOD.

  METHOD initialize.
    CREATE OBJECT mo_fu_finder.
    CREATE OBJECT mo_fu_validator.
    CREATE OBJECT mo_cap_checker.
    CREATE OBJECT mo_fo_creator.
    CREATE OBJECT mo_fu_assigner.
    CREATE OBJECT mo_log_writer.
  ENDMETHOD.

  METHOD generate_plan_id.
    DATA: lv_ts TYPE timestamp,
          lv_nr TYPE char10.
    GET TIME STAMP FIELD lv_ts.
    CALL FUNCTION 'NUMBER_GET_NEXT'
      EXPORTING
        nr_range_nr = '01'
        object      = 'ZTMPC_PL'
      IMPORTING
        number      = lv_nr.
    rv_id = 'TMPC' && lv_ts && lv_nr.
  ENDMETHOD.

ENDCLASS.
```

---

## 6. ZCL_TMPC_FU_FINDER — Busca de Freight Units

```abap
CLASS zcl_tmpc_fu_finder DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_freight_unit,
             tu_id       TYPE char35,
             tu_number   TYPE char35,
             document    TYPE char10,
             weight      TYPE quan,
             volume      TYPE quan,
             status      TYPE char4,
           END OF ts_freight_unit,
           tt_freight_units TYPE STANDARD TABLE OF ts_freight_unit
                            WITH KEY tu_id.

    METHODS find_by_documents
      IMPORTING it_documents         TYPE zcl_tmpc_plan_orchestrator=>tt_input_documents
      RETURNING VALUE(rt_fus)        TYPE tt_freight_units
      RAISING   zcx_tmpc_fu_not_found.

ENDCLASS.

CLASS zcl_tmpc_fu_finder IMPLEMENTATION.

  METHOD find_by_documents.
    DATA lt_doc_numbers TYPE RANGE OF char10.

    " Montar range de documentos
    LOOP AT it_documents INTO DATA(ls_doc).
      APPEND VALUE #( sign = 'I' option = 'EQ' low = ls_doc-document_number )
        TO lt_doc_numbers.
    ENDLOOP.

    " Buscar FUs via CDS (que lê tabelas TM standard)
    SELECT
        tu~tor_id,
        tu~tor_num,
        ref~ref_doc AS document,
        tu~gross_weight AS weight,
        tu~volume,
        tu~tor_status AS status
      FROM /scmtms/d_tu AS tu
      INNER JOIN /scmtms/d_torref AS ref
        ON ref~mandt  = tu~mandt
       AND ref~tu_id  = tu~tor_id
      INTO TABLE @rt_fus
      WHERE ref~ref_doc IN @lt_doc_numbers
        AND tu~mandt   = @sy-mandt.

    " Verificar se todos os documentos têm FU
    LOOP AT it_documents INTO DATA(ls_check).
      DATA(lv_found) = xsdbool( line_exists( rt_fus[ document = ls_check-document_number ] ) ).
      IF lv_found = abap_false.
        RAISE EXCEPTION TYPE zcx_tmpc_fu_not_found
          EXPORTING iv_document = ls_check-document_number.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
```

---

## 7. ZCL_TMPC_CAPACITY_CHECKER — Verificação de capacidade

```abap
CLASS zcl_tmpc_capacity_checker DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_capacity_result,
             weight_used  TYPE quan,
             volume_used  TYPE quan,
             weight_pct   TYPE p LENGTH 5 DECIMALS 2,
             volume_pct   TYPE p LENGTH 5 DECIMALS 2,
             traffic_light TYPE char1,  " G=verde, Y=amarelo, R=vermelho
           END OF ts_capacity_result.

    METHODS check
      IMPORTING
        is_vehicle       TYPE ztmpc_vehicle
        it_freight_units TYPE zcl_tmpc_fu_finder=>tt_freight_units
      RETURNING VALUE(rs_result) TYPE ts_capacity_result.

ENDCLASS.

CLASS zcl_tmpc_capacity_checker IMPLEMENTATION.

  METHOD check.
    " Somar pesos e volumes das FUs
    LOOP AT it_freight_units INTO DATA(ls_fu).
      rs_result-weight_used += ls_fu-weight.
      rs_result-volume_used += ls_fu-volume.
    ENDLOOP.

    " Calcular percentuais
    IF is_vehicle-capacity_weight > 0.
      rs_result-weight_pct = ( rs_result-weight_used / is_vehicle-capacity_weight ) * 100.
    ENDIF.
    IF is_vehicle-capacity_volume > 0.
      rs_result-volume_pct = ( rs_result-volume_used / is_vehicle-capacity_volume ) * 100.
    ENDIF.

    " Determinar semáforo (usa o maior percentual entre peso e volume)
    DATA(lv_max_pct) = nmax( val1 = rs_result-weight_pct val2 = rs_result-volume_pct ).

    " Ler limites da configuração
    DATA(lo_config) = NEW zcl_tmpc_config_handler( ).
    DATA(lv_warn_limit)  = CONV p( lo_config->get_param( 'MAX_CAPACITY_WARN' ) ).
    DATA(lv_block_limit) = CONV p( lo_config->get_param( 'MAX_CAPACITY_BLOCK' ) ).

    rs_result-traffic_light = SWITCH #( lv_max_pct
      WHEN lv_max_pct < lv_warn_limit  THEN 'G'   " Verde
      WHEN lv_max_pct < 95             THEN 'Y'   " Amarelo
      ELSE                                  'R'   " Vermelho
    ).
  ENDMETHOD.

ENDCLASS.
```

---

## 8. ZCL_TMPC_PLAN_LOG_WRITER — Gravação de logs

```abap
CLASS zcl_tmpc_plan_log_writer DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    METHODS write
      IMPORTING
        iv_plan_id   TYPE char22
        iv_step      TYPE char50
        iv_step_desc TYPE char100 OPTIONAL
        iv_status    TYPE char1
        iv_message   TYPE char255
        iv_tech_msg  TYPE char512 OPTIONAL.

    METHODS write_hdr
      IMPORTING
        iv_plan_id       TYPE char22
        iv_tor_id        TYPE char35
        iv_fo_number     TYPE char35
        iv_vehicle_id    TYPE char10
        iv_plate         TYPE char10
        iv_driver_id     TYPE char10
        iv_driver_name   TYPE char80
        iv_carrier_id    TYPE bu_partner
        it_freight_units TYPE zcl_tmpc_fu_finder=>tt_freight_units.

  PRIVATE SECTION.
    DATA mv_log_num TYPE numc6.

    METHODS next_log_num
      RETURNING VALUE(rv_num) TYPE numc6.
ENDCLASS.

CLASS zcl_tmpc_plan_log_writer IMPLEMENTATION.

  METHOD write.
    INSERT ztm_plan_log FROM VALUE #(
      mandt        = sy-mandt
      plan_id      = iv_plan_id
      log_num      = next_log_num( )
      step         = iv_step
      step_desc    = iv_step_desc
      status       = iv_status
      message      = iv_message
      tech_message = iv_tech_msg
      created_by   = sy-uname
      created_at   = cl_abap_context_info=>get_system_date( ) && cl_abap_context_info=>get_system_time( )
    ).
  ENDMETHOD.

  METHOD write_hdr.
    " Calcular totais dos itens
    DATA(lv_total_weight) = REDUCE #( INIT n = CONV quan( 0 )
      FOR fu IN it_freight_units NEXT n = n + fu-weight ).
    DATA(lv_total_volume) = REDUCE #( INIT n = CONV quan( 0 )
      FOR fu IN it_freight_units NEXT n = n + fu-volume ).

    " Gravar cabeçalho
    INSERT ztm_plan_hdr FROM VALUE #(
      mandt        = sy-mandt
      plan_id      = iv_plan_id
      tor_id       = iv_tor_id
      fo_number    = iv_fo_number
      vehicle_id   = iv_vehicle_id
      plate        = iv_plate
      driver_id    = iv_driver_id
      driver_name  = iv_driver_name
      carrier_id   = iv_carrier_id
      total_weight = lv_total_weight
      total_volume = lv_total_volume
      status       = 'FU_ASSIGNED'
      created_by   = sy-uname
      created_at   = cl_abap_context_info=>get_system_date( ) && cl_abap_context_info=>get_system_time( )
    ).

    " Gravar itens
    DATA lv_item_num TYPE numc6.
    LOOP AT it_freight_units INTO DATA(ls_fu).
      lv_item_num += 1.
      INSERT ztm_plan_item FROM VALUE #(
        mandt    = sy-mandt
        plan_id  = iv_plan_id
        item_num = lv_item_num
        fu_number = ls_fu-tu_number
        delivery  = ls_fu-document
        weight    = ls_fu-weight
        volume    = ls_fu-volume
        status    = 'FU_ASSIGNED'
      ).
    ENDLOOP.
  ENDMETHOD.

  METHOD next_log_num.
    mv_log_num += 1.
    rv_num = mv_log_num.
  ENDMETHOD.

ENDCLASS.
```

---

## 9. ZCL_TMPC_COST_READER — Leitura de custos standard

```abap
CLASS zcl_tmpc_cost_reader DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_freight_cost,
             tor_id      TYPE char35,
             charge_type TYPE char10,
             charge_desc TYPE char50,
             amount      TYPE curr,
             currency    TYPE waers,
             calc_base   TYPE char50,
             carrier_id  TYPE bu_partner,
             calc_status TYPE char4,
             calc_date   TYPE dats,
           END OF ts_freight_cost,
           tt_freight_costs TYPE STANDARD TABLE OF ts_freight_cost.

    METHODS get_fo_costs
      IMPORTING iv_tor_id           TYPE char35
      RETURNING VALUE(rt_costs)     TYPE tt_freight_costs.

ENDCLASS.

CLASS zcl_tmpc_cost_reader IMPLEMENTATION.

  METHOD get_fo_costs.
    " Buscar custos da tabela standard de charges do SAP TM
    " /SCMTMS/D_FRCHTCHR contém os encargos calculados da FO
    SELECT
        tor_id,
        charge_type,
        charge_desc,
        amount,
        currency,
        calc_base,
        carrier_id,
        calc_status,
        calc_date
      FROM /scmtms/d_frchtchr
      INTO TABLE @rt_costs
      WHERE mandt  = @sy-mandt
        AND tor_id = @iv_tor_id.

    " Caso os custos estejam em estrutura BOPF diferente,
    " usar o BOPF read:
    " DATA(lo_bopf_svc) = /bobf/cl_frw_factory=>get_service_manager( '/SCMTMS/TOR' ).
    " lo_bopf_svc->retrieve( ... CHARGE_NODE ... )
  ENDMETHOD.

ENDCLASS.
```

---

## 10. ZCL_TMPC_ODATA_HELPER — Utilitário OData

```abap
CLASS zcl_tmpc_odata_helper DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_filters,
             status      TYPE char1,
             carrier_id  TYPE bu_partner,
             plate       TYPE char10,
             vehicle_id  TYPE char10,
             driver_id   TYPE char10,
             ship_point  TYPE char4,
             date_from   TYPE dats,
             date_to     TYPE dats,
           END OF ts_filters.

    CLASS-METHODS extract_filters
      IMPORTING it_filter_select_options TYPE /iwbep/t_mgw_select_option
      RETURNING VALUE(rs_filters)        TYPE ts_filters.

    CLASS-METHODS get_nav_key
      IMPORTING
        it_navigation_path TYPE /iwbep/t_mgw_navigation_path
        iv_entity_name     TYPE string
        iv_property        TYPE string
      RETURNING VALUE(rv_key) TYPE string.

ENDCLASS.

CLASS zcl_tmpc_odata_helper IMPLEMENTATION.

  METHOD extract_filters.
    LOOP AT it_filter_select_options INTO DATA(ls_opt).
      DATA(lv_value) = ls_opt-select_options[ 1 ]-low.
      CASE ls_opt-property.
        WHEN 'Status'.      rs_filters-status     = lv_value.
        WHEN 'CarrierId'.   rs_filters-carrier_id = lv_value.
        WHEN 'Plate'.       rs_filters-plate      = lv_value.
        WHEN 'VehicleId'.   rs_filters-vehicle_id = lv_value.
        WHEN 'DriverId'.    rs_filters-driver_id  = lv_value.
        WHEN 'ShippingPoint'. rs_filters-ship_point = lv_value.
        WHEN 'DateFrom'.    rs_filters-date_from  = lv_value.
        WHEN 'DateTo'.      rs_filters-date_to    = lv_value.
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_nav_key.
    DATA(ls_nav) = it_navigation_path[ source_entity_name = iv_entity_name ].
    rv_key = ls_nav-source_entity_key[ name = iv_property ]-value.
  ENDMETHOD.

ENDCLASS.
```

---

## 11. Sequência de criação no SAP

```
[ ] 1. Criar classes de exceção (ZCX_*) — SE24
        Ordem: ZCX_TMPC_BASE → filhas

[ ] 2. Criar interfaces (ZIF_*)
        ZIF_TMPC_HANDLER

[ ] 3. Criar classes auxiliares (sem dependências entre si)
        ZCL_TMPC_CONFIG_HANDLER
        ZCL_TMPC_ODATA_HELPER
        ZCL_TMPC_PLAN_LOG_WRITER

[ ] 4. Criar classes de cadastro
        ZCL_TMPC_VEHICLE_HANDLER
        ZCL_TMPC_DRIVER_HANDLER

[ ] 5. Criar classes de planejamento (dependem das anteriores)
        ZCL_TMPC_FU_FINDER
        ZCL_TMPC_FU_VALIDATOR
        ZCL_TMPC_CAPACITY_CHECKER
        ZCL_TMPC_FO_CREATOR (depende do BOPF — criar após etapa BOPF)
        ZCL_TMPC_FU_ASSIGNER (idem)

[ ] 6. Criar orquestrador (depende de todas)
        ZCL_TMPC_PLAN_ORCHESTRATOR

[ ] 7. Criar classes de consulta
        ZCL_TMPC_FO_READER
        ZCL_TMPC_COST_READER

[ ] 8. Ativar todas as classes
[ ] 9. Executar testes unitários (ABAP Unit)
[ ] 10. Transportar no pacote ZTMPC_ABAP
```
