"! <p class="shorttext synchronized">admin cockpit - problem desk</p>
"!
"! Where the reported problems are worked on (z2ui5_cl_cockpit_problem) -
"! started on its own (app_start=Z2UI5_CL_COCKPIT_DESK) or from the
"! cockpit's Overview. Two views:
"! - Shift lead: the users of role LEAD (Settings tab) see the problems of
"!   their locations (scope * for all), answer the user, set the state,
"!   take the session over and create a ticket.
"! - Admin: the cockpit's administrators see all problems, those done too,
"!   the error details and the debugging hint - and can switch to the
"!   shift lead's view.
"! Taking a session over copies the user's draft into one of the own user
"! (z2ui5_cl_cockpit_draft=&gt;copy_draft) and opens it in a new tab: the app
"! in the state the user left it, run with the own user's authorizations.
"! The user's session stays untouched. Every takeover is in the change log.
CLASS /z2ui5/cl_cockpit_desk DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES /z2ui5/if_app.

    CONSTANTS:
      BEGIN OF cs_view,
        lead  TYPE string VALUE `LEAD`,
        admin TYPE string VALUE `ADMIN`,
      END OF cs_view.

    " the list refreshes itself this often while the desk is open
    CONSTANTS c_refresh_ms TYPE i VALUE 60000.

    TYPES:
      BEGIN OF ty_s_row,
        id         TYPE string,
        created    TYPE string,
        uname      TYPE string,
        app        TYPE string,
        location   TYPE string,
        title      TYPE string,
        state_text TYPE string,
        state      TYPE string,
        kind       TYPE string,
        assigned   TYPE string,
        ticket     TYPE string,
        unread     TYPE string,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_detail,
        title      TYPE string,
        info       TYPE string,
        text       TYPE string,
        error_text TYPE string,
        actions    TYPE string,
        ticket     TYPE string,
        ticket_url TYPE string,
        link       TYPE string,
        link_text  TYPE string,
      END OF ty_s_detail.

    DATA view_mode TYPE string.
    DATA admin_shown TYPE abap_bool.
    DATA show_done TYPE abap_bool.
    DATA t_row TYPE ty_t_row.
    DATA list_title TYPE string.
    DATA scope_text TYPE string.
    DATA s_detail TYPE ty_s_detail.
    DATA t_msg TYPE /z2ui5/cl_cockpit_problem=>ty_t_msg.
    DATA reply_text TYPE string.
    DATA error_shown TYPE abap_bool.
    DATA actions_shown TYPE abap_bool.
    DATA link_shown TYPE abap_bool.
    DATA can_progress TYPE abap_bool.
    DATA can_done TYPE abap_bool.
    DATA can_reopen TYPE abap_bool.
    DATA can_takeover TYPE abap_bool.
    DATA can_debug TYPE abap_bool.
    DATA can_ticket TYPE abap_bool.

    "! The state of a problem as text and value state.
    CLASS-METHODS state_of
      IMPORTING
        state  TYPE clike
      EXPORTING
        text   TYPE string
        vstate TYPE string.

    "! The link of an app state with another draft id - the takeover link.
    "! Without an app state in href, the state is added.
    CLASS-METHODS link_for
      IMPORTING
        href          TYPE string
        draft_id      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The part of val before the first sep - all of val without sep,
    "! empty for an empty val (where segment( ) raises).
    CLASS-METHODS head_of
      IMPORTING
        val           TYPE clike
        sep           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

    " app state, not shown - PROTECTED, the transpiled runtime does not
    " reach PRIVATE attributes when it serializes the app
    DATA client TYPE REF TO /z2ui5/if_client.
    " decided again on every roundtrip, never from the browser
    DATA check_admin TYPE abap_bool.
    DATA check_details TYPE abap_bool.
    DATA t_scope TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA selected_id TYPE string.

  PRIVATE SECTION.

    "! Whether the user may use the desk - and with which scope.
    METHODS check_access
      RETURNING
        VALUE(result) TYPE abap_bool.

    METHODS on_event.
    METHODS on_event_detail
      RAISING
        cx_static_check.
    METHODS on_takeover
      IMPORTING
        check_debug TYPE abap_bool
      RAISING
        cx_static_check.
    METHODS on_ticket.
    METHODS load_list.
    METHODS load_detail.

    "! The problem selected, when the user may see it - else empty.
    METHODS get_selected
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.

    METHODS view_display.
    METHODS view_table
      IMPORTING
        io_parent TYPE REF TO /z2ui5/cl_ui5_view_builder.
    METHODS view_no_auth.
    METHODS popup_detail.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_desk IMPLEMENTATION.

  METHOD state_of.

    CLEAR: text, vstate.
    CASE state.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-new.
        text = `New`.
        vstate = `Error`.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-progress.
        text = `In progress`.
        vstate = `Warning`.
      WHEN /z2ui5/cl_cockpit_problem=>cs_state-done.
        text = `Done`.
        vstate = `Success`.
      WHEN OTHERS.
        text = state.
        vstate = `None`.
    ENDCASE.

  ENDMETHOD.

  METHOD head_of.

    DATA lv_rest TYPE string.
    SPLIT val AT sep INTO result lv_rest ##NEEDED.

  ENDMETHOD.

  METHOD link_for.

    DATA temp1 TYPE string.
    DATA lv_id TYPE string.
    temp1 = draft_id.
    lv_id = condense( temp1 ).
    result = href.
    IF result CS `z2ui5-xapp-state=`.
      REPLACE FIRST OCCURRENCE OF REGEX `z2ui5-xapp-state=[A-Za-z0-9]*` IN result
        WITH |z2ui5-xapp-state={ lv_id }| ##REGEX_POSIX.
    ELSEIF result CS `#`.
      result = |{ result }&/z2ui5-xapp-state={ lv_id }|.
    ELSE.
      result = |{ result }#/z2ui5-xapp-state={ lv_id }|.
    ENDIF.

  ENDMETHOD.

  METHOD /z2ui5/if_app~main.
      DATA temp2 TYPE string.

    me->client = client.
    IF check_access( ) = abap_false.
      view_no_auth( ).
      RETURN.
    ENDIF.

    IF client->check_on_init( ) IS NOT INITIAL.
      IF check_admin = abap_true.
        temp2 = cs_view-admin.
      ELSE.
        temp2 = cs_view-lead.
      ENDIF.
      view_mode = temp2.
      show_done = check_admin.
      load_list( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ) IS NOT INITIAL.
      load_list( ).
      view_display( ).
    ELSEIF client->check_on_event( ) IS NOT INITIAL.
      on_event( ).
    ENDIF.
    client->timer_set( event    = `TIMER`
                       delay_ms = c_refresh_ms
                       no_busy  = abap_true ).

  ENDMETHOD.

  METHOD check_access.
      DATA temp3 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA temp1 TYPE xsdboolean.
    DATA temp2 TYPE xsdboolean.

    check_admin = /z2ui5/cl_cockpit_auth=>check( /z2ui5/if_cockpit_auth=>cs_action-change ).
    IF check_admin = abap_true.
      CLEAR temp3.
      INSERT `*` INTO TABLE temp3.
      t_scope = temp3.
    ELSE.
      t_scope = /z2ui5/cl_cockpit_setup=>get_scopes( /z2ui5/cl_cockpit_setup=>cs_role-lead ).
    ENDIF.
    temp1 = boolc( check_admin = abap_true OR /z2ui5/cl_cockpit_exit=>check_details( ) = abap_true ).
    check_details = temp1.
    admin_shown = check_admin.
    IF check_admin = abap_false.
      view_mode = cs_view-lead.
    ENDIF.
    temp2 = boolc( t_scope IS NOT INITIAL ).
    result = temp2.

  ENDMETHOD.

  METHOD on_event.
        DATA lx TYPE REF TO cx_root.

    TRY.
        CASE client->get_event( ).
          WHEN `TIMER`.
            " the bound list only - the view and an open popup stay
            load_list( ).
          WHEN `REFRESH` OR `SHOW_DONE`.
            load_list( ).
          WHEN `VIEW_MODE`.
            load_list( ).
            view_display( ).
          WHEN `BACK`.
            client->nav_app_leave( ).
          WHEN `OPEN`.
            selected_id = client->get_event_arg( ).
            CLEAR: s_detail-link, link_shown.
            load_detail( ).
            popup_detail( ).
          WHEN OTHERS.
            on_event_detail( ).
        ENDCASE.
      CATCH cx_root INTO lx.
        client->message_box_display( lx ).
    ENDTRY.

  ENDMETHOD.

  METHOD on_event_detail.

    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
        DATA temp5 TYPE string.
        DATA lv_state LIKE temp5.
    ls_problem = get_selected( ).
    IF ls_problem-id IS INITIAL.
      client->popup_destroy( ).
      RETURN.
    ENDIF.
    CASE client->get_event( ).
      WHEN `PROGRESS` OR `DONE` OR `REOPEN`.
        CASE client->get_event( ).
          WHEN `PROGRESS`.
            temp5 = /z2ui5/cl_cockpit_problem=>cs_state-progress.
          WHEN `DONE`.
            temp5 = /z2ui5/cl_cockpit_problem=>cs_state-done.
          WHEN OTHERS.
            temp5 = /z2ui5/cl_cockpit_problem=>cs_state-new.
        ENDCASE.
        lv_state = temp5.
        /z2ui5/cl_cockpit_problem=>set_state( id    = selected_id
                                             state = lv_state ).
        /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-problem
                                    text   = |problem { selected_id } of { ls_problem-uname }: { lv_state }| ).
        COMMIT WORK.
      WHEN `REPLY`.
        /z2ui5/cl_cockpit_problem=>add_message( id         = selected_id
                                               text       = reply_text
                                               check_lead = abap_true ).
        COMMIT WORK.
        CLEAR reply_text.
      WHEN `TAKEOVER`.
        on_takeover( abap_false ).
      WHEN `DEBUG`.
        on_takeover( check_admin ).
      WHEN `TICKET`.
        on_ticket( ).
      WHEN `CLOSE`.
        CLEAR selected_id.
        client->popup_destroy( ).
        load_list( ).
        RETURN.
    ENDCASE.
    load_detail( ).
    load_list( ).
    popup_detail( ).

  ENDMETHOD.

  METHOD on_takeover.

    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA lv_copy TYPE string.
    DATA temp6 TYPE string.
    DATA temp7 TYPE string_table.
    ls_problem = get_selected( ).
    IF ls_problem-draft_id IS INITIAL.
      client->message_box_display( text = `This report names no session to take over.`
                                   type = `warning` ).
      RETURN.
    ENDIF.
    lv_copy = /z2ui5/cl_cockpit_draft=>copy_draft( ls_problem-draft_id ).
    IF lv_copy IS INITIAL.
      client->message_box_display( text = `The session has ended - its state expired and was deleted.`
                                   type = `warning` ).
      RETURN.
    ENDIF.
    IF check_debug = abap_true.
      temp6 = ` to debug`.
    ELSE.
      CLEAR temp6.
    ENDIF.
    /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-takeover
                                text   = |session of { ls_problem-uname } in { ls_problem-app } | &&
                                         |(draft { ls_problem-draft_id }) taken over{
                                         temp6 }| ).
    COMMIT WORK.
    s_detail-link = link_for( href     = client->app_state_get_href( )
                              draft_id = lv_copy ).
    link_shown = abap_true.
    CLEAR temp7.
    INSERT s_detail-link INTO TABLE temp7.
    client->follow_up_action( val   = /z2ui5/if_client=>cs_event-open_new_tab
                              t_arg = temp7 ).
    IF check_debug = abap_true.
      client->message_box_display(
          text  = |To debug: set an external (user) breakpoint for { sy-uname } in { ls_problem-app }, | &&
                  |method z2ui5_if_app~main (ADT or SE80), then press the link in the problem again - | &&
                  |the session opens in a new tab and stops there. It runs as your user, the user's | &&
                  |session stays as it was.|
          title = `Debug the session` ).
    ENDIF.

  ENDMETHOD.

  METHOD on_ticket.

    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA temp9 TYPE /z2ui5/if_cockpit_ticket=>ty_s_problem.
    DATA ls_ticket TYPE /z2ui5/if_cockpit_ticket=>ty_s_ticket.
    DATA temp10 TYPE string.
    ls_problem = get_selected( ).
    IF ls_problem-ticket IS NOT INITIAL.
      RETURN.
    ENDIF.
    CLEAR temp9.
    MOVE-CORRESPONDING ls_problem TO temp9.
    ls_ticket = /z2ui5/cl_cockpit_jira=>create( temp9 ).
    IF ls_ticket-key IS INITIAL.
      client->message_box_display( text = ls_ticket-error
                                   type = `error` ).
      RETURN.
    ENDIF.
    IF ls_ticket-url IS NOT INITIAL.
      temp10 = |{ ls_ticket-key } { ls_ticket-url }|.
    ELSE.
      temp10 = ls_ticket-key.
    ENDIF.
    /z2ui5/cl_cockpit_problem=>set_ticket( id     = selected_id
                                          ticket = temp10 ).
    /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-ticket
                                text   = |problem { selected_id }: ticket { ls_ticket-key }| ).
    COMMIT WORK.
    client->message_toast_display( |Ticket { ls_ticket-key } created| ).

  ENDMETHOD.

  METHOD get_selected.

    IF selected_id IS INITIAL.
      RETURN.
    ENDIF.
    result = /z2ui5/cl_cockpit_problem=>get( selected_id ).
    IF /z2ui5/cl_cockpit_problem=>check_scope( it_scope = t_scope
                                              location = result-location ) = abap_false.
      CLEAR result.
    ENDIF.

  ENDMETHOD.

  METHOD load_list.

    DATA lt_problem TYPE /z2ui5/cl_cockpit_problem=>ty_t_problem.
    DATA ls_problem LIKE LINE OF lt_problem.
      DATA temp11 TYPE ty_s_row.
      DATA ls_row LIKE temp11.
      DATA lv_rest TYPE string.
      DATA temp12 TYPE /z2ui5/cl_cockpit_desk=>ty_s_row-unread.
    DATA lv_open TYPE i.
    DATA temp13 TYPE string.
    DATA temp14 TYPE string.
    DATA temp1 LIKE sy-subrc.
    lt_problem = /z2ui5/cl_cockpit_problem=>list( it_scope   = t_scope
                                                       check_done = show_done ).
    CLEAR t_row.
    LOOP AT lt_problem INTO ls_problem.
      CLEAR temp11.
      MOVE-CORRESPONDING ls_problem TO temp11.
      ls_row = temp11.
      ls_row-title = ls_problem-text.
      SPLIT ls_row-title AT |\n| INTO ls_row-title lv_rest ##NEEDED.
      " list( ) reads no error text - the app, like the user's own list
      IF ls_row-title IS INITIAL.
        ls_row-title = |Error in { ls_problem-app }|.
      ENDIF.
      ls_row-location = /z2ui5/cl_cockpit_track=>location_text( ls_problem-location ).
      ls_row-ticket = head_of( val = ls_problem-ticket
                               sep = ` ` ).
      IF ls_problem-unread_lead = abap_true.
        temp12 = `sap-icon://email`.
      ELSE.
        CLEAR temp12.
      ENDIF.
      ls_row-unread = temp12.
      state_of( EXPORTING state  = ls_problem-state
                IMPORTING text   = ls_row-state_text
                          vstate = ls_row-state ).
      APPEND ls_row TO t_row.
    ENDLOOP.
    lv_open = 0.
    LOOP AT lt_problem TRANSPORTING NO FIELDS WHERE state <> /z2ui5/cl_cockpit_problem=>cs_state-done.
      lv_open = lv_open + 1.
    ENDLOOP.
    IF show_done = abap_true.
      temp13 = |, { lines( t_row ) - lv_open } done|.
    ELSE.
      CLEAR temp13.
    ENDIF.
    list_title = |Reported problems - { lv_open } open{ temp13 }|.
    READ TABLE t_scope WITH KEY table_line = `*` TRANSPORTING NO FIELDS.
    temp1 = sy-subrc.
    IF temp1 = 0.
      temp14 = `All locations`.
    ELSE.
      temp14 = |Your locations: { concat_lines_of( table = t_scope sep = `, ` ) }|.
    ENDIF.
    scope_text = temp14.

  ENDMETHOD.

  METHOD load_detail.

    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA lv_link LIKE s_detail-link.
    DATA lv_state TYPE string.
    DATA temp15 TYPE string.
    DATA temp2 TYPE string.
    DATA temp1 TYPE string.
    DATA temp16 TYPE /z2ui5/cl_cockpit_desk=>ty_s_detail-text.
    DATA temp17 TYPE /z2ui5/cl_cockpit_desk=>ty_s_detail-error_text.
    DATA temp3 TYPE xsdboolean.
    DATA temp4 TYPE xsdboolean.
    DATA temp5 TYPE xsdboolean.
    DATA temp6 TYPE xsdboolean.
    DATA temp7 TYPE xsdboolean.
    DATA temp8 TYPE xsdboolean.
    DATA temp9 TYPE xsdboolean.
    DATA temp10 TYPE xsdboolean.
    ls_problem = get_selected( ).
    " the link of a takeover stays while the problem is open
    lv_link = s_detail-link.
    CLEAR: s_detail, t_msg.
    s_detail-link = lv_link.
    IF ls_problem-id IS INITIAL.
      RETURN.
    ENDIF.
    state_of( EXPORTING state = ls_problem-state
              IMPORTING text  = lv_state ).
    s_detail-title = |{ ls_problem-app } - { lv_state }|.
    IF ls_problem-location IS NOT INITIAL.
      temp15 = |, { /z2ui5/cl_cockpit_track=>location_text( ls_problem-location ) }|.
    ELSE.
      CLEAR temp15.
    ENDIF.
    IF ls_problem-event IS NOT INITIAL.
      temp2 = |, event { ls_problem-event }|.
    ELSE.
      CLEAR temp2.
    ENDIF.
    IF ls_problem-assigned IS NOT INITIAL.
      temp1 = |, assigned to { ls_problem-assigned }|.
    ELSE.
      CLEAR temp1.
    ENDIF.
    s_detail-info = |Reported by { ls_problem-uname } on { ls_problem-created } UTC| &&
                    |{ temp15 }| &&
                    |{ temp2 }| &&
                    |{ temp1 }|.
    IF ls_problem-text IS INITIAL.
      temp16 = `(no text - sent from the error popup)`.
    ELSE.
      temp16 = ls_problem-text.
    ENDIF.
    s_detail-text = temp16.
    " the details only for who may see them - the short text for the others
    IF check_details = abap_true.
      temp17 = ls_problem-error_text.
    ELSE.
      temp17 = head_of( val = ls_problem-error_text
sep = cl_abap_char_utilities=>newline ).
    ENDIF.
    s_detail-error_text = temp17.
    s_detail-actions = ls_problem-actions.
    s_detail-ticket = head_of( val = ls_problem-ticket
                               sep = ` ` ).
    IF ls_problem-ticket CS ` `.
      s_detail-ticket_url = substring_after( val = ls_problem-ticket
                                             sub = ` ` ).
    ENDIF.
    temp3 = boolc( s_detail-error_text IS NOT INITIAL ).
    error_shown = temp3.
    temp4 = boolc( s_detail-actions IS NOT INITIAL ).
    actions_shown = temp4.
    temp5 = boolc( ls_problem-state = /z2ui5/cl_cockpit_problem=>cs_state-new ).
    can_progress = temp5.
    temp6 = boolc( ls_problem-state <> /z2ui5/cl_cockpit_problem=>cs_state-done ).
    can_done = temp6.
    temp7 = boolc( ls_problem-state = /z2ui5/cl_cockpit_problem=>cs_state-done ).
    can_reopen = temp7.
    temp8 = boolc( ls_problem-draft_id IS NOT INITIAL ).
    can_takeover = temp8.
    temp9 = boolc( can_takeover = abap_true AND check_admin = abap_true AND view_mode = cs_view-admin ).
    can_debug = temp9.
    temp10 = boolc( ls_problem-ticket IS INITIAL AND /z2ui5/cl_cockpit_jira=>get_class( ) IS NOT INITIAL ).
    can_ticket = temp10.
    t_msg = /z2ui5/cl_cockpit_problem=>get_messages( selected_id ).
    /z2ui5/cl_cockpit_problem=>mark_read( id         = selected_id
                                         check_lead = abap_true ).
    COMMIT WORK.

  ENDMETHOD.

  METHOD view_no_auth.

    DATA view TYPE REF TO /z2ui5/cl_ui5_view_builder.
    view = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    view->ele( `Shell`
        )->tag( `MessagePage`
            )->a( n = `title`       v = `Problem desk`
            )->a( n = `text`        v = `No authorization`
            )->a( n = `description` v = `Shift leads are named in the Settings tab of the admin cockpit.`
            )->a( n = `icon`        v = `sap-icon://locked` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD view_display.

    DATA view TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp18 TYPE string.
    DATA page TYPE REF TO /z2ui5/cl_ui5_view_builder.
    view = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `xmlns:core`   v = `sap.ui.core`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    IF client->check_app_prev_stack( ) = abap_true.
      temp18 = `true`.
    ELSE.
      temp18 = `false`.
    ENDIF.
    page = view->ele( `Shell`
        )->ele( `Page`
            )->a( n = `title`          v = `Problem desk`
            )->a( n = `showNavButton`  v = temp18
            )->a( n = `navButtonPress` v = client->_event( `BACK` ) ).

    page->ele( `headerContent`
        )->ele( `SegmentedButton`
            )->a( n = `selectedKey`     v = client->_bind( view_mode )
            )->a( n = `selectionChange` v = client->_event( `VIEW_MODE` )
            )->a( n = `visible`         v = client->_bind( admin_shown )

            )->ele( `items`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = cs_view-admin
                    )->a( n = `text` v = `Admin`
                )->tag( `SegmentedButtonItem`
                    )->a( n = `key`  v = cs_view-lead
                    )->a( n = `text` v = `Shift lead`
            )->end(
        )->end(
        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://refresh`
            )->a( n = `tooltip` v = `Refresh`
            )->a( n = `press`   v = client->_event( `REFRESH` ) ).

    view_table( page->ele( `content` ) ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD view_table.

    DATA temp19 TYPE string.
    DATA lv_admin LIKE temp19.
    IF view_mode = cs_view-admin.
      temp19 = `true`.
    ELSE.
      temp19 = `false`.
    ENDIF.
    lv_admin = temp19.

    io_parent->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_row )
        )->a( n = `noDataText` v = `No problem reported - or none in your locations.`
        )->a( n = `growing`    v = `true`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( list_title )
                )->tag( `ToolbarSpacer`
                )->tag( `Text`
                    )->a( n = `text` v = client->_bind( scope_text )
                )->tag( `CheckBox`
                    )->a( n = `text`     v = `Show done`
                    )->a( n = `selected` v = client->_bind( show_done )
                    )->a( n = `select`   v = client->_event( `SHOW_DONE` )
            )->end(
        )->end(

        )->ele( `columns`

            )->ele( `Column`
                )->a( n = `width` v = `2rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = ``
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `State`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Reported (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Location`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Problem`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `visible` v = lv_admin
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Assigned`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Ticket`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Navigation`
                )->a( n = `press` v = client->_event( val = `OPEN` arg = `${ID}` )
                )->ele( `cells`

                    )->tag( n = `Icon` ns = `core`
                        )->a( n = `src`     v = `{UNREAD}`
                        )->a( n = `tooltip` v = `New message from the user`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATE_TEXT}`
                        )->a( n = `state` v = `{= ${STATE} || 'None' }`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CREATED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNAME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LOCATION}`
                    )->tag( `Text`
                        )->a( n = `text`     v = `{TITLE}`
                        )->a( n = `maxLines` v = `2`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ASSIGNED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TICKET}` ).

  ENDMETHOD.

  METHOD popup_detail.

    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`        v = client->_bind( s_detail-title )
        )->a( n = `contentWidth` v = `50rem`
        )->a( n = `resizable`    v = `true` ).

    content = dialog->ele( `content`
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMargin` ).

    content->tag( `Text`
        )->a( n = `text` v = client->_bind( s_detail-info ) ).
    content->tag( `Title`
        )->a( n = `text`  v = `What the user wrote`
        )->a( n = `level` v = `H5`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    content->tag( `Text`
        )->a( n = `text`             v = client->_bind( s_detail-text )
        )->a( n = `renderWhitespace` v = `true` ).
    content->tag( `Title`
        )->a( n = `text`    v = `Error`
        )->a( n = `level`   v = `H5`
        )->a( n = `visible` v = client->_bind( error_shown )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).
    content->tag( `Text`
        )->a( n = `text`             v = client->_bind( s_detail-error_text )
        )->a( n = `renderWhitespace` v = `true`
        )->a( n = `visible`          v = client->_bind( error_shown ) ).
    content->tag( `Title`
        )->a( n = `text`    v = `Last actions of the user (UTC)`
        )->a( n = `level`   v = `H5`
        )->a( n = `visible` v = client->_bind( actions_shown )
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).
    content->tag( `Text`
        )->a( n = `text`             v = client->_bind( s_detail-actions )
        )->a( n = `renderWhitespace` v = `true`
        )->a( n = `visible`          v = client->_bind( actions_shown ) ).
    content->tag( `Link`
        )->a( n = `text`    v = client->_bind( s_detail-ticket )
        )->a( n = `href`    v = client->_bind( s_detail-ticket_url )
        )->a( n = `target`  v = `_blank`
        )->a( n = `class`   v = `sapUiSmallMarginTop` ).
    content->tag( `Link`
        )->a( n = `text`    v = `Open the session taken over (new tab)`
        )->a( n = `href`    v = client->_bind( s_detail-link )
        )->a( n = `target`  v = `_blank`
        )->a( n = `visible` v = client->_bind( link_shown ) ).

    content->ele( `List`
        )->a( n = `headerText` v = `Messages with the user`
        )->a( n = `items`      v = client->_bind( t_msg )
        )->a( n = `noDataText` v = `No message yet.`
        )->a( n = `class`      v = `sapUiSmallMarginTop`
        )->ele( `items`
            )->tag( `FeedListItem`
                )->a( n = `sender`    v = `{UNAME}`
                )->a( n = `text`      v = `{TEXT}`
                )->a( n = `timestamp` v = `{TIME}`
                )->a( n = `showIcon`  v = `false` ).

    content->tag( `TextArea`
        )->a( n = `value`       v = client->_bind( reply_text )
        )->a( n = `placeholder` v = `Message to the user - shown in the support popup of the app`
        )->a( n = `rows`        v = `2`
        )->a( n = `width`       v = `100%` ).

    dialog->ele( `buttons`
        )->tag( `Button`
            )->a( n = `text`  v = `Send message`
            )->a( n = `press` v = client->_event( `REPLY` )
        )->tag( `Button`
            )->a( n = `text`    v = `In progress`
            )->a( n = `visible` v = client->_bind( can_progress )
            )->a( n = `press`   v = client->_event( `PROGRESS` )
        )->tag( `Button`
            )->a( n = `text`    v = `Done`
            )->a( n = `type`    v = `Accept`
            )->a( n = `visible` v = client->_bind( can_done )
            )->a( n = `press`   v = client->_event( `DONE` )
        )->tag( `Button`
            )->a( n = `text`    v = `Reopen`
            )->a( n = `visible` v = client->_bind( can_reopen )
            )->a( n = `press`   v = client->_event( `REOPEN` )
        )->tag( `Button`
            )->a( n = `text`    v = `Take over session`
            )->a( n = `icon`    v = `sap-icon://journey-arrive`
            )->a( n = `visible` v = client->_bind( can_takeover )
            )->a( n = `press`   v = client->_event( `TAKEOVER` )
        )->tag( `Button`
            )->a( n = `text`    v = `Debug`
            )->a( n = `icon`    v = `sap-icon://wrench`
            )->a( n = `visible` v = client->_bind( can_debug )
            )->a( n = `press`   v = client->_event( `DEBUG` )
        )->tag( `Button`
            )->a( n = `text`    v = `Create ticket`
            )->a( n = `icon`    v = `sap-icon://create`
            )->a( n = `visible` v = client->_bind( can_ticket )
            )->a( n = `press`   v = client->_event( `TICKET` )
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->_event( `CLOSE` ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

ENDCLASS.
