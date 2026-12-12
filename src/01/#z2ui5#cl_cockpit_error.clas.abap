"! <p class="shorttext synchronized">admin cockpit - error popup</p>
"!
"! The popup an app shows for an error it caught - in place of its own:
"!   CATCH cx_root INTO DATA(x).
"!     client-&gt;nav_app_call( z2ui5_cl_cockpit_error=&gt;factory( x ) ).
"! Users see the text of the error, short; the details (the exception
"! chain with classes and source positions) only users who may see them -
"! everybody with err_details ALL, else the administrators and the role
"! ERR_DETAIL (z2ui5_cl_cockpit_exit=&gt;check_details). The error is
"! recorded like a failed roundtrip (z2ui5_cl_cockpit_rec=&gt;record_error),
"! so a caught error shows on the Errors tab too, and the user can report
"! it as a problem (z2ui5_cl_cockpit_problem) with a few words. Close
"! returns to the app.
CLASS /z2ui5/cl_cockpit_error DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES /z2ui5/if_app.

    " the exception chain followed this deep at most
    CONSTANTS c_max_depth TYPE i VALUE 10.

    DATA short_text TYPE string.
    DATA details TYPE string.
    DATA check_details TYPE abap_bool.
    DATA report_text TYPE string.
    DATA report_shown TYPE abap_bool.
    DATA report_btn_shown TYPE abap_bool.
    DATA reported TYPE abap_bool.

    "! The popup for an error.
    "! @parameter x     | the error caught
    "! @parameter app   | the app it happened in - found by itself when empty
    "! @parameter event | the event it happened on
    CLASS-METHODS factory
      IMPORTING
        x             TYPE REF TO cx_root
        app           TYPE clike OPTIONAL
        event         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cockpit_error.

    "! What a user reads: the text of the error, its first line.
    CLASS-METHODS short_of
      IMPORTING
        x             TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

    "! The exception chain: class, text and source position of each.
    CLASS-METHODS details_of
      IMPORTING
        x             TYPE REF TO cx_root
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

    " app state, not shown - PROTECTED, the transpiled runtime does not
    " reach PRIVATE attributes when it serializes the app
    DATA client TYPE REF TO /z2ui5/if_client.
    DATA app TYPE string.
    DATA event TYPE string.
    DATA error_class TYPE string.
    DATA recorded TYPE abap_bool.

  PRIVATE SECTION.

    METHODS on_init.
    METHODS on_event.
    METHODS on_report.
    METHODS view_display.

    "! The draft of the app the popup was called from.
    METHODS caller_draft
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_error IMPLEMENTATION.

  METHOD factory.

    result = NEW #( ).
    result->app = to_upper( app ).
    result->event = event.
    IF x IS NOT BOUND.
      result->short_text = `An error occurred.`.
      RETURN.
    ENDIF.
    result->short_text = short_of( x ).
    result->details = details_of( x ).
    result->error_class = cl_abap_typedescr=>describe_by_object_ref( x )->get_relative_name( ).

  ENDMETHOD.

  METHOD short_of.

    IF x IS NOT BOUND.
      RETURN.
    ENDIF.
    result = x->get_text( ).
    SPLIT result AT |\n| INTO result DATA(lv_rest) ##NEEDED.
    result = condense( result ).
    IF strlen( result ) > 300.
      result = |{ substring( val = result
                             len = 297 ) }...|.
    ENDIF.
    IF result IS INITIAL.
      result = `An error occurred.`.
    ENDIF.

  ENDMETHOD.

  METHOD details_of.

    DATA lv_include TYPE syrepid.
    DATA lv_line TYPE i.

    DATA(lx) = x.
    DO c_max_depth TIMES.
      IF lx IS NOT BOUND.
        EXIT.
      ENDIF.
      DATA(lv_class) = cl_abap_typedescr=>describe_by_object_ref( lx )->get_relative_name( ).
      CLEAR: lv_include, lv_line.
      TRY.
          lx->get_source_position( IMPORTING include_name = lv_include
                                             source_line  = lv_line ).
        CATCH cx_root ##NO_HANDLER.
          " no position - the class and the text are enough
      ENDTRY.
      DATA(lv_entry) = |{ lv_class }: { lx->get_text( ) }| &&
                       |{ COND #( WHEN lv_include IS NOT INITIAL THEN |\n    at { lv_include } line { lv_line }| ) }|.
      result = COND #( WHEN result IS INITIAL THEN lv_entry ELSE |{ result }\ncaused by { lv_entry }| ).
      lx = lx->previous.
    ENDDO.

  ENDMETHOD.

  METHOD /z2ui5/if_app~main.

    me->client = client.
    IF client->check_on_init( ).
      on_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ).
      view_display( ).
    ELSEIF client->check_on_event( ).
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_init.

    check_details = /z2ui5/cl_cockpit_exit=>check_details( ).
    report_btn_shown = abap_true.
    DATA(lv_draft) = caller_draft( ).
    IF app IS INITIAL AND lv_draft IS NOT INITIAL.
      TRY.
          DATA(lo_app) = client->get_app( lv_draft ).
          app = cl_abap_typedescr=>describe_by_object_ref( lo_app )->get_relative_name( ).
        CATCH cx_root ##NO_HANDLER.
          " recorded without the app
      ENDTRY.
    ENDIF.
    IF recorded = abap_true.
      RETURN.
    ENDIF.
    recorded = abap_true.
    /z2ui5/cl_cockpit_rec=>record_error( VALUE #( app         = app
                                                 event       = event
                                                 draft_id    = lv_draft
                                                 uname       = sy-uname
                                                 error_text  = details
                                                 error_class = error_class
                                                 location    = /z2ui5/cl_cockpit_track=>get_location( draft_id = lv_draft
                                                                                                     app      = app ) ) ).
    COMMIT WORK.

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `REPORT_OPEN`.
        report_shown = abap_true.
        report_btn_shown = abap_false.
        view_display( ).
      WHEN `REPORT_SEND`.
        on_report( ).
      WHEN `CLOSE`.
        client->popup_destroy( ).
        client->nav_app_leave( ).
    ENDCASE.

  ENDMETHOD.

  METHOD on_report.

    IF reported = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_draft) = caller_draft( ).
    TRY.
        /z2ui5/cl_cockpit_problem=>create( VALUE #( uname      = sy-uname
                                                   app        = app
                                                   event      = event
                                                   draft_id   = lv_draft
                                                   location   = /z2ui5/cl_cockpit_track=>get_location( draft_id = lv_draft
                                                                                                      app      = app )
                                                   kind       = /z2ui5/cl_cockpit_problem=>cs_kind-error
                                                   text       = report_text
                                                   error_text = COND #( WHEN details IS INITIAL THEN short_text ELSE details ) ) ).
        COMMIT WORK.
        reported = abap_true.
        report_shown = abap_false.
        client->message_toast_display( `Thank you - your report was sent` ).
      CATCH cx_root INTO DATA(lx).
        client->message_box_display( text = |The report could not be saved: { lx->get_text( ) }|
                                     type = `error` ).
    ENDTRY.
    view_display( ).

  ENDMETHOD.

  METHOD caller_draft.

    TRY.
        result = client->get( )-s_draft-id_prev_app.
      CATCH cx_root ##NO_HANDLER.
        " no caller known
    ENDTRY.

  ENDMETHOD.

  METHOD view_display.

    DATA(popup) = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    DATA(dialog) = popup->ele( `Dialog`
        )->a( n = `title`        v = `Error`
        )->a( n = `state`        v = `Error`
        )->a( n = `contentWidth` v = `40rem`
        )->a( n = `resizable`    v = `true` ).

    DATA(content) = dialog->ele( `content`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMargin` ).

    content->tag( `Text`
        )->a( n = `text` v = client->_bind( short_text ) ).

    content->ele( `Panel`
        )->a( n = `headerText` v = `Details`
        )->a( n = `expandable` v = `true`
        )->a( n = `visible`    v = client->_bind( check_details )
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->tag( `Text`
            )->a( n = `text`             v = client->_bind( details )
            )->a( n = `renderWhitespace` v = `true` ).

    content->tag( `TextArea`
        )->a( n = `value`       v = client->_bind( report_text )
        )->a( n = `placeholder` v = `What did you do before the error? What did you expect?`
        )->a( n = `rows`        v = `4`
        )->a( n = `width`       v = `100%`
        )->a( n = `visible`     v = client->_bind( report_shown )
        )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = `Your report was sent - the shift lead sees it with the app and your last steps.`
        )->a( n = `type`     v = `Success`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( reported )
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).

    dialog->ele( `buttons`
        )->tag( `Button`
            )->a( n = `text`    v = `Report problem`
            )->a( n = `icon`    v = `sap-icon://feedback`
            )->a( n = `visible` v = client->_bind( report_btn_shown )
            )->a( n = `press`   v = client->_event( `REPORT_OPEN` )
        )->tag( `Button`
            )->a( n = `text`    v = `Send`
            )->a( n = `type`    v = `Emphasized`
            )->a( n = `visible` v = client->_bind( report_shown )
            )->a( n = `press`   v = client->_event( `REPORT_SEND` )
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->_event( `CLOSE` ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
