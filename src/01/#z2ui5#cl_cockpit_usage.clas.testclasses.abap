CLASS ltcl_usage DEFINITION DEFERRED.
CLASS /z2ui5/cl_cockpit_usage DEFINITION LOCAL FRIENDS ltcl_usage.

"! The error share and the users summed up from their rows - nothing is
"! read or written.
CLASS ltcl_usage DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS rate_states FOR TESTING.
    METHODS users_summed FOR TESTING.

ENDCLASS.


CLASS ltcl_usage IMPLEMENTATION.

  METHOD rate_states.

    DATA lv_text TYPE string.
    DATA lv_state TYPE string.
    /z2ui5/cl_cockpit_usage=>rate( EXPORTING errors = 1
                                            total  = 8
                                  IMPORTING text   = lv_text
                                            state  = lv_state ).
    cl_abap_unit_assert=>assert_equals( exp = `12.5 %`
                                        act = lv_text ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lv_state ).
    /z2ui5/cl_cockpit_usage=>rate( EXPORTING errors = 1
                                            total  = 100
                                  IMPORTING text   = lv_text
                                            state  = lv_state ).
    cl_abap_unit_assert=>assert_equals( exp = `Warning`
                                        act = lv_state ).
    /z2ui5/cl_cockpit_usage=>rate( EXPORTING errors = 0
                                            total  = 0
                                  IMPORTING text   = lv_text
                                            state  = lv_state ).
    cl_abap_unit_assert=>assert_equals( exp = `-`
                                        act = lv_text ).

  ENDMETHOD.

  METHOD users_summed.

    DATA temp1 TYPE /z2ui5/cl_cockpit_usage=>ty_t_row.
    DATA temp2 LIKE LINE OF temp1.
    DATA lt_row LIKE temp1.
    DATA lt_user TYPE /z2ui5/cl_cockpit_usage=>ty_t_user.
    DATA ls_alice LIKE LINE OF lt_user.
    FIELD-SYMBOLS <temp1> LIKE LINE OF lt_user.
    DATA temp3 LIKE sy-tabix.
    CLEAR temp1.
    CLEAR temp2.
    temp2-utc_day = `20991201`.
    temp2-app = `ZZ_A`.
    temp2-user_key = `ALICE`.
    temp2-cnt = 10.
    temp2-cnt_err = 1.
    temp2-ms_sum = 1000.
    temp2-loc_id = `W01`.
    temp2-last_seen = '20991201100000'.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-utc_day = `20991202`.
    temp2-app = `ZZ_B`.
    temp2-user_key = `ALICE`.
    temp2-cnt = 30.
    temp2-ms_sum = 3000.
    temp2-loc_id = `W02`.
    temp2-last_seen = '20991202100000'.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-utc_day = `20991202`.
    temp2-app = `ZZ_A`.
    temp2-user_key = `BOB`.
    temp2-cnt = 5.
    temp2-ms_sum = 500.
    temp2-last_seen = '20991202090000'.
    INSERT temp2 INTO TABLE temp1.
    lt_row = temp1.
    lt_user = /z2ui5/cl_cockpit_usage=>users_of( it_row      = lt_row
                                                      check_names = abap_true ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_user ) ).
    temp3 = sy-tabix.
    READ TABLE lt_user INDEX 1 ASSIGNING <temp1>.
    sy-tabix = temp3.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_alice = <temp1>.
    cl_abap_unit_assert=>assert_equals( exp = `ALICE`
                                        act = ls_alice-user ).
    cl_abap_unit_assert=>assert_equals( exp = 40
                                        act = ls_alice-roundtrips ).
    cl_abap_unit_assert=>assert_equals( exp = 100
                                        act = ls_alice-avg_ms ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_alice-days ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = ls_alice-apps ).
    cl_abap_unit_assert=>assert_equals( exp = `ZZ_B`
                                        act = ls_alice-top_app ).
    cl_abap_unit_assert=>assert_equals( exp = `W02`
                                        act = ls_alice-location ).

  ENDMETHOD.

ENDCLASS.
