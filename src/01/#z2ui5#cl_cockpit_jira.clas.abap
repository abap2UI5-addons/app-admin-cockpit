"! <p class="shorttext synchronized">admin cockpit - Jira issues</p>
"!
"! The cockpit's own ticket class: a Jira issue by the REST API v2
"! (POST /rest/api/2/issue), the same for Jira Cloud and Jira Data Center.
"! The connection is the destination the Settings tab names - SM59 on
"! Standard ABAP, a communication arrangement on ABAP Cloud - with the
"! user and the API token (Cloud) or personal access token (Data Center)
"! kept there, never in the cockpit. abap2UI5's HTTP client sends it
"! (z2ui5_cl_ui5_util_http, by name). A class of your own implementing
"! z2ui5_if_cockpit_ticket replaces this one.
CLASS /z2ui5/cl_cockpit_jira DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES /z2ui5/if_cockpit_ticket.

    CONSTANTS c_path TYPE string VALUE `/rest/api/2/issue`.

    "! The class that creates the tickets: the customer class, else this
    "! one - empty when neither is set up.
    CLASS-METHODS get_class
      RETURNING
        VALUE(result) TYPE string.

    "! Create the ticket of a problem with the class get_class( ) names.
    CLASS-METHODS create
      IMPORTING
        is_problem    TYPE /z2ui5/if_cockpit_ticket=>ty_s_problem
      RETURNING
        VALUE(result) TYPE /z2ui5/if_cockpit_ticket=>ty_s_ticket.

    "! The request body of an issue.
    CLASS-METHODS body_of
      IMPORTING
        is_problem    TYPE /z2ui5/if_cockpit_ticket=>ty_s_problem
        project       TYPE clike
        issue_type    TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The key of the issue Jira answered with - empty when there is none.
    CLASS-METHODS key_of
      IMPORTING
        json          TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! A text as a JSON string, quotes included.
    CLASS-METHODS json_string
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS c_ticket_intf TYPE string VALUE `IF_COCKPIT_TICKET`.
    CONSTANTS c_own_class TYPE string VALUE `CL_COCKPIT_JIRA`.

    "! POST the body to the destination - abap2UI5's HTTP client by name.
    CLASS-METHODS post
      IMPORTING
        destination   TYPE clike
        body          TYPE string
      EXPORTING
        status        TYPE i
        response      TYPE string
      RAISING
        cx_static_check.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_jira IMPLEMENTATION.

  METHOD get_class.

    DATA lv_own TYPE string.
        DATA lt_class TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
        DATA temp2 TYPE string.
        DATA temp3 TYPE string.
      DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
    lv_own = /z2ui5/cl_cockpit_inst=>obj_name( c_own_class ).
    TRY.
        lt_class = /z2ui5/cl_cockpit_inst=>get_implementers( /z2ui5/cl_cockpit_inst=>obj_name( c_ticket_intf ) ).
        DELETE lt_class WHERE table_line = lv_own.
        CLEAR temp2.
        READ TABLE lt_class INTO temp3 INDEX 1.
        IF sy-subrc = 0.
          temp2 = temp3.
        ENDIF.
        result = temp2.
      CATCH cx_root.
        CLEAR result.
    ENDTRY.
    IF result IS INITIAL.
      ls_set = /z2ui5/cl_cockpit_setup=>get( ).
      IF ls_set-jira_dest IS NOT INITIAL AND ls_set-jira_project IS NOT INITIAL.
        result = lv_own.
      ENDIF.
    ENDIF.

  ENDMETHOD.

  METHOD create.

    DATA lo_ticket TYPE REF TO /z2ui5/if_cockpit_ticket.

    DATA lv_class TYPE string.
        DATA lx TYPE REF TO cx_root.
    lv_class = get_class( ).
    IF lv_class IS INITIAL.
      result-error = `No ticket system - name a Jira destination and project in Settings, ` &&
                     `or implement z2ui5_if_cockpit_ticket.`.
      RETURN.
    ENDIF.
    TRY.
        CREATE OBJECT lo_ticket TYPE (lv_class).
        result = lo_ticket->create( is_problem ).
      CATCH cx_root INTO lx.
        result-error = |{ lv_class }: { lx->get_text( ) }|.
    ENDTRY.

  ENDMETHOD.

  METHOD /z2ui5/if_cockpit_ticket~create.

    DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
        DATA lv_status TYPE i.
        DATA lv_response TYPE string.
        DATA lx TYPE REF TO cx_root.
    ls_set = /z2ui5/cl_cockpit_setup=>get( ).
    TRY.
        post( EXPORTING destination = ls_set-jira_dest
                        body        = body_of( is_problem = is_problem
                                               project    = ls_set-jira_project
                                               issue_type = ls_set-jira_type )
              IMPORTING status      = lv_status
                        response    = lv_response ).
      CATCH cx_root INTO lx.
        result-error = |Jira could not be reached: { lx->get_text( ) }|.
        RETURN.
    ENDTRY.
    result-key = key_of( lv_response ).
    IF lv_status < 200 OR lv_status >= 300 OR result-key IS INITIAL.
      CLEAR result-key.
      result-error = |Jira answered { lv_status }: { substring( val = lv_response
                                                               len = nmin( val1 = strlen( lv_response )
                                                                           val2 = 300 ) ) }|.
      RETURN.
    ENDIF.
    IF ls_set-jira_browse IS NOT INITIAL.
      result-url = |{ ls_set-jira_browse }{ result-key }|.
    ENDIF.

  ENDMETHOD.

  METHOD body_of.

    DATA temp4 TYPE string.
    DATA lv_summary TYPE string.
    DATA lv_rest TYPE string.
    DATA temp5 TYPE string.
    DATA temp1 TYPE string.
    DATA temp2 TYPE string.
    DATA temp3 TYPE string.
    DATA lv_description TYPE string.
    DATA temp6 TYPE string.
    IF is_problem-text IS NOT INITIAL.
      temp4 = is_problem-text.
    ELSE.
      temp4 = is_problem-error_text.
    ENDIF.
    lv_summary = |{ is_problem-app }: { temp4 }|.
    SPLIT lv_summary AT |\n| INTO lv_summary lv_rest ##NEEDED.
    IF strlen( lv_summary ) > 200.
      lv_summary = |{ substring( val = lv_summary
                                 len = 197 ) }...|.
    ENDIF.
    IF is_problem-event IS NOT INITIAL.
      temp5 = |, event { is_problem-event }|.
    ELSE.
      CLEAR temp5.
    ENDIF.
    IF is_problem-location IS NOT INITIAL.
      temp1 = |Location: { is_problem-location }\n|.
    ELSE.
      CLEAR temp1.
    ENDIF.
    IF is_problem-error_text IS NOT INITIAL.
      temp2 = |\nError:\n\{noformat\}\n{ is_problem-error_text }\n\{noformat\}\n|.
    ELSE.
      CLEAR temp2.
    ENDIF.
    IF is_problem-actions IS NOT INITIAL.
      temp3 = |\nLast actions:\n\{noformat\}\n{ is_problem-actions }\n\{noformat\}\n|.
    ELSE.
      CLEAR temp3.
    ENDIF.
    lv_description = |Reported by { is_problem-uname } on { is_problem-created } UTC\n| &&
                           |App: { is_problem-app }{ temp5 }\n| &&
                           |{ temp1 }| &&
                           |\nWhat the user wrote:\n{ is_problem-text }\n| &&
                           |{ temp2 }| &&
                           |{ temp3 }| &&
                           |\nabap2UI5 Admin Cockpit, problem { is_problem-id }|.
    IF issue_type IS INITIAL.
      temp6 = `Task`.
    ELSE.
      temp6 = issue_type.
    ENDIF.
    result = |\{"fields":\{"project":\{"key":{ json_string( to_upper( project ) ) }\},| &&
             |"summary":{ json_string( lv_summary ) },| &&
             |"description":{ json_string( lv_description ) },| &&
             |"issuetype":\{"name":{ json_string( temp6 ) }\}\}\}|.

  ENDMETHOD.

  METHOD key_of.

    FIND FIRST OCCURRENCE OF REGEX `"key"\s*:\s*"([^"]+)"` IN json SUBMATCHES result ##REGEX_POSIX.
    IF sy-subrc <> 0.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD json_string.

    DATA lv_out TYPE string.
    " WHEN takes no string template - the control characters as variables
    DATA lv_lf LIKE cl_abap_char_utilities=>newline.
    DATA lv_cr TYPE string.
    DATA lv_tab LIKE cl_abap_char_utilities=>horizontal_tab.
    DATA lv_len TYPE i.
      DATA lv_char TYPE string.
    lv_lf = cl_abap_char_utilities=>newline.
    lv_cr = substring( val = cl_abap_char_utilities=>cr_lf
                             len = 1 ).
    lv_tab = cl_abap_char_utilities=>horizontal_tab.
    lv_len = strlen( val ).
    DO lv_len TIMES.
      lv_char = substring( val = val
                                 off = sy-index - 1
                                 len = 1 ).
      CASE lv_char.
        WHEN `"`.
          lv_out = |{ lv_out }\\"|.
        WHEN `\`.
          lv_out = |{ lv_out }\\\\|.
        WHEN lv_lf.
          lv_out = |{ lv_out }\\n|.
        WHEN lv_cr.
          lv_out = |{ lv_out }\\r|.
        WHEN lv_tab.
          lv_out = |{ lv_out }\\t|.
        WHEN OTHERS.
          lv_out = lv_out && lv_char.
      ENDCASE.
    ENDDO.
    result = |"{ lv_out }"|.

  ENDMETHOD.

  METHOD post.

    DATA lr_req TYPE REF TO data.
    DATA lr_res TYPE REF TO data.
    FIELD-SYMBOLS <ls_req> TYPE any.
    FIELD-SYMBOLS <ls_res> TYPE any.
    FIELD-SYMBOLS <lv_any> TYPE any.
    FIELD-SYMBOLS <lt_header> TYPE ANY TABLE.
    FIELD-SYMBOLS <ls_header> TYPE any.
    DATA lv_class TYPE string.
    DATA lv_req_type TYPE string.
    DATA lv_res_type TYPE string.

    CLEAR: status, response.
    lv_class = /z2ui5/cl_cockpit_inst=>obj_name( `CL_UI5_UTIL_HTTP` ).
    lv_req_type = |{ lv_class }=>TY_S_CLIENT_REQ|.
    lv_res_type = |{ lv_class }=>TY_S_HTTP_RES|.
    CREATE DATA lr_req TYPE (lv_req_type).
    CREATE DATA lr_res TYPE (lv_res_type).
    ASSIGN lr_req->* TO <ls_req>.
    ASSIGN lr_res->* TO <ls_res>.
    ASSIGN COMPONENT `METHOD` OF STRUCTURE <ls_req> TO <lv_any>.
    <lv_any> = `POST`.
    ASSIGN COMPONENT `URL` OF STRUCTURE <ls_req> TO <lv_any>.
    <lv_any> = c_path.
    ASSIGN COMPONENT `DESTINATION` OF STRUCTURE <ls_req> TO <lv_any>.
    <lv_any> = destination.
    ASSIGN COMPONENT `BODY` OF STRUCTURE <ls_req> TO <lv_any>.
    <lv_any> = body.
    ASSIGN COMPONENT `TIMEOUT` OF STRUCTURE <ls_req> TO <lv_any>.
    <lv_any> = 30.
    ASSIGN COMPONENT `T_HEADER` OF STRUCTURE <ls_req> TO <lt_header>.
    INSERT INITIAL LINE INTO TABLE <lt_header> ASSIGNING <ls_header>.
    ASSIGN COMPONENT `N` OF STRUCTURE <ls_header> TO <lv_any>.
    <lv_any> = `Content-Type`.
    ASSIGN COMPONENT `V` OF STRUCTURE <ls_header> TO <lv_any>.
    <lv_any> = `application/json`.

    CALL METHOD (lv_class)=>(`CLIENT_REQUEST`)
      EXPORTING
        is_req = <ls_req>
      RECEIVING
        result = <ls_res>.

    ASSIGN COMPONENT `STATUS_CODE` OF STRUCTURE <ls_res> TO <lv_any>.
    status = <lv_any>.
    ASSIGN COMPONENT `BODY` OF STRUCTURE <ls_res> TO <lv_any>.
    response = <lv_any>.

  ENDMETHOD.

ENDCLASS.
