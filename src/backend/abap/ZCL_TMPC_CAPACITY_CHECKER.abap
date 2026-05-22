"! <p class="shorttext synchronized">TM Cockpit - Verificação de capacidade do veículo</p>
CLASS zcl_tmpc_capacity_checker DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES: BEGIN OF ts_capacity_result,
             weight_used   TYPE quan,
             volume_used   TYPE quan,
             weight_pct    TYPE p LENGTH 5 DECIMALS 2,
             volume_pct    TYPE p LENGTH 5 DECIMALS 2,
             traffic_light TYPE char1,
           END OF ts_capacity_result.

    METHODS check
      IMPORTING
        is_vehicle       TYPE ztmpc_vehicle
        it_freight_units TYPE zcl_tmpc_fu_finder=>tt_freight_units
      RETURNING VALUE(rs_result) TYPE ts_capacity_result.

ENDCLASS.

CLASS zcl_tmpc_capacity_checker IMPLEMENTATION.

  METHOD check.
    LOOP AT it_freight_units INTO DATA(ls_fu).
      rs_result-weight_used += ls_fu-weight.
      rs_result-volume_used += ls_fu-volume.
    ENDLOOP.

    IF is_vehicle-capacity_weight > 0.
      rs_result-weight_pct = ( rs_result-weight_used / is_vehicle-capacity_weight ) * 100.
    ENDIF.
    IF is_vehicle-capacity_volume > 0.
      rs_result-volume_pct = ( rs_result-volume_used / is_vehicle-capacity_volume ) * 100.
    ENDIF.

    DATA(lv_max_pct) = nmax( val1 = rs_result-weight_pct val2 = rs_result-volume_pct ).

    DATA(lo_config) = NEW zcl_tmpc_config_handler( ).
    DATA(lv_warn_limit) = CONV p( lo_config->get_param( 'MAX_CAPACITY_WARN' ) ).

    rs_result-traffic_light = COND #(
      WHEN lv_max_pct < lv_warn_limit THEN 'G'
      WHEN lv_max_pct < 95            THEN 'Y'
      ELSE                                 'R'
    ).
  ENDMETHOD.

ENDCLASS.
