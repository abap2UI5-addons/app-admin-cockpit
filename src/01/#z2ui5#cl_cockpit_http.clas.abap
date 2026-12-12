"! <p class="shorttext synchronized">admin cockpit - HTTP requests</p>
"!
"! One outbound HTTP request to a destination - what the Jira class needs,
"! nothing more. Standard ABAP: CL_HTTP_CLIENT by an SM59 destination, the
"! path as the request URI below the path the destination holds. ABAP
"! Cloud: CL_WEB_HTTP_CLIENT_MANAGER by a communication arrangement, named
"! SCENARIO/SERVICE_ID or SCENARIO/SERVICE_ID/COMM_SYSTEM, or by a
"! destination of the BTP destination service (a name without a slash).
"! Every platform class is named in a literal and called dynamically, so
"! the class activates on every release; z2ui5_cl_cockpit_inst=>check_cloud
"! decides at run time which branch runs. No logon popup, the client is
"! closed on every path, and send( ) never raises: what went wrong is the
"! error of its result.
CLASS /z2ui5/cl_cockpit_http DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_header,
        name  TYPE string,
        value TYPE string,
      END OF ty_s_header.
    TYPES ty_t_header TYPE STANDARD TABLE OF ty_s_header WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_request,
        " GET, POST, ... - sent in upper case
        method      TYPE string,
        " SM59 destination, communication arrangement or BTP destination
        destination TYPE string,
        " the path below the destination, e.g. /rest/api/2/issue
        path        TYPE string,
        body        TYPE string,
        t_header    TYPE ty_t_header,
        " seconds, 0 for the default of the client
        timeout     TYPE i,
      END OF ty_s_request.

    TYPES:
      BEGIN OF ty_s_response,
        status TYPE i,
        body   TYPE string,
        " why no answer came - empty whenever the server answered, with
        " any status
        error  TYPE string,
      END OF ty_s_response.

    "! Send the request and return the answer. Never raises.
    CLASS-METHODS send
      IMPORTING
        is_req        TYPE ty_s_request
      RETURNING
        VALUE(result) TYPE ty_s_response.

    "! Why the request cannot be sent - empty when it can.
    CLASS-METHODS request_error
      IMPORTING
        is_req        TYPE ty_s_request
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS c_std_client TYPE string VALUE `CL_HTTP_CLIENT`.
    CONSTANTS c_std_intf TYPE string VALUE `IF_HTTP_CLIENT`.
    CONSTANTS c_cloud_manager TYPE string VALUE `CL_WEB_HTTP_CLIENT_MANAGER`.
    CONSTANTS c_cloud_intf TYPE string VALUE `IF_WEB_HTTP_CLIENT`.
    CONSTANTS c_cloud_provider TYPE string VALUE `CL_HTTP_DESTINATION_PROVIDER`.
    CONSTANTS c_cloud_service TYPE string VALUE `IF_A4C_CP_SERVICE`.
    " the classic exceptions of CL_HTTP_CLIENT=>CREATE_BY_DESTINATION, in
    " the order of its EXCEPTIONS
    CONSTANTS c_create_errors TYPE string
      VALUE `ARGUMENT_NOT_FOUND DESTINATION_NOT_FOUND DESTINATION_NO_AUTHORITY PLUGIN_NOT_ACTIVE INTERNAL_ERROR`.

    " the shape of IF_WEB_HTTP_RESPONSE=>HTTP_STATUS - the interface is not
    " on every release, and a dynamic RECEIVING needs a compatible target
    TYPES:
      BEGIN OF ty_s_status_cloud,
        code   TYPE i,
        reason TYPE string,
      END OF ty_s_status_cloud.

    "! The name of the classic exception sy-subrc stands for: the n-th of
    "! names (blank-separated) - OTHERS beyond them, empty for 0.
    CLASS-METHODS error_name
      IMPORTING
        subrc         TYPE i
        names         TYPE string
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS send_std
      IMPORTING
        is_req        TYPE ty_s_request
      RETURNING
        VALUE(result) TYPE ty_s_response.

    "! Request and answer on a client of CL_HTTP_CLIENT - the caller closes it.
    CLASS-METHODS exchange_std
      IMPORTING
        io_client     TYPE REF TO object
        is_req        TYPE ty_s_request
      RETURNING
        VALUE(result) TYPE ty_s_response.

    CLASS-METHODS send_cloud
      IMPORTING
        is_req        TYPE ty_s_request
      RETURNING
        VALUE(result) TYPE ty_s_response.

    "! The destination object of ABAP Cloud - unbound when the release has
    "! no BTP destination service.
    CLASS-METHODS destination_cloud
      IMPORTING
        destination   TYPE string
      RETURNING
        VALUE(result) TYPE REF TO object.

    "! Request and answer on a client of CL_WEB_HTTP_CLIENT_MANAGER - the
    "! caller closes it.
    CLASS-METHODS exchange_cloud
      IMPORTING
        io_client     TYPE REF TO object
        is_req        TYPE ty_s_request
      RETURNING
        VALUE(result) TYPE ty_s_response.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_http IMPLEMENTATION.

  METHOD send.
        DATA lx TYPE REF TO cx_root.

    result-error = request_error( is_req ).
    IF result-error IS NOT INITIAL.
      RETURN.
    ENDIF.
    TRY.
        IF /z2ui5/cl_cockpit_inst=>check_cloud( ) = abap_true.
          result = send_cloud( is_req ).
        ELSE.
          result = send_std( is_req ).
        ENDIF.
      CATCH cx_root INTO lx.
        result-error = lx->get_text( ).
    ENDTRY.
    " a status of 0 is no answer - never hand it over without a reason
    IF result-status = 0 AND result-error IS INITIAL.
      result-error = `No answer`.
    ENDIF.

  ENDMETHOD.

  METHOD request_error.

    IF is_req-destination IS INITIAL.
      result = `No destination`.
    ELSEIF is_req-method IS INITIAL.
      result = `No HTTP method`.
    ENDIF.

  ENDMETHOD.

  METHOD error_name.

    DATA lt_name TYPE string_table.

    " copied first - a caller passing sy-subrc itself would see SPLIT
    " change it
    DATA lv_index LIKE subrc.
    lv_index = subrc.
    IF lv_index = 0.
      RETURN.
    ENDIF.
    SPLIT names AT ` ` INTO TABLE lt_name.
    READ TABLE lt_name INDEX lv_index INTO result.
    IF sy-subrc <> 0.
      result = `OTHERS`.
    ENDIF.

  ENDMETHOD.

  METHOD send_std.

    DATA lr_client TYPE REF TO data.
    DATA lo_client TYPE REF TO object.
    DATA lv_destination TYPE c LENGTH 32.
    FIELD-SYMBOLS <lo_client> TYPE any.
    FIELD-SYMBOLS <lv_popup> TYPE any.
        DATA lx TYPE REF TO cx_root.

    " CREATE_BY_DESTINATION exports a REF TO IF_HTTP_CLIENT, and a dynamic
    " call wants an actual parameter of exactly that type
    CREATE DATA lr_client TYPE REF TO (c_std_intf).
    ASSIGN lr_client->* TO <lo_client>.
    IF <lo_client> IS NOT ASSIGNED.
      result-error = |{ c_std_intf } not found|.
      RETURN.
    ENDIF.
    lv_destination = is_req-destination.
    CALL METHOD (c_std_client)=>create_by_destination
      EXPORTING
        destination              = lv_destination
      IMPORTING
        client                   = <lo_client>
      EXCEPTIONS
        argument_not_found       = 1
        destination_not_found    = 2
        destination_no_authority = 3
        plugin_not_active        = 4
        internal_error           = 5
        OTHERS                   = 6.
    IF sy-subrc <> 0.
      result-error = |{ error_name( subrc = sy-subrc
                                    names = c_create_errors ) } ({ is_req-destination })|.
      RETURN.
    ENDIF.
    lo_client = <lo_client>.

    TRY.
        " No logon popup: the request runs without a dialog, and with the
        " popup on, a 401 came back as a communication error instead of the
        " 401 and its body. 0 is IF_HTTP_CLIENT=>CO_DISABLED
        ASSIGN lo_client->(`PROPERTYTYPE_LOGON_POPUP`) TO <lv_popup>.
        IF <lv_popup> IS NOT ASSIGNED.
          ASSIGN lo_client->(`IF_HTTP_CLIENT~PROPERTYTYPE_LOGON_POPUP`) TO <lv_popup>.
        ENDIF.
        IF <lv_popup> IS ASSIGNED.
          <lv_popup> = 0.
        ENDIF.
        result = exchange_std( io_client = lo_client
                               is_req    = is_req ).
      CATCH cx_root INTO lx.
        result-error = lx->get_text( ).
    ENDTRY.

    " on every path - an open client keeps its connection for the lifetime
    " of the work process
    TRY.
        CALL METHOD lo_client->(`CLOSE`)
          EXCEPTIONS
            OTHERS = 1.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

  METHOD exchange_std.

    DATA lo_request TYPE REF TO object.
    DATA lo_response TYPE REF TO object.
    DATA lv_message TYPE string.
    FIELD-SYMBOLS <lo_any> TYPE any.
    DATA ls_header LIKE LINE OF is_req-t_header.
    DATA lv_method TYPE string.

    ASSIGN io_client->(`REQUEST`) TO <lo_any>.
    IF <lo_any> IS NOT ASSIGNED.
      result-error = `The HTTP client has no request`.
      RETURN.
    ENDIF.
    lo_request = <lo_any>.

    " below the destination: the request URI, appended to the path the
    " SM59 destination holds
    IF is_req-path IS NOT INITIAL.
      CALL METHOD lo_request->(`SET_HEADER_FIELD`)
        EXPORTING
          name  = `~request_uri`
          value = is_req-path.
    ENDIF.
    LOOP AT is_req-t_header INTO ls_header.
      CALL METHOD lo_request->(`SET_HEADER_FIELD`)
        EXPORTING
          name  = ls_header-name
          value = ls_header-value.
    ENDLOOP.
    lv_method = to_upper( is_req-method ).
    CALL METHOD lo_request->(`SET_METHOD`)
      EXPORTING
        method = lv_method.
    CALL METHOD lo_request->(`SET_CDATA`)
      EXPORTING
        data = is_req-body.

    IF is_req-timeout > 0.
      CALL METHOD io_client->(`SEND`)
        EXPORTING
          timeout                    = is_req-timeout
        EXCEPTIONS
          http_communication_failure = 1
          http_invalid_state         = 2
          http_processing_failed     = 3
          http_invalid_timeout       = 4
          OTHERS                     = 5.
    ELSE.
      CALL METHOD io_client->(`SEND`)
        EXCEPTIONS
          http_communication_failure = 1
          http_invalid_state         = 2
          http_processing_failed     = 3
          http_invalid_timeout       = 4
          OTHERS                     = 5.
    ENDIF.
    IF sy-subrc = 0.
      CALL METHOD io_client->(`RECEIVE`)
        EXCEPTIONS
          http_communication_failure = 1
          http_invalid_state         = 2
          http_processing_failed     = 3
          OTHERS                     = 4.
    ENDIF.
    IF sy-subrc <> 0.
      CALL METHOD io_client->(`GET_LAST_ERROR`)
        IMPORTING
          message = lv_message.
      result-error = |HTTP communication error - { lv_message }|.
      RETURN.
    ENDIF.

    UNASSIGN <lo_any>.
    ASSIGN io_client->(`RESPONSE`) TO <lo_any>.
    IF <lo_any> IS NOT ASSIGNED.
      result-error = `The HTTP client has no response`.
      RETURN.
    ENDIF.
    lo_response = <lo_any>.
    CALL METHOD lo_response->(`GET_STATUS`)
      IMPORTING
        code = result-status.
    " decoded by the charset of the answer - Jira names UTF-8
    CALL METHOD lo_response->(`GET_CDATA`)
      RECEIVING
        data = result-body.

  ENDMETHOD.

  METHOD send_cloud.

    DATA lo_client TYPE REF TO object.
        DATA lo_destination TYPE REF TO object.
        DATA lx TYPE REF TO cx_root.

    TRY.
        lo_destination = destination_cloud( is_req-destination ).
        IF lo_destination IS NOT BOUND.
          result-error = |No BTP destination service on this release - name the communication | &&
                         |arrangement as SCENARIO/SERVICE_ID ({ is_req-destination })|.
        ELSE.
          CALL METHOD (c_cloud_manager)=>create_by_http_destination
            EXPORTING
              i_destination = lo_destination
            RECEIVING
              r_client      = lo_client.
          result = exchange_cloud( io_client = lo_client
                                   is_req    = is_req ).
        ENDIF.
      CATCH cx_root INTO lx.
        result-error = lx->get_text( ).
    ENDTRY.

    IF lo_client IS BOUND.
      TRY.
          CALL METHOD lo_client->(`IF_WEB_HTTP_CLIENT~CLOSE`).
        CATCH cx_root ##NO_HANDLER.
      ENDTRY.
    ENDIF.

  ENDMETHOD.

  METHOD destination_cloud.

    DATA lv_scenario TYPE c LENGTH 30.
    DATA lv_service_id TYPE c LENGTH 40.
    DATA lv_system_id TYPE c LENGTH 60.
    FIELD-SYMBOLS <lv_authn> TYPE any.

    IF destination CS `/`.
      " a communication arrangement: SCENARIO/SERVICE_ID[/COMM_SYSTEM]
      SPLIT destination AT `/` INTO lv_scenario lv_service_id lv_system_id.
      CALL METHOD (c_cloud_provider)=>create_by_comm_arrangement
        EXPORTING
          comm_scenario      = lv_scenario
          service_id         = lv_service_id
          comm_system_id     = lv_system_id
        RECEIVING
          r_http_destination = result.
      RETURN.
    ENDIF.

    " a destination of the BTP destination service, used as the system - the
    " credentials belong to the system, not to the user in front of the screen
    ASSIGN (c_cloud_service)=>(`SERVICE_SPECIFIC`) TO <lv_authn>.
    IF <lv_authn> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    CALL METHOD (c_cloud_provider)=>create_by_cloud_destination
      EXPORTING
        i_name             = destination
        i_authn_mode       = <lv_authn>
      RECEIVING
        r_http_destination = result.

  ENDMETHOD.

  METHOD exchange_cloud.

    DATA lo_request TYPE REF TO object.
    DATA lo_response TYPE REF TO object.
    DATA ls_status TYPE ty_s_status_cloud.
    FIELD-SYMBOLS <lv_method> TYPE any.

    " the method is the constant IF_WEB_HTTP_CLIENT=>POST (GET, ...) - its
    " type cannot be named on a release without the interface
    DATA lv_method TYPE string.
    DATA ls_header LIKE LINE OF is_req-t_header.
        DATA lx TYPE REF TO cx_root.
    lv_method = to_upper( is_req-method ).
    ASSIGN (c_cloud_intf)=>(lv_method) TO <lv_method>.
    IF <lv_method> IS NOT ASSIGNED.
      result-error = |{ is_req-method } is no HTTP method of { c_cloud_intf }|.
      RETURN.
    ENDIF.

    " every call names its interface - the objects are REF TO object, and a
    " bare name resolves only where the class declares an alias
    CALL METHOD io_client->(`IF_WEB_HTTP_CLIENT~GET_HTTP_REQUEST`)
      RECEIVING
        r_http_request = lo_request.
    IF is_req-path IS NOT INITIAL.
      CALL METHOD lo_request->(`IF_WEB_HTTP_REQUEST~SET_URI_PATH`)
        EXPORTING
          i_uri_path = is_req-path.
    ENDIF.
    LOOP AT is_req-t_header INTO ls_header.
      CALL METHOD lo_request->(`IF_WEB_HTTP_REQUEST~SET_HEADER_FIELD`)
        EXPORTING
          i_name  = ls_header-name
          i_value = ls_header-value.
    ENDLOOP.
    CALL METHOD lo_request->(`IF_WEB_HTTP_REQUEST~SET_TEXT`)
      EXPORTING
        i_text = is_req-body.

    TRY.
        IF is_req-timeout > 0.
          CALL METHOD io_client->(`IF_WEB_HTTP_CLIENT~EXECUTE`)
            EXPORTING
              i_method   = <lv_method>
              i_timeout  = is_req-timeout
            RECEIVING
              r_response = lo_response.
        ELSE.
          CALL METHOD io_client->(`IF_WEB_HTTP_CLIENT~EXECUTE`)
            EXPORTING
              i_method   = <lv_method>
            RECEIVING
              r_response = lo_response.
        ENDIF.
      CATCH cx_root INTO lx.
        result-error = |HTTP communication error - { lx->get_text( ) }|.
        RETURN.
    ENDTRY.

    CALL METHOD lo_response->(`IF_WEB_HTTP_RESPONSE~GET_STATUS`)
      RECEIVING
        r_value = ls_status.
    result-status = ls_status-code.
    CALL METHOD lo_response->(`IF_WEB_HTTP_RESPONSE~GET_TEXT`)
      RECEIVING
        r_value = result-body.

  ENDMETHOD.

ENDCLASS.
