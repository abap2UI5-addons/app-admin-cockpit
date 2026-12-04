"! Who sees a problem and how the actions read - nothing is read or written.
CLASS ltcl_problem DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS scope_all FOR TESTING.
    METHODS scope_location FOR TESTING.
    METHODS actions_lines FOR TESTING.

ENDCLASS.


CLASS ltcl_problem IMPLEMENTATION.

  METHOD scope_all.

    DATA(lt_scope) = VALUE z2ui5_cl_cockpit_setup=>ty_t_names( ( `*` ) ).
    cl_abap_unit_assert=>assert_true( z2ui5_cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `W01` ) ).
    cl_abap_unit_assert=>assert_true( z2ui5_cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `` ) ).

  ENDMETHOD.

  METHOD scope_location.

    DATA(lt_scope) = VALUE z2ui5_cl_cockpit_setup=>ty_t_names( ( `W01` ) ( `W02` ) ).
    cl_abap_unit_assert=>assert_true( z2ui5_cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `w01` ) ).
    cl_abap_unit_assert=>assert_false( z2ui5_cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                              location = `W03` ) ).
    " a problem without a location only for the leads of all of them
    cl_abap_unit_assert=>assert_false( z2ui5_cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                              location = `` ) ).

  ENDMETHOD.

  METHOD actions_lines.

    DATA(lt_action) = VALUE z2ui5_cl_cockpit_problem=>ty_t_action( ( app = `ZZ_APP_A` event = `SAVE` ms_total = 120 check_error = abap_true )
                                                                   ( app = `ZZ_APP_A` ms_total = 80 ) ).
    DATA(lv_text) = z2ui5_cl_cockpit_problem=>actions_text( lt_action ).
    SPLIT lv_text AT |\n| INTO TABLE DATA(lt_line).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*ZZ_APP_A / SAVE  120 ms  ERROR`
                                         act = lt_line[ 1 ] ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*ZZ_APP_A  80 ms`
                                         act = lt_line[ 2 ] ).

  ENDMETHOD.

ENDCLASS.
