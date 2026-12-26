"! <p class="shorttext synchronized">admin cockpit - Jira issues</p>
"!
"! The cockpit's own ticket class: a Jira issue by the REST API v2
"! (POST /rest/api/2/issue), the same for Jira Cloud and Jira Data Center.
"! The connection is the destination the Settings tab names - SM59 on
"! Standard ABAP, a communication arrangement on ABAP Cloud - with the
"! user and the API token (Cloud) or personal access token (Data Center)
"! kept there, never in the cockpit. The cockpit's own sender
"! (z2ui5_cl_cockpit_http) sends it. A class of your own implementing
"! z2ui5_if_cockpit_ticket replaces this one.
CLASS /z2ui5/cl_cockpit_jira DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES /z2ui5/if_cockpit_ticket.

    CONSTANTS c_path TYPE string VALUE `/rest/api/2/issue`.
    " seconds
    CONSTANTS c_timeout TYPE i VALUE 30.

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

    "! The request that creates an issue: the body POSTed to c_path below
    "! the destination.
    CLASS-METHODS request_of
      IMPORTING
        destination   TYPE clike
        body          TYPE string
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cockpit_http=>ty_s_request.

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

ENDCLASS.


CLASS /z2ui5/cl_cockpit_jira IMPLEMENTATION.

  METHOD get_class.

    DATA lv_own TYPE string.
        DATA lt_class TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
        DATA temp4 TYPE string.
        DATA temp5 TYPE string.
      DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
    lv_own = /z2ui5/cl_cockpit_inst=>obj_name( c_own_class ).
    TRY.
        lt_class = /z2ui5/cl_cockpit_inst=>get_implementers( /z2ui5/cl_cockpit_inst=>obj_name( c_ticket_intf ) ).
        DELETE lt_class WHERE table_line = lv_own.
        CLEAR temp4.
        READ TABLE lt_class INTO temp5 INDEX 1.
        IF sy-subrc = 0.
          temp4 = temp5.
        ENDIF.
        result = temp4.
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
    DATA ls_req TYPE /z2ui5/cl_cockpit_http=>ty_s_request.
    DATA ls_res TYPE /z2ui5/cl_cockpit_http=>ty_s_response.
    ls_set = /z2ui5/cl_cockpit_setup=>get( ).
    ls_req = request_of( destination = ls_set-jira_dest
                               body        = body_of( is_problem = is_problem
                                                      project    = ls_set-jira_project
                                                      issue_type = ls_set-jira_type ) ).
    ls_res = /z2ui5/cl_cockpit_http=>send( ls_req ).
    IF ls_res-error IS NOT INITIAL.
      result-error = |Jira could not be reached: { ls_res-error }|.
      RETURN.
    ENDIF.
    result-key = key_of( ls_res-body ).
    IF ls_res-status < 200 OR ls_res-status >= 300 OR result-key IS INITIAL.
      CLEAR result-key.
      result-error = |Jira answered { ls_res-status }: { substring( val = ls_res-body
                                                                   len = nmin( val1 = strlen( ls_res-body )
                                                                               val2 = 300 ) ) }|.
      RETURN.
    ENDIF.
    IF ls_set-jira_browse IS NOT INITIAL.
      result-url = |{ ls_set-jira_browse }{ result-key }|.
    ENDIF.

  ENDMETHOD.

  METHOD body_of.

    DATA temp6 TYPE /z2ui5/if_cockpit_ticket=>ty_s_problem-text.
    DATA lv_summary TYPE string.
    DATA lv_rest TYPE string.
    DATA temp7 TYPE string.
    DATA temp1 TYPE string.
    DATA temp2 TYPE string.
    DATA temp3 TYPE string.
    DATA lv_description TYPE string.
    DATA temp8 TYPE string.
    IF is_problem-text IS NOT INITIAL.
      temp6 = is_problem-text.
    ELSE.
      temp6 = is_problem-error_text.
    ENDIF.
    lv_summary = |{ is_problem-app }: { temp6 }|.
    SPLIT lv_summary AT |\n| INTO lv_summary lv_rest ##NEEDED.
    IF strlen( lv_summary ) > 200.
      lv_summary = |{ substring( val = lv_summary
                                 len = 197 ) }...|.
    ENDIF.
    IF is_problem-event IS NOT INITIAL.
      temp7 = |, event { is_problem-event }|.
    ELSE.
      CLEAR temp7.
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
                           |App: { is_problem-app }{ temp7 }\n| &&
                           |{ temp1 }| &&
                           |\nWhat the user wrote:\n{ is_problem-text }\n| &&
                           |{ temp2 }| &&
                           |{ temp3 }| &&
                           |\nabap2UI5 Admin Cockpit, problem { is_problem-id }|.
    IF issue_type IS INITIAL.
      temp8 = `Task`.
    ELSE.
      temp8 = issue_type.
    ENDIF.
    result = |\{"fields":\{"project":\{"key":{ json_string( to_upper( project ) ) }\},| &&
             |"summary":{ json_string( lv_summary ) },| &&
             |"description":{ json_string( lv_description ) },| &&
             |"issuetype":\{"name":{ json_string( temp8 ) }\}\}\}|.

  ENDMETHOD.

  METHOD request_of.
    DATA temp9 TYPE /z2ui5/cl_cockpit_http=>ty_t_header.
    DATA temp10 LIKE LINE OF temp9.

    result-method      = `POST`.
    result-destination = destination.
    result-path        = c_path.
    result-body        = body.
    result-timeout     = c_timeout.
    CLEAR temp9.
    temp10-name = `Content-Type`.
    temp10-value = `application/json`.
    INSERT temp10 INTO TABLE temp9.
    result-t_header    = temp9.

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

ENDCLASS.
