class ZCL_DNT_MANAGER definition
  public
  final
  create private .

public section.

  types:
    " DNT information structure
    BEGIN OF gts_dnt_info,
             refobjkey      TYPE crmt_object_id_db,
             objtype_h      TYPE crmt_subobject_category_db,
             sub_ref_id     TYPE zz1_subscriptionrefid,
             dnt            TYPE zde_dnt,
             ea_proposal_id TYPE zde_ea_proposalid,
             linked_subs_ref_id TYPE zde_linked_subrefid,"Insert by RRAMAVAT on 11/24/2025 US O2CSM-27152 TR D2AK904257 DNT Linked Subref Update
           END OF gts_dnt_info .

    " Get singleton instance
  class-methods GET_INSTANCE
    returning
      value(RO_INSTANCE) type ref to ZCL_DNT_MANAGER .
    " Check if DNT is active for a subscription
  methods IS_DNT_ACTIVE
    importing
      !IV_SUBSCRIPTION_REF_ID type ZZ1_SUBSCRIPTIONREFID
    returning
      value(RV_IS_ACTIVE) type ABAP_BOOL .
    " Get DNT information for a subscription
  methods GET_DNT_INFO
    importing
      !IV_SUBSCRIPTION_REF_ID type ZZ1_SUBSCRIPTIONREFID
    returning
      value(RS_DNT_INFO) type GTS_DNT_INFO .
    " Update DNT information for a subscription
  methods UPDATE_DNT_INFO
    importing
      !IV_SUBSCRIPTION_REF_ID type ZZ1_SUBSCRIPTIONREFID
    returning
      value(RV_UPDATED) type ABAP_BOOL .
protected section.
private section.

  class-data GO_INSTANCE type ref to ZCL_DNT_MANAGER .
    " Cache variables
  data GS_CACHED_DNT_INFO type GTS_DNT_INFO .

  methods CONSTRUCTOR .
  methods FETCH_DNT_DATA
    importing
      !IV_SUBSCRIPTION_REF_ID type ZZ1_SUBSCRIPTIONREFID
    returning
      value(RS_DNT_INFO) type GTS_DNT_INFO .
ENDCLASS.



CLASS ZCL_DNT_MANAGER IMPLEMENTATION.


  METHOD constructor.
****************************************************************************
* Program Name    : ZCL_DNT_MANAGER~CONSTRUCTOR                            *
* Object ID       : I001A                                                  *
* Title           : DNT Manager                                            *
* Developer       : Vaibhav Goel                                           *
* Creation Date   : 07/28/2025                                             *
* Description     : Constructor for DNT Manager Singleton Class            *
****************************************************************************
* Modification History (Latest on top)                                     *
*  User ID    Date        TR           Change Request/Defect No            *
*  VAIBHAGO   07/28/2025  SHAK900656   O2CSM-24132                         *
****************************************************************************

    " Initialize cache
    CLEAR gs_cached_dnt_info.

  ENDMETHOD.


  METHOD fetch_dnt_data.
************************************************************************
* Modification History (Latest on top)                                 *
*  User ID    Date        TR           Change Request/Defect No        *
*             MM/DD/YYYY                                               *
************************************************************************
*  RRAMAVAT   11/24/2025 D2AK904257   O2CSM-27152 DNT Linked Subref Upd*                                                               *
************************************************************************
    " Check cache first
    IF     gs_cached_dnt_info            IS NOT INITIAL
       AND gs_cached_dnt_info-sub_ref_id  = iv_subscription_ref_id.
      rs_dnt_info = gs_cached_dnt_info.
      RETURN.
    ENDIF.

    " Fetch from database
    SELECT refobjkey,
           objtype_h,
           sub_ref_id,
           dnt,
           ea_proposal_id,
           linked_subs_ref_id  "Insert by RRAMAVAT on 11/24/2025 US O2CSM-27152 TR D2AK904257 DNT Linked Subref Update
      FROM zdt_som_headcust
      WHERE objtype_h   = @zif_constants=>gc_serv-subs_contract
        AND sub_ref_id  = @iv_subscription_ref_id
        AND dnt        IS NOT INITIAL
      ORDER BY lastupdateddate DESCENDING
      INTO @rs_dnt_info
      UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc = 0.
      " Cache the result
      gs_cached_dnt_info = rs_dnt_info.
    ENDIF.
  ENDMETHOD.


  METHOD get_dnt_info.
    rs_dnt_info = fetch_dnt_data( iv_subscription_ref_id ).
  ENDMETHOD.


  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
    ENDIF.
    ro_instance = go_instance.
  ENDMETHOD.


  METHOD is_dnt_active.
    DATA ls_dnt_info TYPE gts_dnt_info.

    ls_dnt_info = fetch_dnt_data( iv_subscription_ref_id ).
    rv_is_active = COND #( WHEN ls_dnt_info-dnt IS NOT INITIAL
                           THEN abap_true
                           ELSE abap_false ).
  ENDMETHOD.


  METHOD update_dnt_info.
************************************************************************
* Modification History (Latest on top)                                 *
*  User ID    Date        TR           Change Request/Defect No        *
*             MM/DD/YYYY                                               *
************************************************************************
*  RRAMAVAT   11/24/2025 D2AK904257   O2CSM-27152 DNT Linked Subref Upd*                                                               *
************************************************************************
    " Check if cached data is available
    IF gs_cached_dnt_info IS INITIAL.
      rv_updated = abap_false.
      RETURN.
    ENDIF.

    " Update all entries with the subscription reference ID
    UPDATE zdt_som_headcust
      SET dnt = @gs_cached_dnt_info-dnt,
          ea_proposal_id = @gs_cached_dnt_info-ea_proposal_id,
          linked_subs_ref_id = @gs_cached_dnt_info-linked_subs_ref_id "Insert by RRAMAVAT on 11/24/2025 US O2CSM-27152 TR D2AK904257 DNT Linked Subref Update
      WHERE sub_ref_id = @iv_subscription_ref_id.

    IF sy-subrc = 0.
      rv_updated = abap_true.
      MESSAGE 'DNT Flag was updated successfully'(001) TYPE 'S'.
    ELSE.
      rv_updated = abap_false.
      MESSAGE 'DNT Flag updation failed'(002) TYPE 'I'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
