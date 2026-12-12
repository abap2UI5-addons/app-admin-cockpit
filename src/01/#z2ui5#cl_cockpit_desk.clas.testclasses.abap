"! The takeover link and the states of the desk - nothing is read or written.
CLASS ltcl_desk DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS link_replaces_state FOR TESTING.
    METHODS link_adds_state FOR TESTING.
    METHODS link_in_launchpad FOR TESTING.
    METHODS states FOR TESTING.
    METHODS head_of_empty FOR TESTING.

ENDCLASS.


CLASS ltcl_desk IMPLEMENTATION.

  METHOD link_replaces_state.

    cl_abap_unit_assert=>assert_equals(
        exp = `https://h/sap/bc/z2ui5?app_start=X#/z2ui5-xapp-state=NEW`
        act = /z2ui5/cl_cockpit_desk=>link_for( href     = `https://h/sap/bc/z2ui5?app_start=X#/z2ui5-xapp-state=0815ABC`
                                               draft_id = `NEW` ) ).

  ENDMETHOD.

  METHOD link_adds_state.

    cl_abap_unit_assert=>assert_equals( exp = `https://h/app#/z2ui5-xapp-state=NEW`
                                        act = /z2ui5/cl_cockpit_desk=>link_for( href     = `https://h/app`
                                                                               draft_id = `NEW` ) ).

  ENDMETHOD.

  METHOD link_in_launchpad.

    cl_abap_unit_assert=>assert_equals(
        exp = `https://h/flp#Desk-display&/z2ui5-xapp-state=NEW`
        act = /z2ui5/cl_cockpit_desk=>link_for( href     = `https://h/flp#Desk-display&/z2ui5-xapp-state=OLD`
                                               draft_id = `NEW` ) ).

  ENDMETHOD.

  METHOD states.

    DATA lv_text TYPE string.
    DATA lv_state TYPE string.
    /z2ui5/cl_cockpit_desk=>state_of( EXPORTING state  = /z2ui5/cl_cockpit_problem=>cs_state-new
                                     IMPORTING text   = lv_text
                                               vstate = lv_state ).
    cl_abap_unit_assert=>assert_equals( exp = `New`
                                        act = lv_text ).
    cl_abap_unit_assert=>assert_equals( exp = `Error`
                                        act = lv_state ).
    /z2ui5/cl_cockpit_desk=>state_of( EXPORTING state  = /z2ui5/cl_cockpit_problem=>cs_state-done
                                     IMPORTING vstate = lv_state ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = lv_state ).

  ENDMETHOD.

  METHOD head_of_empty.

    " no ticket yet - segment( ) raised CX_SY_STRG_PAR_VAL here
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_desk=>head_of( val = ``
                                                                         sep = ` ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `ABC-1`
                                        act = /z2ui5/cl_cockpit_desk=>head_of( val = `ABC-1 https://j/browse/ABC-1`
                                                                              sep = ` ` ) ).
    cl_abap_unit_assert=>assert_equals( exp = `ABC-1`
                                        act = /z2ui5/cl_cockpit_desk=>head_of( val = `ABC-1`
                                                                              sep = ` ` ) ).

  ENDMETHOD.

ENDCLASS.
