"! The Jira request and answer - nothing is sent.
CLASS ltcl_jira DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS json_escaped FOR TESTING.
    METHODS body_fields FOR TESTING.
    METHODS key_read FOR TESTING.

ENDCLASS.


CLASS ltcl_jira IMPLEMENTATION.

  METHOD json_escaped.

    cl_abap_unit_assert=>assert_equals( exp = `"a\"b\\c\nd"`
                                        act = /z2ui5/cl_cockpit_jira=>json_string( |a"b\\c\nd| ) ).

  ENDMETHOD.

  METHOD body_fields.

    DATA(lv_body) = /z2ui5/cl_cockpit_jira=>body_of( is_problem = VALUE #( uname = `ALICE`
                                                                          app   = `ZZ_PICK`
                                                                          text  = `Scanner hangs` )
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

ENDCLASS.
