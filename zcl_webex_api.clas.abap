CLASS zcl_webex_api DEFINITION
  PUBLIC
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES:
      zif_webex_api.

  PROTECTED SECTION.
    METHODS:
      split_message_string
        IMPORTING
          VALUE(iv_msg) TYPE string
        EXPORTING
          ev_part1      TYPE char50
          ev_part2      TYPE char50
          ev_part3      TYPE char50
          ev_part4      TYPE char50.

  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_WEBEX_API IMPLEMENTATION.


  METHOD zif_webex_api~send_message.

    DATA: ls_error_response TYPE zif_webex_api=>ts_error_response.

    DATA: lo_http_client TYPE REF TO if_http_client .

*- Create Message URL
    DATA(lv_url) = |https://webexapis.com/v1/messages|.

*- Create the HTTP client
    cl_http_client=>create_by_url(
      EXPORTING
        url                = lv_url
      IMPORTING
        client             = lo_http_client
      EXCEPTIONS
        argument_not_found = 1
        plugin_not_active  = 2
        internal_error     = 3
        OTHERS             = 4 ).
    IF sy-subrc IS NOT INITIAL.
      RAISE EXCEPTION TYPE zcx_dyn_msg_exception
        MESSAGE e080(zmc_log) WITH sy-subrc.
    ENDIF.

    lo_http_client->propertytype_logon_popup = if_http_client=>co_disabled.

    lo_http_client->request->set_method( 'POST' ).

    IF iv_token IS INITIAL.
*-   Get the Default Webex Bot Token
      SELECT SINGLE low
       FROM tvarvc
       INTO @DATA(lv_token)
      WHERE name = 'Z_WEBEX_BOT_TOKEN'
        AND type = 'P'.
      IF NOT sy-subrc IS INITIAL.
        RAISE EXCEPTION TYPE zcx_dyn_msg_exception
          MESSAGE e084(zmc_log) WITH sy-subrc.
      ENDIF.
    ELSE.
      lv_token = iv_token.
    ENDIF.

*- Setting Authorization Token in Header
    lo_http_client->request->set_header_field(
      name  = 'Authorization'
      value = |Bearer { lv_token }| ).

    lo_http_client->request->set_header_fields(
      fields = VALUE #(
                 ( name = 'Content-Type' value = 'application/json' )
                 ( name = 'Accept'       value = '*/*' ) ) ).

*- Serialize into JSON Body
    DATA(lv_json_request) = /ui2/cl_json=>serialize(
      data        = is_request
      compress    = abap_true
      pretty_name = /ui2/cl_json=>pretty_mode-camel_case ).

*- Set Post Request Body
    lo_http_client->request->set_cdata(
      EXPORTING
        data = lv_json_request ).

*- Send the HTTP Request
    lo_http_client->send(
      EXPORTING
        timeout                    = 60
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2 ).
    IF sy-subrc IS NOT INITIAL.
      RAISE EXCEPTION TYPE zcx_dyn_msg_exception
        MESSAGE e081(zmc_log) WITH sy-subrc.
    ENDIF.

*- Fetch the Response
    lo_http_client->receive(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        http_processing_failed     = 3 ).
    IF sy-subrc IS NOT INITIAL.
      RAISE EXCEPTION TYPE zcx_dyn_msg_exception
        MESSAGE e082(zmc_log) WITH sy-subrc.
    ENDIF.

*- Get the HTTP return code
    lo_http_client->response->get_status(
      IMPORTING
        code   = DATA(lv_code)
        reason = DATA(lv_reason) ).

*- Response JSON Payload
    DATA(lv_json_response) = lo_http_client->response->get_cdata( ).

*- Close Connection
    lo_http_client->close( ).

*- Raise Exception in case of Error
    IF lv_code < 299.
*-   Parsing Success Response
      /ui2/cl_json=>deserialize(
        EXPORTING
          json         = lv_json_response
          pretty_name  = /ui2/cl_json=>pretty_mode-camel_case
          assoc_arrays = abap_true
        CHANGING
          data         = es_response ).

    ELSE.

*-   Parsing Error Response
      /ui2/cl_json=>deserialize(
        EXPORTING
          json         = lv_json_response
          pretty_name  = /ui2/cl_json=>pretty_mode-camel_case
          assoc_arrays = abap_true
        CHANGING
          data         = ls_error_response ).

*-   Split Message
      split_message_string(
        EXPORTING
          iv_msg   = ls_error_response-message
        IMPORTING
          ev_part1 = DATA(lv_msgv1)
          ev_part2 = DATA(lv_msgv2)
          ev_part3 = DATA(lv_msgv3)
          ev_part4 = DATA(lv_msgv4) ).

      RAISE EXCEPTION TYPE zcx_dyn_msg_exception
        MESSAGE e083(zmc_log)
         WITH lv_msgv1 lv_msgv2
              lv_msgv3 lv_msgv4.
    ENDIF.

  ENDMETHOD.


  METHOD split_message_string.

    DATA: lv_input      TYPE string,
          lv_offset     TYPE i VALUE 0,
          lv_length     TYPE i,
          lv_chunk_size TYPE i VALUE 50.

*- Testing

    lv_input = iv_msg.
    lv_length = strlen( lv_input ).

*- Extract the first chunk of up to 50 characters
    DATA(lv_min_size) = nmin( val1 = lv_chunk_size val2 = lv_length ).
    ev_part1 = lv_input+lv_offset(lv_min_size).
    lv_offset = lv_offset + lv_chunk_size.

*- Extract the second chunk if remaining characters > 0
    IF lv_length > lv_offset.
      lv_min_size = nmin( val1 = lv_chunk_size val2 = ( lv_length - lv_offset ) ).
      ev_part2 = lv_input+lv_offset(lv_min_size).
      lv_offset = lv_offset + lv_chunk_size.
    ENDIF.

*- Extract the third chunk if remaining characters > 0
    IF lv_length > lv_offset.
      lv_min_size = nmin( val1 = lv_chunk_size val2 = ( lv_length - lv_offset ) ).
      ev_part3 = lv_input+lv_offset(lv_min_size).
      lv_offset = lv_offset + lv_chunk_size.
    ENDIF.

*- Extract the forth chunk if remaining characters > 0
    IF lv_length > lv_offset.
      lv_min_size = nmin( val1 = lv_chunk_size val2 = ( lv_length - lv_offset ) ).
      ev_part4 = lv_input+lv_offset(lv_min_size).
      lv_offset = lv_offset + lv_chunk_size.
    ENDIF.

  ENDMETHOD.
ENDCLASS.
