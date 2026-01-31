class ZCL_UTILS definition
  public
  create public .

public section.

  types:
    gty_scale TYPE p LENGTH 16 DECIMALS 12 .
  types:
      " Logger configuration options
    BEGIN OF gts_logger_config,
        write_to_spool     TYPE abap_bool,
        write_to_job_logs  TYPE abap_bool,
        auto_detect_caller TYPE abap_bool,
      END OF gts_logger_config .
  types:
    BEGIN OF gts_log_context,
        current_tag  TYPE string,
        config       TYPE gts_logger_config,
        indent_level TYPE i,
      END OF gts_log_context .
  types:
    BEGIN OF gts_item_data,
        item_guid    TYPE crmt_object_guid,
        int_obj_no   TYPE crmt_int_obj_no,
        ordered_prod TYPE cuobn,
      END OF gts_item_data .
  types:
    BEGIN OF gts_charge_cycle,
        cycle_id   TYPE i,
        start_date TYPE d,
        end_date   TYPE d,
        group_id   TYPE i,
      END OF gts_charge_cycle .
  types:
    BEGIN OF gts_tvarvc_input,
        name TYPE rvari_vnam,
        type TYPE rsscr_kind,
      END OF gts_tvarvc_input .
  types:
*  Begin-of-Code Insert by RRAMAVAT on 10/14/2025 US O2CSM-26337 Subcode Update
    BEGIN OF gty_order_detail,
        object_id                  TYPE crmt_object_id_db,
        number_int                 TYPE crms4_number_int,
        item_guid                  TYPE crmt_object_guid,
        created_at_i               TYPE crms4_created_at,
        revacc_refid               TYPE crmt_revacc_refid,
        zz1_subscriptionrefid_sri  TYPE zz1_subscriptionrefid,
        zz1_external_reference_sri TYPE zz1_external_reference,
        zz1_topmodellinerefnum_sri TYPE zz1_topmodellinerefnum,
        zz1_extitemref_sri         TYPE zz1_extitemref,
        zz1_parentlinerefno_sri    TYPE zz1_parentlinerefno,
        zz1_subscrid_sri           TYPE zz1_subscrid,
      END OF gty_order_detail .
  types:
    gtt_order_detail  TYPE STANDARD TABLE OF gty_order_detail .
  types:
    gtt_subrefid TYPE RANGE OF  zz1_subscriptionrefid .
  types:
*  End-of-Code Insert by RRAMAVAT on 10/14/2025 US O2CSM-26337 Subcode Update
*  Begin of Code Insert by SABODAPA on 10/28/2025 US O2CSM-XXXXX Monitoring Report
    gtt_date     TYPE RANGE OF datum .
  types:
*  End of Code Insert by SABODAPA on 10/28/2025 US O2CSM-XXXXX Monitoring Report
    gtt_tvarvc_input  TYPE STANDARD TABLE OF gts_tvarvc_input .
  types:
    gtt_tvarvc_range  TYPE RANGE OF rvari_val_255 .
  types:
    gtt_tvarvc_data   TYPE STANDARD TABLE OF tvarvc WITH DEFAULT KEY .
  types:
    gtr_charac_name   TYPE RANGE OF atnam .
  types:
    gtr_int_obj_no    TYPE RANGE OF crmt_int_obj_no .
  types:
    gtt_item_data     TYPE STANDARD TABLE OF gts_item_data WITH EMPTY KEY .
  types:
    gtt_config        TYPE HASHED TABLE OF zcds_c_cis_cc_params
                                      WITH UNIQUE KEY InstanceID ConfigName .
  types GTT_CONFIG_CRMT type CRMT_CONFIG_WRKT .
  types:
    gtt_mat_charac    TYPE HASHED TABLE OF zcds_c_mat_charac
                                      WITH UNIQUE KEY ProductName CharacName .
  types:
    gtt_charge_cycles TYPE STANDARD TABLE OF gts_charge_cycle WITH EMPTY KEY .

  methods GET_TVARVC_DATA
    importing
      !IT_INPUT type GTT_TVARVC_INPUT
    returning
      value(RT_DATA) type GTT_TVARVC_DATA
    raising
      ZCX_UTILS .
  methods GET_TVARVC_RANGE
    importing
      !IV_NAME type RVARI_VNAM
    returning
      value(RT_DATA) type GTT_TVARVC_RANGE
    raising
      ZCX_UTILS .
  methods GENERATE_CHARGE_CYCLES
    importing
      !IV_BDOM type NUMC2
      !IV_TERM_START_DATE type D
      !IV_TERM_END_DATE type D
      !IV_BILLING_MODEL type ATWRT default 'MONTHLY BILLING'
    returning
      value(RT_CHARGE_CYCLES) type GTT_CHARGE_CYCLES
    raising
      ZCX_UTILS .
  methods TO_VALID_BDOM_DATE
    importing
      !IV_BDOM type NUMC2
      !IV_DATE type DATS
    returning
      value(RV_BDOM_DATE) type D .
  methods FETCH_CONFIG
    importing
      !IT_ITEM_DATA type GTT_ITEM_DATA
      !IT_CHARAC_NAMES type GTR_CHARAC_NAME optional
    exporting
      !ET_CONFIG_CRMT type GTT_CONFIG_CRMT
    returning
      value(RT_CONFIG) type GTT_CONFIG
    raising
      ZCX_UTILS .
  methods FETCH_MAT_CHARAC
    importing
      !IT_ITEM_DATA type GTT_ITEM_DATA
      !IT_CHARAC_NAMES type GTR_CHARAC_NAME optional
    returning
      value(RT_MAT_CHARAC) type GTT_MAT_CHARAC
    raising
      ZCX_UTILS .
  methods CONVERT_BILLING_MODEL_TO_EXT
    importing
      !IV_BILLING_MODEL type ATWRT
    returning
      value(RV_BILLING_MODEL) type ATWRT .
  methods CALC_SCALE
    importing
      !IV_BDOM type NUMC2
      !IV_REQ_START_DATE type DATS
      !IV_CYCLE_END_DATE type DATS
    returning
      value(RV_SCALE) type GTY_SCALE
    raising
      ZCX_UTILS .
  methods CALC_CHARGE_CYCLE_END_DATE
    importing
      !IV_REQ_START_DATE type DATS
      !IV_BDOM type NUMC2
      !IV_TERM_START_DATE type DATS
      !IV_TERM_END_DATE type DATS
      !IV_BILLING_MODEL type ATWRT
    returning
      value(RV_CYCLE_END_DATE) type DATS
    raising
      ZCX_UTILS .
  methods GET_BILLING_INTERVAL
    importing
      !IV_BILLING_MODEL type ATWRT
    returning
      value(RV_MONTHS) type INT4
    raising
      ZCX_UTILS .
  methods TRIGGER_WEBEX_ALERT
    importing
      value(IS_REQUEST) type ZIF_WEBEX_API=>TS_CREATE_REQUEST
      value(IV_TOKEN) type STRING optional
    exporting
      !ES_RESPONSE type ZIF_WEBEX_API=>TS_CREATE_RESPONSE
    raising
      ZCX_DYN_MSG_EXCEPTION .
  methods GET_WEBEX_ROOM_ID
    returning
      value(RV_ROOM_ID) type STRING .
    " Logging Framework Methods
  methods INIT_LOGGER
    importing
      !IS_CONFIG type GTS_LOGGER_CONFIG optional
    returning
      value(RS_LOGGER_CONTEXT) type GTS_LOG_CONTEXT .
  methods LOG_MESSAGE
    importing
      !IV_TAG type STRING optional
      !IV_MSG_TEXT type STRING
      !IV_MSG_TYPE type SYMSGTY default 'I'
      !IV_INDENT_LEVEL type I default 0
      !IV_BLOCK_LEVEL type I default 1 .
  methods EXTEND_BP_SALESORG
    importing
      value(IV_CUSTOMER) type KUNNR
    returning
      value(RV_ERROR_MESSAGE) type STRING .
  methods GET_LATEST_ORDER_TOP_LINE
    importing
      !IT_SUBREF type GTT_SUBREFID
    exporting
      !ET_ORDER type GTT_ORDER_DETAIL
    raising
      ZCX_UTILS .
  methods GET_LATEST_BDOM
    importing
      value(IV_SUBREFID) type ZZ1_SUBSCRIPTIONREFID
      value(IV_WEBORDERID) type ZZ1_EXTERNAL_REFERENCE optional
    returning
      value(RV_LATEST_BDOM) type ZDE_BDOM .
  PROTECTED SECTION.
    METHODS input_validations
      IMPORTING iv_req_start_date  TYPE dats
                iv_bdom            TYPE numc2
                iv_term_start_date TYPE dats
                iv_term_end_date   TYPE dats
      RAISING   zcx_utils.

    METHODS get_bill_cycle_end_date
      IMPORTING iv_bdom                 TYPE numc2
                iv_date                 TYPE dats
      RETURNING VALUE(rv_bill_end_date) TYPE dats.

    METHODS get_bill_cycle_start_date
      IMPORTING iv_bdom                   TYPE numc2
                iv_date                   TYPE dats
      RETURNING VALUE(rv_bill_start_date) TYPE dats.

    METHODS get_cycle_window
      IMPORTING iv_req_start_date TYPE dats
                it_charge_cycles  TYPE gtt_charge_cycles
      RETURNING VALUE(rs_window)  TYPE gts_charge_cycle.

    METHODS get_cycle_end_date
      IMPORTING iv_group_id              TYPE i
                it_charge_cycles         TYPE gtt_charge_cycles
      RETURNING VALUE(rv_cycle_end_date) TYPE dats.

    METHODS count_days
      IMPORTING iv_date_from   TYPE dats
                iv_date_to     TYPE dats
      RETURNING VALUE(rv_days) TYPE int4.

  PRIVATE SECTION.
    DATA gs_logger_context TYPE gts_log_context.

ENDCLASS.



CLASS ZCL_UTILS IMPLEMENTATION.


  METHOD calc_charge_cycle_end_date.
    "--------------------------------------------------------------------------
    " Description:
    "  Calculates the end date of a charge cycle based on the request start
    "  date, BDOM (Billing Day of Month), term start/end dates, and billing
    "  model. This method handles various billing scenarios including prepaid
    "  terms and edge cases.
    "
    " Input Parameters:
    "  IV_REQ_START_DATE  - Request start date for billing calculation
    "  IV_BDOM            - Billing Due On Month day (1-31)
    "  IV_TERM_START_DATE - Contract term start date
    "  IV_TERM_END_DATE   - Contract term end date
    "  IV_BILLING_MODEL   - Billing model (e.g., monthly, quarterly, etc.)
    "
    " Return Value:
    "  RV_CYCLE_END_DATE  - Calculated end date of the billing cycle
    "--------------------------------------------------------------------------

    " Validate Input Parameters
    input_validations( iv_req_start_date  = iv_req_start_date
                       iv_bdom            = iv_bdom
                       iv_term_start_date = iv_term_start_date
                       iv_term_end_date   = iv_term_end_date ).

    " If Pre-paid, then return Contract End Date
    IF iv_billing_model = zif_constants=>gc_bill_model_ext-prepaid.
      rv_cycle_end_date = iv_term_end_date.
      rv_cycle_end_date = cl_reca_date=>add_to_date( id_days = -1
                                                     id_date = rv_cycle_end_date ).

      RETURN.
    ENDIF.

    " Edge Case, when RSD is >= Term End Date
    IF iv_req_start_date >= iv_term_end_date.
      rv_cycle_end_date = cl_reca_date=>add_to_date( id_days = -1
                                                     id_date = iv_term_end_date ).
      RETURN.
    ENDIF.

    " Generate Charge Cycles
    DATA(lt_charge_cycles) = generate_charge_cycles( iv_bdom            = iv_bdom
                                                     iv_term_start_date = iv_term_start_date
                                                     iv_term_end_date   = iv_term_end_date
                                                     iv_billing_model   = iv_billing_model ).

    " Find the Cycle Window for the Request Start Date
    DATA(ls_window) = get_cycle_window( iv_req_start_date = iv_req_start_date
                                        it_charge_cycles  = lt_charge_cycles ).

    " Validate Cycle Window
    IF ls_window IS INITIAL.
      RAISE EXCEPTION NEW zcx_utils( textid = zcx_utils=>cycle_end_date_issue ).
    ENDIF.

    " Get the Cycle End Date for the Group
    rv_cycle_end_date = get_cycle_end_date( iv_group_id      = ls_window-group_id
                                            it_charge_cycles = lt_charge_cycles ).

    " Edge Case - make sure cycle end date never exceeds term end date
    IF rv_cycle_end_date > iv_term_end_date.
      rv_cycle_end_date = cl_reca_date=>add_to_date( id_days = -1
                                                     id_date = iv_term_end_date ).
    ENDIF.
  ENDMETHOD.


  METHOD calc_scale.
    "--------------------------------------------------------------------------
    " Description:
    "  Calculates the billing scale factor for a given request start date
    "  within a billing cycle. The scale represents the proportion of
    "  billing periods that should be charged, including partial and
    "  complete periods between the request date and cycle end date.
    "
    " Input Parameters:
    "  IV_REQ_START_DATE - Request start date for billing calculation
    "  IV_BDOM           - Billing Due On Month day (1-31)
    "  IV_CYCLE_END_DATE - End date of the entire billing cycle
    "
    " Return Value:
    "  RV_SCALE          - Calculated scale factor representing the sum of:
    "                      - Partial billing periods (prorated by days)
    "                      - Complete billing periods (whole numbers)
    "
    " Algorithm:
    "  1. Determines the billing cycle start date based on BDOM and RSD
    "  2. For each billing cycle until reaching the cycle end date:
    "     a. Calculates the end date of the current billing cycle
    "     b. Determines total days in the billing cycle
    "     c. Identifies the effective start date for calculation
    "        (either request date or cycle start date)
    "     d. Calculates billable days in the current cycle
    "     e. Adds (billable days / total days) to the scale
    "  3. Returns the accumulated scale value
    "--------------------------------------------------------------------------

    " Get Bill Cycle Start wrt Requested Start Date
    DATA(lv_bill_cycle_start) = get_bill_cycle_start_date( iv_bdom = iv_bdom
                                                           iv_date = iv_req_start_date ).

    DO.

      " Get Bill Cycle End
      DATA(lv_bill_cycle_end) = get_bill_cycle_end_date( iv_bdom = iv_bdom
                                                         iv_date = lv_bill_cycle_start ).

      DATA(lv_total_bill_days) = count_days( iv_date_from = lv_bill_cycle_start
                                             iv_date_to   = lv_bill_cycle_end ).

      " Exit Condition
      IF lv_bill_cycle_end >= iv_cycle_end_date.
        lv_bill_cycle_end = iv_cycle_end_date.  " Replace with the input cycle end date
        DATA(lv_exit) = abap_true.
      ENDIF.

      " Toggle the Cycle Start End for calculations
      IF iv_req_start_date BETWEEN lv_bill_cycle_start AND lv_bill_cycle_end.
        DATA(lv_start_from) = iv_req_start_date.
      ELSE.
        lv_start_from = lv_bill_cycle_start.
      ENDIF.

      DATA(lv_billable_days) = count_days( iv_date_from = lv_start_from
                                           iv_date_to   = lv_bill_cycle_end ).

      " Calculate the Scale
      rv_scale += lv_billable_days / lv_total_bill_days.

      " Exit Flag
      IF lv_exit = abap_true.
        EXIT.
      ENDIF.

      " Increament the Cycle End for the Next Cycle Loop
      lv_bill_cycle_start = cl_reca_date=>add_to_date( id_days = 1
                                                       id_date = lv_bill_cycle_end ).

      CLEAR: lv_start_from,
             lv_billable_days,
             lv_total_bill_days,
             lv_bill_cycle_end.

    ENDDO.
  ENDMETHOD.


  METHOD convert_billing_model_to_ext.
    "--------------------------------------------------------------------------
    " Description:
    "  Converts a billing model from its internal code to the external format.
    "  Maps billing model codes from the zif_constants=>gc_bill_model_cc
    "  constants to their corresponding zif_constants=>gc_bill_model_ext values.
    "
    " Input Parameters:
    "  IV_BILLING_MODEL  - Billing model code in internal format
    "
    " Return Value:
    "  RV_BILLING_MODEL  - Billing model code in external format
    "--------------------------------------------------------------------------

    CASE to_upper( iv_billing_model ).
      WHEN zif_constants=>gc_bill_model_cc-monthly. " MONTHLY
        rv_billing_model = zif_constants=>gc_bill_model_ext-monthly. " MONTHLY BILLING

      WHEN zif_constants=>gc_bill_model_cc-quarterly. " QUARTERLY
        rv_billing_model = zif_constants=>gc_bill_model_ext-quarterly. " QUARTERLY BILLING

      WHEN zif_constants=>gc_bill_model_cc-halfyearly. " HALFYEARLY
        rv_billing_model = zif_constants=>gc_bill_model_ext-halfyearly. " HALFYEARLY BILLING

      WHEN zif_constants=>gc_bill_model_cc-annual. " ANNUAL
        rv_billing_model = zif_constants=>gc_bill_model_ext-annual. " ANNUAL BILLING

      WHEN zif_constants=>gc_bill_model_cc-prepaid. " PREPAID
        rv_billing_model = zif_constants=>gc_bill_model_ext-prepaid. " PREPAID TERM

      WHEN OTHERS.
        CLEAR rv_billing_model. " Clear in case of unknown billing model
    ENDCASE.
  ENDMETHOD.


  METHOD count_days.
    "--------------------------------------------------------------------------
    " Description:
    "  Calculates the number of days between two dates, inclusive of both
    "  start and end dates. Used for billing period calculations to determine
    "  the total number of billable days.
    "
    " Input Parameters:
    "  IV_DATE_FROM     - Start date of the period
    "  IV_DATE_TO       - End date of the period
    "
    " Return Value:
    "  RV_DAYS          - Total number of days (inclusive)
    "--------------------------------------------------------------------------

    " Total Number of Billable Day
    rv_days = cl_reca_date=>get_days_between_two_dates( id_datefrom = iv_date_from
                                                        id_dateto   = iv_date_to ).
    rv_days += 1.
  ENDMETHOD.


  METHOD fetch_config.
    "--------------------------------------------------------------------------
    " Description:
    "  Fetches configuration parameters for the given items from the
    "  configuration CDS view. It validates for duplicate configurations
    "  and optionally converts the output to CRM external format.
    "
    " Input Parameters:
    "  IT_ITEM_DATA    - Table of item data with internal object numbers
    "  IT_CHARAC_NAMES - Optional range table of characteristic names to filter
    "
    " Output Parameters:
    "  ET_CONFIG_CRMT  - Configuration data in CRM external format
    "
    " Return Value:
    "  RT_CONFIG       - Table of configuration parameters
    "--------------------------------------------------------------------------

    DATA lv_config_id TYPE cux_cfg_id.
    DATA lt_cuval_com TYPE crmt_cuval_comt.
    DATA lv_counter   TYPE char10. "Code changes by VAIBHAGO O2CSM-27225

    CONSTANTS lc_inst_id TYPE cu_inst_id VALUE '00000001'.

    CLEAR et_config_crmt.

    IF it_item_data IS INITIAL.
      RAISE EXCEPTION NEW zcx_utils( textid = zcx_utils=>missing_input ).
    ENDIF.

    " Query the CDS View
    SELECT
      FROM zcds_c_cis_cc_params AS config_params
             INNER JOIN
               @it_item_data AS item_data ON item_data~int_obj_no = config_params~instanceid
      FIELDS config_params~*
      WHERE configname IN @it_charac_names
      ORDER BY config_params~instanceid,
               config_params~configname
      INTO TABLE @DATA(lt_config).
    IF sy-subrc IS INITIAL.
      " Check for duplicates based on InstanceID and ConfigName
      SELECT instanceid,
             configname,
             COUNT(*)   AS count
        FROM @lt_config AS itab_config
        GROUP BY instanceid, configname
        HAVING COUNT(*) > 1
        INTO TABLE @DATA(lt_duplicates).
      ##DB_FEATURE_MODE[ITABS_IN_FROM_CLAUSE].
      IF lt_duplicates IS NOT INITIAL.
        RAISE EXCEPTION NEW zcx_utils( textid = zcx_utils=>duplicate_config ).
      ENDIF.
    ELSE.
      RAISE EXCEPTION NEW zcx_utils( textid = zcx_utils=>no_data_found ).
    ENDIF.

    " Export
    rt_config = lt_config.

    lv_counter = '1'.

    " Convert to CRM external format
    IF et_config_crmt IS REQUESTED.
      LOOP AT it_item_data ASSIGNING FIELD-SYMBOL(<ls_item>).

        " Build CUVAL table for current item
        LOOP AT lt_config ASSIGNING FIELD-SYMBOL(<ls_config>)
             WHERE instanceid = <ls_item>-int_obj_no.
          " Format Config ID with leading zeros
          CALL FUNCTION 'CONVERSION_EXIT_ALPHA_INPUT'
            EXPORTING
              input  = lv_counter
            IMPORTING
              output = lv_config_id.

          INSERT VALUE #( config_id = lv_config_id
                          inst_id   = lc_inst_id
                          charc     = <ls_config>-configname
                          value     = <ls_config>-configvalue )
                 INTO TABLE lt_cuval_com.
        ENDLOOP.

        lv_counter += 1.

        INSERT VALUE #( guid  = <ls_item>-item_guid
                        cuval = lt_cuval_com )
               INTO TABLE et_config_crmt.

        CLEAR lt_cuval_com.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.


  METHOD fetch_mat_charac.
    "--------------------------------------------------------------------------
    " Description:
    "  Fetches material characteristics for the given items from the
    "  material characteristics CDS view. It validates for duplicate
    "  characteristics and returns a table of material characteristics.
    "
    " Input Parameters:
    "  IT_ITEM_DATA    - Table of item data with ordered products
    "  IT_CHARAC_NAMES - Optional range table of characteristic names to filter
    "
    " Return Value:
    "  RT_MAT_CHARAC   - Table of material characteristics
    "--------------------------------------------------------------------------

    " Fetching Material Characteristics
    SELECT
      FROM zcds_c_mat_charac AS mat_charac
             INNER JOIN
               @it_item_data AS item_data ON item_data~ordered_prod = mat_charac~ProductName
      FIELDS mat_charac~*
      WHERE CharacName IN @it_charac_names
      ORDER BY mat_charac~ProductName,
               mat_charac~CharacName
      INTO TABLE @DATA(lt_mat_charac).
    IF sy-subrc IS INITIAL.
      " Check for duplicates based on InstanceID and ConfigName
      SELECT productname,
             characname,
             COUNT(*)    AS count
        FROM @lt_mat_charac AS itab_config
        GROUP BY productname, characname
        HAVING COUNT(*) > 1
        INTO TABLE @DATA(lt_duplicates).
      ##DB_FEATURE_MODE[ITABS_IN_FROM_CLAUSE].
      IF lt_duplicates IS NOT INITIAL.
        RAISE EXCEPTION NEW zcx_utils( textid = zcx_utils=>duplicate_config ).
      ENDIF.
    ELSE.
      RAISE EXCEPTION NEW zcx_utils( textid = zcx_utils=>no_data_found ).
    ENDIF.

    " Export
    rt_mat_charac = lt_mat_charac.
  ENDMETHOD.


  METHOD generate_charge_cycles.
    "---------------------------------------------------------------------------
    " Description:
    "  Generates billing charge cycles based on term start/end dates,
    "  BDOM (Billing Due On Month), and billing model.
    "  Each charge cycle consists of a start date and end date (inclusive).
    "
    "  The method handles:
    "  - Month boundaries and varying month lengths (28-31 days)
    "  - BDOM dates that don't exist in certain months
    "  - Leap year calendar edge cases
    "  - Multi-month billing periods (monthly, quarterly, etc.)
    "
    " Input Parameters:
    "  IV_BDOM           - Bill day of the Month (1-31)
    "  IV_TERM_START_DATE- Contract term start date
    "  IV_TERM_END_DATE  - Contract term end date    **(exclusive)
    "  IV_BILLING_MODEL  - Billing Model
    "
    " Return Value:
    "  RT_CHARGE_CYCLES  - Table of charge cycles with:
    "                      - cycle_id: Sequential ID of the cycle
    "                      - start_date: Cycle start date (inclusive)
    "                      - end_date: Cycle end date (inclusive)
    "                      - group_id: Group ID (Groups based on Billing Model)
    "---------------------------------------------------------------------------

    DATA lv_cycle_start_date TYPE dats.
    DATA lv_cycle_end_date   TYPE dats.

    DATA lv_group_id         TYPE i    VALUE 1.
    DATA lv_cycle_count      TYPE i    VALUE 0.

    " Taking Cycle Start Date same as Term Start Date
    lv_cycle_start_date = iv_term_start_date.

    " Get the Billing Interval
    DATA(lv_interval) = get_billing_interval( iv_billing_model ).

    DO.
      DATA(lv_index) = sy-index.

      " Increment cycle counter within the current group
      lv_cycle_count += 1.

      " Get the Billing Cycle End Date
      lv_cycle_end_date = get_bill_cycle_end_date( iv_bdom = iv_bdom
                                                   iv_date = lv_cycle_start_date ).

      " Exit Loop Condition
      IF lv_cycle_end_date >= iv_term_end_date.

        " To cover the last cycle
        APPEND VALUE #( cycle_id   = lv_index
                        start_date = lv_cycle_start_date
                        end_date   = cl_reca_date=>add_to_date( id_days = -1
                                                                id_date = iv_term_end_date )
                        group_id   = lv_group_id )
               TO rt_charge_cycles.

        EXIT.
      ENDIF.

      " Append to Charge Cycles
      APPEND VALUE #( cycle_id   = lv_index
                      start_date = lv_cycle_start_date
                      end_date   = lv_cycle_end_date
                      group_id   = lv_group_id )
             TO rt_charge_cycles.

      " Next Cycle Start Date
      lv_cycle_start_date = cl_reca_date=>add_to_date( id_days = 1
                                                       id_date = lv_cycle_end_date ).

      " If Cycle start date becomes greater or equal to Term end date
      IF lv_cycle_start_date >= iv_term_end_date.
        EXIT.
      ENDIF.

      " When we reach the interval, reset counter and increment group
      IF lv_cycle_count >= lv_interval.
        lv_cycle_count = 0.
        lv_group_id += 1.
      ENDIF.

      " To avoid infinite loop, edge case scenario
      IF sy-index > 2000.
        RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-010 }| ).
      ENDIF.
    ENDDO.

    " Handle case where no cycles were generated
    IF rt_charge_cycles IS INITIAL.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-006 }| ).
    ENDIF.

    " Sorting by Start Date
    SORT rt_charge_cycles BY start_date.
  ENDMETHOD.


  METHOD get_billing_interval.
    "--------------------------------------------------------------------------
    " Description:
    "  Returns the number of months in the billing interval based on the
    "  billing model. This is used to group charge cycles according to
    "  the billing period (monthly, quarterly, etc.).
    "
    " Input Parameters:
    "  IV_BILLING_MODEL  - Billing model (e.g., monthly, quarterly, etc.)
    "
    " Return Value:
    "  RV_MONTHS         - Number of months in the billing interval
    "--------------------------------------------------------------------------

    " Return the billing interval in months based on the billing model
    CASE iv_billing_model.
      WHEN zif_constants=>gc_bill_model_ext-monthly.
        rv_months = 1.
      WHEN zif_constants=>gc_bill_model_ext-quarterly.
        rv_months = 3.
      WHEN zif_constants=>gc_bill_model_ext-halfyearly.
        rv_months = 6.
      WHEN zif_constants=>gc_bill_model_ext-annual.
        rv_months = 12.
      WHEN OTHERS.
        RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-009 }| ).
    ENDCASE.
  ENDMETHOD.


  METHOD get_bill_cycle_end_date.
    "--------------------------------------------------------------------------
    " Description:
    "  Determines the end date of a billing cycle based on the BDOM (Billing
    "  Day of Month) and a reference date. Adjusts for cases where the BDOM
    "  date doesn't exist in the month and ensures the returned date is
    "  always BDOM-1 of the appropriate month.
    "
    " Input Parameters:
    "  IV_BDOM           - Billing Due On Month day (1-31)
    "  IV_DATE           - Reference date to calculate from
    "
    " Return Value:
    "  RV_BILL_END_DATE  - Calculated end date of the billing cycle
    "--------------------------------------------------------------------------

    " Convert the start date provided to a valid BDOM Date
    DATA(lv_valid_bdom) = to_valid_bdom_date( iv_bdom = iv_bdom
                                              iv_date = iv_date ).

    " If valid BDOM is less equal to Start Date, then add one month
    IF lv_valid_bdom <= iv_date.
      rv_bill_end_date = cl_reca_date=>add_months_to_date( id_months = 1
                                                           id_date   = lv_valid_bdom ).

      " Check if Cycle End Day is NOT same as BDOM, then convert to valid BDOM Date
      IF rv_bill_end_date+6(2) <> iv_bdom.
        rv_bill_end_date = to_valid_bdom_date( iv_bdom = iv_bdom
                                               iv_date = rv_bill_end_date ).
      ENDIF.
    ELSE.
      rv_bill_end_date = lv_valid_bdom.
    ENDIF.

    " Charge Cycle End Date should always be BDOM - 1
    rv_bill_end_date = cl_reca_date=>add_to_date( id_days = -1
                                                  id_date = rv_bill_end_date ).
  ENDMETHOD.


  METHOD get_bill_cycle_start_date.
    "--------------------------------------------------------------------------
    " Description:
    "  Determines the start date of a billing cycle based on the BDOM (Billing
    "  Day of Month) and a reference date. Returns either the current month's
    "  BDOM date or the previous month's BDOM date depending on the reference date.
    "
    " Input Parameters:
    "  IV_BDOM             - Billing Due On Month day (1-31)
    "  IV_DATE             - Reference date to calculate from
    "
    " Return Value:
    "  RV_BILL_START_DATE  - Calculated start date of the billing cycle
    "--------------------------------------------------------------------------

    " Create a date with the requested BDOM in the current month
    DATA(lv_current_month_bdom) = to_valid_bdom_date( iv_bdom = iv_bdom
                                                      iv_date = iv_date ).

    " If the current month's BDOM date is <= input date, use the current month's BDOM
    IF lv_current_month_bdom <= iv_date.
      rv_bill_start_date = lv_current_month_bdom.
    ELSE.
      " Otherwise, get previous month's BDOM date
      DATA(lv_previous_month_date) = cl_reca_date=>sub_months_from_date( id_months = 1
                                                                         id_date   = iv_date ).
      rv_bill_start_date = to_valid_bdom_date( iv_bdom = iv_bdom
                                               iv_date = lv_previous_month_date ).
    ENDIF.
  ENDMETHOD.


  METHOD get_cycle_end_date.
    "--------------------------------------------------------------------------
    " Description:
    "  Finds the maximum end date for a given group ID in the charge cycles.
    "  Used to determine the end date of a complete billing cycle group.
    "
    " Input Parameters:
    "  IV_GROUP_ID       - Group ID to search for in the charge cycles
    "  IT_CHARGE_CYCLES  - Table of charge cycles to search within
    "
    " Return Value:
    "  RV_CYCLE_END_DATE - End date of the billing cycle
    "--------------------------------------------------------------------------

    " Loop to find max END_DATE for a given GROUP_ID
    LOOP AT it_charge_cycles ASSIGNING FIELD-SYMBOL(<ls_charge_cycle>)
         WHERE group_id = iv_group_id.

      IF rv_cycle_end_date IS INITIAL OR <ls_charge_cycle>-end_date > rv_cycle_end_date.
        rv_cycle_end_date = <ls_charge_cycle>-end_date.
      ENDIF.

    ENDLOOP.
  ENDMETHOD.


  METHOD get_cycle_window.
    "--------------------------------------------------------------------------
    " Description:
    "  Identifies which charge cycle contains the request start date.
    "  Returns the charge cycle structure that matches the criteria
    "  where the request start date falls between the cycle start and end dates.
    "
    " Input Parameters:
    "  IV_REQ_START_DATE - Request start date to locate within cycles
    "  IT_CHARGE_CYCLES  - Table of charge cycles to search within
    "
    " Return Value:
    "  RS_WINDOW         - Charge cycle structure containing the request date
    "--------------------------------------------------------------------------

    " To find RSD lies within which Cycle
    LOOP AT it_charge_cycles ASSIGNING FIELD-SYMBOL(<fs_cycle>)
         WHERE     start_date <= iv_req_start_date
               AND end_date   >= iv_req_start_date.

      rs_window = <fs_cycle>. " Assign the matched cycle to the output parameter
      EXIT.  " Exit loop once the matching cycle is found
    ENDLOOP.
  ENDMETHOD.


  METHOD get_webex_room_id.
    CONSTANTS lc_prod_system   TYPE char3      VALUE 'PHA'.
    CONSTANTS lc_prod_room     TYPE rvari_vnam VALUE 'Z_PROD_BRIM_ROOM_ID'.
    CONSTANTS lc_non_prod_room TYPE rvari_vnam VALUE 'Z_NON_PROD_TS3_BRIM_ROOM_ID'.
    CONSTANTS lc_param         TYPE char1      VALUE 'P'.

    IF sy-sysid = lc_prod_system.
      DATA(lv_name) = lc_prod_room.
    ELSE.
      lv_name = lc_non_prod_room.
    ENDIF.

    " Fetch the Room ID
    SELECT SINGLE low FROM tvarvc
      INTO @rv_room_id
      WHERE name = @lv_name
        AND type = @lc_param.
  ENDMETHOD.


  METHOD init_logger.
    " Initialize logger with configuration options
    " Returns a logger context object for tracking logging state

    " Set default configuration if not provided
    IF is_config IS INITIAL.
      rs_logger_context-config-write_to_spool     = abap_true.
      rs_logger_context-config-write_to_job_logs  = xsdbool( sy-batch = abap_true ).
      rs_logger_context-config-auto_detect_caller = abap_true.
    ELSE.
      rs_logger_context-config = is_config.
    ENDIF.

    " Initialize indentation level to 0
    rs_logger_context-indent_level = 0.

    " Store the context in the instance variable
    gs_logger_context = rs_logger_context.
  ENDMETHOD.


  METHOD input_validations.
    " Validation of input parameters
    IF iv_req_start_date IS INITIAL OR iv_term_start_date IS INITIAL OR iv_term_end_date IS INITIAL.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-001 }| ).
    ENDIF.

    IF iv_req_start_date < iv_term_start_date.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-002 }| ).
    ENDIF.

    IF iv_req_start_date > iv_term_end_date.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-003 }|
                                     msgv2 = |{ TEXT-007 }| ).
    ENDIF.

    " This is because Term End Date is always stored as +1 Day
    IF iv_term_start_date >= iv_term_end_date.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-004 }|
                                     msgv2 = |{ TEXT-008 }| ).
    ENDIF.

    IF iv_bdom < 1 OR iv_bdom > 31.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = |{ TEXT-005 }| ).
    ENDIF.
  ENDMETHOD.


  METHOD log_message.
    DATA lv_formatted_msg TYPE string.
    DATA lv_tag_changed   TYPE abap_bool.
    DATA lv_current_tag   TYPE string.
    DATA lt_callstack     TYPE abap_callstack.
    DATA ls_callstack     TYPE abap_callstack_line.
    DATA lv_indent        TYPE string.

    " Get the tag - either from parameter or automatically from call stack
    lv_current_tag = iv_tag.

    " If no tag is provided and auto-detection is enabled, get tag from call stack
    IF lv_current_tag IS INITIAL AND gs_logger_context-config-auto_detect_caller = abap_true.
      " Get the current call stack
      CALL FUNCTION 'SYSTEM_CALLSTACK'
        IMPORTING callstack = lt_callstack.

      " We need the second entry in the call stack (first is this method, second is the caller)
      IF lines( lt_callstack ) >= 2.
        " Get the calling method
        READ TABLE lt_callstack INTO ls_callstack INDEX 2.
        IF sy-subrc = 0.
          " Extract the method name
          lv_current_tag = ls_callstack-blockname.

          " Convert to uppercase for consistency
          lv_current_tag = to_upper( lv_current_tag ).
        ENDIF.
      ENDIF.
    ENDIF.

    " Check if tag has changed
    IF lv_current_tag IS NOT INITIAL AND lv_current_tag <> gs_logger_context-current_tag.
      " Add a blank line for visual separation between different tags
      IF gs_logger_context-current_tag IS NOT INITIAL AND gs_logger_context-config-write_to_spool = abap_true.
        WRITE /.
      ENDIF.

      " Store the new tag and indicate that tag has changed
      gs_logger_context-current_tag = lv_current_tag.
      lv_tag_changed = abap_true.

      " Reset indentation level when tag changes
      gs_logger_context-indent_level = 0.
    ENDIF.

    " Always store the current indentation level (whether explicitly provided or using current context)
    DATA(lv_current_indent_level) = COND #( WHEN iv_indent_level IS SUPPLIED
                                            THEN iv_indent_level
                                            ELSE gs_logger_context-indent_level ).

    " Visual separation for level 0 entries (when not at beginning of a tag section)
    IF     lv_current_indent_level                 = 0
       AND gs_logger_context-indent_level          > 0
       AND gs_logger_context-config-write_to_spool = abap_true.
      WRITE /.
    ENDIF.

    " Update the context's indent level for future calls
    gs_logger_context-indent_level = lv_current_indent_level.

    " For the entire sub-process indentation
    CASE iv_block_level.
      WHEN 1.
        DATA(lv_block_indent) = repeat( val = ` `
                                        occ = 6 ).
      WHEN 2.
        lv_block_indent = repeat( val = ` `
                                  occ = 8 ).
    ENDCASE.

    " Format the message based on whether it's a new tag or a continuation
    IF lv_tag_changed = abap_true AND gs_logger_context-config-write_to_spool = abap_true.
      " New tag - format with full tag prefix

      lv_formatted_msg = |{ lv_block_indent }{ gs_logger_context-current_tag }|.

      WRITE / lv_formatted_msg.

      IF gs_logger_context-config-write_to_job_logs = abap_true.
        " Log to application log system
        MESSAGE lv_formatted_msg TYPE iv_msg_type.
      ENDIF.
    ENDIF.

    IF iv_msg_text IS INITIAL.
      RETURN.
    ENDIF.

    " Create indentation based on the current indent level
    CASE lv_current_indent_level.
      WHEN 0.
        " Top level entries - consistent indentation
        lv_indent = | => |.
      WHEN 1.
        " Second level entries
        lv_indent = |   -> |.
      WHEN 2.
        " Third level entries
        lv_indent = |      -> |.
      WHEN OTHERS.
        " Deeper nesting levels
        lv_indent = |{ repeat( val = ' '
                               occ = lv_current_indent_level * 2 + 7 ) }> |.
    ENDCASE.

    " Apply the indentation
    lv_formatted_msg = |{ lv_block_indent }{ lv_indent }{ iv_msg_text }|.

    " For Console/Spool output
    IF gs_logger_context-config-write_to_spool = abap_true.
      WRITE / lv_formatted_msg.
    ENDIF.

    " Additional handling based on processing mode
    IF gs_logger_context-config-write_to_job_logs = abap_true.
      " Log to application log system
      MESSAGE lv_formatted_msg TYPE iv_msg_type.
    ENDIF.
  ENDMETHOD.


  METHOD to_valid_bdom_date.
    "--------------------------------------------------------------------------
    " Description:
    "  Converts a date to a valid BDOM (Billing Day of Month) date.
    "  If the specified BDOM doesn't exist in the given month (e.g., 31 in
    "  February), returns the last day of the month instead.
    "
    " Input Parameters:
    "  IV_BDOM           - Bill day of the Month (1-31)
    "  IV_DATE           - Reference date to determine year and month
    "
    " Return Value:
    "  RV_BDOM_DATE      - Valid date with the specified BDOM or end of month
    "--------------------------------------------------------------------------

    DATA lv_input_date TYPE d.

    " Create the date to be converted as per BDOM Provided
    lv_input_date = |{ iv_date+0(4) }{ iv_date+4(2) }{ iv_bdom }|.

    " If created data is invalid, then set to end of month
    IF cl_reca_date=>is_date_ok( lv_input_date ) = abap_false.
      rv_bdom_date = cl_reca_date=>set_to_end_of_month( lv_input_date ).
    ELSE.
      rv_bdom_date = lv_input_date.
    ENDIF.
  ENDMETHOD.


  METHOD trigger_webex_alert.
    DATA lo_webex_api TYPE REF TO zif_webex_api.

    " Webex API
    lo_webex_api = NEW zcl_webex_api( ).

    DATA(ls_request) = is_request.

    IF ls_request-room_id IS INITIAL.
      ls_request-room_id = get_webex_room_id( ).
    ENDIF.

    lo_webex_api->send_message( EXPORTING is_request  = ls_request
                                          iv_token    = iv_token
                                IMPORTING es_response = es_response ).
  ENDMETHOD.


  METHOD extend_bp_salesorg.
    " -----------------------------------------------------------------------
    " Program Name    : EXTEND_SALESORG_US01                               -
    " Object ID       : BP                                                 -
    " Title           : BP Sales org extension                             -
    " Developer       : Narender Sadayappan                                -
    " Creation Date   : 08/21/2025                                         -
    " Description     : Extend the input BP to sales org maintained in     -
    "                   ZDT_SD_RULE table                                  -
    " -----------------------------------------------------------------------
    CONSTANTS lc_cust_create   TYPE string     VALUE 'CUSTOMER_CREATE'.
*    CONSTANTS lc_cont_create   TYPE string VALUE 'CUSTOMER_CONTRACT_ACCOUNT'.
    CONSTANTS lc_sales_org     TYPE string     VALUE 'SALES_ORG'.
    CONSTANTS lc_dist_chan     TYPE string     VALUE 'DIST_CHANN'.
    CONSTANTS lc_division      TYPE string     VALUE 'DIVISION'.
    CONSTANTS lc_currency      TYPE string     VALUE 'CURRENCY'.
    CONSTANTS lc_cpp           TYPE string     VALUE 'CPP'.
    CONSTANTS lc_pric_proc_det TYPE string     VALUE 'PRICE_GROU'.
*    CONSTANTS lc_x             TYPE c       VALUE 'X'.
    CONSTANTS lc_e             TYPE c LENGTH 1 VALUE 'E'.
    CONSTANTS lc_a             TYPE c LENGTH 1 VALUE 'A'.
    CONSTANTS lc_insert        TYPE c LENGTH 1 VALUE 'I'.

    DATA lv_sales_org     TYPE vkorg.
    DATA lv_dist_chan     TYPE vtweg.
    DATA lv_division      TYPE spart.
    DATA lv_currency      TYPE waers_v02d.
    DATA lv_cpp           TYPE konda.
    DATA lv_pric_proc_det TYPE kalks.
    DATA lt_data          TYPE cvis_ei_extern_t.
    DATA ls_data          TYPE cvis_ei_extern.
    DATA lt_return        TYPE bapiretm.
    DATA lt_ret_map       TYPE mdg_bs_bp_msgmap_t.

    SELECT prog,
           data,
           field1
      FROM zdt_sd_rule
      INTO TABLE @DATA(lt_create_data)
      WHERE prog = @lc_cust_create.

    TRY.
        lv_sales_org     = lt_create_data[ prog = lc_cust_create
                                           data = lc_sales_org ]-field1.
        lv_dist_chan     = lt_create_data[ prog = lc_cust_create
                                           data = lc_dist_chan ]-field1.
        lv_division      = lt_create_data[ prog = lc_cust_create
                                           data = lc_division ]-field1.
        lv_cpp           = lt_create_data[ prog = lc_cust_create
                                           data = lc_cpp ]-field1.
        lv_pric_proc_det = lt_create_data[ prog = lc_cust_create
                                           data = lc_pric_proc_det ]-field1.
        lv_currency      = lt_create_data[ prog = lc_cust_create
                                           data = lc_currency ]-field1.

        ls_data-partner-header-object_instance-bpartner = iv_customer.

        " Sales Area Details with Partner Functions
        ls_data-customer-sales_data-sales = VALUE cmds_ei_sales_t( ( task     = lc_insert
                                                                     data_key = VALUE cmds_ei_sales_key(
                                                                                          vkorg = lv_sales_org
                                                                                          vtweg = lv_dist_chan
                                                                                          spart = lv_division )
                                                                     data     = VALUE cmds_ei_sales_data(
                                                                         waers = lv_currency
                                                                         konda = lv_cpp
                                                                         kalks = lv_pric_proc_det ) ) ).

        " Append and process
        APPEND ls_data TO lt_data.

        " Validate input parameters
        cl_md_bp_maintain=>validate_single( EXPORTING i_data        = ls_data
                                            IMPORTING et_return_map = lt_ret_map ).

        IF    line_exists( lt_ret_map[ type = lc_e ] )
           OR line_exists( lt_ret_map[ type = lc_a ] ).
          rv_error_message = TEXT-012. " Validation for sales org extension failed
        ENDIF.

        IF rv_error_message IS INITIAL. " Create BP, if validation is successful
          cl_md_bp_maintain=>maintain( EXPORTING i_data     = lt_data
                                                 i_test_run = abap_false
                                       IMPORTING e_return   = lt_return ).

          DATA(lt_obj_msg) = VALUE #( lt_return[ 1 ]-object_msg OPTIONAL ).
          IF    line_exists( lt_obj_msg[ type = lc_e ] )
             OR line_exists( lt_obj_msg[ type = lc_a ] ).
            rv_error_message = TEXT-013.  " Sales org extension failed
          ENDIF.
        ENDIF.
      CATCH cx_root.
        rv_error_message = TEXT-014. " Default values not maintained in table.
    ENDTRY.
  ENDMETHOD.


  METHOD get_tvarvc_data.
    IF it_input IS INITIAL.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = 'Input cannot be blank' ).
    ENDIF.

    SELECT * FROM tvarvc
      INTO TABLE @rt_data
      FOR ALL ENTRIES IN @it_input
      WHERE name = @it_input-name
        AND type = @it_input-type
      ORDER BY PRIMARY KEY.
    IF sy-subrc <> 0.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = 'No data was found' ).
    ENDIF.
  ENDMETHOD.


  METHOD get_tvarvc_range.
    SELECT 'I'  AS sign,
           'EQ' AS option,
           low,
           high
      FROM tvarvc
      INTO TABLE @rt_data
      WHERE name = @iv_name.
    IF sy-subrc <> 0.
      RAISE EXCEPTION NEW zcx_utils( msgv1 = 'No data was found' ).
    ENDIF.
  ENDMETHOD.


  METHOD get_latest_order_top_line.
    " -----------------------------------------------------------------------
    " Program Name    : GET_LATEST_ORDER_TOP_LINE                          -
    " Object ID       : R018/O2CSM-26337                                   -
    " Title           : Fetch Latest Order Top Line w.r.t Subref Id        -
    " Developer       : RRAMAVAT                                           -
    " Creation Date   : 10/14/2025                                         -
    " Description     : Fetch Latest Order Top Line w.r.t Subref Id        -
    " Functional Name : Ramesh                                             -
    " -----------------------------------------------------------------------
    " Modification History (Latest on top)                                 -
    "  User ID    Date        TR          Change Request/Defect  No        -
    "             MM/DD/YYYY                                               -
    "                                                                      -
    " -----------------------------------------------------------------------
    CONSTANTS lc_y     TYPE char1                      VALUE 'Y'.
    CONSTANTS lc_space TYPE char1                      VALUE ''.
    CONSTANTS lc_bus   TYPE crmt_subobject_category_db VALUE 'BUS2000266'.
    CONSTANTS lc_canc  TYPE crmt_srv_cancel_reason     VALUE 'Z236'.

    IF it_subref IS INITIAL.
      RETURN.
    ENDIF.

    " fetch latest contract topmost line item
    SELECT object_id,
           number_int,
           item_guid,
           created_at_i,
           revacc_refid,
           zz1_subscriptionrefid_sri,
           zz1_external_reference_sri,
           zz1_topmodellinerefnum_sri,
           zz1_extitemref_sri,
           zz1_parentlinerefno_sri,
           zz1_subscrid_sri
      FROM crms4d_serv_i AS srv
      INTO TABLE @et_order
      WHERE objtype_h                  = @lc_bus
        AND stat_cont_ts               = @lc_y
        AND zz1_subscriptionrefid_sri IN @it_subref
        AND (
              ( srv~zz1_extitemref_sri = srv~zz1_topmodellinerefnum_sri AND srv~zz1_parentlinerefno_sri = @lc_space )
              OR
                 ( srv~zz1_topmodellinerefnum_sri = @lc_space AND srv~zz1_extitemref_sri = srv~zz1_parentlinerefno_sri ) )
        AND canc_reason <> @lc_canc.

    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_utils MESSAGE i000(zmc_log) WITH 'No Data Found'(015).
    ENDIF.
  ENDMETHOD.


  METHOD get_latest_bdom.
************************************************************************
* Program Name    : GET_LATEST_BDOM                                    *
* Object ID       : E016/O2CSM-27111                                   *
* Title           : Get Latest BDOM date for subrefID and Web order ID *
* Developer       : LOKRAJEN                                           *
* Creation Date   : 11/25/2025                                         *
* Description     : Get latest BDOM date for subref ID                 *
* Functional Name : Lokesh Rajendran                                   *
************************************************************************
* Modification History (Latest on top)                                 *
*  User ID    Date        TR          Change Request/Defect  No        *
*             MM/DD/YYYY                                               *
*                                                                      *
************************************************************************

    DATA:lv_latest_weborder TYPE zz1_external_reference.

    DATA(lco_weborder) = NEW zcl_tsv_i003b_db_helper( ).

    IF iv_weborderid IS INITIAL.
      "Get latest weborder ID from subref ID
      lco_weborder->zif_tsv_i003b_db_helper~get_latest_weborder( EXPORTING iv_subrefid        = iv_subrefid
                                                                 IMPORTING ev_latest_weborder = lv_latest_weborder ).
    ELSE.
      lv_latest_weborder = iv_weborderid.
    ENDIF.
    IF lv_latest_weborder IS NOT INITIAL.
      "Fetching the latest BDOM date
      SELECT zz_bdom FROM /1fe/24ciscit_ddl
      INTO @rv_latest_bdom UP TO 1 ROWS
            WHERE zz_subref_id_n = @iv_subrefid AND
            zz_weborder_id_n = @lv_latest_weborder
            ORDER BY zz_bdom DESCENDING.
      ENDSELECT.
        IF rv_latest_bdom IS INITIAL.
          RAISE EXCEPTION TYPE zcx_utils MESSAGE i000(zmc_log) WITH 'No Data Found'(015).
        ENDIF.
      ENDIF.

    ENDMETHOD.
ENDCLASS.
