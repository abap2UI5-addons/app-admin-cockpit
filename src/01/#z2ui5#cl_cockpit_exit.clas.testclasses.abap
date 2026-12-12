"! Who sees the details of an error and the draft window handed to
"! abap2UI5 - nothing is read or written.
CLASS ltcl_exit DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS details_all FOR TESTING.
    METHODS details_listed FOR TESTING.
    METHODS draft_keep FOR TESTING.

ENDCLASS.


CLASS ltcl_exit IMPLEMENTATION.

  METHOD details_all.

    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_exit=>decide_details( err_details = /z2ui5/cl_cockpit_setup=>cs_details-all
                                                                             check_admin = abap_false
                                                                             check_role  = abap_false ) ).

  ENDMETHOD.

  METHOD details_listed.

    DATA lv_listed LIKE /z2ui5/cl_cockpit_setup=>cs_details-listed.
    lv_listed = /z2ui5/cl_cockpit_setup=>cs_details-listed.
    cl_abap_unit_assert=>assert_false( /z2ui5/cl_cockpit_exit=>decide_details( err_details = lv_listed
                                                                              check_admin = abap_false
                                                                              check_role  = abap_false ) ).
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_exit=>decide_details( err_details = lv_listed
                                                                             check_admin = abap_true
                                                                             check_role  = abap_false ) ).
    cl_abap_unit_assert=>assert_true( /z2ui5/cl_cockpit_exit=>decide_details( err_details = lv_listed
                                                                             check_admin = abap_false
                                                                             check_role  = abap_true ) ).

  ENDMETHOD.

  METHOD draft_keep.

    DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
    ls_set = /z2ui5/cl_cockpit_setup=>get_default( ).
    ls_set-clean_keep = 3.
    ls_set-clean_mode = /z2ui5/cl_cockpit_setup=>cs_clean-framework.
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = /z2ui5/cl_cockpit_exit=>get_draft_keep( ls_set ) ).
    ls_set-clean_mode = /z2ui5/cl_cockpit_setup=>cs_clean-app_switch.
    cl_abap_unit_assert=>assert_equals( exp = 3
                                        act = /z2ui5/cl_cockpit_exit=>get_draft_keep( ls_set ) ).
    ls_set-clean_mode = /z2ui5/cl_cockpit_setup=>cs_clean-never.
    cl_abap_unit_assert=>assert_equals( exp = 0
                                        act = /z2ui5/cl_cockpit_exit=>get_draft_keep( ls_set ) ).

  ENDMETHOD.

ENDCLASS.
