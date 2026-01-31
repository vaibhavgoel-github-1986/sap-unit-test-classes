CLASS ltc_utils_test DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    CLASS-DATA go_cds_test_double TYPE REF TO if_cds_test_environment.

    DATA go_cut TYPE REF TO zcl_utils.

    " Setup / Teardown
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.

    METHODS setup.
    METHODS teardown.

    " UTMs for `fetch_config`
    METHODS test_fc_valid_item_input  FOR TESTING.
    METHODS test_fc_missing_input     FOR TESTING.
    METHODS test_fc_duplicate_config  FOR TESTING.
    METHODS test_fc_no_data_found     FOR TESTING.

    " UTMs for `fetch_mat_charac`
    METHODS test_fmc_valid_item_input FOR TESTING.
    METHODS test_fmc_duplicate_config FOR TESTING.
    METHODS test_fmc_no_data_found    FOR TESTING.

    " UTM Coverage for `convert_billing_model_to_ext`
    METHODS test_bill_model_ext       FOR TESTING.

    " UTMs for `calc_charge_cycle_end_date`
    METHODS test_bdom_31_feb_case     FOR TESTING.
    METHODS test_start_lt_bdom        FOR TESTING.
    METHODS test_start_ge_bdom        FOR TESTING.
    METHODS test_quarterly_model      FOR TESTING.
    METHODS test_annual_model         FOR TESTING.
    METHODS test_prepaid_model        FOR TESTING.
    METHODS test_exceeds_contract_end FOR TESTING.

    " UTMs for `generate_charge_cycles`
    METHODS test_gcc_monthly_cycles   FOR TESTING.
    METHODS test_gcc_quarterly_cycles FOR TESTING.
    METHODS test_gcc_annual_cycles    FOR TESTING.
    METHODS test_gcc_edge_cases       FOR TESTING.

    " UTMs for `calc_scale`
    METHODS test_calc_scale_full      FOR TESTING.
    METHODS test_calc_scale_partial   FOR TESTING.

    " UTMs for `get_billing_interval`
    METHODS test_gbi_valid_models     FOR TESTING.
    METHODS test_gbi_invalid_model    FOR TESTING.

    " UTMs for `to_valid_bdom_date`
    METHODS test_valid_bdom_date      FOR TESTING.
    METHODS test_invalid_bdom_date    FOR TESTING.

    " Create Mock Data for Test Doubles
    METHODS create_mock_data.

ENDCLASS.


CLASS ltc_utils_test IMPLEMENTATION.
  METHOD class_setup.
    go_cds_test_double = cl_cds_test_environment=>create_for_multiple_cds(
                             i_for_entities = VALUE #( i_select_base_dependencies = abap_false
                                                       ( i_for_entity = 'ZCDS_C_MAT_CHARAC' )
                                                       ( i_for_entity = 'ZCDS_C_CIS_CC_PARAMS' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_cds_test_double->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_cut = NEW zcl_utils( ).
    go_cds_test_double->clear_doubles( ).
  ENDMETHOD.

  METHOD teardown.
    CLEAR go_cut.
  ENDMETHOD.

  METHOD create_mock_data.
    DATA lt_config_data TYPE STANDARD TABLE OF zcds_c_config_data.

    lt_config_data = VALUE #( ( instanceid = '000000000000500001' configname = 'Config1' ConfigValue = 'A' ) ).
    go_cds_test_double->insert_test_data( lt_config_data ).

    DATA lt_mat_charac_data TYPE STANDARD TABLE OF zcds_i_mat_charac.

    lt_mat_charac_data = VALUE #( ( objek = 'PRODUCT1' atnam = 'Charac1' atwrt = 'A' ) ).
    go_cds_test_double->insert_test_data( lt_mat_charac_data ).
  ENDMETHOD.

  METHOD test_fc_valid_item_input.
    " Setup test data
    create_mock_data( ).

    TRY.
        DATA(lt_config) = go_cut->fetch_config(
                              it_item_data = VALUE #( ( item_guid  = '42010A0A02221EED9EFA7E595BE20C65'
                                                        int_obj_no = '000000000000500001' ) ) ).
      CATCH zcx_utils.
        cl_abap_unit_assert=>fail( 'Unexpected exception during data fetch' ).
    ENDTRY.

    " Assert config was returned
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_config )
                                        msg = 'Expected 1 config record' ).
  ENDMETHOD.

  METHOD test_fc_missing_input.
    TRY.
        go_cut->fetch_config( it_item_data = VALUE #( ) ).
        cl_abap_unit_assert=>fail( 'Expected missing_input exception not raised' ).
      CATCH zcx_utils INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( exp = zcx_utils=>missing_input-msgno
                                            act = lx->if_t100_message~t100key-msgno
                                            msg = 'Expected MISSING_INPUT' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_fc_duplicate_config.
    DATA lt_config_data TYPE STANDARD TABLE OF zcds_c_config_data.

    lt_config_data = VALUE #( instanceid = '000000000000500001'
                              configname = 'Config1'
                              ( ConfigValue = 'test1' )
                              ( ConfigValue = 'test2' ) ).

    go_cds_test_double->insert_test_data( lt_config_data ).

    TRY.
        go_cut->fetch_config( it_item_data = VALUE #( ( item_guid  = '42010A0A02221EED9EFA7E595BE20C65'
                                                        int_obj_no = '000000000000500001' ) ) ).
        cl_abap_unit_assert=>fail( 'Expected DUPLICATE_CONFIG exception not raised' ).
      CATCH zcx_utils INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( exp = zcx_utils=>duplicate_config-msgno
                                            act = lx->if_t100_message~t100key-msgno
                                            msg = 'Expected DUPLICATE_CONFIG exception' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_fc_no_data_found.
    DATA(lt_item_data) = VALUE zcl_utils=>gtt_item_data( ( item_guid  = '42010A0A02221EED9EFA7E595BE20C65'
                                                           int_obj_no = '000000000000500001' ) ).

    TRY.
        go_cut->fetch_config( it_item_data = lt_item_data ).
        cl_abap_unit_assert=>fail( 'Expected NO_DATA_FOUND exception not raised' ).
      CATCH zcx_utils INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( exp = zcx_utils=>no_data_found-msgno
                                            act = lx->if_t100_message~t100key-msgno
                                            msg = 'Expected NO_DATA_FOUND' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_bdom_31_feb_case.
    DATA(lv_date) = go_cut->calc_charge_cycle_end_date( iv_req_start_date  = '20240201'
                                                        iv_bdom            = '31'
                                                        iv_term_start_date = '20240131'
                                                        iv_term_end_date   = '20241231'
                                                        iv_billing_model   = 'MONTHLY BILLING' ).

    cl_abap_unit_assert=>assert_equals( exp = '20240228'
                                        act = lv_date
                                        msg = 'Failed: BDOM 31 on Feb should default to month end' ).
  ENDMETHOD.

  METHOD test_start_lt_bdom.
    DATA(lv_date) = go_cut->calc_charge_cycle_end_date( iv_req_start_date  = '20240501'
                                                        iv_bdom            = '20'
                                                        iv_term_start_date = '20240415'
                                                        iv_term_end_date   = '20241231'
                                                        iv_billing_model   = 'MONTHLY BILLING' ).

    cl_abap_unit_assert=>assert_equals( exp = '20240519'
                                        act = lv_date
                                        msg = 'Failed: Start < BDOM date case' ).
  ENDMETHOD.

  METHOD test_start_ge_bdom.
    DATA(lv_date) = go_cut->calc_charge_cycle_end_date( iv_req_start_date  = '20240501'
                                                        iv_bdom            = '05'
                                                        iv_term_start_date = '20240407'
                                                        iv_term_end_date   = '20241231'
                                                        iv_billing_model   = 'MONTHLY BILLING' ).

    cl_abap_unit_assert=>assert_equals( exp = '20240504'
                                        act = lv_date
                                        msg = 'Failed: Start >= BDOM date case' ).
  ENDMETHOD.

  METHOD test_quarterly_model.
    DATA(lv_date) = go_cut->calc_charge_cycle_end_date( iv_req_start_date  = '20240601'
                                                        iv_bdom            = '01'
                                                        iv_term_start_date = '20240101'
                                                        iv_term_end_date   = '20250101'
                                                        iv_billing_model   = 'QUARTERLY BILLING' ).

    cl_abap_unit_assert=>assert_equals( exp = '20240630'
                                        act = lv_date
                                        msg = 'Failed: Quarterly billing calculation' ).
  ENDMETHOD.

  METHOD test_annual_model.
    DATA(lv_date) = go_cut->calc_charge_cycle_end_date( iv_req_start_date  = '20241215'
                                                        iv_bdom            = '15'
                                                        iv_term_start_date = '20230101'
                                                        iv_term_end_date   = '20251231'
                                                        iv_billing_model   = 'ANNUAL BILLING' ).

    cl_abap_unit_assert=>assert_equals( exp = '20251214'
                                        act = lv_date
                                        msg = 'Failed: Annual billing model case' ).
  ENDMETHOD.

  METHOD test_prepaid_model.
    DATA(lv_date) = go_cut->calc_charge_cycle_end_date( iv_req_start_date  = '20241215'
                                                        iv_bdom            = '15'
                                                        iv_term_start_date = '20230101'
                                                        iv_term_end_date   = '20251231'
                                                        iv_billing_model   = 'PREPAID TERM' ).

    cl_abap_unit_assert=>assert_equals( exp = '20251230'
                                        act = lv_date
                                        msg = 'Failed: Prepaid billing model case' ).
  ENDMETHOD.

  METHOD test_exceeds_contract_end.
    DATA(lv_date) = go_cut->calc_charge_cycle_end_date( iv_req_start_date  = '20251201'
                                                        iv_bdom            = '01'
                                                        iv_term_start_date = '20240101'
                                                        iv_term_end_date   = '20251215'
                                                        iv_billing_model   = 'MONTHLY BILLING' ).

    cl_abap_unit_assert=>assert_equals( exp = '20251214'
                                        act = lv_date
                                        msg = 'Failed: Should not exceed contract end date' ).
  ENDMETHOD.

  METHOD test_bill_model_ext.
    " Test Monthly Billing Model
    DATA(lv_result) = go_cut->convert_billing_model_to_ext( zif_constants=>gc_bill_model_cc-monthly ).
    cl_abap_unit_assert=>assert_equals( exp = zif_constants=>gc_bill_model_ext-monthly
                                        act = lv_result
                                        msg = 'Monthly billing model conversion failed' ).

    " Test Quarterly Billing Model
    lv_result = go_cut->convert_billing_model_to_ext( zif_constants=>gc_bill_model_cc-quarterly ).
    cl_abap_unit_assert=>assert_equals( exp = zif_constants=>gc_bill_model_ext-quarterly
                                        act = lv_result
                                        msg = 'Quarterly billing model conversion failed' ).

    " Test Halfyearly Billing Model
    lv_result = go_cut->convert_billing_model_to_ext( zif_constants=>gc_bill_model_cc-halfyearly ).
    cl_abap_unit_assert=>assert_equals( exp = zif_constants=>gc_bill_model_ext-halfyearly
                                        act = lv_result
                                        msg = 'Halfyearly billing model conversion failed' ).

    " Test Annual Billing Model
    lv_result = go_cut->convert_billing_model_to_ext( zif_constants=>gc_bill_model_cc-annual ).
    cl_abap_unit_assert=>assert_equals( exp = zif_constants=>gc_bill_model_ext-annual
                                        act = lv_result
                                        msg = 'Annual billing model conversion failed' ).

    " Test Prepaid Billing Model
    lv_result = go_cut->convert_billing_model_to_ext( zif_constants=>gc_bill_model_cc-prepaid ).
    cl_abap_unit_assert=>assert_equals( exp = zif_constants=>gc_bill_model_ext-prepaid
                                        act = lv_result
                                        msg = 'Prepaid billing model conversion failed' ).

    " Test Unknown Billing Model
    lv_result = go_cut->convert_billing_model_to_ext( 'UNKNOWN' ).
    cl_abap_unit_assert=>assert_initial( act = lv_result
                                         msg = 'Unknown billing model should result in initial value' ).
  ENDMETHOD.

  METHOD test_fmc_valid_item_input.
    " Setup test data
    create_mock_data( ).

    TRY.
        DATA(lt_mat_charac) = go_cut->fetch_mat_charac(
                                  it_item_data = VALUE #( ( item_guid    = '42010A0A02221EED9EFA7E595BE20C65'
                                                            ordered_prod = 'PRODUCT1' ) ) ).
      CATCH zcx_utils.
        cl_abap_unit_assert=>fail( 'Unexpected exception during data fetch' ).
    ENDTRY.

    " Assert material characteristics were returned
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( lt_mat_charac )
                                        msg = 'Expected 1 material characteristic record' ).
  ENDMETHOD.

  METHOD test_fmc_duplicate_config.
    DATA lt_mat_charac_data TYPE STANDARD TABLE OF zcds_i_mat_charac.

    lt_mat_charac_data = VALUE #( objek = 'PRODUCT1'
                                  atnam = 'Charac1'
                                  ( atwrt = 'test1' )
                                  ( atwrt = 'test2' ) ).

    go_cds_test_double->insert_test_data( lt_mat_charac_data ).

    TRY.
        go_cut->fetch_mat_charac( it_item_data = VALUE #( ( item_guid    = '42010A0A02221EED9EFA7E595BE20C65'
                                                            ordered_prod = 'PRODUCT1' ) ) ).
        cl_abap_unit_assert=>fail( 'Expected DUPLICATE_CONFIG exception not raised' ).
      CATCH zcx_utils INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( exp = zcx_utils=>duplicate_config-msgno
                                            act = lx->if_t100_message~t100key-msgno
                                            msg = 'Expected DUPLICATE_CONFIG exception' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_fmc_no_data_found.
    DATA(lt_item_data) = VALUE zcl_utils=>gtt_item_data( ( item_guid    = '42010A0A02221EED9EFA7E595BE20C65'
                                                           ordered_prod = 'PRODUCT1' ) ).

    TRY.
        go_cut->fetch_mat_charac( it_item_data = lt_item_data ).
        cl_abap_unit_assert=>fail( 'Expected NO_DATA_FOUND exception not raised' ).
      CATCH zcx_utils INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( exp = zcx_utils=>no_data_found-msgno
                                            act = lx->if_t100_message~t100key-msgno
                                            msg = 'Expected NO_DATA_FOUND' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_gcc_monthly_cycles.
    " Test generation of monthly billing cycles
    TRY.
        DATA(lt_cycles) = go_cut->generate_charge_cycles( iv_bdom            = '15'
                                                          iv_term_start_date = '20240101'
                                                          iv_term_end_date   = '20240401'
                                                          iv_billing_model   = 'MONTHLY BILLING' ).

        " Should generate 3 full monthly cycles
        cl_abap_unit_assert=>assert_equals( exp = 4
                                            act = lines( lt_cycles )
                                            msg = 'Should generate 3 monthly cycles for Q1' ).

        " First cycle should start on term start date
        cl_abap_unit_assert=>assert_equals( exp = '20240101'
                                            act = lt_cycles[ 1 ]-start_date
                                            msg = 'First cycle should start on term start date' ).

        " Last cycle should end day before term end date
        cl_abap_unit_assert=>assert_equals( exp = '20240314'
                                            act = lt_cycles[ 3 ]-end_date
                                            msg = 'Last cycle should end day before term end date' ).

        " Check group IDs assigned correctly
        cl_abap_unit_assert=>assert_equals( exp = 1
                                            act = lt_cycles[ 1 ]-group_id
                                            msg = 'First cycle should have group_id 1' ).

      CATCH zcx_utils INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( |Exception should not occur:{ lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_gcc_quarterly_cycles.
    " Test generation of quarterly billing cycles
    TRY.
        DATA(lt_cycles) = go_cut->generate_charge_cycles( iv_bdom            = '01'
                                                          iv_term_start_date = '20240101'
                                                          iv_term_end_date   = '20251001'
                                                          iv_billing_model   = 'QUARTERLY BILLING' ).

        " Check we have cycles
        cl_abap_unit_assert=>assert_not_initial( act = lt_cycles
                                                 msg = 'Should generate quarterly cycles' ).

        " Check group IDs - we expect group changes every 3 months
        DATA group_1_count TYPE i VALUE 0.
        " TODO: variable is assigned but never used (ABAP cleaner)
        DATA group_2_count TYPE i VALUE 0.

        LOOP AT lt_cycles ASSIGNING FIELD-SYMBOL(<fs_cycle>).
          IF <fs_cycle>-group_id = 1.
            group_1_count += 1.
          ELSEIF <fs_cycle>-group_id = 2.
            group_2_count += 1.
          ENDIF.
        ENDLOOP.

        " For quarterly billing, we expect 3 months per group
        cl_abap_unit_assert=>assert_equals( exp = 3
                                            act = group_1_count
                                            msg = 'Group 1 should contain 3 months (quarterly)' ).

      CATCH zcx_utils INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( |Exception should not occur:{ lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_gcc_annual_cycles.
    " Test generation of annual billing cycles
    TRY.
        DATA(lt_cycles) = go_cut->generate_charge_cycles( iv_bdom            = '01'
                                                          iv_term_start_date = '20240101'
                                                          iv_term_end_date   = '20270101'
                                                          iv_billing_model   = 'ANNUAL BILLING' ).

        " Check we have correct number of months (36 for 3 years)
        cl_abap_unit_assert=>assert_equals( exp = 36
                                            act = lines( lt_cycles )
                                            msg = 'Should generate 36 monthly cycles for 3 years' ).

        " Check group IDs - we expect group changes every 12 months
        DATA annual_groups TYPE HASHED TABLE OF i WITH UNIQUE KEY table_line.
        DATA current_group TYPE i.
        " TODO: variable is assigned but never used (ABAP cleaner)
        DATA group_count   TYPE i VALUE 0.

        LOOP AT lt_cycles ASSIGNING FIELD-SYMBOL(<fs_cycle>).
          IF current_group <> <fs_cycle>-group_id.
            current_group = <fs_cycle>-group_id.
            INSERT current_group INTO TABLE annual_groups.
            group_count += 1.
          ENDIF.
        ENDLOOP.

        " For 3 years, we expect 3 different group IDs
        cl_abap_unit_assert=>assert_equals( exp = 3
                                            act = lines( annual_groups )
                                            msg = 'Should have 3 different group IDs for 3 years' ).

      CATCH zcx_utils INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( |Exception should not occur:{ lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_gcc_edge_cases.
    " Test February with BDOM 29 in leap year
    TRY.
        DATA(lt_cycles) = go_cut->generate_charge_cycles( iv_bdom            = '29'
                                                          iv_term_start_date = '20240201'
                                                          iv_term_end_date   = '20240301'
                                                          iv_billing_model   = 'MONTHLY BILLING' ).

        " Check that Feb 29 is correctly handled in leap year
        cl_abap_unit_assert=>assert_equals( exp = '20240228'
                                            act = lt_cycles[ 1 ]-end_date
                                            msg = 'Should handle Feb 29 in leap year' ).

      CATCH zcx_utils INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( |Exception should not occur:{ lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_calc_scale_full.
    " Test calculation of full scale (1.0)
    TRY.
        DATA(lv_scale) = go_cut->calc_scale( iv_bdom           = '15'
                                             iv_req_start_date = '20240101'
                                             iv_cycle_end_date = '20240131' ).

        " For full month, scale should be 1.0
        cl_abap_unit_assert=>assert_equals( exp = '1.0'
                                            act = lv_scale
                                            msg = 'Full month scale should be 1.0' ).

      CATCH zcx_utils INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( |Exception should not occur:{ lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_calc_scale_partial.
    " Test calculation of partial scale
    TRY.
        " Start in the middle of the month (15th), which is 16 days in a 31-day month
        DATA(lv_scale) = go_cut->calc_scale( iv_bdom           = '01'
                                             iv_req_start_date = '20240116'  " Starting from 16th
                                             iv_cycle_end_date = '20240131' ). " Ending on 31st

        " Scale should be approximately 16/31 = ~0.516
        cl_abap_unit_assert=>assert_number_between( lower  = '0.510'
                                                    upper  = '0.525'
                                                    number = lv_scale
                                                    msg    = 'Partial month scale should be ~0.516 (16/31)' ).

      CATCH zcx_utils INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( |Exception should not occur:{ lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_gbi_valid_models.
    " Test valid billing interval calculations
    TRY.
        " Test monthly billing interval
        DATA(lv_interval) = go_cut->get_billing_interval( 'MONTHLY BILLING' ).
        cl_abap_unit_assert=>assert_equals( exp = 1
                                            act = lv_interval
                                            msg = 'Monthly billing interval should be 1 month' ).

        " Test quarterly billing interval
        lv_interval = go_cut->get_billing_interval( 'QUARTERLY BILLING' ).
        cl_abap_unit_assert=>assert_equals( exp = 3
                                            act = lv_interval
                                            msg = 'Quarterly billing interval should be 3 months' ).

        " Test halfyearly billing interval
        lv_interval = go_cut->get_billing_interval( 'HALFYEARLY BILLING' ).
        cl_abap_unit_assert=>assert_equals( exp = 6
                                            act = lv_interval
                                            msg = 'Halfyearly billing interval should be 6 months' ).

        " Test annual billing interval
        lv_interval = go_cut->get_billing_interval( 'ANNUAL BILLING' ).
        cl_abap_unit_assert=>assert_equals( exp = 12
                                            act = lv_interval
                                            msg = 'Annual billing interval should be 12 months' ).

      CATCH zcx_utils INTO DATA(lx_error).
        cl_abap_unit_assert=>fail( |Exception should not occur:{ lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_gbi_invalid_model.
    " Test invalid billing model
    TRY.
        go_cut->get_billing_interval( 'INVALID BILLING MODEL' ).
        cl_abap_unit_assert=>fail( 'Should throw exception for invalid billing model' ).
      CATCH zcx_utils.
        " Exception is expected
    ENDTRY.
  ENDMETHOD.

  METHOD test_valid_bdom_date.
    " Test conversion with valid BDOM dates
    DATA(lv_result) = go_cut->to_valid_bdom_date( iv_bdom = '15'
                                                  iv_date = '20240101' ).
    cl_abap_unit_assert=>assert_equals( exp = '20240115'
                                        act = lv_result
                                        msg = 'BDOM 15 in January should be 15th' ).

    lv_result = go_cut->to_valid_bdom_date( iv_bdom = '31'
                                            iv_date = '20240101' ).
    cl_abap_unit_assert=>assert_equals( exp = '20240131'
                                        act = lv_result
                                        msg = 'BDOM 31 in January should be 31st' ).
  ENDMETHOD.

  METHOD test_invalid_bdom_date.
    " Test conversion with invalid BDOM dates

    " February 30th should return February 29th in leap year
    DATA(lv_result) = go_cut->to_valid_bdom_date( iv_bdom = '30'
                                                  iv_date = '20240201' ).
    cl_abap_unit_assert=>assert_equals( exp = '20240229'
                                        act = lv_result
                                        msg = 'BDOM 30 in February 2024 should be 29th (leap year)' ).

    " February 31st should return February 29th in leap year
    lv_result = go_cut->to_valid_bdom_date( iv_bdom = '31'
                                            iv_date = '20240201' ).
    cl_abap_unit_assert=>assert_equals( exp = '20240229'
                                        act = lv_result
                                        msg = 'BDOM 31 in February 2024 should be 29th (leap year)' ).

    " February 30th should return February 28th in non-leap year
    lv_result = go_cut->to_valid_bdom_date( iv_bdom = '30'
                                            iv_date = '20230201' ).
    cl_abap_unit_assert=>assert_equals( exp = '20230228'
                                        act = lv_result
                                        msg = 'BDOM 30 in February 2023 should be 28th (non-leap year)' ).

    " April 31st should return April 30th
    lv_result = go_cut->to_valid_bdom_date( iv_bdom = '31'
                                            iv_date = '20240401' ).
    cl_abap_unit_assert=>assert_equals( exp = '20240430'
                                        act = lv_result
                                        msg = 'BDOM 31 in April should be 30th' ).
  ENDMETHOD.
ENDCLASS.
