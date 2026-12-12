"! How a report shows in the user's own list - nothing is read or written.
CLASS ltcl_support DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS own_line FOR TESTING.
    METHODS own_unread FOR TESTING.

ENDCLASS.


CLASS ltcl_support IMPLEMENTATION.

  METHOD own_line.

    DATA(ls_own) = /z2ui5/cl_cockpit_support=>own_of( VALUE #( id      = `P1`
                                                              text    = |Scanner hangs\nsince 10:00|
                                                              app     = `ZZ_PICK`
                                                              created = `2099-12-01 10:00:00`
                                                              state   = /z2ui5/cl_cockpit_problem=>cs_state-done ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Scanner hangs`
                                        act = ls_own-title ).
    cl_abap_unit_assert=>assert_equals( exp = `Done`
                                        act = ls_own-info ).
    cl_abap_unit_assert=>assert_equals( exp = `Success`
                                        act = ls_own-info_state ).

  ENDMETHOD.

  METHOD own_unread.

    DATA(ls_own) = /z2ui5/cl_cockpit_support=>own_of( VALUE #( id          = `P1`
                                                              app         = `ZZ_PICK`
                                                              state       = /z2ui5/cl_cockpit_problem=>cs_state-progress
                                                              unread_user = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( exp = `Error in ZZ_PICK`
                                        act = ls_own-title ).
    cl_abap_unit_assert=>assert_equals( exp = `In progress - new answer`
                                        act = ls_own-info ).

  ENDMETHOD.

ENDCLASS.
