"! <p class="shorttext synchronized">admin cockpit - roundtrip monitor</p>
"!
"! The one object of the admin cockpit that names the core's monitor hook,
"! and the one place the cockpit hooks into abap2UI5. abap2UI5 finds it on
"! its own (the first implementer of z2ui5_if_ui5_monitor by name) and
"! calls it once per POST roundtrip, after the response is built.
"! Everything else lives in package 01 - this class only maps the
"! structure and forwards: the figures to z2ui5_cl_cockpit_rec, the bodies
"! to z2ui5_cl_cockpit_wire. Both decide by the settings what is persisted
"! and commit it.
CLASS /z2ui5/cl_cockpit_monitor DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /z2ui5/if_ui5_monitor.

  PROTECTED SECTION.

  PRIVATE SECTION.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_monitor IMPLEMENTATION.

  METHOD /z2ui5/if_ui5_monitor~on_roundtrip.

    DATA ls_roundtrip TYPE /z2ui5/cl_cockpit_rec=>ty_s_roundtrip.
    DATA:
      BEGIN OF ls_body,
        body_request  TYPE string,
        body_response TYPE string,
      END OF ls_body.

    TRY.
        " by name: a field the core adds or renames does not break this class
        MOVE-CORRESPONDING is_roundtrip TO ls_roundtrip.
        /z2ui5/cl_cockpit_rec=>record( ls_roundtrip ).
      CATCH cx_root ##NO_HANDLER.
        " a monitor must never break an app
    ENDTRY.

    TRY.
        " the bodies by name too: on an abap2UI5 whose roundtrip carries none
        " this class still activates, and the recorder stays empty
        MOVE-CORRESPONDING is_roundtrip TO ls_body.
        IF ls_body-body_request IS INITIAL.
          RETURN.
        ENDIF.
        " a failed roundtrip has no response body - the 500 is built above
        " the engine. Its error text is what that body renders, chain
        " included, so the recorder reads it the same way
        IF ls_roundtrip-check_error = abap_true.
          /z2ui5/cl_cockpit_wire=>record_bodies( request      = ls_body-body_request
                                                response     = ls_roundtrip-error_text
                                                http_status  = 500
                                                check_sticky = ls_roundtrip-check_sticky
                                                ms_total     = ls_roundtrip-ms_total ).
        ELSE.
          /z2ui5/cl_cockpit_wire=>record_bodies( request      = ls_body-body_request
                                                response     = ls_body-body_response
                                                check_sticky = ls_roundtrip-check_sticky
                                                ms_total     = ls_roundtrip-ms_total ).
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
        " never break a roundtrip because of the recorder
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
