CLASS zcl_dnt_interface_helper DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    TYPES: BEGIN OF gts_serv_item_data,
             zz1_subscriptionrefid_sri  TYPE zz1_subscriptionrefid,
             zz1_external_reference_sri TYPE zz1_external_reference,
             item_guid                  TYPE crmt_object_guid,
             btmf_process               TYPE ist_process,
             auto_renew_exten           TYPE crms4_auto_renew_exten_dura,
             auto_renew_indicator       TYPE crms4_auto_renew_indicator,
           END OF gts_serv_item_data.

    TYPES ts_staging_data   TYPE zdt_dnt_staging.

    TYPES tt_staging_data   TYPE STANDARD TABLE OF zdt_dnt_staging WITH EMPTY KEY.
    TYPES tt_headcust_data  TYPE STANDARD TABLE OF zdt_som_headcust WITH EMPTY KEY.
    TYPES tt_serv_item_data TYPE STANDARD TABLE OF gts_serv_item_data WITH EMPTY KEY.

    TYPES tt_subs_ref_id    TYPE RANGE OF zdt_dnt_staging-subs_ref_id.
    TYPES tt_trans_id       TYPE RANGE OF zdt_dnt_staging-transaction_id.
    TYPES tt_status         TYPE RANGE OF zdt_dnt_staging-status.
    TYPES tt_created_on     TYPE RANGE OF zdt_dnt_staging-created_on.
    TYPES tt_created_at     TYPE RANGE OF zdt_dnt_staging-created_at.

    DATA gt_trans_id       TYPE tt_trans_id.
    DATA gt_subs_ref_id    TYPE tt_subs_ref_id.
    DATA gt_status         TYPE tt_status.
    DATA gt_created_on     TYPE tt_created_on.
    DATA gt_created_at     TYPE tt_created_at.

    DATA gt_staging_data   TYPE tt_staging_data.
    DATA gt_headcust_data  TYPE tt_headcust_data.
    DATA gt_serv_item_data TYPE tt_serv_item_data.

    DATA go_utils          TYPE REF TO zcl_utils.

    DATA gv_test_flag      TYPE abap_bool.
    DATA gv_error_count    TYPE i.

    CONSTANTS gc_success TYPE char1 VALUE 'S'.
    CONSTANTS gc_error   TYPE char1 VALUE 'E'.
    CONSTANTS gc_abort   TYPE char1 VALUE 'A'.

    CONSTANTS: BEGIN OF gc_status,
                 error     TYPE zde_dnt_status VALUE 'E', " Error
                 processed TYPE zde_dnt_status VALUE 'S', " Processed
                 staged    TYPE zde_dnt_status VALUE 'P', " Staged
               END OF gc_status.

    METHODS constructor
      IMPORTING iv_test_flag   TYPE abap_bool        DEFAULT abap_true
                it_trans_id    TYPE tt_trans_id      OPTIONAL
                it_subs_ref_id TYPE tt_subs_ref_id   OPTIONAL
                it_status      TYPE tt_status        OPTIONAL
                it_created_on  TYPE tt_created_on    OPTIONAL
                it_created_at  TYPE tt_created_at    OPTIONAL
                io_utils       TYPE REF TO zcl_utils OPTIONAL.

    METHODS process.

    METHODS display_alv
      IMPORTING im_title TYPE lvc_title OPTIONAL.

  PROTECTED SECTION.
    METHODS set_column_properties
      IMPORTING io_columns   TYPE REF TO cl_salv_columns_table
                iv_fieldname TYPE lvc_fname
                iv_short     TYPE scrtext_s
                iv_medium    TYPE scrtext_m
                iv_long      TYPE scrtext_l.

    METHODS get_staging_data.

    METHODS get_headcust_data
      RAISING zcx_utils.

    METHODS get_serv_item_data
      RAISING zcx_utils.

    METHODS update_headcust_db
      CHANGING cs_staging_data TYPE ts_staging_data
      RAISING  zcx_utils.

    METHODS trigger_i031
      CHANGING cs_staging_data TYPE ts_staging_data.

    METHODS turn_off_auto_renew
      CHANGING cs_staging_data TYPE ts_staging_data.

    METHODS update_staging_db
      CHANGING cs_staging_data TYPE ts_staging_data.

    METHODS send_webex_notification
      IMPORTING VALUE(iv_msg)          TYPE string          OPTIONAL
                VALUE(is_staging_data) TYPE zdt_dnt_staging OPTIONAL.

ENDCLASS.


CLASS zcl_dnt_interface_helper IMPLEMENTATION.
  METHOD constructor.
    CLEAR: gv_test_flag,
           gv_error_count,
           gt_trans_id,
           gt_status,
           gt_subs_ref_id,
           gt_created_on,
           gt_created_at,
           go_utils.

    " Set the Selection Screen Filters
    gv_test_flag   = iv_test_flag.
    gt_trans_id    = it_trans_id.
    gt_subs_ref_id = it_subs_ref_id.
    gt_status      = it_status.
    gt_created_on  = it_created_on.
    gt_created_at  = it_created_at.

    IF io_utils IS NOT INITIAL.
      go_utils = io_utils.
    ELSE.
      go_utils = NEW zcl_utils( ).
    ENDIF.

    " Initialize the logger with configuration
    DATA(ls_logger_config) = VALUE zcl_utils=>gts_logger_config( write_to_spool     = abap_true
                                                                 write_to_job_logs  = xsdbool( sy-batch = abap_true )
                                                                 auto_detect_caller = abap_true ).
    go_utils->init_logger( ls_logger_config ).
  ENDMETHOD.

  METHOD display_alv.
    TRY.
        " Create SALV table instance
        cl_salv_table=>factory( IMPORTING r_salv_table = DATA(lo_alv)
                                CHANGING  t_table      = gt_staging_data ).

        " Set standard functions and display settings
        lo_alv->get_functions( )->set_all( abap_true ).
        lo_alv->get_columns( )->set_optimize( abap_true ).
        lo_alv->get_display_settings( )->set_striped_pattern( abap_true ).

        DATA(lo_columns) = lo_alv->get_columns( ).

        " Hide client field
        TRY.
            lo_columns->get_column( 'MANDT' )->set_visible( abap_false ).
          CATCH cx_salv_not_found.
            " Ignore if field doesn't exist
        ENDTRY.

        " Set column titles for better readability
        TRY.
            set_column_properties( io_columns   = lo_columns
                                   iv_fieldname = 'PROCESSED_FLAG'
                                   iv_short     = 'Proc'
                                   iv_medium    = 'Processed'
                                   iv_long      = 'Processed Flag' ).

            set_column_properties( io_columns   = lo_columns
                                   iv_fieldname = 'ERROR_MSG'
                                   iv_short     = 'Error'
                                   iv_medium    = 'Error Msg'
                                   iv_long      = 'Error Message' ).

          CATCH cx_salv_not_found INTO DATA(lx_not_found).
            " Handle column not found exception
            MESSAGE lx_not_found->get_text( ) TYPE 'I'.
        ENDTRY.

        " Set functions
        DATA(lr_functions) = lo_alv->get_functions( ).
        lr_functions->set_all( ).

        " Add title to the ALV output
        DATA(lr_display_settings) = lo_alv->get_display_settings( ).
        lr_display_settings->set_list_header( im_title ).

        " Display the ALV
        lo_alv->display( ).

      CATCH cx_salv_msg INTO DATA(lx_salv).
        MESSAGE lx_salv->get_text( ) TYPE gc_error.
    ENDTRY.
  ENDMETHOD.

  METHOD get_headcust_data.
    CLEAR gt_headcust_data.

    " Get matching headcust records using modern ABAP syntax with inner join
    SELECT h~*
      FROM zdt_som_headcust AS h
             INNER JOIN
               @gt_staging_data AS s ON h~sub_ref_id = s~subs_ref_id
      INTO TABLE @gt_headcust_data.
    ##DB_FEATURE_MODE[ITABS_IN_FROM_CLAUSE].
    IF sy-subrc IS INITIAL.
    ENDIF.

    go_utils->log_message( iv_msg_text    = |Retrieved { lines( gt_headcust_data ) } records from HEADCUST table|
                           iv_block_level = 0 ).
  ENDMETHOD.

  METHOD get_serv_item_data.
    CLEAR gt_serv_item_data.

    " Fetch only those Items which have Active Auto-Renewal
    SELECT
      FROM zcds_i_serv_i AS i
             INNER JOIN
               @gt_staging_data AS s ON i~zz1_subscriptionrefid_sri = s~subs_ref_id
      FIELDS i~zz1_subscriptionrefid_sri,
             i~zz1_external_reference_sri,
             i~item_guid,
             i~btmf_process,
             i~auto_renew_exten,
             i~auto_renew_indicator
      WHERE i~objtype_h       = @zif_constants=>gc_serv-subs_contract
        AND i~stat_activation = @zif_constants=>gc_serv-technically_active
        AND i~stat_cont_ts    = @zif_constants=>gc_serv-cont_ts
      INTO CORRESPONDING FIELDS OF TABLE @gt_serv_item_data.
    ##DB_FEATURE_MODE[ITABS_IN_FROM_CLAUSE].
    IF sy-subrc IS INITIAL.
    ENDIF.

    go_utils->log_message( iv_msg_text    = |Retrieved { lines( gt_serv_item_data ) } records from SERV_I table|
                           iv_block_level = 0 ).
  ENDMETHOD.

  METHOD get_staging_data.
    CLEAR gt_staging_data.

    " Fetch all unprocessed records from the staging table - only from staging
    SELECT * FROM zdt_dnt_staging
      WHERE transaction_id IN @gt_trans_id
        AND subs_ref_id    IN @gt_subs_ref_id
        AND created_on     IN @gt_created_on
        AND created_at     IN @gt_created_at
        AND status         IN @gt_status
      ORDER BY transaction_id, subs_ref_id
      INTO TABLE @gt_staging_data.
    IF sy-subrc IS NOT INITIAL.
      " No matching records found
      go_utils->log_message( iv_msg_text    = |No unprocessed records were found in the staging table|
                             iv_block_level = 0 ).
    ELSE.
      go_utils->log_message( iv_msg_text    = |Retrieved { lines( gt_staging_data ) } records from Staging table|
                             iv_block_level = 0 ).
    ENDIF.
  ENDMETHOD.

  METHOD process.
    " Log start
    go_utils->log_message( iv_msg_text    = |Processing Started in { COND char15( WHEN gv_test_flag = abap_true
                                                                                  THEN '[TEST Mode]'
                                                                                  ELSE '[UPDATE Mode]' ) }|
                           iv_block_level = 0 ).

    TRY.
        " Get DNT staging data based on selection criteria
        get_staging_data( ).
        IF gt_staging_data IS INITIAL.
          RETURN.
        ENDIF.

        " Get headcust data
        get_headcust_data( ).

        " Get SERV_I Data
        get_serv_item_data( ).

        " Group Staging data by Transaction IDs
        LOOP AT gt_staging_data ASSIGNING FIELD-SYMBOL(<fs_staging>)
             GROUP BY ( transaction_id = <fs_staging>-transaction_id )
             REFERENCE INTO DATA(lt_group).

          " Processing Subs Ref ID(s) grouped by Transaction ID
          LOOP AT GROUP lt_group ASSIGNING FIELD-SYMBOL(<ls_staging_data>).

            go_utils->log_message( iv_msg_text     = |Processing Transaction ID: { lt_group->transaction_id }|
                                   iv_indent_level = 0
                                   iv_block_level  = 0 ).

            go_utils->log_message( iv_msg_text     = |Processing Subs Ref ID: { <ls_staging_data>-subs_ref_id }|
                                   iv_indent_level = 1
                                   iv_block_level  = 0 ).

            " Update ZDT_SOM_HEADCUST table with DNT data
            update_headcust_db( CHANGING cs_staging_data = <ls_staging_data> ).

            " Turn OFF Auto Renewal
            turn_off_auto_renew( CHANGING cs_staging_data = <ls_staging_data> ).

            " Trigger i031 Notification
            trigger_i031( CHANGING cs_staging_data = <ls_staging_data> ).

            " Update the Staging DB
            update_staging_db( CHANGING cs_staging_data = <ls_staging_data> ).
          ENDLOOP.

        ENDLOOP.

      CATCH zcx_utils INTO DATA(lx_utils).
        DATA(lv_exception_msg) = lx_utils->get_text( ).
        go_utils->log_message( |{ lv_exception_msg }| ).

        " Send Webex Notification
        send_webex_notification( iv_msg = lv_exception_msg ).
    ENDTRY.

    go_utils->log_message(
        iv_msg_text    = |Out of total { lines( gt_staging_data ) } records, { gv_error_count } failed|
        iv_block_level = 0 ).
  ENDMETHOD.

  METHOD send_webex_notification.
    DATA lv_msg TYPE string.

    lv_msg = |**Instance:** { sy-sysid }\n| &&
             |**Date:** { sy-datum DATE = ISO }\n| &&
             |**Process:** DNT Interface (O015)\n| &&
             |{ COND #( WHEN is_staging_data IS SUPPLIED
                        THEN |**Transaction ID:** { is_staging_data-transaction_id }\n| && |**Subs Ref ID:** { is_staging_data-subs_ref_id }\n|
                        ELSE `` ) }| &&
             |**Errors(s):**\n| &&
             |{ COND #( WHEN iv_msg IS NOT INITIAL
                        THEN |- { iv_msg }\n|
                        ELSE `` ) }| &&
             |- Please check **ZDT_DNT_STAGING** for further details|.

    TRY.
        go_utils->trigger_webex_alert( is_request = VALUE #( markdown = lv_msg ) ).
      CATCH zcx_dyn_msg_exception INTO DATA(lx_webex).
        go_utils->log_message( iv_msg_text    = |Webex Alert Trigger Failed: { lx_webex->get_text( ) }|
                               iv_block_level = 0 ).
    ENDTRY.
  ENDMETHOD.

  METHOD set_column_properties.
    TRY.
        DATA(lo_column) = io_columns->get_column( iv_fieldname ).
        lo_column->set_short_text( iv_short ).
        lo_column->set_medium_text( iv_medium ).
        lo_column->set_long_text( iv_long ).

      CATCH cx_salv_not_found.
        " Ignore if column doesn't exist
    ENDTRY.
  ENDMETHOD.

  METHOD trigger_i031.
    CONSTANTS lc_app_name TYPE string VALUE 'SAP BRIM'.
    CONSTANTS lc_dash     TYPE string VALUE '-'.
    CONSTANTS lc_colon    TYPE string VALUE ':'.

    DATA lv_event_time TYPE string.
    DATA lv_ts         TYPE timestamp.

    DATA ls_response   TYPE zcl_som_i003b_subs_snapshot=>payload_i031_type.

    DATA lt_error_log  TYPE STANDARD TABLE OF zdt_outbound_log.

    IF cs_staging_data-status = gc_status-error.
      go_utils->log_message( iv_msg_text     = |Skipped due to error in previous step.|
                             iv_indent_level = 0 ).
      RETURN.
    ENDIF.

    DATA(lo_trigger_i031) = NEW zcl_som_i003b_subs_snapshot( ).

    " To validate and get details required for i031 Trigger
    DATA(ls_item_data) = VALUE #( gt_serv_item_data[ zz1_subscriptionrefid_sri = cs_staging_data-subs_ref_id ] OPTIONAL ).

    IF ls_item_data IS NOT INITIAL.
      GET TIME STAMP FIELD lv_ts.
      lv_event_time = lv_ts.

      " Prepare Response Structure
      ls_response-sender-application_name = lc_app_name.

      CONCATENATE lv_event_time+0(4) lc_dash lv_event_time+4(2) lc_dash lv_event_time+6(2) space lv_event_time+8(2)
                  lc_colon lv_event_time+10(2) lc_colon lv_event_time+12(2)
                  INTO ls_response-order_data-header-event_time.

      ls_response-order_data-header-customer_subscription_id = ls_item_data-zz1_subscriptionrefid_sri.

      IF gv_test_flag = abap_false.
        lo_trigger_i031->send_notification_response(
          EXPORTING is_brim_response       = ls_response
                    im_actual_run          = abap_true
                    im_subscription_ref_id = ls_item_data-zz1_subscriptionrefid_sri
                    im_weborder_id         = ls_item_data-zz1_external_reference_sri
          IMPORTING ex_error               = DATA(lv_failed)
          CHANGING  ct_error_log           = lt_error_log ).
      ENDIF.

      IF lv_failed IS NOT INITIAL.
        cs_staging_data-error_msg = |I031 Notification Trigger Failed|.
        cs_staging_data-status    = gc_status-error.
        go_utils->log_message( |Failed for subscription: { ls_item_data-zz1_subscriptionrefid_sri }| ).

        send_webex_notification( iv_msg          = CONV #( cs_staging_data-error_msg )
                                 is_staging_data = cs_staging_data ).
      ELSE.
        go_utils->log_message( |Success for subscription: { ls_item_data-zz1_subscriptionrefid_sri }| ).
      ENDIF.

      CLEAR: lv_failed,
             lv_ts,
             lv_event_time,
             ls_response,
             lt_error_log.
    ELSE.
      go_utils->log_message( |No item data found for subscription: { cs_staging_data-subs_ref_id }| ).
    ENDIF.
  ENDMETHOD.

  METHOD turn_off_auto_renew.
    DATA lt_return TYPE bapirettab.

    CONSTANTS lc_chng_auto_renew TYPE crmt_btmf_process VALUE 'CHNG_AUTO_RENEW'.

    IF cs_staging_data-status = gc_status-error.
      go_utils->log_message( iv_msg_text     = |Skipped due to error in previous step.|
                             iv_indent_level = 0 ).
      RETURN.
    ENDIF.

    " Fill Control parameters for BTMF
    DATA(ls_control) = VALUE crmt_isx_control_change_api( save_order        = abap_true
                                                          commit_after_save = abap_false
                                                          no_bdoc_send      = abap_true  ).

    go_utils->log_message( iv_msg_text     = |Deactivating AR for Subs Ref ID: { cs_staging_data-subs_ref_id }|
                           iv_indent_level = 0 ).

    " Contracts for each Subs Ref ID
    LOOP AT gt_serv_item_data ASSIGNING FIELD-SYMBOL(<ls_item_data>)
         WHERE     zz1_subscriptionrefid_sri = cs_staging_data-subs_ref_id
               AND auto_renew_indicator      = abap_true.

      DATA(ls_change_data) =
       VALUE crmt_isx_contract_change_rfc(
                 item_guid          = <ls_item_data>-item_guid
                 process            = lc_chng_auto_renew
                 process_attributes = VALUE #(
                     ( name = cl_crms4_btmf_chng_auto_renew=>gc_attrname_auto_renew_ind  value = abap_false )  ) ).

      IF gv_test_flag = abap_false.
        " Trigger BTMF CHNG_AUTO_RENEW  Process
        CALL FUNCTION 'CRM_ISX_BTX_API_CONT_CHANGE'
          EXPORTING is_change_data = ls_change_data
                    is_control     = ls_control
          IMPORTING et_return      = lt_return.
      ENDIF.

      IF    line_exists( lt_return[ type = gc_error ] )
         OR line_exists( lt_return[ type = gc_abort ] ).

        DATA(lv_error_msg) = |AR deactivation failed for item GUID: { <ls_item_data>-item_guid }|.

        go_utils->log_message( iv_msg_text     = lv_error_msg
                               iv_indent_level = 1 ).

        IF cs_staging_data-error_msg IS INITIAL.
          cs_staging_data-error_msg = lv_error_msg.
        ELSE.
          cs_staging_data-error_msg = |{ cs_staging_data-error_msg }, { <ls_item_data>-item_guid }|.
        ENDIF.

        cs_staging_data-status = gc_status-error.

        gv_error_count += 1.

        send_webex_notification( iv_msg          = CONV #( cs_staging_data-error_msg )
                                 is_staging_data = cs_staging_data ).

      ELSE.
        go_utils->log_message( iv_msg_text     = |AR deactivated for item GUID: { <ls_item_data>-item_guid }|
                               iv_indent_level = 1 ).
      ENDIF.

      CLEAR:
       ls_change_data,
       lt_return.

    ENDLOOP.
    IF sy-subrc IS NOT INITIAL.
      go_utils->log_message( iv_msg_text     = |Auto-renewal is not active for the subscription|
                             iv_indent_level = 1 ).

    ENDIF.
  ENDMETHOD.

  METHOD update_headcust_db.
    DATA lt_headcust_updates TYPE tt_headcust_data.

    " Find matching HEADCUST data
    LOOP AT gt_headcust_data ASSIGNING FIELD-SYMBOL(<fs_headcust>)
         WHERE sub_ref_id = cs_staging_data-subs_ref_id.

      <fs_headcust>-ea_proposal_id     = cs_staging_data-proposal_id.
      <fs_headcust>-dnt                = cs_staging_data-reason_code.
      <fs_headcust>-linked_subs_ref_id = cs_staging_data-linked_subs_ref_id.  " Code Insert by VAIBHAGO D2AK903835 O2CSM-25580
      APPEND <fs_headcust> TO lt_headcust_updates.
    ENDLOOP.
    " If any record was found in the above loop
    IF sy-subrc IS INITIAL.
      " Mark staging record as processed
      cs_staging_data-status = gc_status-processed.
    ELSE.
      cs_staging_data-status    = gc_status-error. " Mark the staging record as Error
      cs_staging_data-error_msg = 'No matching record found in ZDT_SOM_HEADCUST'(003).
      gv_error_count += 1.
      go_utils->log_message( iv_msg_text     = |No matching record found in ZDT_SOM_HEADCUST|
                             iv_indent_level = 0 ).

      send_webex_notification( iv_msg          = CONV #( cs_staging_data-error_msg )
                               is_staging_data = cs_staging_data ).
    ENDIF.

    " Update HEADCUST table
    IF lt_headcust_updates IS NOT INITIAL.
      " Perform updates in database only in Update Mode
      IF gv_test_flag = abap_false.
        UPDATE zdt_som_headcust FROM TABLE lt_headcust_updates.
        IF sy-subrc IS NOT INITIAL.
          go_utils->log_message( iv_msg_text     = |ZDT_SOM_HEADCUST Update Failed|
                                 iv_indent_level = 0 ).

          RAISE EXCEPTION NEW zcx_utils( msgv1 = |HEADCUST Updation failed for |
                                         msgv2 = |Transaction ID: { cs_staging_data-transaction_id }|
                                         msgv3 = |Subs Ref ID: { cs_staging_data-subs_ref_id }| ).
        ENDIF.
      ENDIF.

      go_utils->log_message( iv_msg_text     = |{ lines( lt_headcust_updates ) } records updated successfully|
                             iv_indent_level = 0 ).
    ENDIF.
  ENDMETHOD.

  METHOD update_staging_db.
    IF gv_test_flag = abap_true.
      go_utils->log_message( |Staging DB Updated Successfully for Transaction ID { cs_staging_data-transaction_id }| ).
      EXIT.
    ENDIF.

    cs_staging_data-changed_on = sy-datum.
    cs_staging_data-changed_at = sy-uzeit.
    cs_staging_data-changed_by = sy-uname.

    UPDATE zdt_dnt_staging FROM cs_staging_data.
    IF sy-subrc IS INITIAL.
      go_utils->log_message( |Staging DB Updated Successfully for Transaction ID { cs_staging_data-transaction_id }| ).
      COMMIT WORK.
    ELSE.
      DATA(lv_error_msg) = |Staging DB Updation Failed for Transaction ID { cs_staging_data-transaction_id }|.

      go_utils->log_message( lv_error_msg ).

      send_webex_notification( iv_msg          = lv_error_msg
                               is_staging_data = cs_staging_data ).
      ROLLBACK WORK.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
