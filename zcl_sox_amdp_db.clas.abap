CLASS zcl_sox_amdp_db DEFINITION
  PUBLIC FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES zif_sox_amdp_db.
ENDCLASS.



CLASS zcl_sox_amdp_db IMPLEMENTATION.


  METHOD zif_sox_amdp_db~get_bid_data BY DATABASE PROCEDURE
      FOR HDB
      LANGUAGE SQLSCRIPT
      OPTIONS READ-ONLY
      USING but000
            but0id.

    -- Convert input dates to utc timestamps
    declare lv_from nvarchar(14);
    declare lv_to   nvarchar(14);
    declare lv_from_timestamp timestamp;
    declare lv_to_timestamp   timestamp;

    lv_from := to_varchar(:iv_from_date, 'YYYYMMDD') || '000000';
    lv_to   := to_varchar(:iv_to_date, 'YYYYMMDD') || '235959';

    lv_from_timestamp := to_timestamp(:lv_from, 'YYYYMMDDHH24MISS');
    lv_to_timestamp   := to_timestamp(:lv_to, 'YYYYMMDDHH24MISS');

    et_data =
        WITH filter_data AS (
            SELECT
                t1.partner,
                t1.chdat AS last_changed_date,
                t1.chtim AS last_changed_time,
                t2.idnumber AS cisco_bid,
                to_timestamp( t1.chdat || t1.chtim, 'YYYYMMDDHH24MISS' ) AS timestamp_pst
            FROM
                but000 t1
            INNER JOIN
                but0id t2
            ON
                t1.partner = t2.partner
            WHERE
                t2.type = 'BPSUI'
            AND t1.chdat != '00000000'
            AND t1.chtim != '000000'
        )
    SELECT DISTINCT
        partner,
        cisco_bid,
        last_changed_date,
        last_changed_time
    FROM
        filter_data
    WHERE
        timestamp_pst BETWEEN :lv_from_timestamp AND :lv_to_timestamp;

  ENDMETHOD.


  METHOD zif_sox_amdp_db~get_item_data
      BY DATABASE PROCEDURE
      FOR HDB
      LANGUAGE SQLSCRIPT
      OPTIONS READ-ONLY
      USING mara
            ausp
            cabn.

    -- Convert input dates to utc timestamps
    declare lv_from nvarchar(14);
    declare lv_to   nvarchar(14);
    declare lv_from_timestamp timestamp;
    declare lv_to_timestamp   timestamp;

    lv_from := to_varchar(:iv_from_date, 'YYYYMMDD') || '000000';
    lv_to   := to_varchar(:iv_to_date, 'YYYYMMDD') || '235959';

    lv_from_timestamp := to_timestamp(:lv_from, 'YYYYMMDDHH24MISS');
    lv_to_timestamp   := to_timestamp(:lv_to, 'YYYYMMDDHH24MISS');

    et_data =
        WITH charac_data AS (
            SELECT
                t1.objek,
                t2.atnam,
                t1.atwrt,
                t1.atflv
            FROM
                ausp AS t1
            INNER JOIN cabn AS t2
              ON t2.atinn = t1.atinn
             AND t2.adzhl = '0000'
            WHERE
                t1.mafid = 'O'
            AND t1.klart = '001'
            AND t1.adzhl = '0000'
            AND t2.atnam IN (
                'CIS_CC_CHARGE_TYPE',
                'CIS_ITEM_CATEGORY',
                'CIS_DEC_EXP_VALUE',
                'CIS_OFFERTYPE',
                'CIS_CC_SCALED_PRICING',
                'CIS_CC_ASSET_TYPE',
                'CIS_CC_COMM_RESOU',
                'CIS_CC_USAGE_TYPE',
                'CIS_CC_COMM_RATE_TABLE'
            )
        ),

        charac_data_pivot AS (
            SELECT
                objek,
                MAX(CASE WHEN atnam = 'CIS_CC_CHARGE_TYPE' THEN atwrt end) AS charge_type,
                MAX(CASE WHEN atnam = 'CIS_ITEM_CATEGORY' THEN atwrt end) AS item_type,
                MAX(CASE WHEN atnam = 'CIS_DEC_EXP_VALUE' THEN atflv end) AS dec_exp_value,
                MAX(CASE WHEN atnam = 'CIS_OFFERTYPE' THEN atwrt end) AS offer_type,
                MAX(CASE WHEN atnam = 'CIS_CC_SCALED_PRICING' THEN atwrt end) AS pricing_type,
                MAX(CASE WHEN atnam = 'CIS_CC_ASSET_TYPE' THEN atwrt end) AS asset_type,
                MAX(CASE WHEN atnam = 'CIS_CC_COMM_RESOU' THEN atwrt end) AS commitment_resource,
                MAX(CASE WHEN atnam = 'CIS_CC_USAGE_TYPE' THEN atwrt end) AS usage_type,
                MAX(CASE WHEN atnam = 'CIS_CC_COMM_RATE_TABLE' THEN atwrt end) AS rate_table
            FROM charac_data
            GROUP BY objek
        ),

        final_dataset AS (
            SELECT
                m.matnr AS sku_name,
                charac.charge_type,
                charac.item_type,
                to_decimal(charac.dec_exp_value, 10, 2) AS decimal_expansion_value,
                charac.offer_type,
                charac.pricing_type,
                charac.asset_type,
                charac.commitment_resource,
                charac.usage_type,
                charac.rate_table,
                m.laeda AS last_changed_date,
                m.last_changed_time,
                to_timestamp( m.laeda || m.last_changed_time, 'YYYYMMDDHH24MISS' ) AS timestamp_pst
            FROM mara AS m
            LEFT OUTER JOIN charac_data_pivot AS charac
              ON charac.objek = m.matnr
            WHERE
                m.laeda != '00000000'
            AND m.last_changed_time != '000000'
            AND (NOT EXISTS (SELECT 1 FROM :it_sku_name) OR m.matnr IN (SELECT sku_name FROM :it_sku_name))
        )

        SELECT DISTINCT
            sku_name,
            charge_type,
            item_type,
            decimal_expansion_value,
            offer_type,
            pricing_type,
            asset_type,
            commitment_resource,
            usage_type,
            rate_table,
            last_changed_date,
            last_changed_time
        FROM final_dataset
        WHERE
            last_changed_date != '00000000'
        AND last_changed_time != '000000'
        AND timestamp_pst BETWEEN :lv_from_timestamp AND :lv_to_timestamp;

  ENDMETHOD.


  METHOD zif_sox_amdp_db~get_order_act_reqs_data BY DATABASE PROCEDURE
    FOR HDB
    LANGUAGE SQLSCRIPT
    OPTIONS READ-ONLY
    USING zdt_som_itemcust
          zcds_c_config_data
          crms4d_serv_i
          zdt_som_priceadj
          zdt_reproc_targ.

    et_data =
      WITH config AS (
        SELECT
            instanceid,
            MAX(CASE WHEN configname = 'CIS_CC_BILL_MODEL' THEN configvalue end)
               AS cis_cc_bill_model,
            MAX(CASE WHEN configname = 'CIS_CC_CONTRACT_DURATION' THEN configvalue end)
               AS cis_cc_contract_duration,
            MAX(CASE WHEN configname = 'CIS_BILLING_PREFERENCE' THEN configvalue end)
               AS cis_cc_billing_preference,
            MAX(CASE WHEN configname = 'CIS_CC_CHARGE_TYPE' THEN configvalue end)
               AS cis_cc_charge_type
          FROM zcds_c_config_data
         WHERE configname IN ('CIS_CC_BILL_MODEL',
                              'CIS_CC_CONTRACT_DURATION',
                              'CIS_BILLING_PREFERENCE',
                              'CIS_CC_CHARGE_TYPE')
          GROUP BY instanceid
       ),
        priceadj AS (
            SELECT
                refobjkey,
                linerefnumber,
                SUM(
                    CASE
                        WHEN trim(monthlysubscriptioncredit) = '' THEN 0
                        ELSE to_decimal(trim(monthlysubscriptioncredit), 15, 2)
                    END
                ) AS monthly_subscription_credit
            FROM
                zdt_som_priceadj
            WHERE
                objtype_h = 'BUS2000266'
            AND CAST(groupname AS nvarchar(255)) = 'Credit'
            GROUP BY
                refobjkey,
                linerefnumber
        )
        SELECT DISTINCT
            t1.zz1_external_reference_sri AS sales_order_no,
            t1.zz1_subscriptionrefid_sri AS subscription_ref_id,
            t1.zz1_subscrid_sri AS subscription_id,
            t1.product_id as item_id,
            t2.roundedunitnetprice as unit_net_price,
            config.cis_cc_contract_duration as initial_term,
            t1.zz1_renewal_term_sri AS renewal_term,
            config.cis_cc_bill_model as billing_model,
            config.cis_cc_billing_preference as billing_preference,
            config.cis_cc_charge_type as charge_type,
            t1.order_qty AS quantity,
            priceadj.monthly_subscription_credit,
            t1.zz1_extitemref_sri AS line_ref_number,
            reproc_targ.sub_date
               AS activation_date,
            reproc_targ.sub_time
               AS activation_time
           FROM
            crms4d_serv_i AS t1
           INNER JOIN zdt_som_itemcust AS t2
             ON t2.refobjkey = t1.object_id
            AND t1.number_int = t2.number_int
            AND t2.linenumber = t1.zz1_item_num_sri
           INNER JOIN ZDT_REPROC_TARG as reproc_targ
             ON reproc_targ.subscription_ref = t1.zz1_subscriptionrefid_sri
            AND reproc_targ.order_number     = t1.zz1_external_reference_sri
           LEFT JOIN config
             ON t1.int_obj_no = config.instanceid
           LEFT JOIN priceadj
             ON priceadj.refobjkey = t1.object_id
            AND priceadj.linerefnumber = t1.zz1_extitemref_sri
         WHERE t1.stat_cont_ts = 'Y'
           AND reproc_targ.sub_date BETWEEN :iv_from_date AND :iv_to_date
         ORDER BY activation_date, activation_time;
  ENDMETHOD.


  METHOD zif_sox_amdp_db~get_order_act_resp_data BY DATABASE PROCEDURE
    FOR HDB
    LANGUAGE SQLSCRIPT
    OPTIONS READ-ONLY
    USING zdt_reproc_targ
          crms4d_serv_i.

    -- retrieve data and convert timestamps
    et_data =
      SELECT DISTINCT
        t1.subscription_ref as subscription_ref_id,
        t1.order_number,
        t1.i014 AS status,
        to_dats(utctolocal(
          to_timestamp(t2.changed_at_i, 'YYYYMMDDHH24MISS'), 'PST'))
           AS end_completion_date,
        to_varchar(utctolocal(
          to_timestamp(t2.changed_at_i, 'YYYYMMDDHH24MISS'), 'PST'), 'HH24MISS')
           AS end_completion_time
      FROM
        zdt_reproc_targ AS t1
      INNER JOIN
        crms4d_serv_i AS t2
        ON t2.zz1_subscriptionrefid_sri = t1.subscription_ref
       AND t2.zz1_external_reference_sri = t1.order_number
       AND t2.objtype_h = 'BUS2000266'
      WHERE
           t1.sub_date BETWEEN :iv_from_date AND :iv_to_date
       AND t1.i014 = 'Y'
      ORDER BY end_completion_date, end_completion_time;

  ENDMETHOD.
ENDCLASS.
