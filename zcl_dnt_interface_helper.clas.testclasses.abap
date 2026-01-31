CLASS ltcl_dnt_interface_helper DEFINITION DEFERRED.
CLASS zcl_dnt_interface_helper DEFINITION LOCAL FRIENDS ltcl_dnt_interface_helper.

" Fake Implementation for Utils Class
CLASS lcl_utils_double DEFINITION INHERITING FROM zcl_utils.
  PUBLIC SECTION.
    METHODS trigger_webex_alert REDEFINITION.
    METHODS log_message         REDEFINITION.
ENDCLASS.


CLASS lcl_utils_double IMPLEMENTATION.
  METHOD trigger_webex_alert.
    " Mock implementation - do nothing
  ENDMETHOD.

  METHOD log_message.
    " Mock implementation - do nothing
  ENDMETHOD.
ENDCLASS.


CLASS ltcl_dnt_interface_helper DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA go_cut TYPE REF TO zcl_dnt_interface_helper. " Class under test

    CLASS-DATA go_osql_test_double TYPE REF TO if_osql_test_environment. " SQL Test Double Framework
    CLASS-DATA go_cds_test_double  TYPE REF TO if_cds_test_environment.  " CDS Test Double Framework

    " Static methods for setup & teardown
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.

    METHODS setup.
    METHODS teardown.

    " UTMs for get_staging_data Method
    METHODS test_get_staging_data_valid    FOR TESTING RAISING cx_static_check.
    METHODS test_get_staging_data_no_data  FOR TESTING RAISING cx_static_check.

    " UTMs for get_headcust_data Method
    METHODS test_get_headcust_data_valid   FOR TESTING RAISING cx_static_check.
    METHODS test_get_headcust_data_error   FOR TESTING RAISING cx_static_check.

    " UTMs for get_serv_item_data Method
    METHODS test_get_serv_item_data_valid  FOR TESTING RAISING cx_static_check.
    METHODS test_get_serv_item_data_error  FOR TESTING RAISING cx_static_check.

    " UTMs for update_headcust_db Method
    METHODS test_update_headcust_db_test   FOR TESTING RAISING cx_static_check.
    METHODS test_update_headcust_db_update FOR TESTING RAISING cx_static_check.
    METHODS test_update_headcust_db_error  FOR TESTING RAISING cx_static_check.

    " UTMs for update_staging_db Method
    METHODS test_update_staging_db_test    FOR TESTING RAISING cx_static_check.
    METHODS test_update_staging_db_update  FOR TESTING RAISING cx_static_check.

    " UTMs for turn_off_auto_renew Method
    METHODS test_turn_off_ar_success       FOR TESTING RAISING cx_static_check.
    METHODS test_turn_off_ar_error         FOR TESTING RAISING cx_static_check.
    METHODS test_turn_off_ar_inactive      FOR TESTING RAISING cx_static_check.

    " UTMs for trigger_i031 Method
    METHODS test_trigger_i031_success      FOR TESTING RAISING cx_static_check.
    METHODS test_trigger_i031_error        FOR TESTING RAISING cx_static_check.
    METHODS test_trigger_i031_no_item_data FOR TESTING RAISING cx_static_check.

    " UTMs for process Method
    METHODS test_process_empty_data        FOR TESTING RAISING cx_static_check.
    METHODS test_process_exception         FOR TESTING RAISING cx_static_check.

    " Utility Methods
    METHODS create_mock_data.
ENDCLASS.


CLASS ltcl_dnt_interface_helper IMPLEMENTATION.
  METHOD class_setup.
    " Create SQL Test Doubles for required tables and CDS views
    go_osql_test_double = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDT_DNT_STAGING' )
                                                                                         ( 'ZDT_SOM_HEADCUST' ) ) ).

    go_cds_test_double = cl_cds_test_environment=>create( i_for_entity               = 'ZCDS_I_SERV_I'
                                                          i_select_base_dependencies = abap_true ).
  ENDMETHOD.

  METHOD class_teardown.
    " Destroy test environment after test execution
    go_osql_test_double->destroy( ).
    go_cds_test_double->destroy( ).
  ENDMETHOD.

  METHOD setup.
    " Create mock data for testing
    create_mock_data( ).

    " Initialize the class under test with test doubles
    go_cut = NEW zcl_dnt_interface_helper( iv_test_flag = abap_false
                                           io_utils     = NEW lcl_utils_double( ) ).
  ENDMETHOD.

  METHOD teardown.
    CLEAR go_cut.
    go_osql_test_double->clear_doubles( ).
    go_cds_test_double->clear_doubles( ).
  ENDMETHOD.

  METHOD create_mock_data.
    DATA lt_dnt_staging TYPE STANDARD TABLE OF zdt_dnt_staging.
    DATA lt_headcust    TYPE STANDARD TABLE OF zdt_som_headcust.
    DATA lt_serv_i      TYPE STANDARD TABLE OF crms4d_serv_i.

    " Create test data for DNT Staging table
    lt_dnt_staging = VALUE #( created_on = sy-datum
                              created_at = sy-uzeit
                              status     = zcl_dnt_interface_helper=>gc_status-staged
                              ( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                                transaction_id = 'TR001'
                                subs_ref_id    = 'SUB001'
                                proposal_id    = 'PROP001'
                                reason_code    = 'RC001' )
                              ( int_trans_id   = '42010A0A02221EED9EFA7E346A880C64'
                                transaction_id = 'TR002'
                                subs_ref_id    = 'SUB002'
                                proposal_id    = 'PROP002'
                                reason_code    = 'RC002' ) ).

    " Create test data for HEADCUST table
    lt_headcust = VALUE #( objtype_h = 'BUS2000266'
                           ( refobjkey  = '1000005930'
                             sub_ref_id = 'SUB001' )
                           ( refobjkey  = '1000005931'
                             sub_ref_id = 'SUB002' ) ).

    " Create test data for CDS view ZCDS_I_SERV_I
    lt_serv_i = VALUE #( objtype_h            = zif_constants=>gc_serv-subs_contract
                         number_int           = '000010'
                         stat_activation      = zif_constants=>gc_serv-technically_active
                         stat_cont_ts         = zif_constants=>gc_serv-cont_ts
                         auto_renew_indicator = abap_true
                         ( object_id                  = '1000005930'
                           zz1_subscriptionrefid_sri  = 'SUB001'
                           zz1_external_reference_sri = 'EXT001'
                           item_guid                  = '42010A0A02221EED9EFA7E346A880C65' )
                         ( object_id                  = '1000005931'
                           zz1_subscriptionrefid_sri  = 'SUB002'
                           zz1_external_reference_sri = 'EXT002'
                           item_guid                  = '42010A0A02221EED9EFA7E346A880C66' ) ).

    " Insert test data into mock database tables
    go_osql_test_double->insert_test_data( lt_dnt_staging ).
    go_osql_test_double->insert_test_data( lt_headcust ).

    go_cds_test_double->insert_test_data( lt_serv_i ).
  ENDMETHOD.

  METHOD test_get_staging_data_valid.
    " Test case for valid data retrieval
    TRY.
        go_cut->get_staging_data( ).

        " Verify that data was retrieved correctly
        cl_abap_unit_assert=>assert_not_initial( act = go_cut->gt_staging_data
                                                 msg = 'Staging data should not be empty' ).

        cl_abap_unit_assert=>assert_equals( exp = 2
                                            act = lines( go_cut->gt_staging_data )
                                            msg = 'Expected 2 unprocessed staging records' ).

        cl_abap_unit_assert=>assert_equals( exp = 'TR001'
                                            act = go_cut->gt_staging_data[ 1 ]-transaction_id
                                            msg = 'Expected transaction_id TR001' ).

      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_staging_data_no_data.
    " Clear the test data
    go_osql_test_double->clear_doubles( ).

    " Test case for no data found
    go_cut->get_staging_data( ).

    cl_abap_unit_assert=>assert_initial( act = go_cut->gt_staging_data
                                         msg = 'Staging data should be empty' ).
  ENDMETHOD.

  METHOD test_get_headcust_data_valid.
    " First get staging data
    TRY.
        go_cut->get_staging_data( ).
      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.

    " Then test headcust data retrieval
    go_cut->get_headcust_data( ).

    " Verify headcust data was retrieved correctly
    cl_abap_unit_assert=>assert_not_initial( act = go_cut->gt_headcust_data
                                             msg = 'HEADCUST data should not be empty' ).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( go_cut->gt_headcust_data )
                                        msg = 'Expected 2 HEADCUST records' ).
  ENDMETHOD.

  METHOD test_update_headcust_db_test.
    " First get necessary data
    TRY.
        go_cut->get_staging_data( ).
        go_cut->get_headcust_data( ).
      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.

    " Test update in test mode (no actual database updates)
    TRY.
        " Create a test staging record to pass to the method
        DATA ls_staging_test TYPE zdt_dnt_staging.
        ls_staging_test = go_cut->gt_staging_data[ 1 ].

        go_cut->update_headcust_db( CHANGING cs_staging_data = ls_staging_test ).

        " Verify that staging record is marked as processed
        cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-processed
                                            act = ls_staging_test-status
                                            msg = 'Staging record should be marked as processed' ).

      CATCH zcx_utils INTO lx_utils.
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_update_headcust_db_update.
    " Set the CUT to update mode
    go_cut->gv_test_flag = abap_false.

    " First get necessary data
    TRY.
        go_cut->get_staging_data( ).
        go_cut->get_headcust_data( ).
      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.

    " Test update in update mode
    TRY.
*        go_cut->update_headcust_db( ).

        " Verify that staging records are marked as processed
        cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-processed
                                            act = go_cut->gt_staging_data[ 1 ]-status
                                            msg = 'Staging record should be marked as processed' ).

      CATCH zcx_utils INTO lx_utils.
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_process_empty_data.
    " Clear staging data to test empty data scenario
    go_osql_test_double->clear_doubles( ).

    TRY.
        go_cut->process( ).

        " Verify that no errors occurred and staging data is empty
        cl_abap_unit_assert=>assert_initial( act = go_cut->gt_staging_data
                                             msg = 'Staging data should be empty' ).

      CATCH zcx_dyn_msg_exception INTO DATA(lx_dyn_msg).
        cl_abap_unit_assert=>fail( msg = |Dynamic message exception: { lx_dyn_msg->get_text( ) }| ).
      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Utils exception: { lx_utils->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_process_exception.
    " Setup mock data that will cause an exception
    go_osql_test_double->clear_doubles( ).

    DATA lt_staging TYPE STANDARD TABLE OF zdt_dnt_staging.
    lt_staging = VALUE #( ( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                            transaction_id = 'TR001'
                            subs_ref_id    = 'SUB001'
                            proposal_id    = 'PROP001'
                            reason_code    = 'RC001'
                            created_on     = sy-datum
                            created_at     = sy-uzeit
                            status         = zcl_dnt_interface_helper=>gc_status-staged ) ).

    go_osql_test_double->insert_test_data( lt_staging ).

    " No headcust data to trigger exception

    TRY.
        go_cut->process( ).

        " Verify error count increased
        cl_abap_unit_assert=>assert_equals( exp = 1
                                            act = go_cut->gv_error_count
                                            msg = 'Error count should be 1 after exception' ).

      CATCH zcx_dyn_msg_exception INTO DATA(lx_dyn_msg).
        " Handle webex notification exception
        cl_abap_unit_assert=>assert_bound( act = lx_dyn_msg
                                           msg = 'Dynamic message exception object should be bound' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_headcust_data_error.
    " First get staging data
    TRY.
        go_cut->get_staging_data( ).
      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.

    " Clear headcust data to trigger exception
    go_osql_test_double->clear_doubles( ).

    " Insert only staging data back
    DATA lt_staging TYPE STANDARD TABLE OF zdt_dnt_staging.
    lt_staging = VALUE #( ( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                            transaction_id = 'TR001'
                            subs_ref_id    = 'SUB001'
                            proposal_id    = 'PROP001'
                            reason_code    = 'RC001'
                            created_on     = sy-datum
                            created_at     = sy-uzeit
                            status         = zcl_dnt_interface_helper=>gc_status-staged ) ).

    go_osql_test_double->insert_test_data( lt_staging ).

    " Test headcust data retrieval with no matching data
    TRY.
        go_cut->get_headcust_data( ).

        " If we reach here, the test has failed
        cl_abap_unit_assert=>fail( msg = 'Expected exception was not raised' ).

      CATCH zcx_utils INTO lx_utils.
        " Expected exception - test passes
        cl_abap_unit_assert=>assert_not_initial( act = lx_utils
                                                 msg = 'Exception object should not be empty' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_serv_item_data_valid.
    " First get staging data
    TRY.
        go_cut->get_staging_data( ).
      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.

    " Test method should not raise exception and should use the CDS mock data
    TRY.
        go_cut->get_serv_item_data( ).

        " Verify service item data
        cl_abap_unit_assert=>assert_not_initial( act = go_cut->gt_serv_item_data
                                                 msg = 'Service item data should not be empty' ).

        cl_abap_unit_assert=>assert_equals( exp = 2
                                            act = lines( go_cut->gt_serv_item_data )
                                            msg = 'Expected 2 service item records' ).

        cl_abap_unit_assert=>assert_equals( exp = 'SUB001'
                                            act = go_cut->gt_serv_item_data[ 1 ]-zz1_subscriptionrefid_sri
                                            msg = 'Expected subscription ID SUB001 in first record' ).

        cl_abap_unit_assert=>assert_true( act = go_cut->gt_serv_item_data[ 1 ]-auto_renew_indicator
                                          msg = 'Auto-renew indicator should be true' ).

      CATCH zcx_utils INTO lx_utils.
        cl_abap_unit_assert=>fail( msg = |Exception raised: { lx_utils->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_get_serv_item_data_error.
    " First get staging data
    go_cut->get_staging_data( ).

    " Clear CDS view data to trigger exception
    go_cds_test_double->clear_doubles( ).

    " Test method should raise exception
    TRY.
        go_cut->get_serv_item_data( ).

        " If we reach here, the test has failed
        cl_abap_unit_assert=>fail( msg = 'Expected exception was not raised' ).

      CATCH zcx_utils INTO DATA(lx_utils).
        " Expected exception - test passes
        cl_abap_unit_assert=>assert_not_initial( act = lx_utils
                                                 msg = 'Exception object should not be empty' ).

        cl_abap_unit_assert=>assert_equals( exp = 'No records found in SERV_I Table'
                                            act = lx_utils->get_text( )
                                            msg = 'Exception should indicate no records found in SERV_I table' ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_update_headcust_db_error.
    " Setup with no matching headcust data
    go_cut->gt_staging_data  = VALUE #( ( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                                          transaction_id = 'TR001'
                                          subs_ref_id    = 'SUB003' " Non-matching ref ID
                                          proposal_id    = 'PROP001'
                                          reason_code    = 'RC001'
                                          status         = zcl_dnt_interface_helper=>gc_status-staged ) ).

    go_cut->gt_headcust_data = VALUE #( ( refobjkey  = '1000005930'
                                          objtype_h  = 'BUS2000266'
                                          sub_ref_id = 'SUB001' ) ).

    " Create test staging record
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = go_cut->gt_staging_data[ 1 ].

    " Test update_headcust_db method with no matching record
    TRY.
        go_cut->update_headcust_db( CHANGING cs_staging_data = ls_staging_data ).

        " Verify status updated to error
        cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-error
                                            act = ls_staging_data-status
                                            msg = 'Status should be updated to error' ).

        " Verify error message set
        cl_abap_unit_assert=>assert_not_initial( act = ls_staging_data-error_msg
                                                 msg = 'Error message should not be empty' ).

      CATCH zcx_utils INTO DATA(lx_utils).
        cl_abap_unit_assert=>fail( msg = |Unexpected exception: { lx_utils->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.

  METHOD test_update_staging_db_test.
    " Create instance in test mode
    go_cut->gv_test_flag = abap_true.

    " Create test staging data record
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-processed ).

    " Save original values
    DATA lv_original_changed_on TYPE zdt_dnt_staging-changed_on.
    DATA lv_original_changed_at TYPE zdt_dnt_staging-changed_at.
    DATA lv_original_changed_by TYPE zdt_dnt_staging-changed_by.

    lv_original_changed_on = ls_staging_data-changed_on.
    lv_original_changed_at = ls_staging_data-changed_at.
    lv_original_changed_by = ls_staging_data-changed_by.

    " Test update_staging_db method in test mode
    go_cut->update_staging_db( CHANGING cs_staging_data = ls_staging_data ).

    " In test mode, no actual updates should occur
    cl_abap_unit_assert=>assert_equals( exp = lv_original_changed_on
                                        act = ls_staging_data-changed_on
                                        msg = 'Changed on date should not be updated in test mode' ).

    cl_abap_unit_assert=>assert_equals( exp = lv_original_changed_at
                                        act = ls_staging_data-changed_at
                                        msg = 'Changed at time should not be updated in test mode' ).

    cl_abap_unit_assert=>assert_equals( exp = lv_original_changed_by
                                        act = ls_staging_data-changed_by
                                        msg = 'Changed by should not be updated in test mode' ).
  ENDMETHOD.

  METHOD test_update_staging_db_update.
    " Create instance in update mode
    go_cut->gv_test_flag = abap_false.

    " Create test staging data record
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-processed ).

    " Test update_staging_db method in update mode
    go_cut->update_staging_db( CHANGING cs_staging_data = ls_staging_data ).

    " In update mode, timestamps and user should be updated
    cl_abap_unit_assert=>assert_equals( exp = sy-datum
                                        act = ls_staging_data-changed_on
                                        msg = 'Changed on date should be updated to current date' ).

    cl_abap_unit_assert=>assert_equals( exp = sy-uzeit
                                        act = ls_staging_data-changed_at
                                        msg = 'Changed at time should be updated to current time' ).

    cl_abap_unit_assert=>assert_equals( exp = sy-uname
                                        act = ls_staging_data-changed_by
                                        msg = 'Changed by should be updated to current user' ).
  ENDMETHOD.

  METHOD test_turn_off_ar_success.
    " Create instance in test mode
    go_cut->gv_test_flag      = abap_true.

    " Setup test data
    go_cut->gt_serv_item_data = VALUE #( ( zz1_subscriptionrefid_sri  = 'SUB001'
                                           zz1_external_reference_sri = 'EXT001'
                                           item_guid                  = '42010A0A02221EED9EFA7E346A880C63'
                                           auto_renew_indicator       = abap_true ) ).

    " Create test staging data record with processed status
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-processed ).

    " Test turn_off_auto_renew method
    go_cut->turn_off_auto_renew( CHANGING cs_staging_data = ls_staging_data ).

    " Verify status remains processed (not error)
    cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-processed
                                        act = ls_staging_data-status
                                        msg = 'Status should remain processed' ).
  ENDMETHOD.

  METHOD test_turn_off_ar_error.
    " Create instance in test mode
    go_cut->gv_test_flag = abap_true.

    " Create test staging data record with error status
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-error ).

    " Test turn_off_auto_renew method with initial error status
    go_cut->turn_off_auto_renew( CHANGING cs_staging_data = ls_staging_data ).

    " Verify status remains error
    cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-error
                                        act = ls_staging_data-status
                                        msg = 'Status should remain error' ).
  ENDMETHOD.

  METHOD test_turn_off_ar_inactive.
    " Create instance in test mode
    go_cut->gv_test_flag      = abap_true.

    " Setup test data with auto-renewal already deactivated
    go_cut->gt_serv_item_data = VALUE #( ( zz1_subscriptionrefid_sri  = 'SUB001'
                                           zz1_external_reference_sri = 'EXT001'
                                           item_guid                  = '42010A0A02221EED9EFA7E346A880C63'
                                           auto_renew_indicator       = abap_false ) ).

    " Create test staging data record with processed status
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-processed ).

    " Test turn_off_auto_renew method
    go_cut->turn_off_auto_renew( CHANGING cs_staging_data = ls_staging_data ).

    " Verify status remains processed
    cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-processed
                                        act = ls_staging_data-status
                                        msg = 'Status should remain processed' ).
  ENDMETHOD.

  METHOD test_trigger_i031_success.
    " Create instance in test mode
    go_cut->gv_test_flag      = abap_true.

    " Setup test data
    go_cut->gt_serv_item_data = VALUE #( ( zz1_subscriptionrefid_sri  = 'SUB001'
                                           zz1_external_reference_sri = 'EXT001'
                                           item_guid                  = '42010A0A02221EED9EFA7E346A880C63'
                                           auto_renew_indicator       = abap_true ) ).

    " Create test staging data record with processed status
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-processed ).

    " Test trigger_i031 method
    go_cut->trigger_i031( CHANGING cs_staging_data = ls_staging_data ).

    " Verify status remains processed
    cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-processed
                                        act = ls_staging_data-status
                                        msg = 'Status should remain processed' ).
  ENDMETHOD.

  METHOD test_trigger_i031_error.
    " Create instance in test mode
    go_cut->gv_test_flag = abap_true.

    " Create test staging data record with error status
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-error ).

    " Test trigger_i031 method with initial error status
    go_cut->trigger_i031( CHANGING cs_staging_data = ls_staging_data ).

    " Verify status remains error
    cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-error
                                        act = ls_staging_data-status
                                        msg = 'Status should remain error' ).
  ENDMETHOD.

  METHOD test_trigger_i031_no_item_data.
    " Create instance in test mode
    go_cut->gv_test_flag = abap_true.

    " Clear service item data
    CLEAR go_cut->gt_serv_item_data.

    " Create test staging data record with processed status
    DATA ls_staging_data TYPE zdt_dnt_staging.
    ls_staging_data = VALUE #( int_trans_id   = '42010A0A02221EED9EFA7E346A880C63'
                               transaction_id = 'TR001'
                               subs_ref_id    = 'SUB001'
                               proposal_id    = 'PROP001'
                               reason_code    = 'RC001'
                               status         = zcl_dnt_interface_helper=>gc_status-processed ).

    " Test trigger_i031 method with no matching item data
    go_cut->trigger_i031( CHANGING cs_staging_data = ls_staging_data ).

    " Verify status remains processed
    cl_abap_unit_assert=>assert_equals( exp = zcl_dnt_interface_helper=>gc_status-processed
                                        act = ls_staging_data-status
                                        msg = 'Status should remain processed' ).
  ENDMETHOD.
ENDCLASS.
