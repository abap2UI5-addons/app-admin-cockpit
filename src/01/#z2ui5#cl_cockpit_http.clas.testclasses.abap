CLASS ltcl_http DEFINITION DEFERRED.
CLASS /z2ui5/cl_cockpit_http DEFINITION LOCAL FRIENDS ltcl_http.

"! What the sender decides before and after the network - nothing is sent.
CLASS ltcl_http DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS request_complete FOR TESTING.
    METHODS request_without_destination FOR TESTING.
    METHODS request_without_method FOR TESTING.
    METHODS send_refuses_incomplete FOR TESTING.
    METHODS error_names FOR TESTING.
    METHODS error_name_of_subrc FOR TESTING.

ENDCLASS.


CLASS ltcl_http IMPLEMENTATION.

  METHOD request_complete.

    DATA temp1 TYPE /z2ui5/cl_cockpit_http=>ty_s_request.
    CLEAR temp1.
    temp1-method = `POST`.
    temp1-destination = `JIRA`.
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_http=>request_error( temp1 ) ).

  ENDMETHOD.

  METHOD request_without_destination.

    DATA temp2 TYPE /z2ui5/cl_cockpit_http=>ty_s_request.
    CLEAR temp2.
    temp2-method = `POST`.
    temp2-path = `/x`.
    cl_abap_unit_assert=>assert_equals( exp = `No destination`
                                        act = /z2ui5/cl_cockpit_http=>request_error( temp2 ) ).

  ENDMETHOD.

  METHOD request_without_method.

    DATA temp3 TYPE /z2ui5/cl_cockpit_http=>ty_s_request.
    CLEAR temp3.
    temp3-destination = `JIRA`.
    cl_abap_unit_assert=>assert_equals( exp = `No HTTP method`
                                        act = /z2ui5/cl_cockpit_http=>request_error( temp3 ) ).

  ENDMETHOD.

  METHOD send_refuses_incomplete.

    " refused before any client is created - no network
    DATA temp4 TYPE /z2ui5/cl_cockpit_http=>ty_s_request.
    DATA ls_res TYPE /z2ui5/cl_cockpit_http=>ty_s_response.
    CLEAR temp4.
    temp4-method = `POST`.
    temp4-body = `{}`.
    ls_res = /z2ui5/cl_cockpit_http=>send( temp4 ).
    cl_abap_unit_assert=>assert_equals( exp = `No destination`
                                        act = ls_res-error ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = ls_res-status ).
    cl_abap_unit_assert=>assert_initial( ls_res-body ).

  ENDMETHOD.

  METHOD error_names.

    DATA lv_names TYPE string.
    lv_names = `ARGUMENT_NOT_FOUND DESTINATION_NOT_FOUND DESTINATION_NO_AUTHORITY`.
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_http=>error_name( subrc = 0
                                                                            names = lv_names ) ).
    cl_abap_unit_assert=>assert_equals( exp = `ARGUMENT_NOT_FOUND`
                                        act = /z2ui5/cl_cockpit_http=>error_name( subrc = 1
                                                                                 names = lv_names ) ).
    cl_abap_unit_assert=>assert_equals( exp = `DESTINATION_NO_AUTHORITY`
                                        act = /z2ui5/cl_cockpit_http=>error_name( subrc = 3
                                                                                 names = lv_names ) ).
    cl_abap_unit_assert=>assert_equals( exp = `OTHERS`
                                        act = /z2ui5/cl_cockpit_http=>error_name( subrc = 4
                                                                                 names = lv_names ) ).
    " the names the class itself maps CREATE_BY_DESTINATION with
    cl_abap_unit_assert=>assert_equals( exp = `INTERNAL_ERROR`
                                        act = /z2ui5/cl_cockpit_http=>error_name( subrc = 5
                                                                                 names = /z2ui5/cl_cockpit_http=>c_create_errors ) ).

  ENDMETHOD.

  METHOD error_name_of_subrc.

    " sy-subrc itself, as send_std passes it - SPLIT inside must not change
    " the index it is read with
    DATA lt_empty TYPE string_table.
    READ TABLE lt_empty INDEX 1 TRANSPORTING NO FIELDS.
    cl_abap_unit_assert=>assert_equals( exp = `PLUGIN_NOT_ACTIVE`
                                        act = /z2ui5/cl_cockpit_http=>error_name( subrc = sy-subrc
                                                                                 names = /z2ui5/cl_cockpit_http=>c_create_errors ) ).

  ENDMETHOD.

ENDCLASS.
