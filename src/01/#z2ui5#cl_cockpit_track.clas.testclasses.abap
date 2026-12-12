"! The decisions of the tracking - which attribute value is read, when a
"! roundtrip cleans up and which drafts it deletes. Nothing is read or
"! written.
CLASS ltcl_track DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS value_found FOR TESTING.
    METHODS value_unescaped FOR TESTING.
    METHODS value_missing FOR TESTING.
    METHODS clean_app_switch FOR TESTING.
    METHODS clean_apps FOR TESTING.
    METHODS clean_off FOR TESTING.
    METHODS plan_deletes_chain FOR TESTING.
    METHODS plan_keeps_stack FOR TESTING.
    METHODS plan_other_user FOR TESTING.

    METHODS link
      IMPORTING
        id            TYPE string
        id_prev       TYPE string OPTIONAL
        prev_app      TYPE string OPTIONAL
        stack         TYPE string OPTIONAL
        uname         TYPE string DEFAULT `ALICE`
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cockpit_track=>ty_s_link.

ENDCLASS.


CLASS ltcl_track IMPLEMENTATION.

  METHOD link.

    CLEAR result.
    result-id = id.
    result-id_prev = id_prev.
    result-id_prev_app = prev_app.
    result-id_prev_app_stack = stack.
    result-uname = uname.

  ENDMETHOD.

  METHOD value_found.

    DATA lv_xml TYPE string.
    lv_xml = `<asx:abap><asx:values><OBJ><MV_LGNUM> w01 </MV_LGNUM><MV_OTHER>x</MV_OTHER></OBJ></asx:values></asx:abap>`.
    cl_abap_unit_assert=>assert_equals( exp = `W01`
                                        act = /z2ui5/cl_cockpit_track=>value_of( xml  = lv_xml
                                                                                attr = `mv_lgnum` ) ).

  ENDMETHOD.

  METHOD value_unescaped.

    DATA lv_xml TYPE string.
    lv_xml = `<MV_SITE>A&amp;B&lt;1&gt;</MV_SITE>`.
    cl_abap_unit_assert=>assert_equals( exp = `A&B<1>`
                                        act = /z2ui5/cl_cockpit_track=>value_of( xml  = lv_xml
                                                                                attr = `MV_SITE` ) ).

  ENDMETHOD.

  METHOD value_missing.

    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_track=>value_of( xml  = `<MV_OTHER>1</MV_OTHER>`
                                                                           attr = `MV_LGNUM` ) ).
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_track=>value_of( xml  = ``
                                                                           attr = `MV_LGNUM` ) ).

  ENDMETHOD.

  METHOD clean_app_switch.

    DATA lv_mode LIKE /z2ui5/cl_cockpit_setup=>cs_clean-app_switch.
    lv_mode = /z2ui5/cl_cockpit_setup=>cs_clean-app_switch.
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_track=>check_clean( mode       = lv_mode
                                                                           app        = `ZZ_APP_B`
                                                                           app_prev   = `ZZ_APP_A`
                                                                           check_prev = abap_true ) ).
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_track=>check_clean( mode       = lv_mode
                                                                            app        = `ZZ_APP_A`
                                                                            app_prev   = `ZZ_APP_A`
                                                                            check_prev = abap_true ) ).
    " the first step of a session has nothing behind it
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_track=>check_clean( mode       = lv_mode
                                                                            app        = `ZZ_APP_A`
                                                                            check_prev = abap_false ) ).

  ENDMETHOD.

  METHOD clean_apps.

    DATA lv_mode LIKE /z2ui5/cl_cockpit_setup=>cs_clean-apps.
    DATA temp1 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA lt_apps LIKE temp1.
    lv_mode = /z2ui5/cl_cockpit_setup=>cs_clean-apps.
    CLEAR temp1.
    INSERT `ZZ_MENU` INTO TABLE temp1.
    lt_apps = temp1.
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_track=>check_clean( mode       = lv_mode
                                                                           it_apps    = lt_apps
                                                                           app        = `zz_menu`
                                                                           app_prev   = `ZZ_APP_A`
                                                                           check_prev = abap_true ) ).
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_track=>check_clean( mode       = lv_mode
                                                                            it_apps    = lt_apps
                                                                            app        = `ZZ_MENU`
                                                                            app_prev   = `ZZ_MENU`
                                                                            check_prev = abap_true ) ).
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_track=>check_clean( mode       = lv_mode
                                                                            it_apps    = lt_apps
                                                                            app        = `ZZ_APP_B`
                                                                            app_prev   = `ZZ_APP_A`
                                                                            check_prev = abap_true ) ).

  ENDMETHOD.

  METHOD clean_off.

    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_track=>check_clean( mode       = /z2ui5/cl_cockpit_setup=>cs_clean-framework
                                                                            app        = `ZZ_APP_B`
                                                                            app_prev   = `ZZ_APP_A`
                                                                            check_prev = abap_true ) ).
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_track=>check_clean( mode       = /z2ui5/cl_cockpit_setup=>cs_clean-never
                                                                            app        = `ZZ_APP_B`
                                                                            app_prev   = `ZZ_APP_A`
                                                                            check_prev = abap_true ) ).

  ENDMETHOD.

  METHOD plan_deletes_chain.

    " D4 continues D3, behind it D2 and D1
    DATA temp3 TYPE /z2ui5/cl_cockpit_track=>ty_t_link.
    DATA lt_link LIKE temp3.
    DATA lt_id TYPE /z2ui5/cl_cockpit_track=>ty_t_id.
    DATA temp5 TYPE /z2ui5/cl_cockpit_track=>ty_t_id.
    CLEAR temp3.
    INSERT link( id = `D4` id_prev = `D3` ) INTO TABLE temp3.
    INSERT link( id = `D3` id_prev = `D2` ) INTO TABLE temp3.
    INSERT link( id = `D2` id_prev = `D1` ) INTO TABLE temp3.
    INSERT link( `D1` ) INTO TABLE temp3.
    lt_link = temp3.
    lt_id = /z2ui5/cl_cockpit_track=>prune_plan( it_link       = lt_link
                                                      draft_id      = `D4`
                                                      draft_id_prev = `D3`
                                                      uname         = `alice` ).
    CLEAR temp5.
    INSERT `D2` INTO TABLE temp5.
    INSERT `D1` INTO TABLE temp5.
    cl_abap_unit_assert=>assert_equals( exp = temp5
                                        act = lt_id ).

  ENDMETHOD.

  METHOD plan_keeps_stack.

    " D4 was called from D2 (app stack), which came from D1 - both stay
    DATA temp7 TYPE /z2ui5/cl_cockpit_track=>ty_t_link.
    DATA lt_link LIKE temp7.
    DATA lt_id TYPE /z2ui5/cl_cockpit_track=>ty_t_id.
    DATA temp9 TYPE /z2ui5/cl_cockpit_track=>ty_t_id.
    CLEAR temp7.
    INSERT link( id = `D4` id_prev = `D3` stack = `D2` ) INTO TABLE temp7.
    INSERT link( id = `D3` id_prev = `D2` stack = `D2` ) INTO TABLE temp7.
    INSERT link( id = `D2` id_prev = `D1` prev_app = `D1` ) INTO TABLE temp7.
    INSERT link( id = `D1` id_prev = `D0` ) INTO TABLE temp7.
    INSERT link( `D0` ) INTO TABLE temp7.
    lt_link = temp7.
    lt_id = /z2ui5/cl_cockpit_track=>prune_plan( it_link       = lt_link
                                                      draft_id      = `D4`
                                                      draft_id_prev = `D3`
                                                      uname         = `ALICE` ).
    CLEAR temp9.
    INSERT `D0` INTO TABLE temp9.
    cl_abap_unit_assert=>assert_equals( exp = temp9
                                        act = lt_id ).

  ENDMETHOD.

  METHOD plan_other_user.

    " the walk ends at a draft of somebody else
    DATA temp11 TYPE /z2ui5/cl_cockpit_track=>ty_t_link.
    DATA lt_link LIKE temp11.
    DATA lt_id TYPE /z2ui5/cl_cockpit_track=>ty_t_id.
    DATA temp13 TYPE /z2ui5/cl_cockpit_track=>ty_t_id.
    CLEAR temp11.
    INSERT link( id = `D3` id_prev = `D2` ) INTO TABLE temp11.
    INSERT link( id = `D2` id_prev = `D1` ) INTO TABLE temp11.
    INSERT link( id = `D1` id_prev = `D0` uname = `BOB` ) INTO TABLE temp11.
    INSERT link( `D0` ) INTO TABLE temp11.
    lt_link = temp11.
    lt_id = /z2ui5/cl_cockpit_track=>prune_plan( it_link       = lt_link
                                                      draft_id      = `D4`
                                                      draft_id_prev = `D3`
                                                      uname         = `ALICE` ).
    CLEAR temp13.
    INSERT `D2` INTO TABLE temp13.
    cl_abap_unit_assert=>assert_equals( exp = temp13
                                        act = lt_id ).

  ENDMETHOD.

ENDCLASS.
