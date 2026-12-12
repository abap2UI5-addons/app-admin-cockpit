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

    /z2ui5/cl_cockpit_usage=>rate( EXPORTING errors = 1
                                            total  = 8
                                  IMPORTING text   = DATA(lv_text)
                                            state  = DATA(lv_state) ).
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

    DATA(lt_row) = VALUE /z2ui5/cl_cockpit_usage=>ty_t_row(
        ( utc_day = `20991201` app = `ZZ_A` user_key = `ALICE` cnt = 10 cnt_err = 1 ms_sum = 1000 loc_id = `W01` last_seen = '20991201100000' )
        ( utc_day = `20991202` app = `ZZ_B` user_key = `ALICE` cnt = 30 ms_sum = 3000 loc_id = `W02` last_seen = '20991202100000' )
        ( utc_day = `20991202` app = `ZZ_A` user_key = `BOB` cnt = 5 ms_sum = 500 last_seen = '20991202090000' ) ).
    DATA(lt_user) = /z2ui5/cl_cockpit_usage=>users_of( it_row      = lt_row
                                                      check_names = abap_true ).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_user ) ).
    DATA(ls_alice) = lt_user[ 1 ].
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
