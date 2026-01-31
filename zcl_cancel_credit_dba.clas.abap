CLASS zcl_cancel_credit_dba DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Define a structure for item data with relevant fields
    TYPES: BEGIN OF gts_item_data,
             zz1_subscriptionrefid_sri  TYPE zz1_subscriptionrefid,  " Subscription Reference ID
             zz1_subscrid_sri           TYPE zz1_subscrid,           " Subscription ID
             item_guid                  TYPE crmt_object_guid,       " Object GUID
             int_obj_no                 TYPE crmt_int_obj_no,        " Internal object no.
             zz1_extitemref_sri         TYPE zz1_extitemref,         " External Item Reference
             zz1_topmodellinerefnum_sri TYPE zz1_topmodellinerefnum, " Top Model Line Ref Number
             zz1_parentlinerefno_sri    TYPE zz1_parentlinerefno,    " Parent Line Ref Number
             ordered_prod               TYPE crmt_ordered_prod_db,   " Product Name
             zz1_sku_purchase_date_sri  TYPE zz1_sku_purchase_date,  " SKU Purchase Date
             description_i              TYPE crmt_prshtextx_db,      " Material Description
           END OF gts_item_data.

    " Define a structure for SKU decimal characteristics
    TYPES: BEGIN OF gts_sku_decimal,
             objek TYPE cuobn, " Object number
             atnam TYPE atnam, " Characteristic name
             atflv TYPE atflv, " Characteristic value
           END OF gts_sku_decimal.

    " Define range and table types for various data structures
    TYPES gtr_subscrid    TYPE RANGE OF zz1_subscrid.

    TYPES gtt_item_data   TYPE TABLE OF gts_item_data WITH EMPTY KEY.
    TYPES gtt_scapptseg   TYPE TABLE OF scapptseg WITH DEFAULT KEY.
    TYPES gtt_rules       TYPE TABLE OF zdt_sd_rule WITH DEFAULT KEY.
    TYPES gtt_sku_decimal TYPE TABLE OF gts_sku_decimal WITH EMPTY KEY.
    TYPES gtt_config      TYPE crmt_config_wrkt.

    METHODS fetch_item_data
      IMPORTING ir_subscrid         TYPE gtr_subscrid
      RETURNING VALUE(rt_item_data) TYPE gtt_item_data
      RAISING   /iwbep/cx_mgw_busi_exception.

    " Method to fetch appointment data based on item data
    METHODS fetch_appointment_data
      IMPORTING it_item_data   TYPE gtt_item_data
      RETURNING VALUE(rt_appt) TYPE gtt_scapptseg.

    " Method to fetch rules data
    METHODS fetch_rules_data
      RETURNING VALUE(rt_rules) TYPE gtt_rules
      RAISING   /iwbep/cx_mgw_busi_exception.

  PROTECTED SECTION.

  PRIVATE SECTION.

ENDCLASS.



CLASS ZCL_CANCEL_CREDIT_DBA IMPLEMENTATION.


  METHOD fetch_appointment_data.
    " Local copy of input item data
    DATA(lt_item_data) = it_item_data.

    " Sort item data by GUID to prepare for duplicate removal
    SORT lt_item_data BY item_guid.

    " Remove adjacent duplicates based on item GUID
    DELETE ADJACENT DUPLICATES FROM lt_item_data COMPARING item_guid.

    " Select appointment data for all entries in item data
    SELECT * FROM scapptseg
      INTO TABLE @rt_appt
      FOR ALL ENTRIES IN @lt_item_data
      WHERE appl_guid  = @lt_item_data-item_guid
        AND appt_type IN ( @zif_constants=>gc_scapptseg-cont_start_date, @zif_constants=>gc_scapptseg-cont_end_date ).

    " Clear result if no data found
    IF sy-subrc IS NOT INITIAL.
      CLEAR rt_appt.
    ENDIF.
  ENDMETHOD.


  METHOD fetch_item_data.
    " Fetch item data from database based on subscription range
    SELECT FROM zcds_i_serv_i
      FIELDS zz1_subscriptionrefid_sri,
             zz1_subscrid_sri,
             item_guid,
             int_obj_no,
             zz1_extitemref_sri,
             zz1_topmodellinerefnum_sri,
             zz1_parentlinerefno_sri,
             ordered_prod,
             zz1_sku_purchase_date_sri,
             description_i
      WHERE objtype_h         = @zif_constants=>gc_serv-subs_contract
        AND stat_activation   = @zif_constants=>gc_serv-technically_active
        AND stat_cont_ts      = @zif_constants=>gc_serv-cont_ts
        AND zz1_subscrid_sri IN @ir_subscrid[]
      INTO CORRESPONDING FIELDS OF TABLE @rt_item_data.
    IF sy-subrc IS NOT INITIAL.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
                              textid  = /iwbep/cx_mgw_busi_exception=>business_error
                              message = 'Subscription Code does not exist or is Inactive or Expired'(002) ).
    ENDIF.
  ENDMETHOD.


  METHOD fetch_rules_data.
    CONSTANTS lc_prog_key TYPE zde_sd_prog VALUE 'ZCPQ_SOL_QUOT_CHAR'.
    CONSTANTS lc_data_key TYPE zde_sd_data VALUE 'STRING'.

    " Select rules data based on specific criteria
    SELECT * FROM zdt_sd_rule
      INTO TABLE @rt_rules
      WHERE prog = @lc_prog_key
        AND data = @lc_data_key
      ORDER BY seq.

    " Raise exception if no rules are found
    IF sy-subrc IS NOT INITIAL.
      RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception( textid  = /iwbep/cx_mgw_busi_exception=>business_error
                                                        message = 'Please maintain the Rules Config.'(001) ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
