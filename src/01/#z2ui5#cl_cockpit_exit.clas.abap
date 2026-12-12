"! <p class="shorttext synchronized">admin cockpit - user exit settings</p>
"!
"! What the cockpit's settings ask of abap2UI5 itself - one line in the
"! installation's user exit, in z2ui5_if_ui5_exit~set_config_http_post:
"!   z2ui5_cl_cockpit_exit=&gt;apply( CHANGING cs_config = cs_config ).
"! It switches the monitor on (off with recording mode OFF), sets the draft
"! window of a session (clean_mode NEVER keeps every draft until it expires,
"! the other modes keep clean_keep per chain) and, with err_details LISTED,
"! hides the error details from every user without the role ERR_DETAIL.
"! Never raises: a failure leaves cs_config as the exit had it.
CLASS /z2ui5/cl_cockpit_exit DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    "! Apply the cockpit's settings to the framework's configuration.
    CLASS-METHODS apply
      CHANGING
        cs_config TYPE /z2ui5/if_ui5_exit=>ty_s_http_config_post.

    "! Whether a user sees the details of an error - every user with
    "! err_details ALL, else the administrators and the role ERR_DETAIL.
    CLASS-METHODS check_details
      IMPORTING
        uname         TYPE clike DEFAULT sy-uname
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The draft window for abap2UI5 - 0 with clean_mode NEVER.
    CLASS-METHODS get_draft_keep
      IMPORTING
        is_set        TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings
      RETURNING
        VALUE(result) TYPE i.

    "! The decision of check_details( ) without a lookup.
    "! @parameter err_details | the setting, ALL or LISTED
    "! @parameter check_admin | the user is an administrator of the cockpit
    "! @parameter check_role  | the user has the role ERR_DETAIL
    CLASS-METHODS decide_details
      IMPORTING
        err_details   TYPE clike
        check_admin   TYPE abap_bool
        check_role    TYPE abap_bool
      RETURNING
        VALUE(result) TYPE abap_bool.

  PROTECTED SECTION.

  PRIVATE SECTION.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_exit IMPLEMENTATION.

  METHOD apply.

    DATA ls_config LIKE cs_config.
        DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
        DATA temp1 TYPE xsdboolean.
          DATA temp2 TYPE xsdboolean.
    ls_config = cs_config.
    TRY.
        ls_set = /z2ui5/cl_cockpit_setup=>get( ).
        temp1 = boolc( ls_set-mode <> /z2ui5/cl_cockpit_setup=>cs_mode-off ).
        ls_config-check_monitor_active = temp1.
        ls_config-draft_keep_per_chain = get_draft_keep( ls_set ).
        IF ls_set-err_details = /z2ui5/cl_cockpit_setup=>cs_details-listed.
          temp2 = boolc( check_details( ) = abap_false ).
          ls_config-check_hide_error_details = temp2.
        ENDIF.
        cs_config = ls_config.
      CATCH cx_root ##NO_HANDLER.
        " the exit as the installation had it
    ENDTRY.

  ENDMETHOD.

  METHOD check_details.
        DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
        DATA lv_user TYPE string.
        DATA lt_admin TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
        DATA lt_scope TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
        DATA temp3 TYPE xsdboolean.
        DATA temp1 LIKE sy-subrc.
        DATA temp2 TYPE xsdboolean.

    TRY.
        ls_set = /z2ui5/cl_cockpit_setup=>get( ).
        IF ls_set-err_details <> /z2ui5/cl_cockpit_setup=>cs_details-listed.
          result = abap_true.
          RETURN.
        ENDIF.
        lv_user = to_upper( condense( uname ) ).
        lt_admin = /z2ui5/cl_cockpit_setup=>get_admins( ).
        lt_scope = /z2ui5/cl_cockpit_setup=>get_scopes( role  = /z2ui5/cl_cockpit_setup=>cs_role-detail
                                                             uname = lv_user ).
        READ TABLE lt_admin WITH KEY table_line = lv_user TRANSPORTING NO FIELDS.
        temp1 = sy-subrc.
        temp3 = boolc( temp1 = 0 ).
        temp2 = boolc( lt_scope IS NOT INITIAL ).
        result = decide_details( err_details = ls_set-err_details
                                 check_admin = temp3
                                 check_role  = temp2 ).
      CATCH cx_root.
        " no settings to go by - the safe answer
        result = abap_false.
    ENDTRY.

  ENDMETHOD.

  METHOD decide_details.
    DATA temp4 TYPE xsdboolean.

    IF err_details <> /z2ui5/cl_cockpit_setup=>cs_details-listed.
      result = abap_true.
      RETURN.
    ENDIF.
    temp4 = boolc( check_admin = abap_true OR check_role = abap_true ).
    result = temp4.

  ENDMETHOD.

  METHOD get_draft_keep.

    IF is_set-clean_mode = /z2ui5/cl_cockpit_setup=>cs_clean-never.
      result = 0.
      RETURN.
    ENDIF.
    result = is_set-clean_keep.

  ENDMETHOD.

ENDCLASS.
