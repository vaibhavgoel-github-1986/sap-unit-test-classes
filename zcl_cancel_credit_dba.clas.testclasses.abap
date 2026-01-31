CLASS ltc_dba_helper DEFINITION FINAL
  FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.
    DATA go_cut TYPE REF TO zcl_cancel_credit_dba. " Class under test

    CLASS-DATA go_osql_test_double TYPE REF TO if_osql_test_environment. " SQL Test Double Framework
    CLASS-DATA go_cds_test_double  TYPE REF TO if_cds_test_environment.  " CDS Test Double Framework

    " Static methods for setup & teardown
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.

    METHODS setup.
    METHODS teardown.

    " UTMs for FETCH_ITEM_DATA Method
    METHODS test_fetch_item_data_valid     FOR TESTING.
    METHODS test_fetch_item_data_no_data   FOR TESTING.

    " UTMs for FETCH_APPOINTMENT_DATA Method
    METHODS test_fetch_appt_data_valid     FOR TESTING.
    METHODS test_fetch_appt_data_no_data   FOR TESTING.

    " UTMs for FETCH_RULES_DATA Method
    METHODS test_fetch_rules_data_valid    FOR TESTING.
    METHODS test_fetch_rules_data_no_data  FOR TESTING.

    " Utility Methods
    METHODS create_mock_data.
ENDCLASS.


CLASS ltc_dba_helper IMPLEMENTATION.
  METHOD class_setup.
    " Create SQL Test Doubles for required tables
    go_osql_test_double = cl_osql_test_environment=>create(
                              i_dependency_list = VALUE #( ( 'SCAPPTSEG' ) ( 'ZDT_SD_RULE' ) ( 'AUSP' ) ( 'CABN' ) ) ).

    go_cds_test_double = cl_cds_test_environment=>create( i_for_entity               = 'ZCDS_I_SERV_I'
                                                          i_select_base_dependencies = abap_true ).
  ENDMETHOD.

  METHOD class_teardown.
    " Destroy test environment after test execution
    go_osql_test_double->destroy( ).
    go_cds_test_double->destroy( ).
  ENDMETHOD.

  METHOD setup.
    " Initialize the class under test
    go_cut = NEW zcl_cancel_credit_dba( ).
  ENDMETHOD.

  METHOD teardown.
    CLEAR go_cut.

    go_osql_test_double->clear_doubles( ).
    go_cds_test_double->clear_doubles( ).
  ENDMETHOD.

  METHOD test_fetch_item_data_valid.
    " Create the Mock data
    create_mock_data( ).

    " Call cut method with valid input
    TRY.
        DATA(lt_item_data) = go_cut->fetch_item_data( ir_subscrid = VALUE #( ( sign   = 'I'
                                                                               option = 'EQ'
                                                                               low    = 'INTFS73449408' ) ) ).
      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(lo_exception).
        cl_abap_unit_assert=>fail( msg = lo_exception->get_text( ) ).
    ENDTRY.

    " Verify result
    cl_abap_unit_assert=>assert_not_initial( act = lt_item_data
                                             msg = 'Item data is not as expected' ).
  ENDMETHOD.

  METHOD test_fetch_item_data_no_data.
    TRY.
        " Call method under test with no data
        " TODO: variable is assigned but never used (ABAP cleaner)
        DATA(lt_item_data) = go_cut->fetch_item_data(
                                 ir_subscrid = VALUE #( ( sign = 'I' option = 'EQ' low = 'INVALID' ) ) ).
      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(lo_exception).
    ENDTRY.

    cl_abap_unit_assert=>assert_not_initial( act = lo_exception
                                             msg = 'No data exception was not raised' ).
  ENDMETHOD.

  METHOD test_fetch_appt_data_valid.
    " Create the Mock data
    create_mock_data( ).

    " Call cut method with valid input
    TRY.
        DATA(lt_appt) = go_cut->fetch_appointment_data(
                            it_item_data = VALUE #( ( item_guid = 'A0010A0A02221EED9EFA7E346A880111' ) ) ).
      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(lo_exception). " TODO: variable is assigned but never used (ABAP cleaner)
        cl_abap_unit_assert=>fail( msg = 'Exception raised during valid input' ).
    ENDTRY.

    " Verify result
    cl_abap_unit_assert=>assert_not_initial( act = lt_appt
                                             msg = 'Appointment data is not as expected' ).
  ENDMETHOD.

  METHOD test_fetch_appt_data_no_data.
    TRY.
        " Call method under test with no data
        DATA(lt_appt) = go_cut->fetch_appointment_data(
                            it_item_data = VALUE #( ( item_guid = '11110A0A02221EED9EFA7E346A880BBB' ) ) ).
      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(lo_exception). " TODO: variable is assigned but never used (ABAP cleaner)
    ENDTRY.

    cl_abap_unit_assert=>assert_initial( act = lt_appt
                                         msg = 'No data exception was not raised' ).
  ENDMETHOD.

  METHOD test_fetch_rules_data_valid.
    " Create the Mock data
    create_mock_data( ).

    " Call cut method with valid input
    TRY.
        DATA(lt_rules) = go_cut->fetch_rules_data( ).
      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(lo_exception). " TODO: variable is assigned but never used (ABAP cleaner)
        cl_abap_unit_assert=>fail( msg = 'Exception raised during valid input' ).
    ENDTRY.

    " Verify result
    cl_abap_unit_assert=>assert_not_initial( act = lt_rules
                                             msg = 'Rules data is not as expected' ).
  ENDMETHOD.

  METHOD test_fetch_rules_data_no_data.
    TRY.
        " Call method under test with no data
        " TODO: variable is assigned but never used (ABAP cleaner)
        DATA(lt_rules) = go_cut->fetch_rules_data( ).
      CATCH /iwbep/cx_mgw_busi_exception INTO DATA(lo_exception).
    ENDTRY.

    cl_abap_unit_assert=>assert_not_initial( act = lo_exception
                                             msg = 'No rules exception was not raised' ).
  ENDMETHOD.

  METHOD create_mock_data.

    DATA lt_serv_i    TYPE STANDARD TABLE OF crms4d_serv_i.
    DATA lt_scapptseg TYPE STANDARD TABLE OF scapptseg.
    DATA lt_sd_rule   TYPE STANDARD TABLE OF zdt_sd_rule.
    DATA lt_ausp      TYPE STANDARD TABLE OF ausp.
    DATA lt_cabn      TYPE STANDARD TABLE OF cabn.

    lt_serv_i = VALUE #( ( object_id                  = '1000000001'
                           objtype_h                  = 'BUS2000266'
                           number_int                 = '000001'
                           stat_activation            = 'E'
                           stat_cont_ts               = 'Y'
                           zz1_subscriptionrefid_sri  = 'SUBSRS123'
                           zz1_subscrid_sri           = 'INTFS73449408'
                           item_guid                  = 'A0010A0A02221EED9EFA7E346A880222'
                           int_obj_no                 = '00000000023'
                           zz1_extitemref_sri         = 'test'
                           zz1_topmodellinerefnum_sri = 'top1000'
                           zz1_parentlinerefno_sri    = 'paret55'
                           ordered_prod               = 'EA3' ) ).

    lt_scapptseg = VALUE #( ( appl_guid = 'A0010A0A02221EED9EFA7E346A880111' appt_type = 'ISTRUNTMEND' ) ).

    lt_sd_rule = VALUE #( ( prog = 'ZCPQ_SOL_QUOT_CHAR' data = 'STRING' ) ).

    lt_ausp = VALUE #( ( mafid = 'O'
                         klart = '001'
                         adzhl = '0000'
                         objek = 'PROD123'
                         atflv = '123.45'
                         atinn = '0001' ) ).

    lt_cabn = VALUE #( ( atinn = '0001' adzhl = '0000' atnam = 'CIS_DEC_EXP_VALUE' ) ).

    go_cds_test_double->insert_test_data( lt_serv_i ).

    go_osql_test_double->insert_test_data( lt_scapptseg ).
    go_osql_test_double->insert_test_data( lt_sd_rule ).
    go_osql_test_double->insert_test_data( lt_ausp ).
    go_osql_test_double->insert_test_data( lt_cabn ).
  ENDMETHOD.
ENDCLASS.
