CLASS ltcl_cancel_credit_api_helper DEFINITION DEFERRED.
CLASS zcl_cancel_credit_api_helper DEFINITION LOCAL FRIENDS ltcl_cancel_credit_api_helper.

" Fake Implementations for Tech Request Class
CLASS lcl_tech_req_double DEFINITION.
  PUBLIC SECTION.
    INTERFACES /iwbep/if_mgw_req_entityset.
ENDCLASS.


CLASS lcl_tech_req_double IMPLEMENTATION.
  METHOD /iwbep/if_mgw_req_entityset~get_entity_type_name.
    rv_entity_type = zcl_zgw_cancel_credit__mpc=>gc_subscriptionresponse.
  ENDMETHOD.

  METHOD /iwbep/if_mgw_req_entityset~get_filter.
    DATA(lv_current_date) = sy-datum.
    lv_current_date += 1.

    DATA(lv_rsd) = |{ lv_current_date+4(2) }/{ lv_current_date+6(2) }/{ lv_current_date+0(4) }|.

    DATA(lt_filter_select_options) = VALUE /iwbep/t_mgw_select_option(
        ( property       = 'SUBSCRIPTION_ID'
          select_options = VALUE /iwbep/t_cod_select_options( ( sign = 'I' option = 'EQ' low = 'INT_TEST' ) ) )
        ( property       = 'REQUESTED_START_DATE'
          select_options = VALUE /iwbep/t_cod_select_options( ( sign = 'I' option = 'EQ' low = lv_rsd ) ) )
        ( property       = 'TRANSACTION_ID'
          select_options = VALUE /iwbep/t_cod_select_options( ( sign = 'I' option = 'EQ' low = 'TRAN_ID' ) ) ) ).

    ro_filter = NEW /iwbep/cl_mgw_req_filter( it_filter_select_options = lt_filter_select_options
                                              iv_filter_string         = space ).
  ENDMETHOD.
ENDCLASS.


" Fake Implementation for Utils Class
CLASS lcl_utils_double DEFINITION INHERITING FROM zcl_utils.

  PUBLIC SECTION.
    METHODS fetch_config REDEFINITION.
ENDCLASS.


CLASS lcl_utils_double IMPLEMENTATION.
  METHOD fetch_config.
    rt_config = VALUE #( instanceid = 'ITEM_1'
                         ( configname = 'CIS_CC_BILL_MODEL'      configvalue = 'MONTHLY' )
                         ( configname = 'CIS_CC_BOM_LEVEL'       ConfigValue = 'Minor' )
                         ( configname = 'CIS_CC_CHARGE_TYPE'     configvalue = 'Recurring' )
                         ( ConfigName = 'CIS_CC_PREV_BILL_DATE'  ConfigValue = '20250131' )
                         ( configname = 'CIS_CC_CREDIT_STRING1'  configvalue = 'C1_NM15012025-15072025=1989.21' )
                         ( configname = 'CIS_PRICING_TERM'       configvalue = '1.00' )
                         ( configname = 'CIS_CC_NET_PRICE'       configvalue = '3.23' )
                         ( configname = 'CIS_CC_QTY'             configvalue = '1241.00' )
                         ( configname = 'CIS_CC_BASE_START_DATE' configvalue = '20250115' ) ).
  ENDMETHOD.
ENDCLASS.


" Fake Implementation for DBA Class
CLASS lcl_dba_double DEFINITION INHERITING FROM zcl_cancel_credit_dba.

  PUBLIC SECTION.
    METHODS fetch_item_data        REDEFINITION.
    METHODS fetch_rules_data       REDEFINITION.
    METHODS fetch_appointment_data REDEFINITION.
ENDCLASS.


CLASS lcl_dba_double IMPLEMENTATION.
  METHOD fetch_appointment_data.
    rt_appt = VALUE #( appl_guid = 'A0010A0A02221EED9EFA7E346A880222'
                       ( appt_type = 'ISTRUNTMEND' tst_from = '20280115080000' )
                       ( appt_type = 'CONTSTART'   tst_from = '20250115080000' ) ).
  ENDMETHOD.

  METHOD fetch_item_data.
    rt_item_data = VALUE #( ( zz1_subscriptionrefid_sri  = 'SUBSRS123'
                              zz1_subscrid_sri           = 'INT_TEST'
                              item_guid                  = 'A0010A0A02221EED9EFA7E346A880222'
                              int_obj_no                 = 'ITEM_1'
                              zz1_extitemref_sri         = 'TEST_EXT'
                              zz1_topmodellinerefnum_sri = 'TEST_TOP'
                              zz1_parentlinerefno_sri    = 'PARENT1'
                              ordered_prod               = 'E3N-TEST' ) ).
  ENDMETHOD.

  METHOD fetch_rules_data.
    rt_rules = VALUE #( prog = 'ZCPQ_SQL_QUOT_CHAR'
                        data = 'STRING'
                        ( field1 = 'CIS_CC_CREDIT_STRING1' )
                        ( field1 = 'CIS_CC_CREDIT_STRING2' ) ).
  ENDMETHOD.
ENDCLASS.


CLASS ltcl_cancel_credit_api_helper DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA go_cut TYPE REF TO zcl_cancel_credit_api_helper. " Class under test

    " Hook Methods
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.

    METHODS setup.
    METHODS teardown.

    " UTMs for get_expanded_entity
    METHODS test_get_expanded_entity FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_cancel_credit_api_helper IMPLEMENTATION.
  METHOD class_setup.
  ENDMETHOD.

  METHOD class_teardown.
  ENDMETHOD.

  METHOD setup.
    go_cut = NEW zcl_cancel_credit_api_helper( io_utils = NEW lcl_utils_double( )
                                               io_dba   = NEW lcl_dba_double( ) ).
  ENDMETHOD.

  METHOD teardown.
    CLEAR go_cut.
  ENDMETHOD.

  METHOD test_get_expanded_entity.
    TRY.
        go_cut->get_expanded_entity( EXPORTING io_tech_request_context = NEW lcl_tech_req_double( )
                                     IMPORTING es_deep_entity          = DATA(ls_deep_entity) ).
        " Assert that the deep entity is populated correctly
        cl_abap_unit_assert=>assert_not_initial( act = ls_deep_entity ).
      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(lx_exception).
        cl_abap_unit_assert=>fail( msg = lx_exception->get_text( ) ).
      CATCH /iwbep/cx_mgw_tech_exception INTO DATA(lx_tech_exception).
        cl_abap_unit_assert=>fail( msg = lx_tech_exception->get_text( ) ).
      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = lx_utils->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
