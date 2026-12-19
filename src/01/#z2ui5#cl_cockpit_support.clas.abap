"! <p class="shorttext synchronized">admin cockpit - support popup</p>
"!
"! The support button of an app opens it - one line in the app (or its base
"! class):
"!   client-&gt;nav_app_call( z2ui5_cl_cockpit_support=&gt;factory( ) ).
"! The user describes the problem in a few words; the report reaches the
"! shift leads of the location and the administrators in the desk
"! (z2ui5_cl_cockpit_desk) with the app, the session to take over and the
"! last actions of the user. Below, the user's own reports with their state
"! and the messages of the shift lead, to answer them. Close returns to the
"! app.
CLASS /z2ui5/cl_cockpit_support DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES /z2ui5/if_app.

    TYPES:
      BEGIN OF ty_s_own,
        id         TYPE string,
        title      TYPE string,
        created    TYPE string,
        info       TYPE string,
        info_state TYPE string,
      END OF ty_s_own.
    TYPES ty_t_own TYPE STANDARD TABLE OF ty_s_own WITH DEFAULT KEY.

    DATA report_text TYPE string.
    DATA intro_text TYPE string.
    DATA t_own TYPE ty_t_own.
    DATA own_title TYPE string.
    DATA t_msg TYPE /z2ui5/cl_cockpit_problem=>ty_t_msg.
    DATA chat_shown TYPE abap_bool.
    DATA chat_title TYPE string.
    DATA reply_text TYPE string.

    "! The support popup.
    "! @parameter app   | the app it is opened from - found by itself when empty
    "! @parameter event | what the user did last, if the app knows it
    CLASS-METHODS factory
      IMPORTING
        app           TYPE clike OPTIONAL
        event         TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/cl_cockpit_support.

    "! A report as a line of the own list.
    CLASS-METHODS own_of
      IMPORTING
        is_problem    TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem
      RETURNING
        VALUE(result) TYPE ty_s_own.

  PROTECTED SECTION.

    " app state, not shown - PROTECTED, the transpiled runtime does not
    " reach PRIVATE attributes when it serializes the app
    DATA client TYPE REF TO /z2ui5/if_client.
    DATA app TYPE string.
    DATA event TYPE string.
    DATA draft_id TYPE string.
    DATA chat_id TYPE string.

  PRIVATE SECTION.

    METHODS on_init.
    METHODS on_event.
    METHODS on_send.
    METHODS on_reply.
    METHODS load_own.
    METHODS load_chat.
    METHODS view_display.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_support IMPLEMENTATION.

  METHOD factory.

    CREATE OBJECT result.
    result->app = to_upper( app ).
    result->event = event.

  ENDMETHOD.

  METHOD own_of.
    DATA lv_rest TYPE string.
    DATA temp3 TYPE /z2ui5/cl_cockpit_support=>ty_s_own-info.
    DATA temp4 TYPE /z2ui5/cl_cockpit_support=>ty_s_own-info_state.

    result-id = is_problem-id.
    result-title = is_problem-text.
    SPLIT result-title AT |\n| INTO result-title lv_rest ##NEEDED.
    IF result-title IS INITIAL.
      result-title = |Error in { is_problem-app }|.
    ELSEIF strlen( result-title ) > 80.
      result-title = |{ substring( val = result-title
                                   len = 77 ) }...|.
    ENDIF.
    result-created = |{ is_problem-created } UTC, { is_problem-app }|.
    CASE is_problem-state.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-new.
        temp3 = `Sent`.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-progress.
        temp3 = `In progress`.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-done.
        temp3 = `Done`.
      WHEN OTHERS.
        temp3 = is_problem-state.
    ENDCASE.
    result-info = temp3.
    CASE is_problem-state.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-progress.
        temp4 = `Warning`.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-done.
        temp4 = `Success`.
      WHEN OTHERS.
        temp4 = `None`.
    ENDCASE.
    result-info_state = temp4.
    IF is_problem-unread_user = abap_true.
      result-info = |{ result-info } - new answer|.
      result-info_state = `Information`.
    ENDIF.

  ENDMETHOD.

  METHOD /z2ui5/if_app~main.

    me->client = client.
    IF client->check_on_init( ) IS NOT INITIAL.
      on_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ) IS NOT INITIAL.
      view_display( ).
    ELSEIF client->check_on_event( ) IS NOT INITIAL.
      on_event( ).
    ENDIF.

  ENDMETHOD.

  METHOD on_init.
          DATA lo_app TYPE REF TO /z2ui5/if_app.
    DATA temp5 TYPE string.

    TRY.
        draft_id = client->get( )-s_draft-id_prev_app.
        IF app IS INITIAL AND draft_id IS NOT INITIAL.
          lo_app = client->get_app( draft_id ).
          app = cl_abap_typedescr=>describe_by_object_ref( lo_app )->get_relative_name( ).
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
        " reported without the app
    ENDTRY.
    IF app IS NOT INITIAL.
      temp5 = | { app }|.
    ELSE.
      CLEAR temp5.
    ENDIF.
    intro_text = |What does not work? The shift lead sees your report with the app| &&
                 |{ temp5 } and your last steps, and can answer here.|.
    load_own( ).

  ENDMETHOD.

  METHOD on_event.

    CASE client->get_event( ).
      WHEN `SEND`.
        on_send( ).
      WHEN `OPEN`.
        chat_id = client->get_event_arg( ).
        load_chat( ).
        view_display( ).
      WHEN `REPLY`.
        on_reply( ).
      WHEN `CLOSE`.
        client->popup_destroy( ).
        client->nav_app_leave( ).
    ENDCASE.

  ENDMETHOD.

  METHOD on_send.
        DATA temp6 TYPE /z2ui5/cl_cockpit_problem=>ty_s_new.
        DATA lx TYPE REF TO cx_root.

    IF condense( report_text ) = ``.
      client->message_toast_display( `Please describe the problem first` ).
      RETURN.
    ENDIF.
    TRY.
        CLEAR temp6.
        temp6-uname = sy-uname.
        temp6-app = app.
        temp6-event = event.
        temp6-draft_id = draft_id.
        temp6-location = /z2ui5/cl_cockpit_track=>get_location( draft_id = draft_id app = app ).
        temp6-kind = /z2ui5/cl_cockpit_problem=>cs_kind-user.
        temp6-text = report_text.
        /z2ui5/cl_cockpit_problem=>create( temp6 ).
        COMMIT WORK.
        CLEAR report_text.
        client->message_toast_display( `Thank you - your report was sent` ).
      CATCH cx_root INTO lx.
        client->message_box_display( text = |The report could not be saved: { lx->get_text( ) }|
                                     type = `error` ).
    ENDTRY.
    load_own( ).
    view_display( ).

  ENDMETHOD.

  METHOD on_reply.

    " only to an own report - the id comes from the browser
    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
        DATA lx TYPE REF TO cx_root.
    ls_problem = /z2ui5/cl_cockpit_problem=>get( chat_id ).
    IF ls_problem-uname <> to_upper( sy-uname ) OR condense( reply_text ) = ``.
      RETURN.
    ENDIF.
    TRY.
        /z2ui5/cl_cockpit_problem=>add_message( id         = chat_id
                                               text       = reply_text
                                               check_lead = abap_false ).
        COMMIT WORK.
        CLEAR reply_text.
      CATCH cx_root INTO lx.
        client->message_box_display( text = |The answer could not be saved: { lx->get_text( ) }|
                                     type = `error` ).
    ENDTRY.
    load_chat( ).
    view_display( ).

  ENDMETHOD.

  METHOD load_own.
    DATA temp7 TYPE /z2ui5/cl_cockpit_problem=>ty_t_problem.
    DATA ls_problem LIKE LINE OF temp7.
    DATA temp8 TYPE string.

    CLEAR t_own.
    temp7 = /z2ui5/cl_cockpit_problem=>list_own( ).
    LOOP AT temp7 INTO ls_problem TO 20.
      APPEND own_of( ls_problem ) TO t_own.
    ENDLOOP.
    IF t_own IS INITIAL.
      temp8 = `My reports - none yet`.
    ELSE.
      temp8 = |My reports - { lines( t_own ) }, select one to see the answers|.
    ENDIF.
    own_title = temp8.

  ENDMETHOD.

  METHOD load_chat.

    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA ls_own TYPE /z2ui5/cl_cockpit_support=>ty_s_own.
    ls_problem = /z2ui5/cl_cockpit_problem=>get( chat_id ).
    IF ls_problem-uname <> to_upper( sy-uname ).
      CLEAR: chat_id, chat_shown, t_msg.
      RETURN.
    ENDIF.
    t_msg = /z2ui5/cl_cockpit_problem=>get_messages( chat_id ).
    ls_own = own_of( ls_problem ).
    chat_title = |{ ls_own-title } - { ls_own-info }|.
    chat_shown = abap_true.
    /z2ui5/cl_cockpit_problem=>mark_read( id         = chat_id
                                         check_lead = abap_false ).
    COMMIT WORK.
    load_own( ).

  ENDMETHOD.

  METHOD view_display.

    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`        v = `Report a problem`
        )->a( n = `icon`         v = `sap-icon://headset`
        )->a( n = `contentWidth` v = `40rem`
        )->a( n = `resizable`    v = `true` ).

    content = dialog->ele( `content`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMargin` ).

    content->tag( `Text`
        )->a( n = `text` v = client->_bind( intro_text ) ).

    content->tag( `TextArea`
        )->a( n = `value`       v = client->_bind( report_text )
        )->a( n = `placeholder` v = `e.g. the scanner does not take the bin, the list stays empty, ...`
        )->a( n = `rows`        v = `4`
        )->a( n = `width`       v = `100%`
        )->a( n = `class`       v = `sapUiSmallMarginTop` ).

    content->ele( `List`
        )->a( n = `headerText` v = client->_bind( own_title )
        )->a( n = `items`      v = client->_bind( t_own )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `items`
            )->tag( `StandardListItem`
                )->a( n = `title`       v = `{TITLE}`
                )->a( n = `description` v = `{CREATED}`
                )->a( n = `info`        v = `{INFO}`
                )->a( n = `infoState`   v = `{= ${INFO_STATE} || 'None' }`
                )->a( n = `type`        v = `Active`
                )->a( n = `press`       v = client->_event( val = `OPEN` arg = `${ID}` ) ).

    content->ele( `List`
        )->a( n = `headerText` v = client->_bind( chat_title )
        )->a( n = `items`      v = client->_bind( t_msg )
        )->a( n = `visible`    v = client->_bind( chat_shown )
        )->a( n = `noDataText` v = `No answer yet.`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `items`
            )->tag( `FeedListItem`
                )->a( n = `sender`     v = `{UNAME}`
                )->a( n = `text`       v = `{TEXT}`
                )->a( n = `timestamp`  v = `{TIME}`
                )->a( n = `showIcon`   v = `false` ).

    content->tag( `TextArea`
        )->a( n = `value`       v = client->_bind( reply_text )
        )->a( n = `placeholder` v = `Your answer`
        )->a( n = `rows`        v = `2`
        )->a( n = `width`       v = `100%`
        )->a( n = `visible`     v = client->_bind( chat_shown ) ).

    dialog->ele( `buttons`
        )->tag( `Button`
            )->a( n = `text`    v = `Send answer`
            )->a( n = `visible` v = client->_bind( chat_shown )
            )->a( n = `press`   v = client->_event( `REPLY` )
        )->tag( `Button`
            )->a( n = `text`  v = `Send report`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `icon`  v = `sap-icon://paper-plane`
            )->a( n = `press` v = client->_event( `SEND` )
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->_event( `CLOSE` ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
