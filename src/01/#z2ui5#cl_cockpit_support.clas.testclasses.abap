"! How a report shows in the user's own list - nothing is read or written.
CLASS ltcl_support DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS own_line FOR TESTING.
    METHODS own_unread FOR TESTING.

ENDCLASS.


CLASS ltcl_support IMPLEMENTATION.

  METHOD own_line.

    DATA temp1 TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA ls_own TYPE /z2ui5/cl_cockpit_support=>ty_s_own.
    CLEAR temp1.
    temp1-id = `P1`.
    temp1-text = |Scanner hangs\nsince 10:00|.
    temp1-app = `ZZ_PICK`.
    temp1-created = `2099-12-01 10:00:00`.
    temp1-state = /z2ui5/cl_cockpit_problem=>cs_state-done.
    ls_own = /z2ui5/cl_cockpit_support=>own_of( temp1 ).
    cl_abap_unit_assert=>assert_equals( exp = `Scanner hangs`
                                        act = ls_own-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Done`
                                        act = ls_own-info ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = ls_own-info_state ).

  ENDMETHOD.

  METHOD own_unread.

    DATA temp2 TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA ls_own TYPE /z2ui5/cl_cockpit_support=>ty_s_own.
    CLEAR temp2.
    temp2-id = `P1`.
    temp2-app = `ZZ_PICK`.
    temp2-state = /z2ui5/cl_cockpit_problem=>cs_state-progress.
    temp2-unread_user = abap_true.
    ls_own = /z2ui5/cl_cockpit_support=>own_of( temp2 ).
    cl_abap_unit_assert=>assert_equals( exp = `Error in ZZ_PICK`
                                        act = ls_own-title ).
    cl_abap_unit_assert=>assert_equals( exp = `In progress - new answer`
                                        act = ls_own-info ).

  ENDMETHOD.

ENDCLASS.
