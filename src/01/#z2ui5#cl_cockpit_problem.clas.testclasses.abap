"! Who sees a problem and how the actions read - nothing is read or written.
CLASS ltcl_problem DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS scope_all FOR TESTING.
    METHODS scope_location FOR TESTING.
    METHODS actions_lines FOR TESTING.

ENDCLASS.


CLASS ltcl_problem IMPLEMENTATION.

  METHOD scope_all.

    DATA temp1 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA lt_scope LIKE temp1.
    CLEAR temp1.
    INSERT `*` INTO TABLE temp1.
    lt_scope = temp1.
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `W01` ) ).
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `` ) ).

  ENDMETHOD.

  METHOD scope_location.

    DATA temp3 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA lt_scope LIKE temp3.
    CLEAR temp3.
    INSERT `W01` INTO TABLE temp3.
    INSERT `W02` INTO TABLE temp3.
    lt_scope = temp3.
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                             location = `w01` ) ).
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                              location = `W03` ) ).
    " a problem without a location only for the leads of all of them
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_problem=>check_scope( it_scope = lt_scope
                                                                              location = `` ) ).

  ENDMETHOD.

  METHOD actions_lines.

    DATA temp5 TYPE /z2ui5/cl_cockpit_problem=>ty_t_action.
    DATA temp6 LIKE LINE OF temp5.
    DATA lt_action LIKE temp5.
    DATA lv_text TYPE string.
    TYPES temp1 TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
DATA lt_line TYPE temp1.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lt_line.
    DATA temp8 LIKE sy-tabix.
    FIELD-SYMBOLS <temp9> LIKE LINE OF lt_line.
    DATA temp10 LIKE sy-tabix.
    CLEAR temp5.
    CLEAR temp6.
    temp6-app = `ZZ_APP_A`.
    temp6-event = `SAVE`.
    temp6-ms_total = 120.
    temp6-check_error = abap_true.
    INSERT temp6 INTO TABLE temp5.
    CLEAR temp6.
    temp6-app = `ZZ_APP_A`.
    temp6-ms_total = 80.
    INSERT temp6 INTO TABLE temp5.
    lt_action = temp5.
    lv_text = /z2ui5/cl_cockpit_problem=>actions_text( lt_action ).
    SPLIT lv_text AT |\n| INTO TABLE lt_line.
    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( lt_line ) ).
    temp8 = sy-tabix.
    READ TABLE lt_line INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `*ZZ_APP_A / SAVE  120 ms  ERROR`
                                         act = <temp7> ).
    temp10 = sy-tabix.
    READ TABLE lt_line INDEX 2 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_char_cp( exp = `*ZZ_APP_A  80 ms`
                                         act = <temp9> ).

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

    TYPES temp2 TYPE STANDARD TABLE OF /z2ui5/t_35-id WITH DEFAULT KEY.
DATA lt_id TYPE temp2.
    TYPES temp3 TYPE RANGE OF /z2ui5/t_36-problem_id.
DATA lt_range TYPE temp3.
    DATA lv_app TYPE /z2ui5/t_35-app.
    DATA temp11 LIKE lt_range.
    DATA lv_id LIKE LINE OF lt_id.
      DATA temp12 LIKE LINE OF temp11.

    lv_app = c_app.
    SELECT id FROM /z2ui5/t_35 INTO TABLE lt_id WHERE app = lv_app.
    CLEAR temp11.
    LOOP AT lt_id INTO lv_id.
      temp12-sign = `I`.
      temp12-option = `EQ`.
      temp12-low = lv_id.
      INSERT temp12 INTO TABLE temp11.
    ENDLOOP.
    lt_range = temp11.
    IF lt_range IS NOT INITIAL.
      DELETE FROM /z2ui5/t_36 WHERE problem_id IN lt_range.
    ENDIF.
    DELETE FROM /z2ui5/t_35 WHERE app = lv_app.
    ROLLBACK WORK.                                       "#EC CI_ROLLBACK
    /z2ui5/cl_cockpit_setup=>reset_buffer( ).

  ENDMETHOD.

  METHOD report_and_answer.

    DATA temp13 TYPE /z2ui5/cl_cockpit_problem=>ty_s_new.
    DATA lv_id TYPE string.
    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA lt_msg TYPE /z2ui5/cl_cockpit_problem=>ty_t_msg.
    FIELD-SYMBOLS <temp14> LIKE LINE OF lt_msg.
    DATA temp15 LIKE sy-tabix.
    CLEAR temp13.
    temp13-uname = c_user.
    temp13-app = c_app.
    temp13-location = `W99`.
    temp13-text = `Scanner hangs`.
    lv_id = /z2ui5/cl_cockpit_problem=>create( temp13 ).
    ls_problem = /z2ui5/cl_cockpit_problem=>get( lv_id ).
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
    lt_msg = /z2ui5/cl_cockpit_problem=>get_messages( lv_id ).
    temp15 = sy-tabix.
    READ TABLE lt_msg INDEX 1 ASSIGNING <temp14>.
    sy-tabix = temp15.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( exp = `Restart the scanner`
                                        act = <temp14>-text ).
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

    DATA temp16 TYPE /z2ui5/cl_cockpit_problem=>ty_s_new.
    DATA lv_id TYPE string.
    DATA temp17 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA lt_w99 TYPE /z2ui5/cl_cockpit_problem=>ty_t_problem.
    DATA temp1 TYPE xsdboolean.
    DATA temp5 LIKE sy-subrc.
    DATA temp19 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA lt_w98 TYPE /z2ui5/cl_cockpit_problem=>ty_t_problem.
    DATA temp2 TYPE xsdboolean.
    DATA temp6 LIKE sy-subrc.
    DATA temp21 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA temp3 TYPE xsdboolean.
    DATA temp7 LIKE sy-subrc.
    DATA temp23 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA temp4 TYPE xsdboolean.
    DATA temp8 LIKE sy-subrc.
    CLEAR temp16.
    temp16-uname = c_user.
    temp16-app = c_app.
    temp16-location = `W99`.
    temp16-text = `List stays empty`.
    lv_id = /z2ui5/cl_cockpit_problem=>create( temp16 ).
    CLEAR temp17.
    INSERT `W99` INTO TABLE temp17.
    lt_w99 = /z2ui5/cl_cockpit_problem=>list( temp17 ).
    READ TABLE lt_w99 WITH KEY id = lv_id TRANSPORTING NO FIELDS.
    temp5 = sy-subrc.
    temp1 = boolc( temp5 = 0 ).
    cl_abap_unit_assert=>assert_true( temp1 ).
    CLEAR temp19.
    INSERT `W98` INTO TABLE temp19.
    lt_w98 = /z2ui5/cl_cockpit_problem=>list( temp19 ).
    READ TABLE lt_w98 WITH KEY id = lv_id TRANSPORTING NO FIELDS.
    temp6 = sy-subrc.
    temp2 = boolc( temp6 = 0 ).
    cl_abap_unit_assert=>assert_false( temp2 ).

    /z2ui5/cl_cockpit_problem=>set_state( id    = lv_id
                                         state = /z2ui5/cl_cockpit_problem=>cs_state-done ).
    CLEAR temp21.
    INSERT `W99` INTO TABLE temp21.
    lt_w99 = /z2ui5/cl_cockpit_problem=>list( temp21 ).
    READ TABLE lt_w99 WITH KEY id = lv_id TRANSPORTING NO FIELDS.
    temp7 = sy-subrc.
    temp3 = boolc( temp7 = 0 ).
    cl_abap_unit_assert=>assert_false( temp3 ).
    CLEAR temp23.
    INSERT `W99` INTO TABLE temp23.
    lt_w99 = /z2ui5/cl_cockpit_problem=>list( it_scope   = temp23
                                             check_done = abap_true ).
    READ TABLE lt_w99 WITH KEY id = lv_id TRANSPORTING NO FIELDS.
    temp8 = sy-subrc.
    temp4 = boolc( temp8 = 0 ).
    cl_abap_unit_assert=>assert_true( temp4 ).

  ENDMETHOD.

ENDCLASS.
