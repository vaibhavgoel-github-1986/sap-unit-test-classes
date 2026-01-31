CLASS zcl_config_flattener DEFINITION
  PUBLIC
  CREATE PUBLIC.

  PUBLIC SECTION.
    " Define decimal type for numeric values
    TYPES gty_decimal_type TYPE p LENGTH 16 DECIMALS 14.

    TYPES:
      " Flat structure with proper typing for all config parameters
      BEGIN OF gts_config_flat,
        instance_id             TYPE ib_instance,

        " CHAR Type Configurations
        bom_level               TYPE char100,
        billing_preference      TYPE char100,
        billimmediate           TYPE char100,
        master_agr_id           TYPE char100,
        charge_type             TYPE char100,
        netprice_unit           TYPE char100,
        bill_model              TYPE char100,
        sku                     TYPE char100,
        contract_duration_c     TYPE char100,

        " Credit Strings
        credit_string1          TYPE char100,
        credit_string2          TYPE char100,
        credit_string3          TYPE char100,
        credit_string4          TYPE char100,
        credit_string5          TYPE char100,
        credit_string6          TYPE char100,
        credit_string7          TYPE char100,
        credit_string8          TYPE char100,
        credit_string9          TYPE char100,
        credit_string10         TYPE char100,

        " Credit Codes
        credit_code1            TYPE char100,
        credit_code2            TYPE char100,
        credit_code3            TYPE char100,
        credit_code4            TYPE char100,
        credit_code5            TYPE char100,
        credit_code6            TYPE char100,
        credit_code7            TYPE char100,
        credit_code8            TYPE char100,
        credit_code9            TYPE char100,
        credit_code10           TYPE char100,

        " Credit Names
        credit_name1            TYPE char100,
        credit_name2            TYPE char100,
        credit_name3            TYPE char100,
        credit_name4            TYPE char100,
        credit_name5            TYPE char100,
        credit_name6            TYPE char100,
        credit_name7            TYPE char100,
        credit_name8            TYPE char100,
        credit_name9            TYPE char100,
        credit_name10           TYPE char100,

        " Discount Strings
        discount_string1        TYPE char100,
        discount_string2        TYPE char100,
        discount_string3        TYPE char100,
        discount_string4        TYPE char100,
        discount_string5        TYPE char100,
        discount_string6        TYPE char100,
        discount_string7        TYPE char100,
        discount_string8        TYPE char100,
        discount_string9        TYPE char100,
        discount_string10       TYPE char100,

        " Other CHAR Type Configurations
        net_price_chgflag       TYPE char100,
        usage_type              TYPE char100,
        asset_type              TYPE char100,
        comm_type               TYPE char100,
        comm_resou              TYPE char100,
        comm_valueunit          TYPE char100,
        comm_rate_table         TYPE char100,
        comm_ratetable_ver      TYPE char100,
        comm_pricelist_type     TYPE char100,
        comm_price_type         TYPE char100,
        comm_rating_model       TYPE char100,
        retro_cancel_reasoncode TYPE char100,
        comm_sku                TYPE char100,
        scaled_pricing          TYPE char100,
        intended_use            TYPE char100,
        comm_rate_table_tech    TYPE char100,
        retro_refund_aot        TYPE char100,
        retro_refund_recurring  TYPE char100,
        retro_refund_usage      TYPE char100,
        contract_modify         TYPE char100,
        qty_decrement           TYPE char100,
        shared_id               TYPE char100,
        subref_id               TYPE char100,
        order_id                TYPE char100,
        abm_pricing_band        TYPE char100,

        " DATE Type Configurations (already in SAP format)
        start_date              TYPE dats,
        end_date                TYPE dats,
        bill_date               TYPE dats,
        base_start_date         TYPE dats,
        prev_bill_date          TYPE dats,
        retro_cancel_date       TYPE dats,
        efe_fulfil_date         TYPE dats,
        req_start_date          TYPE dats,

        " NUM Type Configurations (already in SAP format)
        qty                     TYPE gty_decimal_type,
        net_price               TYPE gty_decimal_type,
        contract_duration       TYPE gty_decimal_type,
        overdue_period          TYPE gty_decimal_type,
        pricing_term            TYPE gty_decimal_type,
        comm_value              TYPE gty_decimal_type,
        comm_pricelist_ver      TYPE gty_decimal_type,
      END OF gts_config_flat.

    TYPES: BEGIN OF gts_char_info,
             class_name  TYPE klasse_d,   " Class Name
             class_type  TYPE klassenart, " Class Type
             charac_name TYPE atnam,      " Characteristic Name
             data_type   TYPE atfor,      " Data Type
             description TYPE atbez,      " Description
           END OF gts_char_info.

    TYPES gtt_instance_range TYPE RANGE OF ib_instance.
    TYPES gtt_config_flat    TYPE STANDARD TABLE OF gts_config_flat WITH KEY instance_id.
    TYPES gtt_char_info_tab  TYPE STANDARD TABLE OF gts_char_info WITH EMPTY KEY.

    METHODS get_characteristics
      IMPORTING iv_class_name  TYPE klah-class
                iv_class_type  TYPE klah-klart
      RETURNING VALUE(rt_data) TYPE gtt_char_info_tab.

    METHODS get_flattened_config
      IMPORTING it_item_data          TYPE zcl_utils=>gtt_item_data
      RETURNING VALUE(rt_config_flat) TYPE gtt_config_flat
      RAISING   zcx_utils.

  PROTECTED SECTION.
    METHODS remove_prefix
      IMPORTING iv_name        TYPE atnam
      RETURNING VALUE(rv_name) TYPE atnam.

  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_CONFIG_FLATTENER IMPLEMENTATION.


  METHOD get_characteristics.
    " Fetch Class Characteristics
    SELECT a~class AS class_name,
           a~klart AS class_type,
           c~atnam AS charac_name,
           c~atfor AS data_type,
           t~atbez AS description
      INTO TABLE @rt_data
      FROM klah AS a
             INNER JOIN
               ksml AS b ON a~clint = b~clint
                 INNER JOIN
                   cabn AS c ON b~imerk = c~atinn
                     LEFT JOIN
                       cabnt AS t ON c~atinn = t~atinn AND t~spras = @sy-langu
      WHERE a~class = @iv_class_name
        AND a~klart = @iv_class_type
      ORDER BY c~atnam.
    IF sy-subrc IS NOT INITIAL.
      CLEAR rt_data.
    ENDIF.
  ENDMETHOD.


  METHOD get_flattened_config.
    DATA ls_flat_config TYPE gts_config_flat.
    DATA lt_instances   TYPE SORTED TABLE OF ib_instance WITH UNIQUE KEY table_line.

    " Instantiating Utils Class
    DATA(lo_utils) = NEW zcl_utils( ).

    " Fetch Config Params
    TRY.
        DATA(lt_config) = lo_utils->fetch_config( it_item_data ).
      CATCH zcx_utils INTO DATA(lx_utils).
        RAISE EXCEPTION lx_utils.
    ENDTRY.

    " Extract unique instance IDs
    LOOP AT lt_config ASSIGNING FIELD-SYMBOL(<ls_config>).
      INSERT <ls_config>-InstanceID INTO TABLE lt_instances.
    ENDLOOP.

    " Get all the characteristics
    DATA(lt_characteristics) = get_characteristics( iv_class_name = 'CIS_CC_PARAM'
                                                    iv_class_type = '300' ).

    LOOP AT lt_instances ASSIGNING FIELD-SYMBOL(<ls_instance>).
      ls_flat_config-instance_id = <ls_instance>.

      LOOP AT lt_characteristics ASSIGNING FIELD-SYMBOL(<ls_char>).

        DATA(lv_field_name) = to_lower( remove_prefix( <ls_char>-charac_name ) ).

        ASSIGN COMPONENT lv_field_name OF STRUCTURE ls_flat_config
               TO FIELD-SYMBOL(<lv_config_value>).
        IF <lv_config_value> IS ASSIGNED.
          <lv_config_value> = VALUE #( lt_config[ InstanceID = <ls_instance>
                                                  ConfigName = <ls_char>-charac_name ]-ConfigValue OPTIONAL ).
          UNASSIGN <lv_config_value>.
        ENDIF.
      ENDLOOP.

      APPEND ls_flat_config TO rt_config_flat.
      CLEAR: lv_field_name,
             ls_flat_config.
    ENDLOOP.
  ENDMETHOD.


  METHOD remove_prefix.
    IF iv_name CP 'CIS_CC_*'.
      rv_name = iv_name+7.
    ELSEIF iv_name CP 'CIS_*'.
      rv_name = iv_name+4.
    ELSE.
      rv_name = iv_name.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
