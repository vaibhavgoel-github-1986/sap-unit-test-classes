CLASS ltcl_dnt_manager DEFINITION DEFERRED.
CLASS zcl_dnt_manager DEFINITION LOCAL FRIENDS ltcl_dnt_manager.

" Fake Implementation for Constants Interface
CLASS lcl_constants_double DEFINITION.
  PUBLIC SECTION.
    CONSTANTS: BEGIN OF gc_serv,
                 subs_contract TYPE crmt_subobject_category_db VALUE 'BUS2000266',
               END OF gc_serv.
ENDCLASS.


CLASS ltcl_dnt_manager DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA go_cut TYPE REF TO zcl_dnt_manager. " Class under test

    CLASS-DATA go_osql_test_double TYPE REF TO if_osql_test_environment. " SQL Test Double Framework

    " Static methods for setup & teardown
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.

    METHODS setup.
    METHODS teardown.

    " UTMs for get_instance Method
    METHODS test_get_instance_same_ref    FOR TESTING RAISING cx_static_check.

    " UTMs for fetch_dnt_data Method
    METHODS test_fetch_dnt_data_valid     FOR TESTING RAISING cx_static_check.
    METHODS test_fetch_dnt_data_cache     FOR TESTING RAISING cx_static_check.
    METHODS test_fetch_dnt_data_no_data   FOR TESTING RAISING cx_static_check.

    " UTMs for is_dnt_active Method
    METHODS test_is_dnt_active_true       FOR TESTING RAISING cx_static_check.
    METHODS test_is_dnt_active_false      FOR TESTING RAISING cx_static_check.

    " UTMs for get_dnt_info Method
    METHODS test_get_dnt_info_valid       FOR TESTING RAISING cx_static_check.
    METHODS test_get_dnt_info_empty       FOR TESTING RAISING cx_static_check.

    " UTMs for update_dnt_info Method
    METHODS test_update_dnt_info_success  FOR TESTING RAISING cx_static_check.
    METHODS test_update_dnt_info_failed   FOR TESTING RAISING cx_static_check.

    " UTMs for constructor Method
    METHODS test_constructor_clear_cache  FOR TESTING RAISING cx_static_check.

    " Utility Methods
    METHODS create_mock_data.
ENDCLASS.


CLASS ltcl_dnt_manager IMPLEMENTATION.
  METHOD class_setup.
    " Create SQL Test Doubles for required tables
    go_osql_test_double = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDT_SOM_HEADCUST' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    " Destroy test environment after test execution
    go_osql_test_double->destroy( ).
  ENDMETHOD.

  METHOD setup.
    " Create mock data for testing
    create_mock_data( ).

    " Get instance for testing
    go_cut = zcl_dnt_manager=>get_instance( ).
  ENDMETHOD.

  METHOD teardown.
    CLEAR go_cut.
    go_osql_test_double->clear_doubles( ).
  ENDMETHOD.

  METHOD create_mock_data.
    DATA lt_headcust TYPE STANDARD TABLE OF zdt_som_headcust.

    " Create test data for ZDT_SOM_HEADCUST table
    lt_headcust = VALUE #( mandt         = sy-mandt
                           objtype_h     = 'BUS2000266'
                           createdby     = 'TESTUSER'
                           lastupdatedby = 'TESTUSER'
                           ( refobjkey       = '1000005930'
                             sub_ref_id      = 'SUB001'
                             dnt             = 'RC001'
                             ea_proposal_id  = 'PROP001'
                             lastupdateddate = '20250802120000.0000000' )
                           ( refobjkey       = '1000005931'
                             sub_ref_id      = 'SUB002'
                             dnt             = 'RC002'
                             ea_proposal_id  = 'PROP002'
                             lastupdateddate = '20250802110000.0000000' )
                           ( refobjkey       = '1000005932'
                             sub_ref_id      = 'SUB003'
                             dnt             = ''
                             ea_proposal_id  = ''
                             lastupdateddate = '20250802100000.0000000' )
                           ( refobjkey       = '1000005933'
                             sub_ref_id      = 'SUB004'
                             dnt             = 'RC004'
                             ea_proposal_id  = 'PROP004'
                             lastupdateddate = '20250802130000.0000000' ) ).

    " Insert test data into mock database table
    go_osql_test_double->insert_test_data( lt_headcust ).
  ENDMETHOD.

  METHOD test_get_instance_same_ref.
    " Test that get_instance returns the same reference (singleton pattern)
    DATA lo_instance1 TYPE REF TO zcl_dnt_manager.
    DATA lo_instance2 TYPE REF TO zcl_dnt_manager.

    lo_instance1 = zcl_dnt_manager=>get_instance( ).
    lo_instance2 = zcl_dnt_manager=>get_instance( ).

    cl_abap_unit_assert=>assert_equals( exp = lo_instance1
                                        act = lo_instance2
                                        msg = 'Both instances should be the same reference' ).
  ENDMETHOD.

  METHOD test_fetch_dnt_data_valid.
    " Test fetch_dnt_data method with valid data
    DATA ls_dnt_info TYPE zcl_dnt_manager=>gts_dnt_info.

    " Use reflection to call private method
    CALL METHOD go_cut->('FETCH_DNT_DATA')
      EXPORTING iv_subscription_ref_id = 'SUB001'
      RECEIVING rs_dnt_info            = ls_dnt_info.

    cl_abap_unit_assert=>assert_not_initial( act = ls_dnt_info
                                             msg = 'DNT info should not be empty' ).

    cl_abap_unit_assert=>assert_equals( exp = 'SUB001'
                                        act = ls_dnt_info-sub_ref_id
                                        msg = 'Subscription ref ID should match' ).

    cl_abap_unit_assert=>assert_equals( exp = 'RC001'
                                        act = ls_dnt_info-dnt
                                        msg = 'DNT value should match' ).

    cl_abap_unit_assert=>assert_equals( exp = 'PROP001'
                                        act = ls_dnt_info-ea_proposal_id
                                        msg = 'Proposal ID should match' ).
  ENDMETHOD.

  METHOD test_fetch_dnt_data_cache.
    " Test that fetch_dnt_data uses cache on second call
    DATA ls_dnt_info1 TYPE zcl_dnt_manager=>gts_dnt_info.
    DATA ls_dnt_info2 TYPE zcl_dnt_manager=>gts_dnt_info.

    " First call - should fetch from database
    CALL METHOD go_cut->('FETCH_DNT_DATA')
      EXPORTING iv_subscription_ref_id = 'SUB001'
      RECEIVING rs_dnt_info            = ls_dnt_info1.

    " Clear the test doubles to ensure cache is used
    go_osql_test_double->clear_doubles( ).

    " Second call - should use cache
    CALL METHOD go_cut->('FETCH_DNT_DATA')
      EXPORTING iv_subscription_ref_id = 'SUB001'
      RECEIVING rs_dnt_info            = ls_dnt_info2.

    cl_abap_unit_assert=>assert_equals( exp = ls_dnt_info1
                                        act = ls_dnt_info2
                                        msg = 'Cache should return same data' ).
  ENDMETHOD.

  METHOD test_fetch_dnt_data_no_data.
    " Test fetch_dnt_data with non-existent subscription
    DATA ls_dnt_info TYPE zcl_dnt_manager=>gts_dnt_info.

    CALL METHOD go_cut->('FETCH_DNT_DATA')
      EXPORTING iv_subscription_ref_id = 'NONEXISTENT'
      RECEIVING rs_dnt_info            = ls_dnt_info.

    cl_abap_unit_assert=>assert_initial( act = ls_dnt_info
                                         msg = 'DNT info should be empty for non-existent subscription' ).
  ENDMETHOD.

  METHOD test_is_dnt_active_true.
    " Test is_dnt_active method with active DNT
    DATA lv_is_active TYPE abap_bool.

    lv_is_active = go_cut->is_dnt_active( 'SUB001' ).

    cl_abap_unit_assert=>assert_true( act = lv_is_active
                                      msg = 'DNT should be active for SUB001' ).
  ENDMETHOD.

  METHOD test_is_dnt_active_false.
    " Test is_dnt_active method with inactive DNT
    DATA lv_is_active TYPE abap_bool.

    lv_is_active = go_cut->is_dnt_active( 'SUB003' ).

    cl_abap_unit_assert=>assert_false( act = lv_is_active
                                       msg = 'DNT should not be active for SUB003' ).
  ENDMETHOD.

  METHOD test_get_dnt_info_valid.
    " Test get_dnt_info method with valid subscription
    DATA ls_dnt_info TYPE zcl_dnt_manager=>gts_dnt_info.

    ls_dnt_info = go_cut->get_dnt_info( 'SUB002' ).

    cl_abap_unit_assert=>assert_not_initial( act = ls_dnt_info
                                             msg = 'DNT info should not be empty' ).

    cl_abap_unit_assert=>assert_equals( exp = 'SUB002'
                                        act = ls_dnt_info-sub_ref_id
                                        msg = 'Subscription ref ID should match' ).

    cl_abap_unit_assert=>assert_equals( exp = 'RC002'
                                        act = ls_dnt_info-dnt
                                        msg = 'DNT value should match' ).
  ENDMETHOD.

  METHOD test_get_dnt_info_empty.
    " Test get_dnt_info method with non-existent subscription
    DATA ls_dnt_info TYPE zcl_dnt_manager=>gts_dnt_info.

    ls_dnt_info = go_cut->get_dnt_info( 'NONEXISTENT' ).

    cl_abap_unit_assert=>assert_initial( act = ls_dnt_info
                                         msg = 'DNT info should be empty for non-existent subscription' ).
  ENDMETHOD.

  METHOD test_update_dnt_info_success.
    " Test successful update_dnt_info
    DATA lv_updated  TYPE abap_bool.
    DATA ls_dnt_info TYPE zcl_dnt_manager=>gts_dnt_info.

    " First get DNT info to populate cache
    ls_dnt_info = go_cut->get_dnt_info( 'SUB001' ).

    " Verify cache is populated
    cl_abap_unit_assert=>assert_not_initial( act = ls_dnt_info
                                             msg = 'DNT info should be cached' ).

    " Now test update
    lv_updated = go_cut->update_dnt_info( 'SUB001' ).

    cl_abap_unit_assert=>assert_true( act = lv_updated
                                      msg = 'Update should be successful when cache is populated' ).
  ENDMETHOD.


  METHOD test_update_dnt_info_failed.
    " Test update_dnt_info with failed database operation
    DATA lv_updated  TYPE abap_bool.
    " TODO: variable is assigned but never used (ABAP cleaner)
    DATA ls_dnt_info TYPE zcl_dnt_manager=>gts_dnt_info.

    " First populate cache
    ls_dnt_info = go_cut->get_dnt_info( 'SUB001' ).

    " Clear test data to simulate update failure
    go_osql_test_double->clear_doubles( ).

    " Now test update - should fail due to no matching records
    lv_updated = go_cut->update_dnt_info( 'SUB001' ).

    cl_abap_unit_assert=>assert_false( act = lv_updated
                                       msg = 'Update should fail when no records match' ).
  ENDMETHOD.

  METHOD test_constructor_clear_cache.
    " Test that constructor initializes cache properly
    DATA ls_dnt_info TYPE zcl_dnt_manager=>gts_dnt_info.

    " Get DNT info which should populate cache
    ls_dnt_info = go_cut->get_dnt_info( 'SUB001' ).

    " Verify we got valid data
    cl_abap_unit_assert=>assert_not_initial( act = ls_dnt_info
                                             msg = 'DNT info should be retrieved successfully' ).

    cl_abap_unit_assert=>assert_equals( exp = 'SUB001'
                                        act = ls_dnt_info-sub_ref_id
                                        msg = 'Subscription ref ID should match' ).
  ENDMETHOD.
ENDCLASS.
