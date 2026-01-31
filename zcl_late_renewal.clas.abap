CLASS zcl_late_renewal DEFINITION
  PUBLIC
  CREATE PRIVATE.

  PUBLIC SECTION.
    TYPES: BEGIN OF gts_prev_subs_data,
             term_end_date         TYPE timestamp,
             grace_period_end_date TYPE timestamp,
           END OF gts_prev_subs_data.

    TYPES gts_payload            TYPE zcl_som_subscritpion_order_cre=>gty_createorder.
    TYPES gts_orderline          TYPE zcl_som_subscritpion_order_cre=>gty_lineitem.

    TYPES gtt_orderlines         TYPE STANDARD TABLE OF gts_orderline WITH DEFAULT KEY.
    TYPES gtt_order_origin_range TYPE RANGE OF zz1_order_origin.

    DATA gv_min_activation_date      TYPE timestampl.
    DATA gv_prev_contract_enddate    TYPE timestampl.

    DATA gs_topmost_line             TYPE gts_orderline.
    DATA gv_is_late_renewal_eligible TYPE char1.
    DATA gv_is_brm_order             TYPE char1.
    DATA gv_changes_made             TYPE char1.
    DATA gv_skip_prev_subs_id_check  TYPE char1.

    CONSTANTS gc_yes TYPE char1 VALUE 'Y'.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_instance) TYPE REF TO zcl_late_renewal.

    METHODS override_bdom
      IMPORTING iv_bill_pref TYPE char4
      CHANGING  cv_bdom      TYPE tdline.

    METHODS get_topmost_line
      IMPORTING it_orderlines          TYPE gtt_orderlines OPTIONAL
      RETURNING VALUE(rs_topmost_line) TYPE gts_orderline.

    METHODS set_skip_validation_flag
      IMPORTING is_payload     TYPE gts_payload
      RETURNING VALUE(rv_flag) TYPE char1.

    METHODS upd_migration_act_date
      CHANGING cs_payload TYPE gts_payload.

    METHODS is_brm_order
      IMPORTING is_payload     TYPE gts_payload
      RETURNING VALUE(rv_flag) TYPE char1.

    METHODS get_prev_subs_data
      IMPORTING is_payload               TYPE gts_payload
      RETURNING VALUE(rs_prev_subs_data) TYPE gts_prev_subs_data
      RAISING   zcx_utils.

    METHODS is_late_renewal_eligible
      IMPORTING is_payload     TYPE gts_payload
      RETURNING VALUE(rv_flag) TYPE char1
      RAISING   zcx_utils.

    METHODS override_dates
      IMPORTING iv_bill_pref TYPE char4 OPTIONAL
                it_sku       TYPE zcl_som_subscritpion_order_cre=>gtt_usagesku
                it_skutable  TYPE zcl_som_subscritpion_order_cre=>gtt_skutable
      CHANGING  cs_payload   TYPE gts_payload.

private section.

  class-data GO_INSTANCE type ref to ZCL_LATE_RENEWAL .

  methods GET_MIN_TIMESTAMP
    importing
      !IV_TS1 type TIMESTAMPL
      !IV_TS2 type TIMESTAMPL
    returning
      value(RV_MIN_TS) type TIMESTAMPL .
  methods GET_SAAS_ORIGIN_RANGE
    returning
      value(RT_RANGE) type GTT_ORDER_ORIGIN_RANGE
    raising
      ZCX_UTILS .
  methods PROCESS_MINOR_LINES
    importing
      !IT_SKU type ZCL_SOM_SUBSCRITPION_ORDER_CRE=>GTT_USAGESKU
      !IT_SKUTABLE type ZCL_SOM_SUBSCRITPION_ORDER_CRE=>GTT_SKUTABLE
    changing
      !CS_ORDERLINES type GTT_ORDERLINES .
  methods HANDLE_RECURRING_CHARGE
    changing
      !CS_ORDERLINE type GTS_ORDERLINE .
  methods HANDLE_USAGE_CHARGE
    importing
      !IT_SKU type ZCL_SOM_SUBSCRITPION_ORDER_CRE=>GTT_USAGESKU
      !IT_SKUTABLE type ZCL_SOM_SUBSCRITPION_ORDER_CRE=>GTT_SKUTABLE
      !IT_ORDERLINES type GTT_ORDERLINES
    changing
      !CS_ORDERLINE type GTS_ORDERLINE .
  methods UPD_TOPMOST_ACT_DATE
    changing
      !CS_ORDERLINES type GTT_ORDERLINES .
  methods UPD_CONTRACT_END_DATE
    changing
      !CS_ORDERLINES type GTT_ORDERLINES .
  methods HANDLE_OTHER_CHARGES
    changing
      !CS_ORDERLINE type GTS_ORDERLINE .
ENDCLASS.



CLASS ZCL_LATE_RENEWAL IMPLEMENTATION.


  METHOD get_instance.
    " ---------------------------------------------------------------------------
    " Program Name    : ZCL_LATE_RENEWAL                                       -
    " Object ID       : O014                                                   -
    " Title           : Late Renewal Process                                   -
    " Developer       : Vaibhav Goel                                           -
    " Creation Date   : 09/17/2025                                             -
    " Description     : Late Renewal Helper Class                              -
    " ---------------------------------------------------------------------------
    " Modification History (Latest on top)                                     -
    "  User ID    Date        TR           Change Request/Defect No            -
    "  VAIBHAGO   09/17/2025  D2AK903752   O2CSM-25569 Late Renewal Logic      -
    " ---------------------------------------------------------------------------

    IF go_instance IS INITIAL.
      go_instance = NEW #( ).
    ENDIF.

    ro_instance = go_instance.
  ENDMETHOD.


  METHOD get_topmost_line.
    CONSTANTS lc_bundle TYPE zde_bom_level VALUE 'Bundle'.
    CONSTANTS lc_major  TYPE zde_bom_level VALUE 'Major'.

    IF gs_topmost_line IS NOT INITIAL.
      rs_topmost_line = gs_topmost_line.
      RETURN.
    ENDIF.

    TRY.
        " Check for a Bundle Line First
        rs_topmost_line = it_orderlines[ item_type_code = lc_bundle ].
      CATCH cx_sy_itab_line_not_found.
        TRY.
            " If No Bundle was found, then look for an ATO Line
            rs_topmost_line = it_orderlines[ item_type_code = lc_major ].
          CATCH cx_sy_itab_line_not_found.
        ENDTRY.
    ENDTRY.

    gs_topmost_line = rs_topmost_line.
  ENDMETHOD.


METHOD is_late_renewal_eligible.
*****************************************************************************
* Title           : Late Renewal processing                                 *
* Developer       : Vaibhav Goel                                            *
* Creation Date   : 10/01/2025                                              *
* Description     : Late Renewal processing                                 *
* Functional Name : Jeevan Prakash Kasim Setty                              *
*****************************************************************************
*****************************************************************************
* Modification History (Latest on top)                                      *
* User ID        Date          TR           Change Request/Defect No        *
* JKASIMSE       01/15/2026  D2AK904614    O2CSM-28042 LateRenewal TNC+ P2P *
* JKASIMSE       01/05/2026  D2AK904497    O2CSM-27778 TnC+ in Late Renewal *
*****************************************************************************


    DATA lv_tstmp_char      TYPE char30.
    DATA lv_prev_enddate    TYPE char8.
    DATA lv_activationdate  TYPE char8.
    DATA lv_graceperioddate TYPE char8.

    CONSTANTS lc_saas_offer TYPE char4 VALUE 'XAAS'.
**  Begin of Code Insert by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+ in Late Renewal
    CONSTANTS lc_sw_based_offer TYPE char8 VALUE 'SW BASED'.
    CONSTANTS lc_device_based_offer TYPE char12 VALUE 'DEVICE BASED'.
**  End of Code Insert by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+ in Late Renewal

    CLEAR: gv_is_late_renewal_eligible,
           gv_prev_contract_enddate.

    " Get header and topmost line
    DATA(ls_header) = is_payload-orderheader[ 1 ].
    DATA(ls_topmost_line) = get_topmost_line( is_payload-orderlines ).
    DATA(lr_saas_origin) = get_saas_origin_range( ).

    " Check all renewal conditions
    DATA(lv_is_ar_mr) = xsdbool(    ls_topmost_line-actiontype = zcl_som_subscritpion_order_cre=>gc_auto_renewal
                                 OR ls_topmost_line-actiontype = zcl_som_subscritpion_order_cre=>gc_manual_renewal ).

** Begin-of-Code Insert By JKASIMSE on 01/15/2026 Userstory O2CSM-28042 TR D2AK904614  LateRenewal TNC+ P2P
    TRY.
        IF ls_header-sourcesubscriptionreferenceid IS NOT INITIAL.
          lv_is_ar_mr = abap_true.
        ENDIF.
      CATCH cx_sy_itab_line_not_found.
    ENDTRY.
** End-of-Code Insert By JKASIMSE on 01/15/2026 Userstory O2CSM-28042 TR D2AK904614  LateRenewal TNC+ P2P


    " If the order is a SaaS Renewal (configAdditionalItemInfo == XAAS)
    DATA(lv_is_xaas) = xsdbool( to_upper( ls_topmost_line-navitemcustomtab[ 1 ]-configadditionaliteminfo ) = lc_saas_offer ).

**  Begin of Code Insert by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+ in Late Renewal
    " If the order is a TnC+ SW Based (configAdditionalItemInfo == SW BASED)
    DATA(lv_is_sw_based) = xsdbool( to_upper( ls_topmost_line-navitemcustomtab[ 1 ]-configadditionaliteminfo ) = lc_sw_based_offer ).

    " If the order is a TnC+ Device Based  (configAdditionalItemInfo == DEVICE BASED)
    DATA(lv_is_device_based) = xsdbool( to_upper( ls_topmost_line-navitemcustomtab[ 1 ]-configadditionaliteminfo ) = lc_device_based_offer  ).
**  End of Code Insert by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+ in Late Renewal




    " SaaS Renewal (orderSource = CDC-SUB-RENEWAL, CDC-Q2O, CDC-AMO)
    DATA(lv_is_saas_order) = xsdbool( NOT ls_header-orderorigin IN lr_saas_origin ).

    " Check if any of the Lines has lateRenewalEligible flag as 'Y'
    DATA(lv_has_late_eligible_line) = xsdbool( line_exists( is_payload-orderlines[ laterenewaleligible = gc_yes ] ) ).

    " Check a few pre-conditions first before proceeding
    IF     lv_is_ar_mr                = abap_true
       AND ls_header-migratedsub     IS INITIAL      " Not a Migration Order
**  Begin of Code Modify by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+ in Late Renewal
*       AND  lv_is_saas_order  = abap_true  AND lv_is_xaas = abap_true
       AND ( ( lv_is_saas_order  = abap_true  AND lv_is_xaas = abap_true )
            OR   lv_is_sw_based = abap_true    OR lv_is_device_based  = abap_true )
**  End of Code Modify by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+ in Late Renewal

       AND lv_has_late_eligible_line  = abap_true.


      DATA(lv_pre_checks_satisfy) = abap_true.
    ENDIF.

    IF lv_pre_checks_satisfy IS INITIAL.
      RETURN.
    ENDIF.

    " Get the values from BRIM System
    IF    ls_header-prevsubscrcontractenddate IS INITIAL
       OR ls_header-prevsubscrgraceperioddate IS INITIAL.
      " Get Previous Subs Details
      DATA(ls_prev_subs_data) = get_prev_subs_data( is_payload ).
      ls_header-prevsubscrcontractenddate = ls_prev_subs_data-term_end_date.
      ls_header-prevsubscrgraceperioddate = ls_prev_subs_data-grace_period_end_date.
    ENDIF.

    " Set previous contract end date (its already +1 day)
    gv_prev_contract_enddate = ls_header-prevsubscrcontractenddate.

    " Convert packed TIMESTAMPL to string to compare only the Dates
    lv_tstmp_char = gv_prev_contract_enddate.
    lv_tstmp_char = condense( val  = lv_tstmp_char
                              from = ` `
                              to   = `` ).
    lv_prev_enddate = lv_tstmp_char(8).
    CLEAR lv_tstmp_char.

    lv_tstmp_char = ls_topmost_line-activationdate.
    lv_tstmp_char = condense( val  = lv_tstmp_char
                              from = ` `
                              to   = `` ).
    lv_activationdate = lv_tstmp_char(8).
    CLEAR lv_tstmp_char.

    lv_tstmp_char = ls_header-prevsubscrgraceperioddate.
    lv_tstmp_char = condense( val  = lv_tstmp_char
                              from = ` `
                              to   = `` ).
    lv_graceperioddate = lv_tstmp_char(8).
    CLEAR lv_tstmp_char.

    " If the renewal order is within the grace period (Previous Term End Date and Grace Period End Date),
    DATA(lv_in_grace_period) = xsdbool(     lv_prev_enddate   < lv_activationdate
                                        AND lv_activationdate < lv_graceperioddate ).

    " Check if all conditions are met
    IF     lv_pre_checks_satisfy = abap_true
       AND lv_in_grace_period    = abap_true.
      gv_is_late_renewal_eligible = abap_true.
      rv_flag = abap_true.
    ENDIF.
  ENDMETHOD.


  METHOD override_dates.
    CLEAR gv_changes_made.

    IF gv_is_late_renewal_eligible IS INITIAL.
      RETURN.
    ENDIF.

    " Process minor lines first
    process_minor_lines( EXPORTING it_sku        = it_sku
                                   it_skutable   = it_skutable
                         CHANGING  cs_orderlines = cs_payload-orderlines ).

    " Update activation dates for the topmost line
    upd_topmost_act_date( CHANGING cs_orderlines = cs_payload-orderlines ).

    " Check if any changes were made
    IF gv_changes_made = abap_false.
      RETURN.
    ENDIF.

    TRY.
        " For Setting HeadCust Late Renewal Flag
        ASSIGN cs_payload-orderheader[ 1 ] TO FIELD-SYMBOL(<ls_header>).
        IF <ls_header> IS ASSIGNED.
          ASSIGN <ls_header>-navheadcustomtab[ 1 ] TO FIELD-SYMBOL(<ls_nav_tab>).
          IF <ls_nav_tab> IS ASSIGNED.
            <ls_nav_tab>-late_renewal = abap_true.
          ENDIF.
        ENDIF.
      CATCH cx_sy_itab_line_not_found.
    ENDTRY.

    " Calculate and update contract end dates for all lines
    upd_contract_end_date( CHANGING cs_orderlines = cs_payload-orderlines ).

    " Set the Bill Immediate Flag for all the lines in case of SSD
    IF iv_bill_pref = zif_constants=>gc_bill_preference-ssd.
      MODIFY cs_payload-orderlines FROM VALUE #( billimmediate = gc_yes )
             TRANSPORTING billimmediate
             WHERE subscription_id IS NOT INITIAL.
    ENDIF.
  ENDMETHOD.


  METHOD get_min_timestamp.
    rv_min_ts = COND timestampl(
                   WHEN iv_ts1 < iv_ts2 THEN iv_ts1 ELSE iv_ts2 ).
  ENDMETHOD.


  METHOD get_saas_origin_range.
    TRY.
        NEW zcl_utils( )->get_tvarvc_range( EXPORTING iv_name = 'LATE_RENEWAL_ORIGIN'
                                            RECEIVING rt_data = rt_range ).
      CATCH zcx_utils INTO DATA(lx_utils).
        RAISE EXCEPTION lx_utils.
    ENDTRY.
  ENDMETHOD.


  METHOD process_minor_lines.
*****************************************************************************
** Modification History (Latest on top)                                     *
**   User ID     Date          TR        Change Request/Defect No           *
* JKASIMSE     01/05/2026   D2AK904497   O2CSM-27778 TNC+ Late Renewal      *
*****************************************************************************

    LOOP AT cs_orderlines ASSIGNING FIELD-SYMBOL(<ls_orderline>)
         WHERE item_type_code = zcl_som_subscritpion_order_cre=>gc_minor.

      IF gv_min_activation_date IS INITIAL.
        gv_min_activation_date = <ls_orderline>-activationdate.
      ENDIF.

      IF <ls_orderline>-laterenewaleligible = 'Y'. " Late Renewal Eligible
        DATA(ls_sku_detail) = VALUE #( it_sku[ material = <ls_orderline>-productname ] OPTIONAL ).

        CASE ls_sku_detail-charge_type.
**  Begin of Code Delete by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+
*          WHEN 'Recurring'.
*            handle_recurring_charge( CHANGING cs_orderline = <ls_orderline> ).
**  End of Code Delete by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+
          WHEN 'Usage'.
            handle_usage_charge( EXPORTING it_orderlines = cs_orderlines
                                           it_sku        = it_sku
                                           it_skutable   = it_skutable
                                 CHANGING  cs_orderline  = <ls_orderline>  ).

          WHEN OTHERS.
**  Begin of Code Modify by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+
*            CONTINUE.
            handle_other_charges( CHANGING cs_orderline = <ls_orderline> ).
**  End of Code Modify by JKASIMSE on 01/05/2026 O2CSM-27778 TR D2AK904497 include TnC+
        ENDCASE.
      ENDIF.

      " Calculate minimum activation date
      gv_min_activation_date = get_min_timestamp( iv_ts1 = <ls_orderline>-activationdate
                                                  iv_ts2 = gv_min_activation_date ).
    ENDLOOP.
  ENDMETHOD.


  METHOD handle_recurring_charge.
    cs_orderline-activationdate     = gv_prev_contract_enddate.
    cs_orderline-requestedstartdate = gv_prev_contract_enddate.

    TRY.
        " Set Late Renewal Flag
        ASSIGN cs_orderline-navitemcustomtab[ 1 ] TO FIELD-SYMBOL(<ls_nav_item>).
        IF <ls_nav_item> IS ASSIGNED.
          <ls_nav_item>-late_renewal = abap_true.
        ENDIF.

      CATCH cx_sy_itab_line_not_found.
    ENDTRY.

    " Set the flag if any changes were made
    gv_changes_made = abap_true.
  ENDMETHOD.


  METHOD handle_usage_charge.
    DATA lv_changes_made TYPE char1.

    " Get Usage Type of the SKU
    DATA(lv_usage_type) = VALUE #( it_sku[ material = cs_orderline-productname ]-usage_type OPTIONAL ).

    " Get the Asset type from the SKU Commitment Mapping Table
    DATA(lv_asset_type) = VALUE #( it_skutable[ zusage_type = lv_usage_type ]-zasset_type OPTIONAL ).

    IF lv_asset_type IS NOT INITIAL.
      " Get the parent commitment SKU
      DATA(lv_commit_sku) = VALUE #( it_sku[ asset_type = lv_asset_type ]-material OPTIONAL ).
      IF lv_commit_sku IS NOT INITIAL.
        ASSIGN it_orderlines[ ProductName = lv_commit_sku ] TO FIELD-SYMBOL(<ls_commit_sku>).
        IF <ls_commit_sku> IS ASSIGNED.
          " If the usage line is part of a Commitment SKU
          IF <ls_commit_sku>-laterenewaleligible = 'Y'.
            cs_orderline-activationdate     = gv_prev_contract_enddate.
            cs_orderline-requestedstartdate = gv_prev_contract_enddate.
            lv_changes_made = abap_true.
          ELSE.
            " To check if we actually made any changes
            IF cs_orderline-activationdate <> <ls_commit_sku>-activationdate.
              lv_changes_made = abap_true.
            ENDIF.

            cs_orderline-activationdate     = <ls_commit_sku>-activationdate.
            cs_orderline-requestedstartdate = <ls_commit_sku>-activationdate.
          ENDIF.
        ENDIF.
      ELSE.
        " Pure Usage SKU without commitment
        cs_orderline-activationdate     = gv_prev_contract_enddate.
        cs_orderline-requestedstartdate = gv_prev_contract_enddate.
        lv_changes_made = abap_true.
      ENDIF.
    ELSE.
      " Pure Usage SKU without commitment
      cs_orderline-activationdate     = gv_prev_contract_enddate.
      cs_orderline-requestedstartdate = gv_prev_contract_enddate.
      lv_changes_made = abap_true.
    ENDIF.

    IF lv_changes_made = abap_true.
      TRY.
          " Set Late Renewal Flag
          ASSIGN cs_orderline-navitemcustomtab[ 1 ] TO FIELD-SYMBOL(<ls_nav_item>).
          IF <ls_nav_item> IS ASSIGNED.
            <ls_nav_item>-late_renewal = abap_true.
          ENDIF.
        CATCH cx_sy_itab_line_not_found.
      ENDTRY.

      " Set the flag if any changes were made
      gv_changes_made = abap_true.
    ENDIF.
  ENDMETHOD.


  METHOD upd_topmost_act_date.
    DATA(ls_topmost_line) = get_topmost_line( cs_orderlines ).
    ASSIGN cs_orderlines[ ProductName = ls_topmost_line-ProductName ] TO FIELD-SYMBOL(<ls_topmost_line>).
    IF <ls_topmost_line> IS ASSIGNED.
      " Set overall subscription start date as the minimum start date
      IF gv_min_activation_date <> <ls_topmost_line>-ActivationDate.
        <ls_topmost_line>-ActivationDate     = gv_min_activation_date.
        <ls_topmost_line>-RequestedStartDate = gv_min_activation_date.
        gv_changes_made = abap_true.
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD upd_contract_end_date.
    DATA lv_duration   TYPE i.
    DATA lv_timezone   TYPE timezone.
    DATA lv_tstmps_in  TYPE tzntstmps.
    DATA lv_enddate_ts TYPE tzntstmps.

    " Get system time zone
    lv_timezone = cl_abap_tstmp=>get_system_timezone( ).

    DATA(ls_topmost_line) = get_topmost_line( cs_orderlines ).
    ASSIGN cs_orderlines[ ProductName = ls_topmost_line-productname ] TO FIELD-SYMBOL(<ls_topmost_line>).
    IF NOT ( <ls_topmost_line> IS ASSIGNED AND <ls_topmost_line>-ContractEndDate IS INITIAL ).
      RETURN.
    ENDIF.

    " Calculate end date only if no co-term exists
    lv_duration = ls_topmost_line-subscriptionterm.

    TRY.
        lv_tstmps_in = cl_abap_tstmp=>move_to_short( tstmp_src = gv_min_activation_date ).
      CATCH cx_parameter_invalid_type ##NO_HANDLER.
      CATCH cx_parameter_invalid_range ##NO_HANDLER.
    ENDTRY.

    " Calculating the EndDate by adding the Contract Duration
    CALL FUNCTION 'TIMESTAMP_DURATION_ADD'
      EXPORTING  timestamp_in    = lv_tstmps_in
                 timezone        = lv_timezone
                 duration        = lv_duration
                 unit            = 'MON'
      IMPORTING  timestamp_out   = lv_enddate_ts
      EXCEPTIONS timestamp_error = 1
                 OTHERS          = 2.
    IF sy-subrc IS INITIAL.
      TRY.
          " Subtract a day since existing logic adds one day in case of Co-term
          lv_enddate_ts = cl_abap_tstmp=>subtractsecs_to_short( tstmp = lv_enddate_ts
                                                                secs  = 86400 ).
        CATCH cx_parameter_invalid_range ##NO_HANDLER.
        CATCH cx_parameter_invalid_type ##NO_HANDLER.
      ENDTRY.

      " Update the Contract End Date for all subscription lines
      MODIFY cs_orderlines FROM VALUE #( ContractEndDate = lv_enddate_ts )
             TRANSPORTING contractenddate WHERE subscription_id IS NOT INITIAL.

    ENDIF.
  ENDMETHOD.


  METHOD upd_migration_act_date.
    IF gv_is_late_renewal_eligible IS INITIAL.
      RETURN.
    ENDIF.

    DATA(ls_topmost_line) = get_topmost_line( cs_payload-orderlines ).

    ASSIGN cs_payload-orderheader[ 1 ] TO FIELD-SYMBOL(<ls_header>).
    IF <ls_header> IS ASSIGNED.
      IF <ls_header>-migrationactivationdate IS INITIAL.
        " Store the actual payload ActivationDate for LateRenewal scenario,
        " so that it can be useful for BITs update before Billing
        <ls_header>-migrationactivationdate = ls_topmost_line-ActivationDate.
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD is_brm_order.
    " If prevSubscrContractEndDate is passed in the payload, treat as BRM Order
    IF     is_payload-orderheader[ 1 ]-prevsubscrcontractenddate IS NOT INITIAL
       AND is_payload-orderheader[ 1 ]-prevsubscrgraceperioddate IS NOT INITIAL.
      gv_is_brm_order = abap_true.
      rv_flag = abap_true.
    ENDIF.
  ENDMETHOD.


  METHOD get_prev_subs_data.


    DATA lv_overdue_period TYPE int8.

    CONSTANTS lc_unit_days TYPE t006-msehi VALUE '10'. " Overdue Period is in days

    DATA(ls_topmost_line) = get_topmost_line( is_payload-orderlines ).


    " Subscription Ref ID
    DATA(lv_subs_ref_id) = ls_topmost_line-customersubscriptionid.

    " Previous Line Reference ID
    DATA(lv_prev_line_ref_num) = ls_topmost_line-previouslinerefnumber.

    " Fetch the Previous Subs Term End Date
    SELECT
      FROM zcds_i_serv_i AS a
             INNER JOIN
               zev_som_read_appoinment AS b ON  b~appl_guid = a~item_guid
                                            AND b~appt_type = @zif_constants=>gc_scapptseg-cont_end_date
      FIELDS a~zz1_subscriptionrefid_sri,
             a~zz1_subscrid_sri,
             a~zz1_subscriptioncode_sri,
             a~item_guid,
             a~int_obj_no,
             a~ordered_prod,
             b~tst_from,
             b~zone_from,
             b~appt_type
      WHERE a~objtype_h                 = @zif_constants=>gc_serv-subs_contract
        AND a~zz1_subscriptionrefid_sri = @lv_subs_ref_id
        AND a~zz1_extitemref_sri        = @lv_prev_line_ref_num
      INTO TABLE @DATA(lt_data).
    IF sy-subrc IS NOT INITIAL.
      RETURN.
    ENDIF.

    " We should get only one line in lt_data
    DATA(ls_data) = lt_data[ 1 ].
    rs_prev_subs_data-term_end_date = ls_data-tst_from.

    " Fetch the Overdue Period for Previous Subscription
    DATA(lo_utils) = NEW zcl_utils( ).

    DATA(lt_config) = lo_utils->fetch_config(
                          it_item_data    = VALUE #( ( int_obj_no = ls_data-int_obj_no
                                                       item_guid  = ls_data-item_guid ) )
                          it_charac_names = VALUE #( ( sign   = zif_constants=>gc_include
                                                       option = zif_constants=>gc_equal
                                                       low    = zif_constants=>gc_config-overdue_period ) ) ).
    " Overdue Period
    lv_overdue_period = VALUE #( lt_config[ instanceid = ls_data-int_obj_no
                                            configname = zif_constants=>gc_config-overdue_period ]-configvalue OPTIONAL ).

    " Add Overdue Period Days to Term End Date
    CALL FUNCTION 'TIMESTAMP_DURATION_ADD'
      EXPORTING
        timestamp_in    = rs_prev_subs_data-term_end_date
        duration        = lv_overdue_period
        unit            = lc_unit_days
      IMPORTING
        timestamp_out   = rs_prev_subs_data-grace_period_end_date
      EXCEPTIONS
        timestamp_error = 1
        OTHERS          = 2.
    IF sy-subrc IS NOT INITIAL.
      CLEAR rs_prev_subs_data-grace_period_end_date.
    ENDIF.
  ENDMETHOD.


  METHOD override_bdom.
    DATA lv_tstmp_char TYPE char30.

    " By the time flow reaches this point,
    " we would have calculated the Activation Date
    " Only for SSD Scenarios we need to override the BDOM
    IF iv_bill_pref = zif_constants=>gc_bill_preference-ssd.
      lv_tstmp_char = gv_min_activation_date.
      lv_tstmp_char = condense( val  = lv_tstmp_char
                                from = ` `
                                to   = `` ).

      DATA(lv_act_date) = lv_tstmp_char+0(8).
      CONDENSE lv_act_date.

      cv_bdom = lv_act_date+6(2).
    ENDIF.
  ENDMETHOD.


  METHOD set_skip_validation_flag.
    " This is to skip previousSubscriptionId and previousLineRefNumber validation.
    CLEAR gv_skip_prev_subs_id_check.

    " First Check if prevSubscrContractEndDate is passed in the payload, treat as BRM Order
    IF is_brm_order( is_payload ) = abap_true.
      TRY.
*          IF is_late_renewal_eligible( is_payload ) = abap_true.
          gv_skip_prev_subs_id_check = abap_true.
          rv_flag = abap_true.
*          ENDIF.
        CATCH zcx_utils. " Exception Class
      ENDTRY.
    ENDIF.
  ENDMETHOD.


  method HANDLE_OTHER_CHARGES.
    cs_orderline-activationdate     = gv_prev_contract_enddate.
    cs_orderline-requestedstartdate = gv_prev_contract_enddate.

    TRY.
        " Set Late Renewal Flag
        ASSIGN cs_orderline-navitemcustomtab[ 1 ] TO FIELD-SYMBOL(<ls_nav_item>).
        IF <ls_nav_item> IS ASSIGNED.
          <ls_nav_item>-late_renewal = abap_true.
        ENDIF.

      CATCH cx_sy_itab_line_not_found.
    ENDTRY.

    " Set the flag if any changes were made
    gv_changes_made = abap_true.

  endmethod.
ENDCLASS.
