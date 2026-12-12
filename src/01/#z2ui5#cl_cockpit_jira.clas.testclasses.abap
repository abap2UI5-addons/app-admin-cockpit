"! The Jira request and answer - nothing is sent.
CLASS ltcl_jira DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS json_escaped FOR TESTING.
    METHODS body_fields FOR TESTING.
    METHODS key_read FOR TESTING.
    METHODS request_built FOR TESTING.

ENDCLASS.


CLASS ltcl_jira IMPLEMENTATION.

  METHOD json_escaped.

    cl_abap_unit_assert=>assert_equals( exp = `"a\"b\\c\nd"`
                                        act = /z2ui5/cl_cockpit_jira=>json_string( |a"b\\c\nd| ) ).

  ENDMETHOD.

  METHOD body_fields.

    DATA temp1 TYPE /z2ui5/if_cockpit_ticket=>ty_s_problem.
    DATA lv_body TYPE string.
    CLEAR temp1.
    temp1-uname = `ALICE`.
    temp1-app = `ZZ_PICK`.
    temp1-text = `Scanner hangs`.
    lv_body = /z2ui5/cl_cockpit_jira=>body_of( is_problem = temp1
                                                    project    = `wms`
                                                    issue_type = `` ).
    cl_abap_unit_assert=>assert_char_cp( exp = `{"fields":{"project":{"key":"WMS"},"summary":"ZZ_PICK: Scanner hangs",*`
                                         act = lv_body ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*"issuetype":{"name":"Task"}}}`
                                         act = lv_body ).

  ENDMETHOD.

  METHOD key_read.

    cl_abap_unit_assert=>assert_equals( exp = `WMS-24`
                                        act = /z2ui5/cl_cockpit_jira=>key_of( `{"id":"10000","key" : "WMS-24","self":"x"}` ) ).
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_jira=>key_of( `{"errors":{}}` ) ).

  ENDMETHOD.

  METHOD request_built.

    DATA ls_req TYPE /z2ui5/cl_cockpit_http=>ty_s_request.
    DATA temp2 TYPE /z2ui5/cl_cockpit_http=>ty_t_header.
    DATA temp3 LIKE LINE OF temp2.
    ls_req = /z2ui5/cl_cockpit_jira=>request_of( destination = `JIRA`
                                                      body        = `{}` ).
    cl_abap_unit_assert=>assert_equals( exp = `POST`
                                        act = ls_req-method ).
    cl_abap_unit_assert=>assert_equals( exp = `JIRA`
                                        act = ls_req-destination ).
    cl_abap_unit_assert=>assert_equals( exp = `/rest/api/2/issue`
                                        act = ls_req-path ).
    cl_abap_unit_assert=>assert_equals( exp = `{}`
                                        act = ls_req-body ).
    cl_abap_unit_assert=>assert_equals( exp = 30
                                        act = ls_req-timeout ).
    CLEAR temp2.
    temp3-name = `Content-Type`.
    temp3-value = `application/json`.
    INSERT temp3 INTO TABLE temp2.
    cl_abap_unit_assert=>assert_equals( exp = temp2
                                        act = ls_req-t_header ).
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_http=>request_error( ls_req ) ).

  ENDMETHOD.

ENDCLASS.
