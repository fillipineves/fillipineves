"! <p class="shorttext synchronized">TM Cockpit - Orquestrador do Planejamento</p>
"! Coordena todas as etapas do fluxo PLANEJAR:
"! busca FUs → valida → verifica capacidade → cria FO → atribui FUs → grava logs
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
      mo_fu_finder    TYPE REF TO zcl_tmpc_fu_finder,
      mo_fu_validator TYPE REF TO zcl_tmpc_fu_validator,
      mo_cap_checker  TYPE REF TO zcl_tmpc_capacity_checker,
      mo_fo_creator   TYPE REF TO zcl_tmpc_fo_creator,
      mo_fu_assigner  TYPE REF TO zcl_tmpc_fu_assigner,
      mo_log_writer   TYPE REF TO zcl_tmpc_plan_log_writer,
      mv_plan_id      TYPE char22.

    METHODS initialize.
    METHODS generate_plan_id RETURNING VALUE(rv_id) TYPE char22.

ENDCLASS.

CLASS zcl_tmpc_plan_orchestrator IMPLEMENTATION.

  METHOD execute.
    mv_plan_id = generate_plan_id( ).
    initialize( ).

    " Etapa 1: Documentos selecionados
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'DOC_SELECTED'
      iv_step_desc = 'Documentos selecionados'
      iv_status    = 'I'
      iv_message   = |{ lines( it_documents ) } documentos selecionados.|
    ).

    " Etapa 2: Buscar Freight Units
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
        iv_plan_id   = mv_plan_id
        iv_step      = 'FU_SEARCH'
        iv_step_desc = 'Busca de Freight Units'
        iv_status    = 'E'
        iv_message   = lx_fu_not_found->get_text( )
        iv_tech_msg  = lx_fu_not_found->mv_detail
      ).
      RAISE EXCEPTION TYPE zcx_tmpc_validation
        EXPORTING iv_message = lx_fu_not_found->get_text( ).
    ENDTRY.

    " Etapa 3: Validar FUs
    TRY.
      mo_fu_validator->validate( lt_freight_units ).
      mo_log_writer->write(
        iv_plan_id   = mv_plan_id
        iv_step      = 'FU_VALIDATE_PLANNED'
        iv_step_desc = 'Validação: FU já planejada'
        iv_status    = 'S'
        iv_message   = 'Nenhuma Freight Unit duplicada.'
      ).
    CATCH zcx_tmpc_fu_planned INTO DATA(lx_planned).
      mo_log_writer->write(
        iv_plan_id   = mv_plan_id
        iv_step      = 'FU_VALIDATE_PLANNED'
        iv_status    = 'E'
        iv_message   = lx_planned->get_text( )
      ).
      RAISE EXCEPTION lx_planned.
    ENDTRY.

    " Etapa 4: Verificar capacidade
    DATA(lo_veh_handler) = NEW zcl_tmpc_vehicle_handler( ).
    DATA(ls_vehicle) = lo_veh_handler->get_single( iv_vehicle_id ).
    DATA(ls_capacity) = mo_cap_checker->check(
      is_vehicle       = ls_vehicle
      it_freight_units = lt_freight_units
    ).
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'CAPACITY_CHECK'
      iv_step_desc = 'Verificação de capacidade'
      iv_status    = COND #( WHEN ls_capacity-weight_pct > 95 THEN 'W' ELSE 'S' )
      iv_message   = |Peso: { ls_capacity-weight_pct }% / Volume: { ls_capacity-volume_pct }%.|
    ).

    IF ls_capacity-weight_pct > 100 OR ls_capacity-volume_pct > 100.
      RAISE EXCEPTION TYPE zcx_tmpc_cap_exceeded
        EXPORTING iv_message = 'Capacidade do veículo excedida (100%).'.
    ENDIF.

    " Etapa 5: Criar Freight Order via BOPF
    DATA(lo_drv_handler) = NEW zcl_tmpc_driver_handler( ).
    DATA(ls_driver) = lo_drv_handler->get_single( iv_driver_id ).
    DATA(ls_fo) = mo_fo_creator->create(
      is_vehicle = ls_vehicle
      is_driver  = ls_driver
      iv_plan_id = mv_plan_id
    ).
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'FO_CREATE'
      iv_step_desc = 'Criação da Freight Order'
      iv_status    = 'S'
      iv_message   = |FO { ls_fo-fo_number } criada com sucesso.|
    ).

    " Etapa 6: Atribuir FUs à FO
    mo_fu_assigner->assign(
      iv_tor_id        = ls_fo-tor_id
      it_freight_units = lt_freight_units
    ).
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'FU_ASSIGN'
      iv_step_desc = 'Atribuição de Freight Units'
      iv_status    = 'S'
      iv_message   = |{ lines( lt_freight_units ) } FUs atribuídas à FO { ls_fo-fo_number }.|
    ).

    " Etapa 7: Gravar tabelas Z (HDR + ITEM)
    mo_log_writer->write_hdr(
      iv_plan_id       = mv_plan_id
      iv_tor_id        = ls_fo-tor_id
      iv_fo_number     = ls_fo-fo_number
      iv_vehicle_id    = iv_vehicle_id
      iv_plate         = ls_vehicle-plate
      iv_driver_id     = iv_driver_id
      iv_driver_name   = ls_driver-full_name
      iv_carrier_id    = ls_vehicle-carrier_id
      it_freight_units = lt_freight_units
    ).
    mo_log_writer->write(
      iv_plan_id   = mv_plan_id
      iv_step      = 'HDR_SAVE'
      iv_step_desc = 'Gravação tabelas Z'
      iv_status    = 'S'
      iv_message   = 'ZTM_PLAN_HDR e ZTM_PLAN_ITEM gravados.'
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
