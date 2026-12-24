"! The security traffic light, evaluated from given configuration
"! structures - the framework is not asked.
CLASS ltcl_checks DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    DATA ms_get TYPE /z2ui5/if_ui5_exit=>ty_s_http_config.
    DATA ms_post TYPE /z2ui5/if_ui5_exit=>ty_s_http_config_post.

    METHODS setup.

    METHODS current_addons FOR TESTING.
    METHODS secure_config_is_green FOR TESTING.
    METHODS csrf_off FOR TESTING.
    METHODS error_details_shown FOR TESTING.
    METHODS csp_unsafe_eval FOR TESTING.
    METHODS csp_unsafe_inline FOR TESTING.
    METHODS csp_missing FOR TESTING.
    METHODS csp_in_header_counts FOR TESTING.
    METHODS csp_wildcard_host FOR TESTING.
    METHODS csp_directive_exact FOR TESTING.
    METHODS csp_every_policy FOR TESTING.
    METHODS headers_missing FOR TESTING.
    METHODS long_expiry FOR TESTING.
    METHODS drafts_pruned FOR TESTING.
    METHODS agent_not_installed FOR TESTING.
    METHODS agent_disabled FOR TESTING.
    METHODS agent_without_admin FOR TESTING.
    METHODS agent_allows_all FOR TESTING.
    METHODS agent_without_apps FOR TESTING.
    METHODS agent_set_up FOR TESTING.

    METHODS check
      IMPORTING
        id            TYPE string
        it_check      TYPE /z2ui5/cl_cockpit_inst=>ty_t_check OPTIONAL
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cockpit_inst=>ty_s_check.

ENDCLASS.


CLASS ltcl_checks IMPLEMENTATION.

  METHOD setup.
    DATA temp1 TYPE /z2ui5/if_client=>ty_t_name_value.
    DATA temp2 LIKE LINE OF temp1.

    " what the framework's defaults amount to, served from the own host
    ms_get-src = `/sap/public/bc/ui5_ui5/resources/sap-ui-core.js`.
    ms_get-content_security_policy = `<meta http-equiv="Content-Security-Policy" content="default-src 'self'; ` &&
                                     `script-src 'self' 'wasm-unsafe-eval'; style-src 'self' 'unsafe-inline'">`.
    CLEAR temp1.
    temp2-n = `X-Content-Type-Options`.
    temp2-v = `nosniff`.
    INSERT temp2 INTO TABLE temp1.
    temp2-n = `X-Frame-Options`.
    temp2-v = `SAMEORIGIN`.
    INSERT temp2 INTO TABLE temp1.
    temp2-n = `Referrer-Policy`.
    temp2-v = `strict-origin-when-cross-origin`.
    INSERT temp2 INTO TABLE temp1.
    temp2-n = `Permissions-Policy`.
    temp2-v = `camera=()`.
    INSERT temp2 INTO TABLE temp1.
    temp2-n = `Strict-Transport-Security`.
    temp2-v = `max-age=31536000`.
    INSERT temp2 INTO TABLE temp1.
    ms_get-t_security_header = temp1.
    ms_post-check_csrf_active          = abap_true.
    ms_post-check_hide_error_details   = abap_true.
    ms_post-check_trust_forwarded_host = abap_false.
    ms_post-draft_exp_time_in_hours    = 4.

  ENDMETHOD.

  METHOD check.

    DATA lt_check LIKE it_check.
    DATA temp3 TYPE /z2ui5/cl_cockpit_inst=>ty_s_check.
    DATA temp4 TYPE /z2ui5/cl_cockpit_inst=>ty_s_check.
    lt_check = it_check.
    IF lt_check IS INITIAL.
      lt_check = /z2ui5/cl_cockpit_inst=>evaluate_config( is_get  = ms_get
                                                         is_post = ms_post ).
    ENDIF.
    CLEAR temp3.
    READ TABLE lt_check INTO temp4 WITH KEY id = id.
    IF sy-subrc = 0.
      temp3 = temp4.
    ENDIF.
    result = temp3. "#EC CI_SORTSEQ

  ENDMETHOD.

  METHOD current_addons.
    DATA lt_addons TYPE /z2ui5/cl_cockpit_inst=>ty_t_addon.
    DATA temp1 TYPE xsdboolean.
    DATA temp3 LIKE sy-subrc.
    DATA temp4 LIKE sy-subrc.
    DATA temp5 LIKE sy-tabix.
    DATA temp2 TYPE xsdboolean.
    DATA temp7 LIKE sy-subrc.
    DATA temp9 LIKE sy-subrc.
    DATA temp10 LIKE sy-tabix.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lt_addons.
    DATA temp6 LIKE sy-tabix.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lt_addons.
    DATA temp8 LIKE sy-tabix.
    lt_addons = /z2ui5/cl_cockpit_inst=>get_addons( ).
    temp4 = sy-subrc.
    temp5 = sy-tabix.
    READ TABLE lt_addons WITH KEY name = `ui-toolkit` TRANSPORTING NO FIELDS.
    temp3 = sy-subrc.
    sy-subrc = temp4.
    sy-tabix = temp5.
    temp1 = boolc( temp3 = 0 ).
    cl_abap_unit_assert=>assert_true( temp1 ).
    temp9 = sy-subrc.
    temp10 = sy-tabix.
    READ TABLE lt_addons WITH KEY name = `app-interface-monitor` TRANSPORTING NO FIELDS.
    temp7 = sy-subrc.
    sy-subrc = temp9.
    sy-tabix = temp10.
    temp2 = boolc( temp7 = 0 ).
    cl_abap_unit_assert=>assert_true( temp2 ).
    temp6 = sy-tabix.
    READ TABLE lt_addons WITH KEY name = `app-basis-tools` ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp5>-kind
                                        exp = `developer tool` ).
    temp8 = sy-tabix.
    READ TABLE lt_addons WITH KEY name = `headless-frontend` ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp7>-url
                                        exp = `https://github.com/abap2UI5/headless-frontend` ).
  ENDMETHOD.

  METHOD secure_config_is_green.

    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.
    DATA ls_check LIKE LINE OF lt_check.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_config( is_get  = ms_get
                                                             is_post = ms_post ).
    LOOP AT lt_check INTO ls_check.
      cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-ok
                                          act = ls_check-status
                                          msg = |{ ls_check-id }: { ls_check-value }| ).
      cl_abap_unit_assert=>assert_equals( exp = `sap-icon://status-positive`
                                          act = ls_check-icon ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( exp = 11
                                        act = lines( lt_check ) ).

  ENDMETHOD.

  METHOD csrf_off.
    DATA ls_check TYPE /z2ui5/cl_cockpit_inst=>ty_s_check.

    ms_post-check_csrf_active = abap_false.
    ls_check = check( `CSRF` ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-error
                                        act = ls_check-status ).
    cl_abap_unit_assert=>assert_equals( exp = `off`
                                        act = ls_check-value ).

  ENDMETHOD.

  METHOD error_details_shown.

    ms_post-check_hide_error_details = abap_false.
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = check( `ERROR_DETAILS` )-status ).

  ENDMETHOD.

  METHOD csp_unsafe_eval.

    REPLACE `script-src 'self'` IN ms_get-content_security_policy WITH `script-src 'self' 'unsafe-eval'`.
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = check( `CSP_EVAL` )-status ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-ok
                                        act = check( `CSP_INLINE` )-status ).

  ENDMETHOD.

  METHOD csp_unsafe_inline.

    " 'unsafe-inline' in style-src is fine, in script-src it is not
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-ok
                                        act = check( `CSP_INLINE` )-status ).
    REPLACE `script-src 'self'` IN ms_get-content_security_policy WITH `script-src 'self' 'unsafe-inline'`.
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-error
                                        act = check( `CSP_INLINE` )-status ).

  ENDMETHOD.

  METHOD csp_missing.
    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.

    CLEAR ms_get-content_security_policy.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_config( is_get  = ms_get
                                                             is_post = ms_post ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-error
                                        act = check( id       = `CSP`
                                                     it_check = lt_check )-status ).
    cl_abap_unit_assert=>assert_initial( check( id       = `CSP_EVAL`
                                                it_check = lt_check ) ).

  ENDMETHOD.

  METHOD csp_in_header_counts.
    DATA temp9 TYPE /z2ui5/if_client=>ty_s_name_value.
    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.

    CLEAR ms_get-content_security_policy.
    CLEAR temp9.
    temp9-n = `Content-Security-Policy`.
    temp9-v = `default-src 'self'; script-src 'self' 'unsafe-eval'`.
    APPEND temp9 TO ms_get-t_security_header.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_config( is_get  = ms_get
                                                             is_post = ms_post ).
    cl_abap_unit_assert=>assert_initial( check( id       = `CSP`
                                                it_check = lt_check ) ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = check( id       = `CSP_EVAL`
                                                     it_check = lt_check )-status ).

  ENDMETHOD.

  METHOD csp_wildcard_host.

    REPLACE `script-src 'self'` IN ms_get-content_security_policy WITH `script-src 'self' https://cdn.jsdelivr.net`.
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = check( `CSP_HOSTS` )-status ).

  ENDMETHOD.

  METHOD csp_directive_exact.

    " script-src-elem is not script-src, and the meta tag's content only
    DATA lv_csp TYPE string.
    lv_csp = `<meta http-equiv="Content-Security-Policy" content="script-src-elem 'unsafe-inline'; ` &&
                   `Script-Src 'self'; script-src 'unsafe-eval'">`.
    cl_abap_unit_assert=>assert_equals( exp = ` Script-Src 'self' `
                                        act = /z2ui5/cl_cockpit_inst=>csp_directive( csp       = lv_csp
                                                                                    directive = `script-src` ) ).
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_inst=>csp_directive( csp       = `default-src 'self'`
                                                                               directive = `script-src` ) ).

  ENDMETHOD.

  METHOD csp_every_policy.

    " the meta tag forbids what the header allows - the script does not run
    DATA temp10 TYPE /z2ui5/if_client=>ty_s_name_value.
    CLEAR temp10.
    temp10-n = `Content-Security-Policy`.
    temp10-v = `script-src 'self' 'unsafe-inline' 'unsafe-eval'`.
    APPEND temp10 TO ms_get-t_security_header.
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-ok
                                        act = check( `CSP_INLINE` )-status ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-ok
                                        act = check( `CSP_EVAL` )-status ).

    " a policy that says nothing about scripts allows every one of them
    ms_get-content_security_policy = `<meta http-equiv="Content-Security-Policy" content="style-src 'self'">`.
    CLEAR ms_get-t_security_header.
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-error
                                        act = check( `CSP_INLINE` )-status ).

  ENDMETHOD.

  METHOD headers_missing.
    DATA ls_check TYPE /z2ui5/cl_cockpit_inst=>ty_s_check.

    DELETE ms_get-t_security_header WHERE n = `X-Frame-Options`.
    ls_check = check( `HEADERS` ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = ls_check-status ).
    cl_abap_unit_assert=>assert_equals( exp = `missing: x-frame-options`
                                        act = ls_check-value ).

  ENDMETHOD.

  METHOD long_expiry.

    ms_post-draft_exp_time_in_hours = 48.
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = check( `EXPIRY` )-status ).

  ENDMETHOD.

  METHOD drafts_pruned.

    " by name - the released abap2UI5 the cockpit builds on has no such setting
    FIELD-SYMBOLS <keep> TYPE any.
    DATA ls_check TYPE /z2ui5/cl_cockpit_inst=>ty_s_check.
    ASSIGN COMPONENT `DRAFT_KEEP_PER_CHAIN` OF STRUCTURE ms_post TO <keep>.
    IF <keep> IS NOT ASSIGNED.
      RETURN.
    ENDIF.
    <keep> = 2.
    ls_check = check( `SESSIONS` ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-info
                                        act = ls_check-status ).
    cl_abap_unit_assert=>assert_equals( exp = `newest 2 drafts per session`
                                        act = ls_check-value ).

  ENDMETHOD.

  METHOD agent_not_installed.

    DATA ls_agent TYPE /z2ui5/cl_cockpit_agent=>ty_s_setup.
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_inst=>evaluate_agent( ls_agent ) ).

  ENDMETHOD.

  METHOD agent_disabled.

    DATA temp11 TYPE /z2ui5/cl_cockpit_agent=>ty_s_setup.
    DATA ls_agent LIKE temp11.
    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.
    CLEAR temp11.
    temp11-installed = abap_true.
    temp11-readable = abap_true.
    ls_agent = temp11.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_agent( ls_agent ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-ok
                                        act = check( id       = `AGENT`
                                                     it_check = lt_check )-status ).

  ENDMETHOD.

  METHOD agent_without_admin.

    DATA temp12 TYPE /z2ui5/cl_cockpit_agent=>ty_s_setup.
    DATA ls_agent LIKE temp12.
    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.
    CLEAR temp12.
    temp12-installed = abap_true.
    temp12-readable = abap_true.
    temp12-enabled = abap_true.
    temp12-opted_in = 3.
    ls_agent = temp12.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_agent( ls_agent ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-error
                                        act = check( id       = `AGENT`
                                                     it_check = lt_check )-status ).

  ENDMETHOD.

  METHOD agent_allows_all.

    DATA temp13 TYPE /z2ui5/cl_cockpit_agent=>ty_s_setup.
    DATA ls_agent LIKE temp13.
    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.
    CLEAR temp13.
    temp13-installed = abap_true.
    temp13-readable = abap_true.
    temp13-enabled = abap_true.
    temp13-admins = 1.
    temp13-app_rules = 1.
    temp13-allow_all = abap_true.
    ls_agent = temp13.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_agent( ls_agent ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = check( id       = `AGENT`
                                                     it_check = lt_check )-status ).

  ENDMETHOD.

  METHOD agent_without_apps.

    DATA temp14 TYPE /z2ui5/cl_cockpit_agent=>ty_s_setup.
    DATA ls_agent LIKE temp14.
    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.
    DATA ls_check TYPE /z2ui5/cl_cockpit_inst=>ty_s_check.
    CLEAR temp14.
    temp14-installed = abap_true.
    temp14-readable = abap_true.
    temp14-enabled = abap_true.
    temp14-admins = 1.
    ls_agent = temp14.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_agent( ls_agent ).
    ls_check = check( id       = `AGENT`
                            it_check = lt_check ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-warn
                                        act = ls_check-status ).
    cl_abap_unit_assert=>assert_equals( exp = `enabled, no app reachable`
                                        act = ls_check-value ).

  ENDMETHOD.

  METHOD agent_set_up.

    DATA temp15 TYPE /z2ui5/cl_cockpit_agent=>ty_s_setup.
    DATA ls_agent LIKE temp15.
    DATA lt_check TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.
    CLEAR temp15.
    temp15-installed = abap_true.
    temp15-readable = abap_true.
    temp15-enabled = abap_true.
    temp15-admins = 2.
    temp15-opted_in = 1.
    ls_agent = temp15.
    lt_check = /z2ui5/cl_cockpit_inst=>evaluate_agent( ls_agent ).
    cl_abap_unit_assert=>assert_equals( exp = /z2ui5/cl_cockpit_inst=>cs_status-info
                                        act = check( id       = `AGENT`
                                                     it_check = lt_check )-status ).

  ENDMETHOD.

ENDCLASS.
