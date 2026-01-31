class ZCL_CANCEL_CREDIT_API_HELPER definition
  public
  create public .

public section.

  types:
* Begin of Code Modify by LOKRAJEN on 09/08/2025 O2CSM-24394 TR-SHAK900749 Outbound 12 to 13 chars
*    gty_decimal_type TYPE p LENGTH 16 DECIMALS 12 .
    gty_decimal_type TYPE p LENGTH 16 DECIMALS 13 .
* End of Code Modify by LOKRAJEN on 09/08/2025 O2CSM-24394 TR-SHAK900749 Outbound 12 to 13 chars
  types:
    BEGIN OF gts_params,
             req_start_date  TYPE dats,
             term_start_date TYPE dats,
             term_end_date   TYPE dats,
           END OF gts_params .
  types:
    BEGIN OF gts_subs_data,
             subscription_id      TYPE string,
             requested_start_date TYPE string,
           END OF gts_subs_data .
  types:
    gtt_subs           TYPE TABLE OF gts_subs_data WITH EMPTY KEY .
  types:
    gtt_items_response TYPE STANDARD TABLE OF zcl_zgw_cancel_credit__mpc=>ts_items WITH EMPTY KEY .
  types:
    BEGIN OF gts_payload,
             subs_id        TYPE zz1_subscrid,
             req_start_date TYPE char20,
             transaction_id TYPE string,
           END OF gts_payload .
  types:
    BEGIN OF gts_subscriptions.
             INCLUDE TYPE zcl_zgw_cancel_credit__mpc=>ts_subscriptions.
    TYPES:   items TYPE gtt_items_response,
           END OF gts_subscriptions .
  types:
    BEGIN OF gts_response.
             INCLUDE TYPE zcl_zgw_cancel_credit__mpc=>ts_subscriptionresponse.
    TYPES:   subscriptions TYPE STANDARD TABLE OF gts_subscriptions WITH DEFAULT KEY,
           END OF gts_response .
  types:
    BEGIN OF gts_calc_values,
             pricing_term TYPE int1,
             net_price    TYPE gty_decimal_type,
             qty          TYPE gty_decimal_type,
           END OF gts_calc_values .
  types:
    gtt_response TYPE STANDARD TABLE OF gts_response WITH EMPTY KEY .

  data GT_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTT_ITEM_DATA .
  data GT_APPT type ZCL_CANCEL_CREDIT_DBA=>GTT_SCAPPTSEG .
  data GT_RULES type ZCL_CANCEL_CREDIT_DBA=>GTT_RULES .
  data GT_CONFIG type ZCL_UTILS=>GTT_CONFIG .
  data GO_UTILS type ref to ZCL_UTILS .
  data GO_DBA_HELPER type ref to ZCL_CANCEL_CREDIT_DBA .

  methods CONSTRUCTOR
    importing
      !IO_UTILS type ref to ZCL_UTILS optional
      !IO_DBA type ref to ZCL_CANCEL_CREDIT_DBA optional .
  methods GET_EXPANDED_ENTITY
    importing
      !IO_TECH_REQUEST_CONTEXT type ref to /IWBEP/IF_MGW_REQ_ENTITYSET
    exporting
      !ES_DEEP_ENTITY type GTT_RESPONSE
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION
      /IWBEP/CX_MGW_TECH_EXCEPTION
      ZCX_UTILS .
protected section.

  methods FETCH_DATA
    importing
      !IR_SUBSCRID type ZCL_CANCEL_CREDIT_DBA=>GTR_SUBSCRID
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION
      ZCX_UTILS .
  methods PROCESS_PAYLOAD
    importing
      !IS_PAYLOAD type GTS_PAYLOAD
    returning
      value(RT_RESPONSE) type GTT_RESPONSE
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION
      ZCX_UTILS .
  methods VALIDATE_ENTITY_TYPE
    importing
      !IV_ENTITY_TYPE type /IWBEP/MED_EXTERNAL_NAME
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION
      /IWBEP/CX_MGW_TECH_EXCEPTION .
  methods READ_INPUT_DATA
    importing
      !IO_TECH_REQUEST_CONTEXT type ref to /IWBEP/IF_MGW_REQ_ENTITYSET
    returning
      value(RS_PAYLOAD) type GTS_PAYLOAD
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION
      /IWBEP/CX_MGW_TECH_EXCEPTION .
  methods VALIDATION_CHECKS
    importing
      !IT_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTT_ITEM_DATA
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION .
  methods VALIDATE_REQ_START_DATE
    importing
      !IS_PARAMS type GTS_PARAMS
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION .
  methods CALC_CHARGED_AMT
    importing
      !IS_PARAMS type GTS_PARAMS
      !IS_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA
    returning
      value(RV_CHARGED_AMT) type GTY_DECIMAL_TYPE
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION
      ZCX_UTILS .
  methods CALC_EXTENDED_NET_PRICE
    importing
      !IS_PARAMS type GTS_PARAMS
      !IS_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA
    returning
      value(RV_EXTENDED_NET_PRICE) type GTY_DECIMAL_TYPE
    raising
      ZCX_UTILS .
  methods CALC_CURRENT_TERM_PA
    importing
      !IV_REQ_START_DATE type DATS
      !IV_BDOM type NUMC2
      !IV_CYCLE_END_DATE type DATS
      !IS_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA
    returning
      value(RV_CURRENT_TERM_PA) type GTY_DECIMAL_TYPE
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION
      ZCX_UTILS .
  methods SPLIT_CREDIT_STRING
    importing
      !IM_CREDIT_STRING type STRING
    exporting
      !EX_CREDIT_START_DATE type DATS
      !EX_CREDIT_END_DATE type DATS
      !EX_CREDIT_AMT type GTY_DECIMAL_TYPE
    raising
      /IWBEP/CX_MGW_BUSI_EXCEPTION .
  methods GET_TOPMOST_ITEM
    importing
      !IS_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA
    returning
      value(RS_TOPMOST_ITEM) type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA .
  methods POPULATE_HEADER
    importing
      !IS_PARAMS type GTS_PARAMS
      !IS_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA
    returning
      value(RS_HEADER) type ZCL_ZGW_CANCEL_CREDIT__MPC=>TS_SUBSCRIPTIONS .
  methods READ_ITEM_PRICING_VALUES
    importing
      !IS_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA
    returning
      value(RS_VALUES) type GTS_CALC_VALUES .
  methods GET_VALID_BDOM
    importing
      !IS_ITEM_DATA type ZCL_CANCEL_CREDIT_DBA=>GTS_ITEM_DATA
    returning
      value(RV_VALID_BDOM) type NUM2 .
private section.
ENDCLASS.



CLASS ZCL_CANCEL_CREDIT_API_HELPER IMPLEMENTATION.


  METHOD calc_charged_amt.
    DATA lv_credit         TYPE gty_decimal_type.
    DATA lv_unit_net_price TYPE gty_decimal_type.

    " Billing Model
    DATA(lv_billing_model) = VALUE atwrt( gt_config[ InstanceID = is_item_data-int_obj_no
                                                     ConfigName = zif_constants=>gc_config-bill_model ]-ConfigValue OPTIONAL ).

    " Convert to External Format
    lv_billing_model = go_utils->convert_billing_model_to_ext( lv_billing_model ).

    " Get the Valid BDOM Date for Scale Calculation
    DATA(lv_valid_bdom) = get_valid_bdom( is_item_data ).

    " Calculate Charge Cycle end date
    DATA(lv_cycle_end_date) = go_utils->calc_charge_cycle_end_date( iv_req_start_date  = is_params-req_start_date
                                                                    iv_bdom            = lv_valid_bdom
                                                                    iv_term_start_date = is_params-term_start_date
                                                                    iv_term_end_date   = is_params-term_end_date
                                                                    iv_billing_model   = lv_billing_model ).

    " Calculate Price Adjustments for the current term
    DATA(lv_current_term_pa) = calc_current_term_pa( iv_req_start_date = is_params-req_start_date
                                                     iv_bdom           = lv_valid_bdom
                                                     iv_cycle_end_date = lv_cycle_end_date
                                                     is_item_data      = is_item_data ).

    " Calculate Scale
    DATA(lv_scale) = go_utils->calc_scale( iv_bdom           = lv_valid_bdom
                                           iv_req_start_date = is_params-req_start_date
                                           iv_cycle_end_date = lv_cycle_end_date ).

    " Get Config Values required for Calculation
    DATA(ls_config_values) = read_item_pricing_values( is_item_data ).

    " Calculating Refund/Credit
    IF ls_config_values-pricing_term <= 1.
      lv_credit = lv_scale * ls_config_values-qty * ls_config_values-net_price.
    ELSEIF ls_config_values-pricing_term > 1.
      lv_unit_net_price = ls_config_values-net_price / ls_config_values-pricing_term.
      lv_credit = lv_scale * ls_config_values-qty * lv_unit_net_price.
    ENDIF.

    lv_credit = round( val = lv_credit dec = 2 ).

    " Final Charged Amount to be refunded
    rv_charged_amt = lv_credit - lv_current_term_pa.
  ENDMETHOD.


  METHOD calc_current_term_pa.
    LOOP AT gt_rules ASSIGNING FIELD-SYMBOL(<ls_string_char>).

      DATA(lv_credit_string) = VALUE #( gt_config[ InstanceID = is_item_data-int_obj_no
                                                   ConfigName = <ls_string_char>-field1 ]-ConfigValue OPTIONAL ).

      IF lv_credit_string IS INITIAL OR lv_credit_string = zif_constants=>gc_blank_value.
        CONTINUE.
      ENDIF.

      " Split the Credit String into Credit Date Range and Amount
      split_credit_string( EXPORTING im_credit_string   = CONV #( lv_credit_string )
                           IMPORTING ex_credit_end_date = DATA(lv_credit_end_date)
                                     ex_credit_amt      = DATA(lv_credit_amt) ).

      " Skip if RSD is greater than Credit End Date
      IF iv_req_start_date > lv_credit_end_date.
        CONTINUE.
      ENDIF.

      " iv_cycle_end_date is inclusive
      IF iv_cycle_end_date < lv_credit_end_date.
        lv_credit_end_date = iv_cycle_end_date.
      ENDIF.

      IF     iv_req_start_date  IS NOT INITIAL
         AND lv_credit_end_date IS NOT INITIAL.
        " credit scale
        DATA(lv_credit_scale) = go_utils->calc_scale( iv_bdom           = iv_bdom
                                                      iv_req_start_date = iv_req_start_date
                                                      iv_cycle_end_date = lv_credit_end_date ).

      ENDIF.

      rv_current_term_pa += ( lv_credit_scale * lv_credit_amt ).

      rv_current_term_pa = round( val = rv_current_term_pa dec = 2 ).

    ENDLOOP.
  ENDMETHOD.


  METHOD calc_extended_net_price.
    DATA lv_unit_net_price TYPE gty_decimal_type.

    " Get the Valid BDOM Date for Scale Calculation
    DATA(lv_valid_bdom) = get_valid_bdom( is_item_data ).

    " Subtract 1 day from cycle end date (since its exclusive)
    " Because extended Net price needs to be calculated till the term end
    DATA(lv_term_end_date) = cl_reca_date=>add_to_date( id_days = -1
                                                        id_date = is_params-term_end_date ).

    " Calculate Scale
    DATA(lv_scale) = go_utils->calc_scale( iv_bdom           = lv_valid_bdom
                                           iv_req_start_date = is_params-req_start_date
                                           iv_cycle_end_date = lv_term_end_date ).

    " Get Config Values required for Calculation
    DATA(ls_config_values) = read_item_pricing_values( is_item_data ).

    " Calculating amount which is still remaining for a SKU
    IF ls_config_values-pricing_term <= 1.
      rv_extended_net_price = lv_scale * ls_config_values-qty * ls_config_values-net_price.
    ELSEIF ls_config_values-pricing_term > 1.
      lv_unit_net_price = ls_config_values-net_price / ls_config_values-pricing_term.
      rv_extended_net_price = lv_scale * ls_config_values-qty * lv_unit_net_price.
    ENDIF.
  ENDMETHOD.


  METHOD constructor.
    CLEAR: gt_item_data,
           gt_config,
           gt_appt,
           gt_rules.

    CLEAR go_utils.

    " For Dependency Injection
    IF io_utils IS INITIAL.
      go_utils = NEW zcl_utils( ).
    ELSE.
      go_utils = io_utils.
    ENDIF.

    IF io_dba IS INITIAL.
      go_dba_helper = NEW zcl_cancel_credit_dba( ).
    ELSE.
      go_dba_helper = io_dba.
    ENDIF.
  ENDMETHOD.


  METHOD fetch_data.
    " Fetch item data from database
    gt_item_data = go_dba_helper->fetch_item_data( ir_subscrid ).

    " Perform validation checks on item data
    validation_checks( gt_item_data ).

    " Fetch configuration data
    TRY.
        gt_config = go_utils->fetch_config( CORRESPONDING #( gt_item_data ) ).
      CATCH zcx_utils INTO DATA(lx_utils).
        RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception( textid  = /iwbep/cx_mgw_busi_exception=>business_error
                                                          message = CONV #( lx_utils->get_text( ) ) ).
    ENDTRY.

    " Fetch appointment data from SCAPPTSEG table
    gt_appt = go_dba_helper->fetch_appointment_data( gt_item_data ).

    " Fetch credit characteristics from ZDT_SD_RULE
    gt_rules = go_dba_helper->fetch_rules_data( ).
  ENDMETHOD.


  METHOD get_expanded_entity.
    DATA ls_payload  TYPE gts_payload.
    DATA lr_subscrid TYPE zcl_cancel_credit_dba=>gtr_subscrid.

    " Validate the entity type
    validate_entity_type( io_tech_request_context->get_entity_type_name( ) ).

    " Read the input payload
    ls_payload = read_input_data( io_tech_request_context ).

    " Get Subscription Code IDs
    lr_subscrid = VALUE #(
        ( sign = zif_constants=>gc_include option = zif_constants=>gc_equal low = ls_payload-subs_id ) ).

    " Fetch all the required data and populate Global Attributes
    fetch_data( lr_subscrid ).

    " Exporting Response
    es_deep_entity = process_payload( ls_payload ).
  ENDMETHOD.


  METHOD get_topmost_item.
    IF is_item_data-zz1_topmodellinerefnum_sri IS NOT INITIAL.  " Bundle go to top model line
      TRY.
          rs_topmost_item = gt_item_data[ zz1_extitemref_sri = is_item_data-zz1_topmodellinerefnum_sri ].
        CATCH cx_sy_itab_line_not_found.
      ENDTRY.
    ELSE.  " ATO go to parent line
      TRY.
          rs_topmost_item = gt_item_data[ zz1_extitemref_sri = is_item_data-zz1_parentlinerefno_sri ].
        CATCH cx_sy_itab_line_not_found.
      ENDTRY.
    ENDIF.
  ENDMETHOD.


  METHOD get_valid_bdom.
    DATA lv_bdom_date TYPE dats.

    " Billing Model
    DATA(lv_billing_model) = VALUE atwrt( gt_config[ InstanceID = is_item_data-int_obj_no
                                                     ConfigName = zif_constants=>gc_config-bill_model ]-ConfigValue OPTIONAL ).

    " For Prepaid scenarios, scale calculation should happen based on Base Order activation Date
    IF to_upper( lv_billing_model ) = zif_constants=>gc_bill_model_cc-prepaid.
      lv_bdom_date = VALUE dats( gt_config[ InstanceID = is_item_data-int_obj_no
                                            ConfigName = zif_constants=>gc_config-base_start_date ]-ConfigValue OPTIONAL ).
    ELSE. " Else take from Previous Bill Date
      lv_bdom_date = VALUE dats( gt_config[ InstanceID = is_item_data-int_obj_no
                                            ConfigName = zif_constants=>gc_config-prev_bill_date ]-ConfigValue OPTIONAL ).
    ENDIF.

    " Return
    rv_valid_bdom = lv_bdom_date+6(2).
  ENDMETHOD.


  METHOD populate_header.
    CONSTANTS lc_date_format TYPE xudatfm VALUE '2'.

    DATA(ls_topmost_item) = get_topmost_item( is_item_data ).

    rs_header-subscription_id     = ls_topmost_item-zz1_subscrid_sri.
    rs_header-subscription_ref_id = ls_topmost_item-zz1_subscriptionrefid_sri.

    rs_header-residual_days       = condense( cl_reca_date=>get_days_between_two_dates(
                                                  id_datefrom = is_params-req_start_date
                                                  id_dateto   = is_params-term_end_date ) ).

    TRY.
        cl_abap_datfm=>conv_date_int_to_ext( EXPORTING im_datint   = is_params-term_start_date
                                                       im_datfmdes = lc_date_format
                                             IMPORTING ex_datext   = rs_header-subs_start_date ).
      CATCH cx_abap_datfm_format_unknown.
        " handle exception
    ENDTRY.

    " Subtract 1 day because we add one day to the contract end date while storing it
    DATA(lv_cont_end_date) = cl_reca_date=>add_to_date( id_days = -1
                                                        id_date = is_params-term_end_date ).

    TRY.
        cl_abap_datfm=>conv_date_int_to_ext( EXPORTING im_datint   = lv_cont_end_date
                                                       im_datfmdes = lc_date_format
                                             IMPORTING ex_datext   = rs_header-subs_end_date ).
      CATCH cx_abap_datfm_format_unknown.
        " handle exception
    ENDTRY.

    TRY.
        cl_abap_datfm=>conv_date_int_to_ext( EXPORTING im_datint   = is_params-req_start_date
                                                       im_datfmdes = lc_date_format
                                             IMPORTING ex_datext   = rs_header-requested_start_date ).
      CATCH cx_abap_datfm_format_unknown.
        " handle exception
    ENDTRY.
  ENDMETHOD.


  METHOD process_payload.
    DATA lv_req_start_date     TYPE dats.
    DATA lv_charged_amt        TYPE p LENGTH 16        DECIMALS 2.
    DATA lv_extended_net_price TYPE p LENGTH 16        DECIMALS 2.
    DATA ls_subscription       TYPE gts_subscriptions.
    DATA lt_items              TYPE gtt_items_response.
    DATA lt_subscriptions      TYPE STANDARD TABLE OF gts_subscriptions.

    CONSTANTS lc_negative_sign TYPE char1   VALUE '-'.
    CONSTANTS lc_minor         TYPE atwrt   VALUE 'Minor'.
    CONSTANTS lc_zero          TYPE char4   VALUE '0.00'.
    CONSTANTS lc_success       TYPE string  VALUE 'SUCCESS'.
    CONSTANTS lc_date_format   TYPE xudatfm VALUE '2'.

    LOOP AT gt_item_data ASSIGNING FIELD-SYMBOL(<ls_item_data>).

      " Filter for Minor Lines
      IF VALUE #( gt_config[ InstanceID = <ls_item_data>-int_obj_no
                             ConfigName = zif_constants=>gc_config-bom_level ]-ConfigValue OPTIONAL ) <> lc_minor.
        CONTINUE.
      ENDIF.

      " Contract Term Start Date
      DATA(lv_term_start_date) =
           VALUE dats( gt_config[ InstanceID = <ls_item_data>-int_obj_no
                                  ConfigName = zif_constants=>gc_config-base_start_date ]-ConfigValue OPTIONAL ).

      " Contract Term End Date
      DATA(lv_term_end_date) = CONV dats(
           VALUE char15( gt_appt[ appl_guid = <ls_item_data>-item_guid
                                  appt_type = zif_constants=>gc_scapptseg-cont_end_date ]-tst_from+0(8) OPTIONAL ) ).

      " Convert Credit Date into SAP Internal Format
      TRY.
          cl_abap_datfm=>conv_date_ext_to_int( EXPORTING im_datext   = is_payload-req_start_date
                                                         im_datfmdes = lc_date_format
                                               IMPORTING ex_datint   = lv_req_start_date ).
        CATCH cx_abap_datfm.
          " handle exception
      ENDTRY.

      " Populate Common Input Parameters Structure
      DATA(ls_params) = VALUE gts_params( req_start_date  = lv_req_start_date
                                          term_start_date = lv_term_start_date
                                          term_end_date   = lv_term_end_date ).

      " Validate credit date range
      validate_req_start_date( ls_params ).

      " For Populating Header Fields (only once)
      IF ls_subscription IS INITIAL.
        ls_subscription = CORRESPONDING #( populate_header( is_params    = ls_params
                                                            is_item_data = <ls_item_data> ) ).
      ENDIF.

      " Charge Type
      DATA(lv_charge_type) = VALUE #( gt_config[ InstanceID = <ls_item_data>-int_obj_no
                                                 ConfigName = zif_constants=>gc_config-charge_type ]-ConfigValue OPTIONAL ).

      CASE to_upper( lv_charge_type ).
        WHEN zif_constants=>gc_charge_type-recurring.
          " Calculating Charged Amount
          lv_charged_amt = round( val = calc_charged_amt( is_params    = ls_params
                                                          is_item_data = <ls_item_data> )
                                  dec = 2 ).

          " Calculating Extended Net Price
          lv_extended_net_price = round( val = calc_extended_net_price( is_params    = ls_params
                                                                        is_item_data = <ls_item_data> )
                                         dec = 2 ).

        WHEN OTHERS.
          lv_charged_amt = 0.
          lv_extended_net_price = 0.

      ENDCASE.

      " Summing up values
      ls_subscription-charged_amount    += lv_charged_amt.
      ls_subscription-extende_net_price += lv_extended_net_price.

      " For Output Response
      APPEND VALUE #( productid         = <ls_item_data>-ordered_prod
                      description       = <ls_item_data>-description_i
                      extende_net_price = condense( CONV char80( lv_extended_net_price ) )
                      charged_amount    = COND zde_textid(
                                WHEN lv_charged_amt IS NOT INITIAL
                                THEN |{ lc_negative_sign }{ condense( CONV zde_textid( lv_charged_amt ) ) }|
                                ELSE lc_zero ) )
             TO lt_items.

      CLEAR: lv_req_start_date,
             lv_term_start_date,
             lv_term_end_date,
             lv_charge_type,
             lv_charged_amt,
             lv_extended_net_price.
    ENDLOOP.

    " For the Output Response
    CONDENSE: ls_subscription-charged_amount,
              ls_subscription-extende_net_price.

    " Charged Amount has to displayed as -ve
    ls_subscription-charged_amount = |{ lc_negative_sign }{ ls_subscription-charged_amount }|.

    ls_subscription-items          = lt_items.
    APPEND ls_subscription TO lt_subscriptions.
    CLEAR: ls_subscription,
           lt_items.

    IF lt_subscriptions IS NOT INITIAL.
      " Output Response
      rt_response = VALUE #( ( process_result       = lc_success
                               transaction_id       = is_payload-transaction_id
                               subscription_id      = is_payload-subs_id
                               requested_start_date = is_payload-req_start_date
                               subscriptions        = lt_subscriptions ) ).
    ELSE.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception( textid  = /iwbep/cx_mgw_busi_exception=>business_error
                                                        message = 'Payload Processing Failed'(001) ).
    ENDIF.
  ENDMETHOD.


  METHOD read_input_data.
    CONSTANTS lc_date_format TYPE xudatfm VALUE '2'.

    " Get the Input from Filters
    DATA(lo_filter) = io_tech_request_context->get_filter( ).
    DATA(lt_filters) = lo_filter->get_filter_select_options( ).

    IF lt_filters IS INITIAL.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception( textid = /iwbep/cx_mgw_tech_exception=>filter_tree_error ).
    ENDIF.

    " Populate Input Payload from filters
    rs_payload-subs_id        = lt_filters[ property = 'SUBSCRIPTION_ID' ]-select_options[ 1 ]-low.
    rs_payload-req_start_date = lt_filters[ property = 'REQUESTED_START_DATE' ]-select_options[ 1 ]-low.
    rs_payload-transaction_id = lt_filters[ property = 'TRANSACTION_ID' ]-select_options[ 1 ]-low.

    " If the Subscription Code is missing from the API request
    IF rs_payload-subs_id IS INITIAL.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              textid  = /iwbep/cx_mgw_busi_exception=>business_error
                              message = 'Required field Subscription Code missing in the input request'(007) ).
    ENDIF.

    " If the Requested Start Date is missing from the API request
    IF rs_payload-req_start_date IS INITIAL.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              textid  = /iwbep/cx_mgw_busi_exception=>business_error
                              message = 'Required field Requested start date missing in the input request'(008) ).
    ENDIF.

    " Validating the input format. Expected format: MM/DD/YYYY
    TRY.
        cl_abap_datfm=>conv_date_ext_to_int( EXPORTING im_datext   = rs_payload-req_start_date
                                                       im_datfmdes = lc_date_format
                                             IMPORTING ex_datint   = DATA(lv_req_start_date) ).
      CATCH cx_abap_datfm.
        RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
            textid  = /iwbep/cx_mgw_busi_exception=>business_error
            message = 'Request Start Date is in Invalid format or Invalidate date is provided'(004) ).
    ENDTRY.

    " If the Requested Start Date is earlier than the current system date
    IF lv_req_start_date < sy-datum.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
          textid  = /iwbep/cx_mgw_busi_exception=>business_error
          message = 'Requested Start Date is in past, Requested Start Date should be current or future Dated'(009) ).
    ENDIF.
  ENDMETHOD.


  METHOD read_item_pricing_values.
    " Pricing Term
    DATA(lv_pricing_term) =
        VALUE int1( gt_config[ InstanceID = is_item_data-int_obj_no
                               ConfigName = zif_constants=>gc_config-pricing_term ]-ConfigValue OPTIONAL ).

    " Net Price
    DATA(lv_net_price) =
          VALUE #( gt_config[ InstanceID = is_item_data-int_obj_no
                              ConfigName = zif_constants=>gc_config-net_price ]-ConfigValue OPTIONAL ).

    " Item Quantity
    DATA(lv_qty) = VALUE #( gt_config[ InstanceID = is_item_data-int_obj_no
                                       ConfigName = zif_constants=>gc_config-qty ]-ConfigValue OPTIONAL ).

    " Returning Values
    rs_values = VALUE #( pricing_term = lv_pricing_term
                         net_price    = lv_net_price
                         qty          = lv_qty ).
  ENDMETHOD.


  METHOD split_credit_string.
    IF im_credit_string IS INITIAL OR im_credit_string = zif_constants=>gc_blank_value.
      RETURN.
    ENDIF.

    " String format example 'C1_NM14112023-14112028=370.09'
    SPLIT im_credit_string AT '=' INTO DATA(lv_date_range) DATA(lv_credit_amt_c).
    IF sy-subrc IS NOT INITIAL.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception( textid  = /iwbep/cx_mgw_busi_exception=>business_error
                                                        message = 'Invalid Credit String'(006) ).
    ENDIF.

    SPLIT lv_date_range AT '-' INTO DATA(lv_range_start) DATA(lv_range_end).
    IF sy-subrc IS NOT INITIAL.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception( textid  = /iwbep/cx_mgw_busi_exception=>business_error
                                                        message = 'Invalid Credit String'(006) ).
    ENDIF.

    ex_credit_amt = CONV #( lv_credit_amt_c ).

    DATA(lv_start_date) = lv_range_start+5(8).
    ex_credit_start_date = lv_start_date+4(4) && lv_start_date+2(2) && lv_start_date+0(2).

    ex_credit_end_date = lv_range_end+4(4) && lv_range_end+2(2) && lv_range_end+0(2).

    " Subtract 1 day to pass in scale calculation, because lv_credit_end_date is exclusive
    ex_credit_end_date = cl_reca_date=>add_to_date( id_days = -1
                                                    id_date = ex_credit_end_date ).
  ENDMETHOD.


  METHOD validate_entity_type.
    CONSTANTS lc_operation_get TYPE char30 VALUE 'GET'.

    " Check if entity type matches expected type
    IF iv_entity_type <> zcl_zgw_cancel_credit__mpc=>gc_subscriptionresponse.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_tech_exception(
                              textid      = /iwbep/cx_mgw_tech_exception=>operation_not_supported
                              operation   = lc_operation_get
                              entity_type = CONV #( iv_entity_type ) ).
    ENDIF.
  ENDMETHOD.


  METHOD validate_req_start_date.
    IF    is_params-req_start_date  < is_params-term_start_date
       OR is_params-req_start_date >= is_params-term_end_date.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              textid  = /iwbep/cx_mgw_busi_exception=>business_error
                              message = 'Credit Date invalid and beyond the contract term'(002) ).
    ENDIF.
  ENDMETHOD.


  METHOD validation_checks.
    DATA(lt_data) = it_item_data.

    SORT lt_data BY zz1_subscriptionrefid_sri.
    DELETE ADJACENT DUPLICATES FROM lt_data COMPARING zz1_subscriptionrefid_sri.
    DATA(lv_count) = lines( lt_Data ).

    IF lv_count > 1.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              textid  = /iwbep/cx_mgw_busi_exception=>business_error
                              message = 'Only one subscription per input call is expected.'(005) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
