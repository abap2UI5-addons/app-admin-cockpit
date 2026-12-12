"! Who sees a problem and how the actions read - nothing is read or written.
CLASS ltcl_problem DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS scope_all FOR TESTING.
    METHODS scope_location FOR TESTING.
    METHODS actions_lines FOR TESTING.

ENDCLASS.


CLASS ltcl_problem IMPLEMENTATION.

  METHOD scope_all.

    DATA(lt_scope) = VALUE /z2ui5/cl_cockpit_setup=>ty_t_names( ( `*` ) ).
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `W01` ) ).
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `` ) ).

  ENDMETHOD.

  METHOD scope_location.

    DATA(lt_scope) = VALUE /z2ui5/cl_cockpit_setup=>ty_t_names( ( `W01` ) ( `W02` ) ).
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `w01` ) ).
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                              location = `W03` ) ).
    " a problem without a location only for the leads of all of them
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                              location = `` ) ).

  ENDMETHOD.

  METHOD actions_lines.

    DATA(lt_action) = VALUE /z2ui5/cl_cockpit_problem=>ty_t_action( ( app = `ZZ_APP_A` event = `SAVE` ms_total = 120 check_error = abap_true )
                                                                   ( app = `ZZ_APP_A` ms_total = 80 ) ).
    DATA(lv_text) = /z2ui5/cl_cockpit_problem=>actions_text( lt_action ).
    SPLIT lv_text AT |\n| INTO TABLE DATA(lt_line).
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*ZZ_APP_A / SAVE  120 ms  ERROR`
                                         act = lt_line[ 1 ] ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*ZZ_APP_A  80 ms`
                                         act = lt_line[ 2 ] ).

  ENDMETHOD.

ENDCLASS.


"! A report from its creation to done, against the tables: rows of a test
"! app and user. teardown deletes them and rolls back - nothing of a real
"! installation is touched or committed.
CLASS ltcl_problem_db DEFINITION FINAL FOR TESTING RISK LEVEL DANGEROUS DURATION SHORT.

  PRIVATE SECTION.

    CONSTANTS c_app TYPE string VALUE `ZZ_COCKPIT_UNIT_TEST`.
    CONSTANTS c_user TYPE string VALUE `ZZ_UNIT_USR`.

    METHODS setup.
    METHODS teardown.

    METHODS report_and_answer FOR TESTING RAISING cx_static_check.
    METHODS scope_of_lead FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltcl_problem_db IMPLEMENTATION.

  METHOD setup.

    /z2ui5/cl_cockpit_setup=>set_buffer( /z2ui5/cl_cockpit_setup=>get_default( ) ).

  ENDMETHOD.

  METHOD teardown.

    DATA lt_id TYPE STANDARD TABLE OF /z2ui5/t_35-id WITH EMPTY KEY.
    DATA lt_range TYPE RANGE OF /z2ui5/t_36-problem_id.
    DATA lv_app TYPE /z2ui5/t_35-app.

    lv_app = c_app.
    SELECT id FROM /z2ui5/t_35 WHERE app = @lv_app INTO TABLE @lt_id.
    lt_range = VALUE #( FOR lv_id IN lt_id ( sign = `I` option = `EQ` low = lv_id ) ).
    IF lt_range IS NOT INITIAL.
      DELETE FROM /z2ui5/t_36 WHERE problem_id IN @lt_range.
    ENDIF.
    DELETE FROM /z2ui5/t_35 WHERE app = @lv_app.
    ROLLBACK WORK.                                       "#EC CI_ROLLBACK
    /z2ui5/cl_cockpit_setup=>reset_buffer( ).

  ENDMETHOD.

  METHOD report_and_answer.

    DATA(lv_id) = /z2ui5/cl_cockpit_problem=>create( VALUE #( uname    = c_user
                                                             app      = c_app
                                                             location = `W99`
                                                             text     = `Scanner hangs` ) ).
    DATA(ls_problem) = /z2ui5/cl_cockpit_problem=>get( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_problem=>cs_state-new
                                        act = ls_problem-state ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_problem=>cs_kind-user
                                        act = ls_problem-kind ).
    cl_abap_unit_assert=>assert_true( ls_problem-unread_lead ).

    /z2ui5/cl_cockpit_problem=>add_message( id         = lv_id
                                           text       = `Restart the scanner`
                                           check_lead = abap_true
                                           uname      = `ZZ_UNIT_LEAD` ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = /z2ui5/cl_cockpit_problem=>count_unread_own( c_user ) ).
    DATA(lt_msg) = /z2ui5/cl_cockpit_problem=>get_messages( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `Restart the scanner`
                                        act = lt_msg[ 1 ]-text ).
    /z2ui5/cl_cockpit_problem=>mark_read( id         = lv_id
                                         check_lead = abap_false ).
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = /z2ui5/cl_cockpit_problem=>count_unread_own( c_user ) ).

    /z2ui5/cl_cockpit_problem=>set_state( id    = lv_id
                                         state = /z2ui5/cl_cockpit_problem=>cs_state-progress
                                         uname = `ZZ_UNIT_LEAD` ).
    ls_problem = /z2ui5/cl_cockpit_problem=>get( lv_id ).
    cl_abap_unit_assert=>assert_equals( exp = `ZZ_UNIT_LEAD`
                                        act = ls_problem-assigned ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( /z2ui5/cl_cockpit_problem=>list_own( c_user ) ) ).

  ENDMETHOD.

  METHOD scope_of_lead.

    DATA(lv_id) = /z2ui5/cl_cockpit_problem=>create( VALUE #( uname    = c_user
                                                             app      = c_app
                                                             location = `W99`
                                                             text     = `List stays empty` ) ).
    DATA(lt_w99) = /z2ui5/cl_cockpit_problem=>list( VALUE #( ( `W99` ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_w99[ id = lv_id ] ) ) ).
    DATA(lt_w98) = /z2ui5/cl_cockpit_problem=>list( VALUE #( ( `W98` ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_w98[ id = lv_id ] ) ) ).

    /z2ui5/cl_cockpit_problem=>set_state( id    = lv_id
                                         state = /z2ui5/cl_cockpit_problem=>cs_state-done ).
    lt_w99 = /z2ui5/cl_cockpit_problem=>list( VALUE #( ( `W99` ) ) ).
    cl_abap_unit_assert=>assert_false( xsdbool( line_exists( lt_w99[ id = lv_id ] ) ) ).
    lt_w99 = /z2ui5/cl_cockpit_problem=>list( it_scope   = VALUE #( ( `W99` ) )
                                             check_done = abap_true ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_w99[ id = lv_id ] ) ) ).

  ENDMETHOD.

ENDCLASS.
