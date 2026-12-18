"! <p class="shorttext synchronized">admin cockpit - the app</p>
"!
"! The admin cockpit as an abap2UI5 app: start it with
"! ?app_start=z2ui5_cl_cockpit_app. Its tabs answer what an IT lead asks
"! before abap2UI5 goes to production - is it used, is it fast, is it safely
"! configured. Installation &amp; Security and Drafts &amp; Housekeeping work on
"! every abap2UI5 release; Overview, Apps, Errors, Performance and Live show
"! what the roundtrip monitor (package 02) recorded; Agents what the agent
"! addon's endpoint did, when it is installed.
"!
"! Access is decided by z2ui5_cl_cockpit_auth at the top of main( ) - see
"! z2ui5_if_cockpit_auth. Without any administrator the app shows nothing
"! but the claim screen.
CLASS /z2ui5/cl_cockpit_app DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES /z2ui5/if_app.

    TYPES:
      BEGIN OF ty_s_head,
        version    TYPE string,
        platform   TYPE string,
        user       TYPE string,
        auth_text  TYPE string,
        can_change TYPE abap_bool,
      END OF ty_s_head.

    TYPES:
      BEGIN OF ty_s_admin,
        uname TYPE string,
      END OF ty_s_admin.
    TYPES ty_t_admin TYPE STANDARD TABLE OF ty_s_admin WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_key,
        key  TYPE string,
        text TYPE string,
      END OF ty_s_key.
    TYPES ty_t_key TYPE STANDARD TABLE OF ty_s_key WITH DEFAULT KEY.

    DATA tab           TYPE string.
    DATA days          TYPE string.
    DATA s_head        TYPE ty_s_head.
    DATA s_monitor     TYPE /z2ui5/cl_cockpit_stats=>ty_s_monitor.
    DATA s_kpi         TYPE /z2ui5/cl_cockpit_stats=>ty_s_kpi.
    DATA t_trend       TYPE /z2ui5/cl_cockpit_stats=>ty_t_day.
    DATA s_alerts      TYPE /z2ui5/cl_cockpit_alert=>ty_s_status.
    DATA t_alert_now   TYPE /z2ui5/cl_cockpit_alert=>ty_t_alert.
    DATA t_alert_log   TYPE /z2ui5/cl_cockpit_alert=>ty_t_history.
    DATA t_apps        TYPE /z2ui5/cl_cockpit_stats=>ty_t_app.
    DATA t_unused      TYPE /z2ui5/cl_cockpit_stats=>ty_t_unused.
    DATA unused_title  TYPE string.
    DATA t_errors      TYPE /z2ui5/cl_cockpit_stats=>ty_t_error.
    DATA errors_title  TYPE string.
    DATA t_hints       TYPE /z2ui5/cl_cockpit_stats=>ty_t_hint.
    DATA t_slow        TYPE /z2ui5/cl_cockpit_stats=>ty_t_slow.
    DATA s_live        TYPE /z2ui5/cl_cockpit_stats=>ty_s_live.
    DATA s_install     TYPE /z2ui5/cl_cockpit_inst=>ty_s_install.
    DATA t_checks      TYPE /z2ui5/cl_cockpit_inst=>ty_t_check.
    DATA t_addons      TYPE /z2ui5/cl_cockpit_inst=>ty_t_addon.
    DATA s_drafts      TYPE /z2ui5/cl_cockpit_draft=>ty_s_info.
    DATA drafts_failed TYPE abap_bool.
    DATA s_analysis    TYPE /z2ui5/cl_cockpit_draft=>ty_s_analysis.
    DATA analysis_text TYPE string.
    DATA analyzed      TYPE abap_bool.
    DATA s_set         TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
    DATA t_admins      TYPE ty_t_admin.
    DATA new_admin     TYPE string.
    DATA t_members     TYPE /z2ui5/cl_cockpit_setup=>ty_t_member.
    DATA s_new_member  TYPE /z2ui5/cl_cockpit_setup=>ty_s_member.
    DATA location_class TYPE string.
    DATA users_location TYPE string.
    DATA t_loc_keys    TYPE ty_t_key.
    DATA s_users       TYPE /z2ui5/cl_cockpit_usage=>ty_s_users.
    DATA t_locations   TYPE /z2ui5/cl_cockpit_usage=>ty_t_location.
    DATA locations_shown TYPE abap_bool.
    DATA users_text    TYPE string.
    DATA users_title   TYPE string.
    DATA users_period  TYPE string.
    DATA chart_days    TYPE string.
    DATA chart_errors  TYPE string.
    DATA chart_locations TYPE string.
    DATA flows_svg     TYPE string.
    DATA problems_open TYPE i.
    DATA problems_state TYPE string.
    DATA problems_footer TYPE string.
    DATA t_events      TYPE /z2ui5/cl_cockpit_stats=>ty_t_event.
    DATA s_error       TYPE /z2ui5/cl_cockpit_stats=>ty_s_error.
    DATA t_occurrences TYPE /z2ui5/cl_cockpit_stats=>ty_t_occurrence.
    DATA error_text    TYPE string.
    DATA error_outcome TYPE string.
    DATA s_failures    TYPE /z2ui5/cl_cockpit_session=>ty_s_failures.
    DATA failures_text TYPE string.
    DATA failures_strip TYPE string.
    DATA failures_shown TYPE abap_bool.
    DATA s_app_objects TYPE /z2ui5/cl_cockpit_session=>ty_s_app_objects.
    DATA app_objects_text TYPE string.
    DATA app_objects_shown TYPE abap_bool.
    DATA repro_enabled TYPE abap_bool.
    DATA repro_hint    TYPE string.
    DATA s_repro       TYPE /z2ui5/cl_cockpit_repro=>ty_s_result.
    DATA s_agent       TYPE /z2ui5/cl_cockpit_agent=>ty_s_info.
    DATA t_log         TYPE /z2ui5/cl_cockpit_auth=>ty_t_log.
    DATA s_sessions     TYPE /z2ui5/cl_cockpit_session=>ty_s_list.
    DATA s_live_sessions TYPE /z2ui5/cl_cockpit_session=>ty_s_list.
    DATA sessions_failed TYPE i.
    DATA sessions_failed_state TYPE string.
    DATA sessions_text  TYPE string.
    DATA sessions_shown TYPE abap_bool.
    DATA session_search TYPE string.
    DATA session_errors TYPE abap_bool.
    DATA t_steps        TYPE /z2ui5/cl_cockpit_session=>ty_t_step.
    DATA s_step         TYPE /z2ui5/cl_cockpit_session=>ty_s_view.
    DATA step_text      TYPE string.
    DATA step_info      TYPE string.
    DATA step_strip     TYPE string.
    DATA step_can_back  TYPE abap_bool.
    DATA step_can_next  TYPE abap_bool.
    DATA step_changes   TYPE abap_bool.
    DATA step_all       TYPE abap_bool.
    DATA step_search    TYPE string.
    DATA session_enabled TYPE abap_bool.
    DATA session_from_error TYPE abap_bool.
    DATA step_pin_text  TYPE string.
    DATA growth_text    TYPE string.
    DATA growth_shown   TYPE abap_bool.
    DATA stuck_text     TYPE string.
    DATA stuck_shown    TYPE abap_bool.
    DATA business_text  TYPE string.
    DATA step_has_wire  TYPE abap_bool.
    DATA s_wire         TYPE /z2ui5/cl_cockpit_wire=>ty_s_detail.
    DATA s_wire_messages TYPE /z2ui5/cl_cockpit_wire=>ty_s_messages.
    DATA wire_messages_text TYPE string.
    DATA wire_messages_shown TYPE abap_bool.
    DATA wire_message_search TYPE string.
    DATA s_wire_inputs  TYPE /z2ui5/cl_cockpit_wire=>ty_s_inputs.
    DATA trouble_text   TYPE string.
    DATA trouble_shown  TYPE abap_bool.
    DATA story_text     TYPE string.
    DATA wire_inputs_text TYPE string.
    DATA s_variants     TYPE /z2ui5/cl_cockpit_wire=>ty_s_variants.
    DATA variants_text  TYPE string.
    DATA variants_title TYPE string.
    DATA variants_has_app TYPE abap_bool.
    DATA business_shown TYPE abap_bool.
    DATA t_history      TYPE /z2ui5/cl_cockpit_session=>ty_t_history.
    DATA history_title  TYPE string.
    DATA history_shown  TYPE abap_bool.
    DATA draft_search   TYPE string.
    DATA s_find         TYPE /z2ui5/cl_cockpit_session=>ty_s_find.
    DATA find_text      TYPE string.
    DATA find_shown     TYPE abap_bool.
    DATA s_flows        TYPE /z2ui5/cl_cockpit_session=>ty_s_flows.
    DATA flows_text     TYPE string.
    DATA flows_shown    TYPE abap_bool.

  PROTECTED SECTION.
    DATA client     TYPE REF TO /z2ui5/if_client.
    " whether the user may change - the copy every decision reads. The public
    " s_head-can_change only feeds the view: a bound attribute comes back from
    " the browser, so a display-only user could set it to true there
    DATA change_allowed TYPE abap_bool.
    " whether the selected occurrence may be reproduced - the copy REPRODUCE
    " reads, repro_enabled only feeds the view (as change_allowed above)
    DATA repro_allowed TYPE abap_bool.
    " the app the process variants are of - empty for all apps
    DATA variants_app TYPE string.
    DATA detail_app TYPE string.
    DATA s_occ      TYPE /z2ui5/cl_cockpit_stats=>ty_s_occurrence.
    DATA s_session  TYPE /z2ui5/cl_cockpit_session=>ty_s_session.
    " the members of the open session bound to a password input - masked
    DATA t_secret   TYPE string_table.
    " the messages users saw as read, before wire_message_search filters them
    DATA t_wire_message_all TYPE /z2ui5/cl_cockpit_wire=>ty_t_message.
    DATA step_index TYPE i.
    " the step every other one is compared with, 0 for the step it continues
    DATA step_base  TYPE i.

    METHODS view_display.
    METHODS view_no_auth.
    METHODS view_claim
      IMPORTING
        message TYPE string OPTIONAL.
    "! The claim screen and its event. abap_true once the user claimed the
    "! role - the caller then builds the cockpit like a first start.
    METHODS on_claim
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS popup_app.
    METHODS popup_error.
    METHODS popup_confirm_delete.
    METHODS popup_confirm_reproduce.
    METHODS popup_reproduce.
    METHODS popup_session.

    "! The screen of the current step as the user saw it, rebuilt from the
    "! recorder - with what the user did there and what came next.
    METHODS popup_screen.

    "! The process variants of variants_app, from the recordings.
    METHODS popup_variants.

    "! The open session told as a story - text for a ticket, to copy.
    METHODS popup_story.

    "! Open the session a draft belongs to at that draft - administrators
    "! only, logged by session_open.
    METHODS session_open_draft
      IMPORTING
        draft TYPE clike.
    "! The recorded request and response of the current step.
    "! @parameter check_failed | the failed click after the step instead
    METHODS popup_wire
      IMPORTING
        check_failed TYPE abap_bool DEFAULT abap_false.
    METHODS sessions_load.

    "! Open a session in the step viewer - logged, administrators only.
    "! @parameter id    | the session, its first draft
    "! @parameter draft | the step to show first, the newest when empty
    "! @parameter user   | how the user is shown when the list has not got it
    "! @parameter search | a value to filter the fields with - all fields, not only changes
    METHODS session_open
      IMPORTING
        id     TYPE clike
        draft  TYPE clike OPTIONAL
        user   TYPE clike OPTIONAL
        search TYPE clike OPTIONAL.

    "! Forget the open session - its steps, fields and recordings are other
    "! users' data, not kept in the cockpit's own drafts once it is closed.
    METHODS session_clear.

    "! The messages users saw that match wire_message_search - from
    "! t_wire_message_all, nothing is read again.
    METHODS messages_filter.

    "! Whether the app state of the open session grows from step to step,
    "! and which tables - into growth_text.
    METHODS growth_check.

    "! Whether the user repeated an action without effect - steps in a row
    "! that changed no field - into stuck_text.
    METHODS stuck_check.

    "! Show a step of the open session, compared with the step it continues.
    METHODS step_show
      IMPORTING
        step_no TYPE i.
    METHODS occurrence_select
      IMPORTING
        id TYPE clike.
    METHODS on_event.
    " the events of the roles, users, locations and problems
    METHODS on_event_more.
    METHODS load_users
      IMPORTING
        days TYPE i.
    "! An SVG chart for a core:HTML - one element, in the theme's text color.
    METHODS chart_html
      IMPORTING
        svg           TYPE string
      RETURNING
        VALUE(result) TYPE string.

    "! What the users did after each occurrence - continued, stopped here -
    "! into t_occurrences and error_outcome. Reads no draft content.
    METHODS outcomes_fill.

    "! What the failing cases of the open error group have in common -
    "! into s_failures and failures_text.
    METHODS failures_analyze.
    METHODS load_head.
    METHODS load_tab.
    METHODS check_change
      RETURNING
        VALUE(result) TYPE abap_bool.
    METHODS get_days
      RETURNING
        VALUE(result) TYPE i.
    METHODS nav_lock_monitor.
    METHODS model_init.

    "! Enum properties bound to a tab's data, never empty - see there.
    METHODS enum_defaults.

  PRIVATE SECTION.
ENDCLASS.


CLASS /z2ui5/cl_cockpit_app IMPLEMENTATION.

  METHOD /z2ui5/if_app~main.

    DATA claimed TYPE abap_bool.

    me->client = client.

    " a fresh installation: no administrator, no customer class - nothing
    " but the claim screen, for everybody, until the first user claims.
    " A successful claim goes on below as the first start of the cockpit,
    " so it gets what every start gets - the rights decided, the enum
    " defaults set (without them the view terminates in the browser)
    IF /z2ui5/cl_cockpit_auth=>get_mode( ) = /z2ui5/cl_cockpit_auth=>cs_mode-claim.
      claimed = on_claim( ).
      IF claimed = abap_false.
        RETURN.
      ENDIF.
    ENDIF.

    IF /z2ui5/cl_cockpit_auth=>check( /z2ui5/if_cockpit_auth=>cs_action-display ) = abap_false.
      view_no_auth( ).
      RETURN.
    ENDIF.

    " decided again on every roundtrip: a right revoked meanwhile (by the
    " customer class) takes effect now, not at the next start. And the
    " bound copies are undone - the browser may have written into them
    change_allowed    = /z2ui5/cl_cockpit_auth=>check( /z2ui5/if_cockpit_auth=>cs_action-change ).
    s_head-can_change = change_allowed.
    IF change_allowed = abap_false.
      CLEAR repro_allowed.
      " what only administrators see, loaded while the right was there
      CLEAR t_wire_message_all.
      CLEAR s_wire_messages.
      CLEAR s_wire_inputs.
      CLEAR wire_messages_shown.
      CLEAR s_live_sessions.
      CLEAR s_sessions.
      CLEAR sessions_shown.
    ENDIF.
    repro_enabled = repro_allowed.

    IF claimed = abap_true.
      model_init( ).
      view_display( ).
      client->message_box_display( text = |{ sy-uname } is the administrator of the admin cockpit now. Add further | &&
                                          |administrators on the Settings tab - the claim is in its change log.|
                                   type = `success` ).
    ELSEIF client->check_on_init( ) IS NOT INITIAL.
      model_init( ).
      view_display( ).
    ELSEIF client->check_on_navigated( ) IS NOT INITIAL.
      view_display( ).
    ELSEIF client->check_on_event( ) IS NOT INITIAL.
      on_event( ).
    ENDIF.
    enum_defaults( ).

  ENDMETHOD.

  METHOD view_display.

    DATA view TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA page TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA header TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA bar TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA overview TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA apps TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA errors TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA perf TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA drafts TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA security TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA users TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA live TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA agents TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA settings TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp1 TYPE string_table.
    view = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `xmlns:core`   v = `sap.ui.core`
            )->a( n = `xmlns:form`   v = `sap.ui.layout.form`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    page = view->ele( `Shell`
        )->ele( `Page`
            )->a( n = `title` t = |abap2UI5 Admin Cockpit - abap2UI5 { s_head-version }, { s_head-platform }| ).

    header = page->ele( `headerContent` ).

    header->ele( `SegmentedButton`
        )->a( n = `selectedKey`     v = client->_bind( days )
        )->a( n = `selectionChange` v = client->_event( `PERIOD` )
        )->a( n = `tooltip`         v = `Period of Apps, Errors, Performance and Agents`

        )->ele( `items`

            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = `1`
                )->a( n = `text` v = `Today`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = `7`
                )->a( n = `text` v = `7 days`
            )->tag( `SegmentedButtonItem`
                )->a( n = `key`  v = `30`
                )->a( n = `text` v = `30 days` ).

    header->tag( `Button`
        )->a( n = `icon`    v = `sap-icon://refresh`
        )->a( n = `tooltip` v = `Refresh`
        )->a( n = `press`   v = client->_event( `REFRESH` ) ).

    content = page->ele( `content` ).

    bar = content->ele( `IconTabBar`
        )->a( n = `selectedKey`         v = client->_bind( tab )
        )->a( n = `select`              v = client->_event( `TAB` )
        )->a( n = `expandable`          v = `false`
        )->a( n = `applyContentPadding` v = `true`

        )->ele( `items` ).

    " --- Overview -------------------------------------------------------
    overview = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `OVERVIEW`
        )->a( n = `text` v = `Overview`
        )->a( n = `icon` v = `sap-icon://home` ).

    overview->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_monitor-text )
        )->a( n = `type`     v = client->_bind( s_monitor-strip_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    overview->ele( `FlexBox`
        )->a( n = `wrap`    v = `Wrap`
        )->a( n = `visible` v = client->_bind( s_monitor-check_data )

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Active users`
            )->a( n = `subheader` v = `today, UTC`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `USERS` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = `distinct users or pseudonyms`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_kpi-users )
                            )->a( n = `icon`       v = `sap-icon://group`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Roundtrips`
            )->a( n = `subheader` v = `today, UTC`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `APPS` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = `server roundtrips of all apps`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_kpi-roundtrips )
                            )->a( n = `icon`       v = `sap-icon://action`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `p95 response time`
            )->a( n = `subheader` v = `today, server side`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `PERF` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `unit`   v = `ms`
                    )->a( n = `footer` v = `95 % of roundtrips were faster`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_kpi-p95_ms )
                            )->a( n = `valueColor` v = client->_bind( s_kpi-p95_state )
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Error rate`
            )->a( n = `subheader` v = `today`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `ERRORS` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `unit`   v = `%`
                    )->a( n = `footer` v = `roundtrips ending in an exception`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_kpi-error_rate )
                            )->a( n = `valueColor` v = client->_bind( s_kpi-error_state )
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Draft table`
            )->a( n = `subheader` v = `rows now`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `DRAFTS` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `unit`   v = `rows`
                    )->a( n = `footer` v = `serialized app states`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_kpi-drafts )
                            )->a( n = `valueColor` v = client->_bind( s_kpi-drafts_state )
                            )->a( n = `icon`       v = `sap-icon://database`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Failed steps`
            )->a( n = `subheader` v = `of sessions still in the draft table`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`
            )->a( n = `press`     v = client->_event( `OVERVIEW_FAILED` )

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = `select to step through them`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( sessions_failed )
                            )->a( n = `valueColor` v = client->_bind( sessions_failed_state )
                            )->a( n = `icon`       v = `sap-icon://history`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Reported problems`
            )->a( n = `subheader` v = `by users, not done yet`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`
            )->a( n = `press`     v = client->_event( `DESK` )

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = client->_bind( problems_footer )

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( problems_open )
                            )->a( n = `valueColor` v = client->_bind( problems_state )
                            )->a( n = `icon`       v = `sap-icon://headset`
                            )->a( n = `withMargin` v = `false` ).

    overview->ele( `Table`
        )->a( n = `headerText` v = `Last 30 days (UTC)`
        )->a( n = `items`      v = client->_bind( t_trend )
        )->a( n = `visible`    v = client->_bind( s_monitor-check_data )

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Day`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Roundtrips`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Users`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Errors`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Avg ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `p95 ms`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{DAY}`
                    )->tag( `ProgressIndicator`
                        )->a( n = `percentValue` v = `{BAR}`
                        )->a( n = `displayValue` v = `{BAR_TEXT}`
                        )->a( n = `state`        v = `{= ${STATE} || 'None' }`
                        )->a( n = `showValue`    v = `true`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USERS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERRORS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AVG_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{P95_MS}` ).

    overview->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_alerts-text )
        )->a( n = `type`     v = client->_bind( s_alerts-strip_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( s_monitor-check_data )
        )->a( n = `class`    v = `sapUiMediumMarginTop sapUiSmallMarginBottom` ).

    overview->ele( `Table`
        )->a( n = `headerText` v = `Alert thresholds exceeded now`
        )->a( n = `items`      v = client->_bind( t_alert_now )
        )->a( n = `visible`    v = client->_bind( s_alerts-check_now )

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Threshold`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Roundtrips`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `40%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Details`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{VALUE}`
                        )->a( n = `state` v = `Error`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LIMIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ROUNDTRIPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}` ).

    overview->ele( `Table`
        )->a( n = `headerText`       v = `Alert history - raised and cleared by the housekeeping job, open ones first`
        )->a( n = `items`            v = client->_bind( t_alert_log )
        )->a( n = `visible`          v = client->_bind( s_monitor-check_data )
        )->a( n = `noDataText`       v = `No alert so far - or the housekeeping job has not run yet.`
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `10`
        )->a( n = `class`            v = `sapUiSmallMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Status`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Rule`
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
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Threshold`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Raised (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Cleared (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Notification`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATUS}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{RULE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LIMIT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{RAISED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CLEARED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{NOTE}` ).

    " --- Apps -----------------------------------------------------------
    apps = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `APPS`
        )->a( n = `text` v = `Apps`
        )->a( n = `icon` v = `sap-icon://product` ).

    apps->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_monitor-text )
        )->a( n = `type`     v = client->_bind( s_monitor-strip_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    apps->ele( `Table`
        )->a( n = `headerText`       v = `Apps in the selected period - select one for its events`
        )->a( n = `items`            v = client->_bind( t_apps )
        )->a( n = `visible`          v = client->_bind( s_monitor-check_data )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `50`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Users/day (max)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Sessions`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Roundtrips`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Avg ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `p95 ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Avg KB`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Model KB (max)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Errors`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last used`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Navigation`
                )->a( n = `press` v = client->_event( val = `APP_DETAIL` arg = `${APP}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USERS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SESSIONS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ROUNDTRIPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AVG_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{P95_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB_RES_AVG}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB_MODEL_MAX}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{ERRORS}`
                        )->a( n = `state` v = `{ERROR_STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST_USED}` ).

    apps->ele( `Table`
        )->a( n = `headerText`       v = client->_bind( unused_title )
        )->a( n = `items`            v = client->_bind( t_unused )
        )->a( n = `visible`          v = client->_bind( s_monitor-check_data )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `50`
        )->a( n = `class`            v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App class (implements z2ui5_if_app)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last recorded roundtrip`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST_USED}` ).

    " --- Errors ---------------------------------------------------------
    errors = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `ERRORS`
        )->a( n = `text` v = `Errors`
        )->a( n = `icon` v = `sap-icon://error` ).

    errors->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_monitor-text )
        )->a( n = `type`     v = client->_bind( s_monitor-strip_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    errors->ele( `Table`
        )->a( n = `headerText`       v = client->_bind( errors_title )
        )->a( n = `items`            v = client->_bind( t_errors )
        )->a( n = `visible`          v = client->_bind( s_monitor-check_data )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `50`

        )->ele( `columns`

            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Count`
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
                        )->a( n = `text` v = `Event`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Exception class`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `35%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Message`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `First seen (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last seen (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Navigation`
                )->a( n = `press` v = client->_event( val = `ERROR_DETAIL` arg = `${KEY}` )

                )->ele( `cells`

                    )->tag( `ObjectNumber`
                        )->a( n = `number` v = `{COUNT}`
                        )->a( n = `state`  v = `Error`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{EVENT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERROR_CLASS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERROR_HEAD}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FIRST_SEEN}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST_SEEN}` ).

    errors->ele( `Table`
        )->a( n = `items`            v = client->_bind( s_wire_messages-t_message )
        )->a( n = `visible`          v = client->_bind( wire_messages_shown )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `30`
        )->a( n = `noDataText`       v = `No message box, toast or popup recorded in the period.`
        )->a( n = `class`            v = `sapUiMediumMarginTop`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`
                )->tag( `Title`
                    )->a( n = `text`     v = client->_bind( wire_messages_text )
                    )->a( n = `wrapping` v = `true`
                )->tag( `ToolbarSpacer`
                )->tag( `SearchField`
                    )->a( n = `value`       v = client->_bind( wire_message_search )
                    )->a( n = `search`      v = client->_event( `MESSAGES_SEARCH` )
                    )->a( n = `placeholder` v = `Text or app - who saw it?`
                    )->a( n = `width`       v = `16rem`
            )->end(
        )->end(

        )->ele( `columns`

            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Count`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Users`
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
                        )->a( n = `text` v = `Shown as`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `40%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Text`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last shown (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `highlight` v = `{STATE}`
                )->a( n = `type`      v = `Active`
                )->a( n = `press`     v = client->_event( val = `MESSAGE_SESSION` arg = `${EXAMPLE}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{COUNT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USERS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KIND} {TYPE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST}` ).

    errors->ele( `Table`
        )->a( n = `headerText`       v = client->_bind( wire_inputs_text )
        )->a( n = `items`            v = client->_bind( s_wire_inputs-t_input )
        )->a( n = `visible`          v = client->_bind( wire_messages_shown )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`
        )->a( n = `noDataText`       v = `No input followed by an error in the period - or nothing recorded.`
        )->a( n = `class`            v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Field`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Errors`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Typed`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Rate`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last message`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Values typed when it failed`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `highlight` v = `{STATE}`

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FIELD}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERRORS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TYPED}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{RATE}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MESSAGE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SAMPLES}` ).

    " --- Performance ----------------------------------------------------
    perf = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `PERF`
        )->a( n = `text` v = `Performance`
        )->a( n = `icon` v = `sap-icon://performance` ).

    perf->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_monitor-text )
        )->a( n = `type`     v = client->_bind( s_monitor-strip_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    perf->ele( `Table`
        )->a( n = `headerText` v = `Runtime hints`
        )->a( n = `items`      v = client->_bind( t_hints )
        )->a( n = `visible`    v = client->_bind( s_monitor-check_data )
        )->a( n = `noDataText` v = `Nothing to report for the selected period.`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Hint`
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
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `40%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `What to do`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{HINT}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FIX}` ).

    perf->ele( `Table`
        )->a( n = `headerText`       v = `Slowest roundtrips with phase breakdown (ms)`
        )->a( n = `items`            v = client->_bind( t_slow )
        )->a( n = `visible`          v = client->_bind( s_monitor-check_data )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`
        )->a( n = `class`            v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Time (UTC)`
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
                        )->a( n = `text` v = `Event`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Total`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Load`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Main`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Render`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Browser (prev.)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Response KB`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Model KB`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Dominant phase`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{TIME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{EVENT}`
                    )->tag( `ObjectNumber`
                        )->a( n = `number` v = `{MS_TOTAL}`
                        )->a( n = `state`  v = `Warning`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MS_LOAD}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MS_MAIN}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MS_RENDER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MS_CLIENT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB_RES}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB_MODEL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PHASE}` ).

    " --- Drafts & Housekeeping ------------------------------------------
    drafts = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `DRAFTS`
        )->a( n = `text` v = `Drafts & Housekeeping`
        )->a( n = `icon` v = `sap-icon://database` ).

    drafts->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_drafts-error )
        )->a( n = `type`     v = `Error`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( drafts_failed )
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    drafts->ele( n = `SimpleForm` ns = `form`
        )->a( n = `title`    v = `abap2UI5 draft table`
        )->a( n = `layout`   v = `ResponsiveGridLayout`
        )->a( n = `editable` v = `false`

        )->ele( n = `content` ns = `form`

            )->tag( `Label`
                )->a( n = `text` v = `Rows`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-rows )
            )->tag( `Label`
                )->a( n = `text` v = `Expired (older than the expiry)`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-rows_expired )
            )->tag( `Label`
                )->a( n = `text` v = `Written in the last 5 minutes`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-rows_active )
            )->tag( `Label`
                )->a( n = `text` v = `Users with drafts`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-users )
            )->tag( `Label`
                )->a( n = `text` v = `Oldest draft (UTC)`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-oldest )
            )->tag( `Label`
                )->a( n = `text` v = `Newest draft (UTC)`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-newest )
            )->tag( `Label`
                )->a( n = `text` v = `Expiry setting (hours)`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-expiry_hours )
            )->tag( `Label`
                )->a( n = `text` v = `Cutoff (UTC)`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_drafts-cutoff ) ).

    drafts->ele( `OverflowToolbar`

        )->tag( `Button`
            )->a( n = `text`    v = `Delete expired drafts`
            )->a( n = `icon`    v = `sap-icon://delete`
            )->a( n = `type`    v = `Reject`
            )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->a( n = `press`   v = client->_event( `DRAFTS_DELETE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Analyze size per app`
            )->a( n = `icon`  v = `sap-icon://pie-chart`
            )->a( n = `press` v = client->_event( `DRAFTS_ANALYZE` )
        )->tag( `Button`
            )->a( n = `text`  v = `Analyze navigation`
            )->a( n = `icon`  v = `sap-icon://split`
            )->a( n = `press` v = client->_event( `DRAFTS_FLOWS` )
        )->tag( `Button`
            )->a( n = `text`    v = `Process variants`
            )->a( n = `icon`    v = `sap-icon://process`
            )->a( n = `tooltip` v = `The ways users really go through the apps, from the recorder - counted, failures marked`
            )->a( n = `press`   v = client->_event( `DRAFTS_VARIANTS` )
        )->tag( `Button`
            )->a( n = `text`    v = `Clean up cockpit log (retention)`
            )->a( n = `icon`    v = `sap-icon://broken-link`
            )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->a( n = `press`   v = client->_event( `LOG_PURGE` )
        )->tag( `Button`
            )->a( n = `text`    v = `Run full housekeeping`
            )->a( n = `icon`    v = `sap-icon://process`
            )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->a( n = `press`   v = client->_event( `JOB_RUN` ) ).

    drafts->tag( `Text`
        )->a( n = `text`  v = `Background job: z2ui5_cl_cockpit_job=>run( ) deletes expired drafts and the cockpit's ` &&
                              `rows past retention - schedule it with a two-line report (SM36) or an ABAP Cloud application job.`
        )->a( n = `class` v = `sapUiSmallMarginTop sapUiSmallMarginBottom` ).

    drafts->ele( `OverflowToolbar`
        )->a( n = `class` v = `sapUiMediumMarginTop`

        )->tag( `Title`
            )->a( n = `text` v = `Sessions - what a user did, step by step`
        )->tag( `ToolbarSpacer`
        )->tag( `CheckBox`
            )->a( n = `text`     v = `With errors only`
            )->a( n = `selected` v = client->_bind( session_errors )
            )->a( n = `select`   v = client->_event( `SESSIONS_LOAD` )
            )->a( n = `enabled`  v = client->_bind( s_head-can_change )
        )->tag( `SearchField`
            )->a( n = `value`       v = client->_bind( session_search )
            )->a( n = `search`      v = client->_event( `SESSIONS_LOAD` )
            )->a( n = `placeholder` v = `App or user`
            )->a( n = `width`       v = `14rem`
            )->a( n = `enabled`     v = client->_bind( s_head-can_change )
        )->tag( `Button`
            )->a( n = `text`    v = `Show sessions`
            )->a( n = `icon`    v = `sap-icon://history`
            )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->a( n = `press`   v = client->_event( `SESSIONS_LOAD` ) ).

    drafts->tag( `Text`
        )->a( n = `text`  v = `Every roundtrip saves the app as a draft and names the draft it started from - a session is ` &&
                              `that chain. Open one to step through it: the fields of the app after every step and what ` &&
                              `changed since the step before. Drafts hold business data of other users - administrators ` &&
                              `only, and every opened session is written to the change log. A session lasts as long as ` &&
                              `its drafts (the expiry above).`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).

    drafts->ele( `Table`
        )->a( n = `headerText`       v = client->_bind( sessions_text )
        )->a( n = `items`            v = client->_bind( s_sessions-t_session )
        )->a( n = `visible`          v = client->_bind( sessions_shown )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`
        )->a( n = `noDataText`       v = `No session in the draft table.`
        )->a( n = `class`            v = `sapUiMediumMarginBottom`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App (newest step)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Steps`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Errors`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `First step (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last step (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Duration`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Signs of trouble`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Note`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`      v = `Active`
                )->a( n = `highlight` v = `{STATE}`
                )->a( n = `press`     v = client->_event( val = `SESSION_OPEN` arg = `${ID}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{STEPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERRORS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FIRST}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DURATION}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{SIGNALS}`
                        )->a( n = `state` v = `{SIGNAL_STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{NOTE}` ).

    drafts->ele( `OverflowToolbar`

        )->tag( `Title`
            )->a( n = `text` v = `Find a value in all drafts`
        )->tag( `ToolbarSpacer`
        )->tag( `Input`
            )->a( n = `value`       v = client->_bind( draft_search )
            )->a( n = `placeholder` v = `an order number, a customer, a text the user typed`
            )->a( n = `width`       v = `22rem`
            )->a( n = `submit`      v = client->_event( `DRAFTS_FIND` )
            )->a( n = `enabled`     v = client->_bind( s_head-can_change )
        )->tag( `Button`
            )->a( n = `text`    v = `Find`
            )->a( n = `icon`    v = `sap-icon://search`
            )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->a( n = `press`   v = client->_event( `DRAFTS_FIND` ) ).

    drafts->ele( `Table`
        )->a( n = `headerText`       v = client->_bind( find_text )
        )->a( n = `items`            v = client->_bind( s_find-t_hit )
        )->a( n = `visible`          v = client->_bind( find_shown )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`
        )->a( n = `noDataText`       v = `Not found in any draft.`
        )->a( n = `class`            v = `sapUiMediumMarginBottom`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Step written (UTC)`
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
                        )->a( n = `text` v = `Field`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Active`
                )->a( n = `press` v = client->_event( val = `FIND_OPEN` arg = `${NR}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TIME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PATH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}` ).

    drafts->tag( n = `HTML` ns = `core`
        )->a( n = `content` v = client->_bind( flows_svg )
        )->a( n = `visible` v = client->_bind( flows_shown ) ).

    drafts->ele( `Table`
        )->a( n = `headerText`       v = client->_bind( flows_text )
        )->a( n = `items`            v = client->_bind( s_flows-t_flow )
        )->a( n = `visible`          v = client->_bind( flows_shown )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`
        )->a( n = `noDataText`       v = `No navigation and no session start in the draft table.`
        )->a( n = `class`            v = `sapUiMediumMarginBottom`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `From`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `To`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `8rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Times`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{SOURCE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TARGET}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{COUNT}` ).

    drafts->ele( `Table`
        )->a( n = `headerText`       v = `Drafts per user (pseudonymized unless user tracking is NAME)`
        )->a( n = `items`            v = client->_bind( s_drafts-t_user )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Drafts`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Oldest (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Newest (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DRAFTS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{OLDEST}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{NEWEST}` ).

    drafts->ele( `Table`
        )->a( n = `headerText` v = client->_bind( analysis_text )
        )->a( n = `items`      v = client->_bind( s_analysis-t_app )
        )->a( n = `visible`    v = client->_bind( analyzed )
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App (from the serialized draft, best effort)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Drafts`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `KB total`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `KB avg`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `KB max`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DRAFTS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB_AVG}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB_MAX}` ).

    " --- Installation & Security ----------------------------------------
    security = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `SECURITY`
        )->a( n = `text` v = `Installation & Security`
        )->a( n = `icon` v = `sap-icon://shield` ).

    security->ele( n = `SimpleForm` ns = `form`
        )->a( n = `title`    v = `Installation`
        )->a( n = `layout`   v = `ResponsiveGridLayout`
        )->a( n = `editable` v = `false`

        )->ele( n = `content` ns = `form`

            )->tag( `Label`
                )->a( n = `text` v = `abap2UI5 version`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_install-version )
            )->tag( `Label`
                )->a( n = `text` v = `Platform`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_install-platform )
            )->tag( `Label`
                )->a( n = `text` v = `User exit class`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_install-user_exit )
            )->tag( `Label`
                )->a( n = `text` v = `UI5 bootstrap`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_install-ui5_src )
            )->tag( `Label`
                )->a( n = `text` v = `Theme`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_install-ui5_theme )
            )->tag( `Label`
                )->a( n = `text` v = `Draft expiry`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_install-draft_expiry )
            )->tag( `Label`
                )->a( n = `text` v = `Admin cockpit access`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_head-auth_text ) ).

    security->ele( `Table`
        )->a( n = `headerText` v = `Security traffic light - read from the configuration the framework computes`
        )->a( n = `items`      v = client->_bind( t_checks )
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Check`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Why it matters`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `How to fix`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{TITLE}`
                        )->a( n = `icon`  v = `{ICON}`
                        )->a( n = `state` v = `{STATUS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FIX}` ).

    security->ele( `Table`
        )->a( n = `headerText` v = `Known addons (detected by class existence)`
        )->a( n = `items`      v = client->_bind( t_addons )
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Addon`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Kind`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Status`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Marker class`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Note`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Link`
                        )->a( n = `text`   v = `{NAME}`
                        )->a( n = `href`   v = `{URL}`
                        )->a( n = `target` v = `_blank`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KIND}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{STATUS}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MARKER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{NOTE}` ).

    security->ele( `Panel`
        )->a( n = `headerText` v = `Effective Content Security Policy and response headers`
        )->a( n = `expandable` v = `true`
        )->a( n = `expanded`   v = `false`
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->tag( `TextArea`
            )->a( n = `value`    v = client->_bind( s_install-csp )
            )->a( n = `editable` v = `false`
            )->a( n = `rows`     v = `6`
            )->a( n = `width`    v = `100%`
        )->tag( `TextArea`
            )->a( n = `value`    v = client->_bind( s_install-headers )
            )->a( n = `editable` v = `false`
            )->a( n = `rows`     v = `6`
            )->a( n = `width`    v = `100%` ).

    " --- Users ----------------------------------------------------------
    users = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `USERS`
        )->a( n = `text` v = `Users`
        )->a( n = `icon` v = `sap-icon://group` ).

    users->ele( `OverflowToolbar`
        )->tag( `Label`
            )->a( n = `text` v = `Location`
        )->ele( `Select`
            )->a( n = `selectedKey` v = client->_bind( users_location )
            )->a( n = `items`       v = client->_bind( t_loc_keys )
            )->a( n = `change`      v = client->_event( `USERS_LOCATION` )
            )->a( n = `width`       v = `16rem`

            )->ele( `items`
                )->tag( n = `Item` ns = `core`
                    )->a( n = `key`  v = `{KEY}`
                    )->a( n = `text` v = `{TEXT}`
            )->end(
        )->end(
        )->tag( `ToolbarSpacer`
        )->tag( `Text`
            )->a( n = `text` v = client->_bind( users_period ) ).

    users->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( users_text )
        )->a( n = `type`     v = `Information`
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginTopBottom` ).

    users->ele( `FlexBox`
        )->a( n = `wrap` v = `Wrap`

        )->ele( `VBox`
            )->a( n = `class` v = `sapUiMediumMarginEnd sapUiSmallMarginBottom`
            )->tag( `Title`
                )->a( n = `text`  v = `Roundtrips per day (UTC)`
                )->a( n = `level` v = `H4`
            )->tag( n = `HTML` ns = `core`
                )->a( n = `content` v = client->_bind( chart_days )
        )->end(
        )->ele( `VBox`
            )->a( n = `class` v = `sapUiSmallMarginBottom`
            )->tag( `Title`
                )->a( n = `text`  v = `Errors per day (UTC)`
                )->a( n = `level` v = `H4`
            )->tag( n = `HTML` ns = `core`
                )->a( n = `content` v = client->_bind( chart_errors ) ).

    users->tag( `Title`
        )->a( n = `text`    v = `Roundtrips per location`
        )->a( n = `level`   v = `H4`
        )->a( n = `visible` v = client->_bind( locations_shown ) ).
    users->tag( n = `HTML` ns = `core`
        )->a( n = `content` v = client->_bind( chart_locations ) ).

    users->ele( `Table`
        )->a( n = `headerText` v = `Locations - select one above to see its users and days`
        )->a( n = `items`      v = client->_bind( t_locations )
        )->a( n = `visible`    v = client->_bind( locations_shown )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Location`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Roundtrips`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Errors`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Error rate`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Slow`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Avg ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Apps`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Active`
                )->a( n = `press` v = client->_event( val = `USERS_LOCATION` arg = `${LOCATION}` )
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ROUNDTRIPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERRORS}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{ERR_PCT}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SLOW}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AVG_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APPS}` ).

    users->ele( `Table`
        )->a( n = `headerText`       v = client->_bind( users_title )
        )->a( n = `items`            v = client->_bind( s_users-t_user )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `50`
        )->a( n = `noDataText`       v = `No user recorded in this period.`
        )->a( n = `class`            v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Days`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Roundtrips`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Errors`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Error rate`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Avg ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `hAlign` v = `End`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Apps`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Most used app`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Location`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last seen (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DAYS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ROUNDTRIPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERRORS}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{ERR_PCT}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AVG_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TOP_APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LOCATION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST_SEEN}` ).

    " --- Live -----------------------------------------------------------
    live = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `LIVE`
        )->a( n = `text` v = `Live`
        )->a( n = `icon` v = `sap-icon://activity-individual` ).

    live->ele( `FlexBox`
        )->a( n = `wrap` v = `Wrap`

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Active sessions`
            )->a( n = `subheader` v = `drafts written in the last 5 minutes`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `DRAFTS` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_live-sessions )
                            )->a( n = `icon`       v = `sap-icon://activity-items`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Active users`
            )->a( n = `subheader` v = `owners of those drafts`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `USERS` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_live-users )
                            )->a( n = `icon`       v = `sap-icon://group`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Apps in use`
            )->a( n = `subheader` v = `from the monitor, last 5 minutes`
            )->a( n = `press`     v = client->_event( val = `TILE` arg = `APPS` )
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_live-apps )
                            )->a( n = `icon`       v = `sap-icon://product`
                            )->a( n = `withMargin` v = `false` ).

    live->ele( `Table`
        )->a( n = `headerText` v = `Apps used in the last 5 minutes (roundtrip monitor)`
        )->a( n = `items`      v = client->_bind( s_live-t_app )
        )->a( n = `noDataText` v = `No recorded roundtrip in the last 5 minutes.`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Users`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last seen (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USERS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST_SEEN}` ).

    live->ele( `Table`
        )->a( n = `headerText` v = `Sessions with a step in the last 5 minutes - open one to see what the user is doing`
        )->a( n = `items`      v = client->_bind( s_live_sessions-t_session )
        )->a( n = `visible`    v = client->_bind( s_head-can_change )
        )->a( n = `noDataText` v = `No draft written in the last 5 minutes.`
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App (newest step)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Steps`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last step (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Duration`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Signs of trouble`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`      v = `Active`
                )->a( n = `highlight` v = `{STATE}`
                )->a( n = `press`     v = client->_event( val = `SESSION_OPEN` arg = `${ID}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{STEPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DURATION}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{SIGNALS}`
                        )->a( n = `state` v = `{SIGNAL_STATE}` ).

    live->ele( `OverflowToolbar`
        )->a( n = `visible` v = client->_bind( s_live-check_lock )
        )->a( n = `class`   v = `sapUiSmallMarginTop`

        )->tag( `Text`
            )->a( n = `text` v = `The lock-manager addon is installed - its SM12-like monitor shows the locks held across roundtrips.`
        )->tag( `Button`
            )->a( n = `text`  v = `Open lock monitor`
            )->a( n = `icon`  v = `sap-icon://locked`
            )->a( n = `press` v = client->_event( `LOCKS` ) ).

    " --- Agents ---------------------------------------------------------
    agents = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `AGENTS`
        )->a( n = `text` v = `Agents`
        )->a( n = `icon` v = `sap-icon://chain-link` ).

    agents->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_agent-text )
        )->a( n = `type`     v = client->_bind( s_agent-strip_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    agents->ele( `FlexBox`
        )->a( n = `wrap`    v = `Wrap`
        )->a( n = `visible` v = client->_bind( s_agent-readable )

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Agent calls`
            )->a( n = `subheader` v = `selected period`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = `tool calls in the audit log`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_agent-calls )
                            )->a( n = `icon`       v = `sap-icon://chain-link`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Refused by policy`
            )->a( n = `subheader` v = `selected period`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = `disabled, not enabled, forbidden, needs a human`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_agent-policy )
                            )->a( n = `valueColor` v = `Critical`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Refused or failed`
            )->a( n = `subheader` v = `selected period`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = `validation, session, app errors`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_agent-validation )
                            )->a( n = `valueColor` v = `Error`
                            )->a( n = `withMargin` v = `false`

                    )->end(
                )->end(
            )->end(
        )->end(

        )->ele( `GenericTile`
            )->a( n = `header`    v = `Users`
            )->a( n = `subheader` v = `selected period`
            )->a( n = `class`     v = `sapUiTinyMarginEnd sapUiTinyMarginBottom`

            )->ele( `tileContent`
                )->ele( `TileContent`
                    )->a( n = `footer` v = `distinct SAP users behind the calls`

                    )->ele( `content`

                        )->tag( `NumericContent`
                            )->a( n = `value`      v = client->_bind( s_agent-users )
                            )->a( n = `icon`       v = `sap-icon://group`
                            )->a( n = `withMargin` v = `false` ).

    agents->ele( n = `SimpleForm` ns = `form`
        )->a( n = `layout`   v = `ResponsiveGridLayout`
        )->a( n = `editable` v = `false`
        )->a( n = `visible`  v = client->_bind( s_agent-installed )

        )->ele( n = `content` ns = `form`

            )->tag( `Label`
                )->a( n = `text` v = `Endpoint enabled`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_agent-enabled_text ) ).

    agents->ele( `Table`
        )->a( n = `headerText` v = `Agent calls per day (UTC)`
        )->a( n = `items`      v = client->_bind( s_agent-t_day )
        )->a( n = `visible`    v = client->_bind( s_agent-readable )
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Day`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Calls`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Refused by policy`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Refused or failed`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{DAY}`
                    )->tag( `ProgressIndicator`
                        )->a( n = `percentValue` v = `{BAR}`
                        )->a( n = `displayValue` v = `{CALLS}`
                        )->a( n = `state`        v = `{= ${STATE} || 'None' }`
                        )->a( n = `showValue`    v = `true`
                    )->tag( `Text`
                        )->a( n = `text` v = `{POLICY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALIDATION}` ).

    agents->ele( `Table`
        )->a( n = `headerText` v = `Agent calls per app`
        )->a( n = `items`      v = client->_bind( s_agent-t_app )
        )->a( n = `visible`    v = client->_bind( s_agent-readable )
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `App`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Calls`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Refused by policy`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Refused or failed`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last call (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{NAME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CALLS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{POLICY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALIDATION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST}` ).

    agents->ele( `Table`
        )->a( n = `headerText` v = `Agent calls per MCP client`
        )->a( n = `items`      v = client->_bind( s_agent-t_client )
        )->a( n = `visible`    v = client->_bind( s_agent-readable )
        )->a( n = `class`      v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Client (name and version from initialize)`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Calls`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Refused by policy`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Refused or failed`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last call (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{NAME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CALLS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{POLICY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALIDATION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST}` ).

    agents->ele( `Table`
        )->a( n = `headerText`       v = `Last agent calls (user hidden unless user tracking is NAME)`
        )->a( n = `items`            v = client->_bind( s_agent-t_last )
        )->a( n = `visible`          v = client->_bind( s_agent-readable )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`
        )->a( n = `class`            v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Time (UTC)`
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
                        )->a( n = `text` v = `Operation`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Event`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Outcome`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Text`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Client`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{TIME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{APP}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{OPERATION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{EVENT}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{KIND}`
                        )->a( n = `state` v = `{STATE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CLIENT}` ).

    " --- Settings -------------------------------------------------------
    settings = bar->ele( `IconTabFilter`
        )->a( n = `key`  v = `SETTINGS`
        )->a( n = `text` v = `Settings`
        )->a( n = `icon` v = `sap-icon://action-settings` ).

    settings->ele( n = `SimpleForm` ns = `form`
        )->a( n = `title`    v = `Roundtrip monitor`
        )->a( n = `layout`   v = `ResponsiveGridLayout`
        )->a( n = `editable` v = `true`

        )->ele( n = `content` ns = `form`

            )->tag( `Label`
                )->a( n = `text` v = `Mode`
            )->ele( `Select`
                )->a( n = `selectedKey` v = client->_bind( s_set-mode )
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )

                )->ele( `items`

                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `ALL`
                        )->a( n = `text` v = `ALL - every roundtrip`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `SAMPLE`
                        )->a( n = `text` v = `SAMPLE - errors plus a share of the rest`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `ERRORS`
                        )->a( n = `text` v = `ERRORS - only failed roundtrips`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `OFF`
                        )->a( n = `text` v = `OFF - record nothing`

                )->end(
            )->end(

            )->tag( `Label`
                )->a( n = `text` v = `Sample share (%: 1, 2, 4, 5, 10, 20, 25, 50, 100)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-sample_pct )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Slow roundtrip from (ms)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-slow_ms )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Retention log, users, activity (days)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-retention_days )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Retention aggregates (days)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-agg_retention_days )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `User tracking`
            )->ele( `Select`
                )->a( n = `selectedKey` v = client->_bind( s_set-user_tracking )
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )

                )->ele( `items`

                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `HASH`
                        )->a( n = `text` v = `HASH - daily pseudonym, no names (default)`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `NONE`
                        )->a( n = `text` v = `NONE - users are not counted`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `NAME`
                        )->a( n = `text` v = `NAME - store user names (works council!)`

                )->end(
            )->end(

            )->tag( `Label`
                )->a( n = `text` v = `App unused after (days)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-unused_days )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Hint: response larger than (KB)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-response_warn_kb )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Hint: model larger than (KB)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-model_warn_kb )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Recorder: keep requests and responses (days, 0 = off)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-wire_days )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
            )->tag( `Button`
                )->a( n = `text`    v = `Save settings`
                )->a( n = `type`    v = `Emphasized`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
                )->a( n = `press`   v = client->_event( `SETTINGS_SAVE` ) ).

    settings->ele( n = `SimpleForm` ns = `form`
        )->a( n = `title`    v = `Alerts - evaluated by the housekeeping job z2ui5_cl_cockpit_job=>run( )`
        )->a( n = `layout`   v = `ResponsiveGridLayout`
        )->a( n = `editable` v = `true`

        )->ele( n = `content` ns = `form`

            )->tag( `Label`
                )->a( n = `text` v = `Error rate from (%, 0 = off)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-alert_err_pct )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `p95 response time from (ms, 0 = off)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-alert_p95_ms )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Only with at least (roundtrips)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-alert_min_cnt )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Window: running UTC hour plus (hours)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-alert_hours )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Notification`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_alerts-notifier )
            )->tag( `Label`
            )->tag( `Button`
                )->a( n = `text`    v = `Save settings`
                )->a( n = `type`    v = `Emphasized`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
                )->a( n = `press`   v = client->_event( `SETTINGS_SAVE` )
            )->tag( `Label`
            )->tag( `Button`
                )->a( n = `text`    v = `Send a test notification`
                )->a( n = `icon`    v = `sap-icon://email`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
                )->a( n = `press`   v = client->_event( `ALERT_TEST` ) ).

    settings->ele( n = `SimpleForm` ns = `form`
        )->a( n = `title`    v = `Sessions, locations and errors - applied by z2ui5_cl_cockpit_exit=>apply( ) in the user exit`
        )->a( n = `layout`   v = `ResponsiveGridLayout`
        )->a( n = `editable` v = `true`

        )->ele( n = `content` ns = `form`

            )->tag( `Label`
                )->a( n = `text` v = `Delete the steps of a session`
            )->ele( `Select`
                )->a( n = `selectedKey` v = client->_bind( s_set-clean_mode )
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )

                )->ele( `items`

                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `FRAMEWORK`
                        )->a( n = `text` v = `FRAMEWORK - abap2UI5 keeps the last steps (default)`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `APP_SWITCH`
                        )->a( n = `text` v = `APP_SWITCH - when the user changes the app`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `APPS`
                        )->a( n = `text` v = `APPS - when the user enters one of the apps below`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `NEVER`
                        )->a( n = `text` v = `NEVER - keep all steps until they expire`

                )->end(
            )->end(

            )->tag( `Label`
                )->a( n = `text` v = `Steps kept per session (abap2UI5, at least 2)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-clean_keep )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Apps that delete the steps (comma separated, e.g. the menu)`
            )->tag( `Input`
                )->a( n = `value`       v = client->_bind( s_set-clean_apps )
                )->a( n = `placeholder` v = `ZCL_MY_MENU, ZCL_MY_START`
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Location: attribute of the apps (e.g. MV_LGNUM, empty = off)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-loc_attr )
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Location names`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( location_class )
            )->tag( `Label`
                )->a( n = `text` v = `Error details for`
            )->ele( `Select`
                )->a( n = `selectedKey` v = client->_bind( s_set-err_details )
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )

                )->ele( `items`

                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `ALL`
                        )->a( n = `text` v = `ALL - every user`
                    )->tag( n = `Item` ns = `core`
                        )->a( n = `key`  v = `LISTED`
                        )->a( n = `text` v = `LISTED - administrators and role ERR_DETAIL, a short text for all others`

                )->end(
            )->end(

            )->tag( `Label`
                )->a( n = `text` v = `Support: last actions sent with a report`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-actions_max )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Support: delete problems done after (days)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-problem_days )
                )->a( n = `type`    v = `Number`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Jira: destination (SM59 / communication arrangement)`
            )->tag( `Input`
                )->a( n = `value`   v = client->_bind( s_set-jira_dest )
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Jira: project key and issue type`
            )->tag( `Input`
                )->a( n = `value`       v = client->_bind( s_set-jira_project )
                )->a( n = `placeholder` v = `project key, e.g. WMS`
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )
            )->tag( `Input`
                )->a( n = `value`       v = client->_bind( s_set-jira_type )
                )->a( n = `placeholder` v = `Task`
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )
            )->tag( `Label`
                )->a( n = `text` v = `Jira: link to an issue (the key is appended)`
            )->tag( `Input`
                )->a( n = `value`       v = client->_bind( s_set-jira_browse )
                )->a( n = `placeholder` v = `https://your-company.atlassian.net/browse/`
                )->a( n = `enabled`     v = client->_bind( s_head-can_change )
            )->tag( `Label`
            )->tag( `Button`
                )->a( n = `text`    v = `Save settings`
                )->a( n = `type`    v = `Emphasized`
                )->a( n = `enabled` v = client->_bind( s_head-can_change )
                )->a( n = `press`   v = client->_event( `SETTINGS_SAVE` ) ).

    CLEAR temp1.
    INSERT `${ROLE}` INTO TABLE temp1.
    INSERT `${UNAME}` INTO TABLE temp1.
    INSERT `${SCOPE}` INTO TABLE temp1.
    settings->ele( `Table`
        )->a( n = `items`      v = client->_bind( t_members )
        )->a( n = `noDataText` v = `Nobody yet - the administrators see everything.`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`

                )->tag( `Title`
                    )->a( n = `text` v = `Shift leads and error details`
                )->tag( `ToolbarSpacer`
                )->ele( `Select`
                    )->a( n = `selectedKey` v = client->_bind( s_new_member-role )
                    )->a( n = `enabled`     v = client->_bind( s_head-can_change )

                    )->ele( `items`

                        )->tag( n = `Item` ns = `core`
                            )->a( n = `key`  v = `LEAD`
                            )->a( n = `text` v = `Shift lead`
                        )->tag( n = `Item` ns = `core`
                            )->a( n = `key`  v = `ERR_DETAIL`
                            )->a( n = `text` v = `Sees error details`

                    )->end(
                )->end(
                )->tag( `Input`
                    )->a( n = `value`       v = client->_bind( s_new_member-uname )
                    )->a( n = `placeholder` v = `user name`
                    )->a( n = `width`       v = `10rem`
                    )->a( n = `enabled`     v = client->_bind( s_head-can_change )
                )->tag( `Input`
                    )->a( n = `value`       v = client->_bind( s_new_member-scope )
                    )->a( n = `placeholder` v = `location, * = all`
                    )->a( n = `width`       v = `10rem`
                    )->a( n = `enabled`     v = client->_bind( s_head-can_change )
                )->tag( `Button`
                    )->a( n = `text`    v = `Add`
                    )->a( n = `icon`    v = `sap-icon://add`
                    )->a( n = `enabled` v = client->_bind( s_head-can_change )
                    )->a( n = `press`   v = client->_event( `MEMBER_ADD` )

            )->end(
        )->end(

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Role`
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
                        )->a( n = `text` v = `Location`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Added by`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Added (UTC)`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = ``
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{ROLE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{UNAME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SCOPE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CREATED_BY}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{CREATED_AT}`
                    )->tag( `Button`
                        )->a( n = `icon`    v = `sap-icon://delete`
                        )->a( n = `type`    v = `Transparent`
                        )->a( n = `tooltip` v = `Remove`
                        )->a( n = `enabled` v = client->_bind( s_head-can_change )
                        )->a( n = `press`   v = client->_event( val   = `MEMBER_REMOVE`
                                                                t_arg = temp1 ) ).

    settings->tag( `MessageStrip`
        )->a( n = `text`     v = `Germany and other countries: recording which user used which app and how long ` &&
                                 `it took can be performance and behaviour monitoring subject to works council ` &&
                                 `co-determination (BetrVG section 87 (1) no. 6). HASH and NONE store no user names; ` &&
                                 `agree NAME with your works council and data protection officer first.`
        )->a( n = `type`     v = `Information`
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginTop sapUiSmallMarginBottom` ).

    settings->ele( `Table`
        )->a( n = `headerText` v = client->_bind( s_head-auth_text )
        )->a( n = `items`      v = client->_bind( t_admins )
        )->a( n = `noDataText` v = `No administrator.`

        )->ele( `headerToolbar`
            )->ele( `OverflowToolbar`

                )->tag( `Title`
                    )->a( n = `text` v = `Administrators`
                )->tag( `ToolbarSpacer`
                )->tag( `Input`
                    )->a( n = `value`       v = client->_bind( new_admin )
                    )->a( n = `placeholder` v = `user name`
                    )->a( n = `width`       v = `12rem`
                    )->a( n = `enabled`     v = client->_bind( s_head-can_change )
                )->tag( `Button`
                    )->a( n = `text`    v = `Add`
                    )->a( n = `icon`    v = `sap-icon://add`
                    )->a( n = `enabled` v = client->_bind( s_head-can_change )
                    )->a( n = `press`   v = client->_event( `ADMIN_ADD` )

            )->end(
        )->end(

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `User`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `5rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = ``
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{UNAME}`
                    )->tag( `Button`
                        )->a( n = `icon`    v = `sap-icon://delete`
                        )->a( n = `type`    v = `Transparent`
                        )->a( n = `tooltip` v = `Remove`
                        )->a( n = `enabled` v = client->_bind( s_head-can_change )
                        )->a( n = `press`   v = client->_event( val = `ADMIN_REMOVE` arg = `${UNAME}` ) ).

    settings->ele( `Table`
        )->a( n = `headerText`       v = `Change log - claims, administrators, settings, deletions, reproductions`
        )->a( n = `items`            v = client->_bind( t_log )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `20`
        )->a( n = `class`            v = `sapUiMediumMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Time (UTC)`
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
                        )->a( n = `text` v = `Action`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `50%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Details`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{TIME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ACTION}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}` ).

    client->view_display( view->stringify( ) ).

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
            )->a( n = `title`       v = `abap2UI5 Admin Cockpit`
            )->a( n = `text`        v = `No authorization`
            )->a( n = `description` v = `Ask an administrator of the cockpit to add your user.`
            )->a( n = `icon`        v = `sap-icon://locked` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD on_claim.

    IF client->check_on_event( `CLAIM_ROLE` ) IS NOT INITIAL.
      " the cockpit itself is built by main( ), with the rights and the
      " enum defaults of every other start
      result = /z2ui5/cl_cockpit_auth=>claim( ).
      IF result = abap_false.
        view_claim( `Somebody else claimed the administrator role a moment ago - ask that user to add you.` ).
      ENDIF.
      RETURN.
    ENDIF.

    view_claim( ).

  ENDMETHOD.

  METHOD view_claim.

    DATA view TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp1 TYPE xsdboolean.
    view = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `View` ns = `mvc`
            )->a( n = `xmlns`        v = `sap.m`
            )->a( n = `xmlns:mvc`    v = `sap.ui.core.mvc`
            )->a( n = `displayBlock` v = `true`
            )->a( n = `height`       v = `100%` ).

    content = view->ele( `Shell`
        )->ele( `Page`
            )->a( n = `title` v = `abap2UI5 Admin Cockpit - claim the administrator role`

            )->ele( `content` ).

    temp1 = boolc( message IS NOT INITIAL ).
    content->tag( `MessageStrip`
        )->a( n = `text`     t = message
        )->a( n = `type`     v = `Error`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  b = temp1
        )->a( n = `class`    v = `sapUiSmallMargin` ).

    content->ele( `VBox`
        )->a( n = `class` v = `sapUiMediumMargin`

        )->tag( `Title`
            )->a( n = `text`  v = `This admin cockpit has no administrator yet`
            )->a( n = `level` v = `H2`
        )->tag( `Text`
            )->a( n = `text`  v = `The cockpit shows usage and configuration of the whole system and can delete ` &&
                                  `drafts, so it shows nothing until it has an administrator. The first user who ` &&
                                  `claims the role becomes that administrator and adds everybody else on the ` &&
                                  `Settings tab. The claim is written to the cockpit's change log.`
            )->a( n = `class` v = `sapUiSmallMarginTop`
        )->tag( `Text`
            )->a( n = `text`  t = |You are logged on as { sy-uname }. If you are not the person who should administer | &&
                                  |abap2UI5 on this system, close this page and tell that person.|
            )->a( n = `class` v = `sapUiSmallMarginTop`
        )->tag( `Button`
            )->a( n = `text`  t = |Claim the administrator role for { sy-uname }|
            )->a( n = `icon`  v = `sap-icon://locked`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `CLAIM_ROLE` )
            )->a( n = `class` v = `sapUiMediumMarginTop` ).

    client->view_display( view->stringify( ) ).

  ENDMETHOD.

  METHOD popup_app.

    " the roundtrips without an app have no drafts, variants or sessions of
    " their own to show
    DATA temp3 TYPE string.
    DATA lv_app_known LIKE temp3.
    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA app_content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    IF detail_app = /z2ui5/cl_cockpit_stats=>c_no_app.
      temp3 = `false`.
    ELSE.
      temp3 = `true`.
    ENDIF.
    lv_app_known = temp3.

    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`        t = |Events of { detail_app }|
        )->a( n = `contentWidth` v = `80%`
        )->a( n = `resizable`    v = `true` ).

    app_content = dialog->ele( `content` ).

    app_content->ele( `Table`
        )->a( n = `items` v = client->_bind( t_events )

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Event`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Roundtrips`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Avg ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `p95 ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Max ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Errors`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Avg KB`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Last used`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{EVENT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ROUNDTRIPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{AVG_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{P95_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MAX_MS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{ERRORS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{KB_RES_AVG}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST_USED}` ).

    app_content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( app_objects_text )
        )->a( n = `type`     v = `Information`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( app_objects_shown )
        )->a( n = `class`    v = `sapUiSmallMarginTop` ).

    app_content->ele( `Table`
        )->a( n = `items`   v = client->_bind( s_app_objects-t_object )
        )->a( n = `visible` v = client->_bind( app_objects_shown )

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Business object`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `In drafts`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `For example in field`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{OBJECT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DRAFTS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FIELD}` ).

    " buttons, not beginButton / endButton - a Dialog ignores those two once
    " buttons is set, and the footer has three here
    dialog->ele( `buttons`
        )->tag( `Button`
            )->a( n = `text`    v = `Business objects`
            )->a( n = `icon`    v = `sap-icon://customer-and-supplier`
            )->a( n = `tooltip` v = `The business objects this app works with, from its drafts - types only, no values`
            )->a( n = `visible` v = lv_app_known
            )->a( n = `press`   v = client->_event( `APP_OBJECTS` )
        )->tag( `Button`
            )->a( n = `text`    v = `Process variants`
            )->a( n = `icon`    v = `sap-icon://process`
            )->a( n = `tooltip` v = `The ways users go through this app, from the recorder - counted, failures marked`
            )->a( n = `visible` v = lv_app_known
            )->a( n = `press`   v = client->_event( `APP_VARIANTS` )
        )->tag( `Button`
            )->a( n = `text`    v = `Sessions of this app`
            )->a( n = `icon`    v = `sap-icon://history`
            )->a( n = `visible` v = lv_app_known
            )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->a( n = `press`   v = client->_event( `APP_SESSIONS` )
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->follow_up_action( /z2ui5/if_client=>cs_event-popup_close ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD popup_error.

    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core`
            )->a( n = `xmlns:form` v = `sap.ui.layout.form` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`        v = `Error details`
        )->a( n = `contentWidth` v = `85%`
        )->a( n = `resizable`    v = `true` ).

    content = dialog->ele( `content` ).

    content->ele( n = `SimpleForm` ns = `form`
        )->a( n = `layout`   v = `ResponsiveGridLayout`
        )->a( n = `editable` v = `false`

        )->ele( n = `content` ns = `form`

            )->tag( `Label`
                )->a( n = `text` v = `App`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_error-app )
            )->tag( `Label`
                )->a( n = `text` v = `Event`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_error-event )
            )->tag( `Label`
                )->a( n = `text` v = `Exception class`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_error-error_class )
            )->tag( `Label`
                )->a( n = `text` v = `Occurrences`
            )->tag( `Text`
                )->a( n = `text` v = client->_bind( s_error-count ) ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( error_outcome )
        )->a( n = `type`     v = `Information`
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginTopBottom` ).

    content->ele( `Table`
        )->a( n = `headerText`       v = `Occurrences, newest first - select one for its full exception chain`
        )->a( n = `items`            v = client->_bind( t_occurrences )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `10`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Time (UTC)`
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
                        )->a( n = `text` v = `Draft id`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `ms`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Start`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Afterwards`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`  v = `Active`
                )->a( n = `press` v = client->_event( val = `ERROR_OCC` arg = `${ID}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{TIME}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USER}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DRAFT_ID}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{MS_TOTAL}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{START}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{AFTERWARDS}`
                        )->a( n = `state` v = `{AFTERWARDS_STATE}` ).

    content->tag( `TextArea`
        )->a( n = `value`    v = client->_bind( error_text )
        )->a( n = `editable` v = `false`
        )->a( n = `rows`     v = `12`
        )->a( n = `width`    v = `100%` ).

    content->ele( `OverflowToolbar`

        )->tag( `Text`
            )->a( n = `text` v = client->_bind( repro_hint )
        )->tag( `ToolbarSpacer`
        )->tag( `Button`
            )->a( n = `text`    v = `Reproduce...`
            )->a( n = `icon`    v = `sap-icon://redo`
            )->a( n = `enabled` v = client->_bind( repro_enabled )
            )->a( n = `tooltip` v = `Re-runs the app logic of the selected occurrence - asks first`
            )->a( n = `press`   v = client->_event( `REPRODUCE` )
        )->tag( `Button`
            )->a( n = `text`    v = `Open session`
            )->a( n = `icon`    v = `sap-icon://history`
            )->a( n = `enabled` v = client->_bind( session_enabled )
            )->a( n = `tooltip` v = `The steps of the user up to this error, from the draft table - administrators only`
            )->a( n = `press`   v = client->_event( `SESSION_FROM_ERROR` )
        )->tag( `Button`
            )->a( n = `text`    v = `Analyze failures`
            )->a( n = `icon`    v = `sap-icon://lightbulb`
            )->a( n = `enabled` v = client->_bind( s_head-can_change )
            )->a( n = `tooltip` v = `What the failing cases have in common, against other states of the app - administrators only`
            )->a( n = `press`   v = client->_event( `ERROR_ANALYZE` ) ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( failures_text )
        )->a( n = `type`     v = client->_bind( failures_strip )
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( failures_shown )
        )->a( n = `class`    v = `sapUiSmallMarginTopBottom` ).

    content->ele( `Table`
        )->a( n = `headerText` v = `Values the failing cases share - a hint at the cause`
        )->a( n = `items`      v = client->_bind( s_failures-t_common )
        )->a( n = `visible`    v = client->_bind( failures_shown )
        )->a( n = `noDataText` v = `No value tells the failing cases from the others.`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Field`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `How often`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{PATH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}` ).

    content->ele( `Table`
        )->a( n = `headerText` v = `Business objects in the failing cases`
        )->a( n = `items`      v = client->_bind( s_failures-t_business )
        )->a( n = `visible`    v = client->_bind( failures_shown )
        )->a( n = `noDataText` v = `No business object recognized in the failing cases.`
        )->a( n = `class`      v = `sapUiSmallMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Business object`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `In failing cases`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{OBJECT}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{DRAFTS}` ).

    dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->follow_up_action( /z2ui5/if_client=>cs_event-popup_close ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD popup_confirm_delete.

    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`     v = `Delete expired drafts`
        )->a( n = `type`      v = `Message`
        )->a( n = `state`     v = `Warning`
        )->a( n = `draggable` v = `true` ).

    dialog->ele( `content`
        )->tag( `Text`
            )->a( n = `text` t = |{ s_drafts-rows_expired } drafts are older than the expiry of { s_drafts-expiry_hours } | &&
                                 |hours (written before { s_drafts-cutoff } UTC). Users returning to such a session | &&
                                 |start their app anew. Delete them now?| ).

    dialog->ele( `beginButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Delete`
            )->a( n = `type`  v = `Reject`
            )->a( n = `press` v = client->_event( `DRAFTS_DELETE_OK` ) ).

    dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Cancel`
            )->a( n = `press` v = client->follow_up_action( /z2ui5/if_client=>cs_event-popup_close ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD popup_confirm_reproduce.

    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`        v = `Reproduce - this runs the app logic again`
        )->a( n = `type`         v = `Message`
        )->a( n = `state`        v = `Warning`
        )->a( n = `contentWidth` v = `40rem` ).

    dialog->ele( `content`
        )->tag( `Text`
            )->a( n = `text` t = |{ s_error-app } is resumed from draft { s_occ-draft_id_prev } and event | &&
                                 |{ s_occ-event } is fired again through the headless frontend. This RE-RUNS the | &&
                                 |app logic for real, as you ({ sy-uname }) and with your authorizations: whatever | &&
                                 |the app writes, posts or sends happens again, and is committed if the app commits. | &&
                                 |It works only for draft-based (not sticky) apps, for your own drafts, and as long | &&
                                 |as the draft has not expired. Values typed in that roundtrip and event arguments | &&
                                 |are not recorded and not replayed. The replay is written to the change log. | &&
                                 |Run it now?| ).

    dialog->ele( `beginButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Re-run the app logic`
            )->a( n = `type`  v = `Reject`
            )->a( n = `press` v = client->_event( `REPRODUCE_OK` ) ).

    dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Cancel`
            )->a( n = `press` v = client->_event( `REPRODUCE_BACK` ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD popup_reproduce.

    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`        v = `Reproduce - result of the replay`
        )->a( n = `contentWidth` v = `85%`
        )->a( n = `resizable`    v = `true` ).

    content = dialog->ele( `content` ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( s_repro-summary )
        )->a( n = `type`     v = client->_bind( s_repro-strip_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMargin` ).

    content->tag( `TextArea`
        )->a( n = `value`       v = client->_bind( s_repro-error_text )
        )->a( n = `editable`    v = `false`
        )->a( n = `rows`        v = `8`
        )->a( n = `width`       v = `100%`
        )->a( n = `placeholder` v = `no exception`
        )->a( n = `class`       v = `sapUiSmallMarginBottom` ).

    content->ele( `Table`
        )->a( n = `headerText` v = `Messages the app showed in the replay`
        )->a( n = `items`      v = client->_bind( s_repro-t_message )
        )->a( n = `noDataText` v = `No message.`

        )->ele( `columns`

            )->ele( `Column`
                )->a( n = `width` v = `8rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Type`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Text`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{TYPE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{TEXT}` ).

    content->tag( `Label`
        )->a( n = `text`  v = `View XML after the replay (every open layer)`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).

    content->tag( `TextArea`
        )->a( n = `value`       v = client->_bind( s_repro-view_xml )
        )->a( n = `editable`    v = `false`
        )->a( n = `rows`        v = `12`
        )->a( n = `width`       v = `100%`
        )->a( n = `placeholder` v = `no view - the replayed roundtrip displayed none (the view before it is not recorded)` ).

    dialog->ele( `beginButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Back to the error`
            )->a( n = `press` v = client->_event( `REPRODUCE_BACK` ) ).

    dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->follow_up_action( /z2ui5/if_client=>cs_event-popup_close ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD popup_session.

    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`         t = |Session of { s_session-user } - { s_session-app }|
        )->a( n = `contentWidth`  v = `95%`
        )->a( n = `contentHeight` v = `90%`
        )->a( n = `resizable`     v = `true`
        )->a( n = `draggable`     v = `true` ).

    content = dialog->ele( `content` ).

    content->ele( `OverflowToolbar`

        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://close-command-field`
            )->a( n = `tooltip` v = `First step`
            )->a( n = `enabled` v = client->_bind( step_can_back )
            )->a( n = `press`   v = client->_event( `STEP_FIRST` )
        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://navigation-left-arrow`
            )->a( n = `text`    v = `Back`
            )->a( n = `enabled` v = client->_bind( step_can_back )
            )->a( n = `press`   v = client->_event( `STEP_BACK` )
        )->tag( `Title`
            )->a( n = `text`  v = client->_bind( step_text )
            )->a( n = `class` v = `sapUiTinyMarginBeginEnd`
        )->tag( `Button`
            )->a( n = `icon`      v = `sap-icon://navigation-right-arrow`
            )->a( n = `text`      v = `Next`
            )->a( n = `iconFirst` v = `false`
            )->a( n = `enabled`   v = client->_bind( step_can_next )
            )->a( n = `press`     v = client->_event( `STEP_NEXT` )
        )->tag( `Button`
            )->a( n = `icon`    v = `sap-icon://open-command-field`
            )->a( n = `tooltip` v = `Last step`
            )->a( n = `enabled` v = client->_bind( step_can_next )
            )->a( n = `press`   v = client->_event( `STEP_LAST` )
        )->tag( `Button`
            )->a( n = `text`    v = client->_bind( step_pin_text )
            )->a( n = `icon`    v = `sap-icon://pushpin-off`
            )->a( n = `tooltip` v = `Compare every other step with this one instead of with the step before it`
            )->a( n = `press`   v = client->_event( `STEP_PIN` )
        )->tag( `ToolbarSpacer`
        )->tag( `CheckBox`
            )->a( n = `text`     v = `Only changes`
            )->a( n = `selected` v = client->_bind( step_changes )
            )->a( n = `select`   v = client->_event( `STEP_REFRESH` )
        )->tag( `CheckBox`
            )->a( n = `text`     v = `Framework objects`
            )->a( n = `selected` v = client->_bind( step_all )
            )->a( n = `select`   v = client->_event( `STEP_REFRESH` )
        )->tag( `SearchField`
            )->a( n = `value`       v = client->_bind( step_search )
            )->a( n = `search`      v = client->_event( `STEP_REFRESH` )
            )->a( n = `placeholder` v = `Field or value`
            )->a( n = `width`       v = `14rem`
        )->tag( `Button`
            )->a( n = `text`    v = `Screen`
            )->a( n = `icon`    v = `sap-icon://display`
            )->a( n = `enabled` v = client->_bind( step_has_wire )
            )->a( n = `tooltip` v = `The screen of this step as the user saw it, from the recorder - step through it`
            )->a( n = `press`   v = client->_event( `STEP_SCREEN` )
        )->tag( `Button`
            )->a( n = `text`    v = `Request / Response`
            )->a( n = `icon`    v = `sap-icon://source-code`
            )->a( n = `enabled` v = client->_bind( step_has_wire )
            )->a( n = `tooltip` v = `What went over the wire for this step, from the recorder`
            )->a( n = `press`   v = client->_event( `STEP_WIRE` )
        )->tag( `Button`
            )->a( n = `text`    v = `Story`
            )->a( n = `icon`    v = `sap-icon://course-book`
            )->a( n = `tooltip` v = `The session as a story - what the user did and saw, step by step, to copy into a ticket`
            )->a( n = `press`   v = client->_event( `SESSION_STORY` )
        )->tag( `Button`
            )->a( n = `text`    v = `Export`
            )->a( n = `icon`    v = `sap-icon://download`
            )->a( n = `tooltip` v = `The whole session as a text file - every step and what changed, to attach to a ticket`
            )->a( n = `press`   v = client->_event( `SESSION_EXPORT` ) ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( step_info )
        )->a( n = `type`     v = client->_bind( step_strip )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMarginTopBottom` ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( business_text )
        )->a( n = `type`     v = `Information`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( business_shown )
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( trouble_text )
        )->a( n = `type`     v = `Error`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( trouble_shown )
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( stuck_text )
        )->a( n = `type`     v = `Warning`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( stuck_shown )
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( growth_text )
        )->a( n = `type`     v = `Warning`
        )->a( n = `showIcon` v = `true`
        )->a( n = `visible`  v = client->_bind( growth_shown )
        )->a( n = `class`    v = `sapUiSmallMarginBottom` ).

    content->ele( `VBox`
        )->a( n = `visible` v = client->_bind( history_shown )
        )->a( n = `class`   v = `sapUiSmallMarginBottom`

        )->ele( `items`

            )->ele( `OverflowToolbar`

                )->tag( `Title`
                    )->a( n = `text` v = client->_bind( history_title )
                )->tag( `ToolbarSpacer`
                )->tag( `Button`
                    )->a( n = `icon`    v = `sap-icon://decline`
                    )->a( n = `tooltip` v = `Close the history`
                    )->a( n = `press`   v = client->_event( `HISTORY_CLOSE` )

            )->end(
            )->ele( `ScrollContainer`
                )->a( n = `height`     v = `10rem`
                )->a( n = `vertical`   v = `true`
                )->a( n = `horizontal` v = `false`

                )->ele( `Table`
                    )->a( n = `items` v = client->_bind( t_history )

                    )->ele( `columns`

                        )->ele( `Column`
                            )->a( n = `width` v = `4rem`
                            )->ele( `header`
                                )->tag( `Text`
                                    )->a( n = `text` v = `Step`
                            )->end(
                        )->end(
                        )->ele( `Column`
                            )->a( n = `width` v = `11rem`
                            )->ele( `header`
                                )->tag( `Text`
                                    )->a( n = `text` v = `Time (UTC)`
                            )->end(
                        )->end(
                        )->ele( `Column`
                            )->ele( `header`
                                )->tag( `Text`
                                    )->a( n = `text` v = `Value`
                            )->end(
                        )->end(
                        )->ele( `Column`
                            )->a( n = `width` v = `7rem`
                            )->ele( `header`
                                )->tag( `Text`
                                    )->a( n = `text` v = `Change`
                            )->end(
                        )->end(

                    )->end(
                    )->ele( `items`
                        )->ele( `ColumnListItem`
                            )->a( n = `type`      v = `Active`
                            )->a( n = `highlight` v = `{STATE}`
                            )->a( n = `press`     v = client->_event( val = `STEP_GOTO` arg = `${STEP}` )

                            )->ele( `cells`

                                )->tag( `Text`
                                    )->a( n = `text` v = `{STEP}`
                                )->tag( `Text`
                                    )->a( n = `text` v = `{TIME}`
                                )->tag( `Text`
                                    )->a( n = `text` v = `{VALUE}`
                                )->tag( `ObjectStatus`
                                    )->a( n = `text`  v = `{CHANGE}`
                                    )->a( n = `state` v = `{STATE}` ).

    content->ele( `ScrollContainer`
        )->a( n = `height`     v = `12rem`
        )->a( n = `vertical`   v = `true`
        )->a( n = `horizontal` v = `false`

        )->ele( `Table`
            )->a( n = `items` v = client->_bind( t_steps )

            )->ele( `columns`

                )->ele( `Column`
                    )->a( n = `width` v = `4rem`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Step`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `11rem`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Time (UTC)`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `7rem`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `After`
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
                            )->a( n = `text` v = `User did`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Shown`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `5rem`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Changes`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->a( n = `width` v = `4rem`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `KB`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Time`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Monitor`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Messages in the app`
                    )->end(
                )->end(
                )->ele( `Column`
                    )->ele( `header`
                        )->tag( `Text`
                            )->a( n = `text` v = `Note`
                    )->end(
                )->end(

            )->end(
            )->ele( `items`
                )->ele( `ColumnListItem`
                    )->a( n = `type`      v = `Active`
                    )->a( n = `highlight` v = `{STATE}`
                    )->a( n = `press`     v = client->_event( val = `STEP_GOTO` arg = `${STEP}` )

                    )->ele( `cells`

                        )->tag( `Text`
                            )->a( n = `text` v = `{STEP}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{TIME}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{DELTA}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{APP}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{DID}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{SHOWN}`
                            )->a( n = `state` v = `{SHOWN_STATE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{CHANGES}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{KB}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{MS_TEXT}`
                            )->a( n = `state` v = `{MS_STATE}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{MONITOR}`
                            )->a( n = `state` v = `{MONITOR_STATE}`
                        )->tag( `ObjectStatus`
                            )->a( n = `text`  v = `{MESSAGES}`
                            )->a( n = `state` v = `{MESSAGES_STATE}`
                        )->tag( `Text`
                            )->a( n = `text` v = `{NOTE}` ).

    content->ele( `Table`
        )->a( n = `headerText`       v = `Fields of the app after this step - select one for its value in every step`
        )->a( n = `items`            v = client->_bind( s_step-t_field )
        )->a( n = `noDataText`       v = `No field - or none that matches the filter.`
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `200`
        )->a( n = `class`            v = `sapUiSmallMarginTop`

        )->ele( `columns`

            )->ele( `Column`
                )->a( n = `width` v = `30%`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Field`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Value`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Before`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `7rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Change`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`      v = `Active`
                )->a( n = `highlight` v = `{STATE}`
                )->a( n = `press`     v = client->_event( val = `FIELD_HISTORY` arg = `${PATH}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{PATH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{VALUE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PREV}`
                    )->tag( `ObjectStatus`
                        )->a( n = `text`  v = `{CHANGE}`
                        )->a( n = `state` v = `{STATE}` ).

    dialog->ele( `beginButton`
        )->tag( `Button`
            )->a( n = `text`    v = `Back to the error`
            )->a( n = `visible` v = client->_bind( session_from_error )
            )->a( n = `press`   v = client->_event( `SESSION_BACK` ) ).

    dialog->ele( `endButton`
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->_event( `SESSION_CLOSE` ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD popup_screen.

    DATA lt_id TYPE /z2ui5/cl_cockpit_session=>ty_t_id.
    DATA ls_screen TYPE /z2ui5/cl_cockpit_wire=>ty_s_screen.
    DATA lv_next TYPE string.
    DATA lv_popup TYPE string.
    DATA lv_buttons TYPE string.
    DATA ls_step LIKE LINE OF t_steps.
    FIELD-SYMBOLS <temp1> LIKE LINE OF t_steps.
    DATA temp2 LIKE sy-tabix.
    DATA lv_next_event LIKE ls_step-wire_fail_event.
    DATA ls_after LIKE LINE OF t_steps.
      DATA lv_at LIKE step_index.
        DATA ls_on LIKE LINE OF t_steps.
        FIELD-SYMBOLS <temp3> LIKE LINE OF t_steps.
        DATA temp7 LIKE sy-tabix.
        DATA temp4 TYPE i.
    DATA lv_text TYPE string.
    DATA temp5 TYPE string.
    DATA lv_type LIKE temp5.
    DATA lv_style LIKE /z2ui5/cl_cockpit_wire=>c_pressed_style.
    DATA lv_xml TYPE string.
    DATA temp6 TYPE string.
    DATA temp8 TYPE string.
    DATA temp1 TYPE string.

    IF t_steps IS INITIAL.
      RETURN.
    ENDIF.
    temp2 = sy-tabix.
    READ TABLE t_steps INDEX step_index ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_step = <temp1>.

    " what the user did on this screen is what led to the step after it - or
    " the click that failed there
    lv_next_event = ls_step-wire_fail_event.
    LOOP AT t_steps INTO ls_after WHERE follows = step_index. "#EC CI_SORTSEQ
      lv_next = ls_after-did.
      lv_next_event = ls_after-event.
      EXIT.
    ENDLOOP.

    " the recordings on the way to this step - not those of a branch beside it
    IF ls_step-wire_id IS INITIAL.
      ls_screen-error = `This step was not recorded - the recorder was off, or it began later.`.
    ELSE.
      lv_at = step_index.
      WHILE lv_at > 0.
        temp7 = sy-tabix.
        READ TABLE t_steps INDEX lv_at ASSIGNING <temp3>.
        sy-tabix = temp7.
        IF sy-subrc <> 0.
          ASSERT 1 = 0.
        ENDIF.
        ls_on = <temp3>.
        IF ls_on-wire_id IS NOT INITIAL.
          INSERT ls_on-wire_id INTO lt_id INDEX 1.
        ENDIF.
        IF ls_on-follows < lv_at.
          temp4 = ls_on-follows.
        ELSE.
          temp4 = 0.
        ENDIF.
        lv_at = temp4.
      ENDWHILE.
      ls_screen = /z2ui5/cl_cockpit_wire=>get_screen( it_id = lt_id
                                                     event = lv_next_event ).
    ENDIF.

    lv_text = |Step { step_index } of { lines( t_steps ) }, { ls_step-time } UTC.|.
    IF ls_step-did IS NOT INITIAL.
      lv_text = |{ lv_text } To get here the user { ls_step-did }.|.
    ENDIF.
    IF ls_step-shown IS NOT INITIAL.
      lv_text = |{ lv_text } Shown: { ls_step-shown }.|.
    ENDIF.
    IF ls_step-ms_text IS NOT INITIAL.
      lv_text = |{ lv_text } Time: { ls_step-ms_text }.|.
    ENDIF.
    IF lv_next IS NOT INITIAL.
      lv_text = |{ lv_text } On this screen the user then { lv_next }.|.
    ELSEIF ls_step-wire_fail_id IS NOT INITIAL.
      lv_text = |{ lv_text } The next click failed - its request is under Request / Response.|.
    ELSEIF step_index = lines( t_steps ).
      lv_text = |{ lv_text } The session ends here.|.
    ENDIF.
    IF ls_screen-marked = abap_true.
      lv_text = |{ lv_text } Outlined in orange: what the user pressed next.|.
    ENDIF.
    IF ls_step-shown_state = `Error` OR ls_step-wire_fail_id IS NOT INITIAL.
      temp5 = `Error`.
    ELSEIF ls_step-shown_state = `Warning`.
      temp5 = `Warning`.
    ELSE.
      temp5 = `Information`.
    ENDIF.
    lv_type = temp5.

    " the pressed control stands out - a class mark_pressed gave it
    lv_style = /z2ui5/cl_cockpit_wire=>c_pressed_style.

    " written by hand: the recorded view comes with namespaces of its own,
    " the frame uses prefixes it cannot have taken
    lv_xml = |<ckc:FragmentDefinition xmlns:ckc="sap.ui.core" xmlns:ckm="sap.m"{ ls_screen-xmlns }>| &&
                   |<ckm:Dialog title="{ /z2ui5/cl_cockpit_wire=>xml_escape(
                                             |Screen of step { step_index } - { ls_step-app }| ) }"| &&
                   | contentWidth="95%" contentHeight="90%" resizable="true" draggable="true">| &&
                   |<ckm:content>| &&
                   |<ckc:HTML content="{ /z2ui5/cl_cockpit_wire=>xml_escape( lv_style ) }"/>| &&
                   |<ckm:MessageStrip text="{ /z2ui5/cl_cockpit_wire=>xml_escape( lv_text ) }" type="{ lv_type }"| &&
                   | showIcon="true" class="sapUiSmallMargin"/>|.

    IF ls_screen-error IS NOT INITIAL.
      lv_xml = |{ lv_xml }<ckm:MessageStrip text="{ /z2ui5/cl_cockpit_wire=>xml_escape( ls_screen-error ) }"| &&
               | type="Warning" showIcon="true" class="sapUiSmallMargin"/>|.
    ELSE.
      IF ls_screen-popup IS NOT INITIAL.
        /z2ui5/cl_cockpit_wire=>popup_parts( EXPORTING popup   = ls_screen-popup
                                            IMPORTING content = lv_popup
                                                      buttons = lv_buttons ).
        " the popup's namespaces on the panel around it, as content_defused checked them
        lv_xml = |{ lv_xml }<ckm:Panel{ ls_screen-popup_xmlns } headerText="{ /z2ui5/cl_cockpit_wire=>xml_escape(
                                                         |Popup on top: { ls_screen-popup_title }| ) }"| &&
                 | class="sapUiSmallMargin"><ckm:content>{ lv_popup }|.
        IF lv_buttons IS NOT INITIAL.
          lv_xml = |{ lv_xml }<ckm:OverflowToolbar><ckm:content><ckm:ToolbarSpacer/>{ lv_buttons }| &&
                   |</ckm:content></ckm:OverflowToolbar>|.
        ENDIF.
        lv_xml = |{ lv_xml }</ckm:content></ckm:Panel>|.
      ENDIF.
      lv_xml = |{ lv_xml }<ckm:ScrollContainer height="65vh" width="100%" vertical="true">| &&
               |{ ls_screen-content }</ckm:ScrollContainer>|.
    ENDIF.

    IF step_index > 1.
      temp6 = `true`.
    ELSE.
      temp6 = `false`.
    ENDIF.
    IF step_index < lines( t_steps ).
      temp8 = `true`.
    ELSE.
      temp8 = `false`.
    ENDIF.
    IF ls_step-wire_id IS NOT INITIAL OR ls_step-wire_fail_id IS NOT INITIAL.
      temp1 = `true`.
    ELSE.
      temp1 = `false`.
    ENDIF.
    lv_xml = |{ lv_xml }</ckm:content><ckm:buttons>| &&
             |<ckm:Button text="Previous screen" icon="sap-icon://navigation-left-arrow"| &&
             | enabled="{ temp6 }"| &&
             | press="{ client->_event( `SCREEN_PREV` ) }"/>| &&
             |<ckm:Button text="Next screen" icon="sap-icon://navigation-right-arrow" iconFirst="false"| &&
             | enabled="{ temp8 }"| &&
             | press="{ client->_event( `SCREEN_NEXT` ) }"/>| &&
             |<ckm:Button text="Request / Response" icon="sap-icon://source-code"| &&
             | enabled="{ temp1 }"| &&
             | press="{ client->_event( `STEP_WIRE` ) }"/>| &&
             |<ckm:Button text="Back to the steps" type="Emphasized"| &&
             | press="{ client->_event( `SCREEN_BACK` ) }"/>| &&
             |</ckm:buttons></ckm:Dialog></ckc:FragmentDefinition>|.

    client->popup_display( lv_xml ).

  ENDMETHOD.

  METHOD popup_variants.

    DATA lv_capped TYPE string.
    DATA lv_runs   TYPE string.

    DATA lv_days TYPE i.
    DATA temp2 TYPE xsdboolean.
    DATA temp7 TYPE string.
    DATA temp8 TYPE string.
    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp9 TYPE string.
    lv_days = get_days( ).
    s_variants = /z2ui5/cl_cockpit_wire=>get_variants( app  = variants_app
                                                      days = lv_days ).
    temp2 = boolc( variants_app IS NOT INITIAL ).
    variants_has_app = temp2.
    IF variants_app IS NOT INITIAL.
      temp7 = variants_app.
    ELSE.
      temp7 = `all apps`.
    ENDIF.
    variants_title = |Process variants - { temp7 }, last { lv_days } day(s)|.
    " built ahead of the COND: inside it the 7.02 downport writes the whole
    " concatenation on one line, longer than the 255 characters a line has
    IF s_variants-check_capped = abap_true.
      lv_capped = ` (the newest)`.
    ENDIF.
    lv_runs = |{ s_variants-runs } runs in { lines( s_variants-t_variant ) } variants, from { s_variants-records } | &&
              |recorded roundtrips{ lv_capped }. | &&
              |{ s_variants-failed_runs } runs ended in a failed click (red); orange: a click failed on the way, | &&
              |the user got through. A run goes from the start of a session to where nothing continued it - | &&
              |"(repeated)" is the same event several times in a row. Select one for its newest run.|.
    IF s_variants-error IS NOT INITIAL.
      temp8 = |The recordings could not be read: { s_variants-error }|.
    ELSEIF s_variants-records = 0.
      temp8 = `Nothing recorded in the period. The recorder runs with the roundtrip monitor - switch it on in ` &&
`your user exit (check_monitor_active); the Installation tab, row Recorder, says how.`.
    ELSEIF s_variants-t_variant IS INITIAL.
      temp8 = |No run passed { variants_app } in { s_variants-records } recorded roundtrips.|.
    ELSE.
      temp8 = lv_runs.
    ENDIF.
    variants_text = temp8.

    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`         v = client->_bind( variants_title )
        )->a( n = `contentWidth`  v = `90%`
        )->a( n = `contentHeight` v = `80%`
        )->a( n = `resizable`     v = `true`
        )->a( n = `draggable`     v = `true` ).

    content = dialog->ele( `content` ).

    IF s_variants-error IS NOT INITIAL.
      temp9 = `Error`.
    ELSE.
      temp9 = `Information`.
    ENDIF.
    content->tag( `MessageStrip`
        )->a( n = `text`     v = client->_bind( variants_text )
        )->a( n = `type`     v = temp9
        )->a( n = `showIcon` v = `true`
        )->a( n = `class`    v = `sapUiSmallMargin` ).

    content->ele( `Table`
        )->a( n = `items`            v = client->_bind( s_variants-t_variant )
        )->a( n = `growing`          v = `true`
        )->a( n = `growingThreshold` v = `50`
        )->a( n = `noDataText`       v = `No process variant.`

        )->ele( `columns`

            )->ele( `Column`
                )->a( n = `width` v = `4rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Runs`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `4rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Share`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `4rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Users`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `4rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Steps`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `4rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Failed`
                )->end(
            )->end(
            )->ele( `Column`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Way through the apps - event by event`
                )->end(
            )->end(
            )->ele( `Column`
                )->a( n = `width` v = `10rem`
                )->ele( `header`
                    )->tag( `Text`
                        )->a( n = `text` v = `Newest (UTC)`
                )->end(
            )->end(

        )->end(
        )->ele( `items`
            )->ele( `ColumnListItem`
                )->a( n = `type`      v = `Active`
                )->a( n = `highlight` v = `{STATE}`
                )->a( n = `press`     v = client->_event( val = `VARIANT_OPEN` arg = `${EXAMPLE}` )

                )->ele( `cells`

                    )->tag( `Text`
                        )->a( n = `text` v = `{RUNS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{SHARE}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{USERS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{STEPS}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{FAILED}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{PATH}`
                    )->tag( `Text`
                        )->a( n = `text` v = `{LAST}` ).

    dialog->ele( `buttons`
        )->tag( `Button`
            )->a( n = `text`    v = `Back to the app`
            )->a( n = `icon`    v = `sap-icon://nav-back`
            )->a( n = `visible` v = client->_bind( variants_has_app )
            )->a( n = `press`   v = client->_event( `VARIANTS_BACK` )
        )->tag( `Button`
            )->a( n = `text`  v = `Close`
            )->a( n = `press` v = client->follow_up_action( /z2ui5/if_client=>cs_event-popup_close ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD session_open_draft.

    DATA lv_session TYPE string.
    lv_session = /z2ui5/cl_cockpit_session=>get_session_of( draft ).
    IF lv_session IS INITIAL.
      client->message_toast_display( `The drafts of this session are gone - expired or pruned.` ).
      RETURN.
    ENDIF.
    session_from_error = abap_false.
    session_open( id    = lv_session
                  draft = draft ).

  ENDMETHOD.

  METHOD popup_story.
    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp10 TYPE string_table.
    DATA temp9 LIKE LINE OF temp10.

    story_text = /z2ui5/cl_cockpit_session=>story_of( t_steps ).
    IF trouble_shown = abap_true.
      story_text = |{ trouble_text }{ cl_abap_char_utilities=>newline }{ cl_abap_char_utilities=>newline }{ story_text }|.
    ENDIF.
    story_text = |Session of { s_session-user } - { s_session-app }{ cl_abap_char_utilities=>newline }| &&
                 |{ cl_abap_char_utilities=>newline }{ story_text }|.

    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    dialog = popup->ele( `Dialog`
        )->a( n = `title`         t = |The story of the session - { lines( t_steps ) } steps|
        )->a( n = `contentWidth`  v = `80%`
        )->a( n = `contentHeight` v = `75%`
        )->a( n = `resizable`     v = `true`
        )->a( n = `draggable`     v = `true` ).

    dialog->ele( `content`
        )->tag( `TextArea`
            )->a( n = `value`    v = client->_bind( story_text )
            )->a( n = `editable` v = `false`
            )->a( n = `width`    v = `100%`
            )->a( n = `rows`     v = `25`
            )->a( n = `class`    v = `sapUiSmallMargin` ).

    CLEAR temp10.
    temp9 = |${ client->_bind( story_text ) }|.
    INSERT temp9 INTO TABLE temp10.
    dialog->ele( `buttons`
        )->tag( `Button`
            )->a( n = `text`  v = `Copy`
            )->a( n = `icon`  v = `sap-icon://copy`
            )->a( n = `press` v = client->follow_up_action( val   = /z2ui5/if_client=>cs_event-clipboard_copy
                                                         t_arg = temp10 )
        )->tag( `Button`
            )->a( n = `text`  v = `Back to the steps`
            )->a( n = `type`  v = `Emphasized`
            )->a( n = `press` v = client->_event( `SCREEN_BACK` ) ).

    client->popup_display( popup->stringify( ) ).

  ENDMETHOD.

  METHOD popup_wire.
    DATA ls_step LIKE LINE OF t_steps.
    FIELD-SYMBOLS <temp10> LIKE LINE OF t_steps.
    DATA temp11 LIKE sy-tabix.
    DATA temp12 TYPE string.
    DATA lv_id LIKE temp12.
    DATA popup TYPE REF TO /z2ui5/cl_ui5_view_builder.
    DATA temp13 TYPE string.
    DATA dialog TYPE REF TO /z2ui5/cl_ui5_view_builder.
        DATA content TYPE REF TO /z2ui5/cl_ui5_view_builder.
                DATA temp14 TYPE string.
                DATA temp15 TYPE string.
                    DATA temp3 TYPE xsdboolean.
                    DATA temp1 TYPE xsdboolean.

    IF t_steps IS INITIAL.
      RETURN.
    ENDIF.
    temp11 = sy-tabix.
    READ TABLE t_steps INDEX step_index ASSIGNING <temp10>.
    sy-tabix = temp11.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_step = <temp10>.
    IF check_failed = abap_true OR ls_step-wire_id IS INITIAL.
      temp12 = ls_step-wire_fail_id.
    ELSE.
      temp12 = ls_step-wire_id.
    ENDIF.
    lv_id = temp12.
    s_wire = /z2ui5/cl_cockpit_wire=>get_detail( lv_id ).

    popup = /z2ui5/cl_ui5_view_builder=>factory(
        )->ele( n = `FragmentDefinition` ns = `core`
            )->a( n = `xmlns`      v = `sap.m`
            )->a( n = `xmlns:core` v = `sap.ui.core` ).

    IF lv_id = ls_step-wire_fail_id.
      temp13 = `Failed click after step`.
    ELSE.
      temp13 = `Request and response of step`.
    ENDIF.
    dialog = popup->ele( `Dialog`
        )->a( n = `title`         t = |{ temp13 } { step_index }|
        )->a( n = `contentWidth`  v = `90%`
        )->a( n = `contentHeight` v = `85%`
        )->a( n = `resizable`     v = `true`
        )->a( n = `draggable`     v = `true` ).

        content = dialog->ele( `content`
            )->ele( `VBox`
                )->a( n = `class` v = `sapUiSmallMargin`
                )->ele( `items` ).

        IF s_wire-error IS NOT INITIAL.
          content->tag( `MessageStrip`
              )->a( n = `text`     v = client->_bind( s_wire-error )
              )->a( n = `type`     v = `Error`
              )->a( n = `showIcon` v = `true` ).
              ELSE.
                IF s_wire-ms_total > 0.
                  temp14 = | - { s_wire-ms_total } ms on the server|.
                ELSE.
                  CLEAR temp14.
                ENDIF.
                IF s_wire-http_status >= 500.
                  temp15 = `Error`.
                ELSE.
                  temp15 = `Information`.
                ENDIF.
                content->tag( `MessageStrip`
                    )->a( n = `text`     t = |{ s_wire-time } UTC - { s_wire-app } - event { s_wire-event } - | &&
                                   |HTTP { s_wire-http_status }| &&
                                   |{ temp14 }|
                    )->a( n = `type`     v = temp15
                    )->a( n = `showIcon` v = `true` ).
              ENDIF.

              content->tag( `Label`
                  )->a( n = `text` v = `What the user saw`
                  )->tag( `TextArea`
                      )->a( n = `value`    v = client->_bind( s_wire-shown )
                      )->a( n = `editable` v = `false`
                      )->a( n = `width`    v = `100%`
                      )->a( n = `rows`     v = `2`
                  )->tag( `Label`
                      )->a( n = `text` v = `What the user typed and sent`
                  )->tag( `TextArea`
                      )->a( n = `value`    v = client->_bind( s_wire-input )
                      )->a( n = `editable` v = `false`
                      )->a( n = `width`    v = `100%`
                      )->a( n = `rows`     v = `4`
                  )->tag( `Label`
                      )->a( n = `text` v = `View XML of the response`
                  )->tag( `TextArea`
                      )->a( n = `value`    v = client->_bind( s_wire-view_xml )
                      )->a( n = `editable` v = `false`
                      )->a( n = `width`    v = `100%`
                      )->a( n = `rows`     v = `6`
                  )->tag( `Label`
                      )->a( n = `text` v = `Request`
                  )->tag( `TextArea`
                      )->a( n = `value`    v = client->_bind( s_wire-request )
                      )->a( n = `editable` v = `false`
                      )->a( n = `width`    v = `100%`
                      )->a( n = `rows`     v = `6`
                  )->tag( `Label`
                      )->a( n = `text` v = `Response`
                  )->tag( `TextArea`
                      )->a( n = `value`    v = client->_bind( s_wire-response )
                      )->a( n = `editable` v = `false`
                      )->a( n = `width`    v = `100%`
                      )->a( n = `rows`     v = `10` ).

                    temp3 = boolc( ls_step-wire_fail_id IS NOT INITIAL AND lv_id <> ls_step-wire_fail_id ).
                    temp1 = boolc( ls_step-wire_id IS NOT INITIAL ).
                    dialog->ele( `buttons`
                        )->tag( `Button`
                            )->a( n = `text`    v = `Failed click after this step`
                            )->a( n = `icon`    v = `sap-icon://error`
                            )->a( n = `visible` b = temp3
                            )->a( n = `press`   v = client->_event( `WIRE_FAILED` )
                        )->tag( `Button`
                            )->a( n = `text`    v = `Screen`
                            )->a( n = `icon`    v = `sap-icon://display`
                            )->a( n = `enabled` b = temp1
                            )->a( n = `press`   v = client->_event( `STEP_SCREEN` )
                        )->tag( `Button`
                            )->a( n = `text`  v = `Back to the steps`
                            )->a( n = `type`  v = `Emphasized`
                            )->a( n = `press` v = client->_event( `SCREEN_BACK` ) ).

                client->popup_display( popup->stringify( ) ).

              ENDMETHOD.

              METHOD sessions_load.
                DATA temp15 TYPE string.
                DATA temp16 TYPE string.
                DATA temp2 TYPE string.

                s_sessions = /z2ui5/cl_cockpit_session=>get_sessions( search       = session_search
                                                                     check_errors = session_errors ).
                sessions_shown = abap_true.
                IF s_sessions-check_readable = abap_false.
                  sessions_text = |The draft table could not be read: { s_sessions-error }|.
                  RETURN.
                ENDIF.
                IF session_search IS INITIAL.
                  sessions_text = |Sessions - { lines( s_sessions-t_session ) } shown of { s_sessions-sessions }|.
                ELSE.
                  " a search reads the app of each session from its draft - so
                  " it looks at the newest sessions only, and says so
                  sessions_text = |Sessions - { lines( s_sessions-t_session ) } matching "{ session_search }" | &&
                                  |in the newest { s_sessions-searched } of { s_sessions-sessions }|.
                ENDIF.
                IF session_errors = abap_true.
                  temp15 = ` with a failed roundtrip`.
                ELSE.
                  CLEAR temp15.
                ENDIF.
                IF session_search IS NOT INITIAL AND s_sessions-check_more = abap_true.
                  temp16 = ` - older sessions were not searched`.
                ELSE.
                  CLEAR temp16.
                ENDIF.
                IF s_sessions-check_capped = abap_true.
                  temp2 = | - read from the newest { /z2ui5/cl_cockpit_session=>c_max_nodes } drafts|.
                ELSE.
                  CLEAR temp2.
                ENDIF.
                sessions_text = sessions_text &&
                    |{ temp15 }, newest | &&
                    |activity first| &&
                    |{ temp16 }| &&
                    |{ temp2 }|.

              ENDMETHOD.

              METHOD session_open.

                DATA lv_index TYPE i.

                DATA ls_steps TYPE /z2ui5/cl_cockpit_session=>ty_s_steps.
                DATA temp16 TYPE /z2ui5/cl_cockpit_session=>ty_s_session.
                DATA temp17 TYPE /z2ui5/cl_cockpit_session=>ty_s_session.
                  DATA temp19 TYPE /z2ui5/cl_cockpit_session=>ty_s_session-user.
                  FIELD-SYMBOLS <temp20> LIKE LINE OF t_steps.
                  DATA temp21 LIKE sy-tabix.
                  DATA ls_step LIKE LINE OF t_steps.
                DATA ls_signals TYPE /z2ui5/cl_cockpit_session=>ty_s_signals.
                DATA temp4 TYPE xsdboolean.
                DATA ls_business LIKE LINE OF ls_steps-t_business.
                  DATA temp18 TYPE string.
                DATA temp5 TYPE xsdboolean.
                ls_steps = /z2ui5/cl_cockpit_session=>get_steps( id ).
                IF ls_steps-error IS NOT INITIAL.
                  client->message_box_display( text = |The session could not be read: { ls_steps-error }|
                                               type = `error` ).
                  RETURN.
                ENDIF.
                IF ls_steps-t_step IS INITIAL.
                  client->message_toast_display( `The drafts of this session are gone - expired or pruned.` ).
                  RETURN.
                ENDIF.

                t_steps = ls_steps-t_step.
                t_secret = ls_steps-t_secret.
                CLEAR temp16.
                READ TABLE s_sessions-t_session INTO temp17 WITH KEY id = id.
                IF sy-subrc = 0.
                  temp16 = temp17.
                ENDIF.
                s_session = temp16. "#EC CI_SORTSEQ
                IF s_session IS INITIAL.
                  CLEAR s_session.
                  s_session-id = id.
                  IF user IS NOT INITIAL.
                    temp19 = user.
                  ELSE.
                    temp19 = `(unknown)`.
                  ENDIF.
                  s_session-user = temp19.
                  temp21 = sy-tabix.
                  READ TABLE t_steps INDEX lines( t_steps ) ASSIGNING <temp20>.
                  sy-tabix = temp21.
                  IF sy-subrc <> 0.
                    ASSERT 1 = 0.
                  ENDIF.
                  s_session-app = <temp20>-app.
                  s_session-steps = lines( t_steps ).
                ENDIF.

                " the change log first, committed - the session shows other users' data
                /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-session
                                            text   = |session { id } opened: { lines( t_steps ) } steps, { s_session-app }, | &&
                                         |user { s_session-user }| ).
                COMMIT WORK.

                lv_index = lines( t_steps ).
                IF draft IS NOT INITIAL.
                  LOOP AT t_steps INTO ls_step WHERE id = draft. "#EC CI_SORTSEQ
                    lv_index = ls_step-step.
                  ENDLOOP.
                ENDIF.
                step_search = search.
                IF search IS NOT INITIAL.
                  step_changes = abap_false.
                ENDIF.
                CLEAR step_base.
                CLEAR t_history.
                CLEAR history_shown.
                growth_check( ).
                stuck_check( ).
                ls_signals = /z2ui5/cl_cockpit_session=>signals_of_steps( t_steps ).
                trouble_text  = |Signs of trouble: { ls_signals-text }.|.
                temp4 = boolc( ls_signals-text IS NOT INITIAL ).
                trouble_shown = temp4.
                CLEAR business_text.
                LOOP AT ls_steps-t_business INTO ls_business.
                  IF sy-tabix > 8.
                    business_text = |{ business_text } (+{ lines( ls_steps-t_business ) - 8 } more)|.
                    EXIT.
                  ENDIF.
                  IF business_text IS NOT INITIAL.
                    temp18 = `, `.
                  ELSE.
                    CLEAR temp18.
                  ENDIF.
                  business_text = |{ business_text }{ temp18 }| &&
                      |{ ls_business-object } { ls_business-value } (step { ls_business-step })|.
                ENDLOOP.
                temp5 = boolc( business_text IS NOT INITIAL ).
                business_shown = temp5.
                IF business_shown = abap_true.
                  business_text = |Business objects in this session: { business_text }|.
                ENDIF.
                step_show( lv_index ).
                IF ls_steps-check_capped = abap_true.
                  step_info = |Only the newest { /z2ui5/cl_cockpit_session=>c_max_steps } steps are shown. { step_info }|.
    ENDIF.
    popup_session( ).

  ENDMETHOD.

  METHOD messages_filter.

    s_wire_messages-t_message = t_wire_message_all.
    IF wire_message_search IS NOT INITIAL.
      DELETE s_wire_messages-t_message WHERE NOT ( text CS wire_message_search
                                                   OR app CS wire_message_search ).
    ENDIF.

  ENDMETHOD.

  METHOD session_clear.

    CLEAR t_steps.
    CLEAR t_secret.
    CLEAR s_step.
    CLEAR s_wire.
    CLEAR story_text.
    CLEAR t_history.
    CLEAR history_shown.
    CLEAR step_index.
    CLEAR step_base.

  ENDMETHOD.

  METHOD growth_check.

    DATA lv_tables TYPE string.
    DATA ls_first LIKE LINE OF t_steps.
    FIELD-SYMBOLS <temp22> LIKE LINE OF t_steps.
    DATA temp23 LIKE sy-tabix.
    DATA ls_last LIKE LINE OF t_steps.
    FIELD-SYMBOLS <temp24> LIKE LINE OF t_steps.
    DATA temp25 LIKE sy-tabix.
    DATA lt_growth TYPE /z2ui5/cl_cockpit_session=>ty_t_growth.
    DATA ls_growth LIKE LINE OF lt_growth.
      DATA temp19 TYPE string.
    DATA temp20 TYPE string.

    CLEAR growth_text.
    CLEAR growth_shown.
    IF lines( t_steps ) < 2.
      RETURN.
    ENDIF.
    temp23 = sy-tabix.
    READ TABLE t_steps INDEX 1 ASSIGNING <temp22>.
    sy-tabix = temp23.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_first = <temp22>.
    temp25 = sy-tabix.
    READ TABLE t_steps INDEX lines( t_steps ) ASSIGNING <temp24>.
    sy-tabix = temp25.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_last = <temp24>.
    " a state that doubles and passes 20 KB - below that it is noise
    IF ls_last-kb < 20 OR ls_last-kb < 2 * ls_first-kb.
      RETURN.
    ENDIF.

    lt_growth = /z2ui5/cl_cockpit_session=>get_growth( id_before = ls_first-id
                                                           id_after  = ls_last-id ).
    LOOP AT lt_growth INTO ls_growth TO 3.
      IF lv_tables IS NOT INITIAL.
        temp19 = `, `.
      ELSE.
        CLEAR temp19.
      ENDIF.
      lv_tables = |{ lv_tables }{ temp19 }| &&
                  |{ ls_growth-path } { ls_growth-rows_before } -> { ls_growth-rows_after } rows|.
    ENDLOOP.
    IF lv_tables IS NOT INITIAL.
      temp20 = | Grown most: { lv_tables }.|.
    ELSE.
      CLEAR temp20.
    ENDIF.
    growth_text = |The app state grew from { ls_first-kb } KB (step 1) to { ls_last-kb } KB | &&
                  |(step { ls_last-step }). It is serialized into the draft and read back on every roundtrip, | &&
                  |so each one gets slower.{ temp20 }|.
    growth_shown = abap_true.

  ENDMETHOD.

  METHOD stuck_check.

    DATA lv_run TYPE i.
    DATA lv_best TYPE i.
    DATA lv_best_end TYPE i.
    DATA ls_step LIKE LINE OF t_steps.
    DATA ls_end LIKE LINE OF t_steps.
    FIELD-SYMBOLS <temp26> LIKE LINE OF t_steps.
    DATA temp27 LIKE sy-tabix.
    DATA temp21 TYPE string.

    CLEAR stuck_text.
    CLEAR stuck_shown.
    LOOP AT t_steps INTO ls_step.
      IF ls_step-follows > 0 AND ls_step-changes = 0 AND ls_step-kb > 0.
        lv_run = lv_run + 1.
        IF lv_run > lv_best.
          lv_best = lv_run.
          lv_best_end = ls_step-step.
        ENDIF.
      ELSE.
        lv_run = 0.
      ENDIF.
    ENDLOOP.
    IF lv_best < 2.
      RETURN.
    ENDIF.

    temp27 = sy-tabix.
    READ TABLE t_steps INDEX lv_best_end ASSIGNING <temp26>.
    sy-tabix = temp27.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_end = <temp26>.
    IF ls_end-event IS NOT INITIAL.
      temp21 = |, event { ls_end-event }|.
    ELSE.
      CLEAR temp21.
    ENDIF.
    stuck_text = |{ lv_best } roundtrips in a row changed nothing the app keeps (steps { lv_best_end - lv_best + 1 }| &&
                 | to { lv_best_end }{ temp21 }). | &&
                 |The user pressed something again and again - a button without effect, a check that refuses | &&
                 |without a message, or a message the user did not see.|.
    stuck_shown = abap_true.

  ENDMETHOD.

  METHOD step_show.

    DATA lv_prev TYPE string.
    FIELD-SYMBOLS <step> LIKE LINE OF t_steps.
      DATA temp22 TYPE /z2ui5/cl_cockpit_session=>ty_s_step-state.
    DATA ls_step LIKE LINE OF t_steps.
    FIELD-SYMBOLS <temp28> LIKE LINE OF t_steps.
    DATA temp29 LIKE sy-tabix.
    DATA lv_base LIKE ls_step-follows.
      FIELD-SYMBOLS <temp23> LIKE LINE OF t_steps.
      DATA temp24 LIKE sy-tabix.
    DATA temp25 TYPE string.
    DATA temp6 TYPE xsdboolean.
    DATA temp7 TYPE xsdboolean.
    DATA temp8 TYPE xsdboolean.
    DATA temp9 TYPE xsdboolean.
      DATA temp26 TYPE string.

    IF t_steps IS INITIAL.
      RETURN.
    ENDIF.
    step_index = step_no.
    IF step_index < 1.
      step_index = 1.
    ELSEIF step_index > lines( t_steps ).
      step_index = lines( t_steps ).
    ENDIF.

    LOOP AT t_steps ASSIGNING <step>.
      IF <step>-step = step_index.
        temp22 = `Information`.
      ELSE.
        temp22 = `None`.
      ENDIF.
      <step>-state = temp22.
    ENDLOOP.
    temp29 = sy-tabix.
    READ TABLE t_steps INDEX step_index ASSIGNING <temp28>.
    sy-tabix = temp29.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    ls_step = <temp28>.
    lv_base = ls_step-follows.
    IF step_base > 0 AND step_base <> step_index AND step_base <= lines( t_steps ).
      lv_base = step_base.
    ENDIF.
    IF lv_base > 0.
      temp24 = sy-tabix.
      READ TABLE t_steps INDEX lv_base ASSIGNING <temp23>.
      sy-tabix = temp24.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      lv_prev = <temp23>-id.
    ENDIF.
    IF step_base = 0.
      temp25 = `Compare with this step`.
    ELSEIF step_base = step_index.
      temp25 = |Unpin step { step_base }|.
    ELSE.
      temp25 = |Compare with this step (now: step { step_base })|.
    ENDIF.
    step_pin_text = temp25.

    " the first step has nothing to compare with - all of it, whatever the filter
    temp6 = boolc( step_changes = abap_true
AND lv_prev IS NOT INITIAL ).
    s_step = /z2ui5/cl_cockpit_session=>get_view( id            = ls_step-id
                                                id_prev       = lv_prev
                                                check_all     = step_all
                                                check_changes = temp6
                                                search        = step_search
                                                it_secret     = t_secret ).

    step_text = |Step { step_index } of { lines( t_steps ) } - { ls_step-time } UTC|.
    temp7 = boolc( step_index > 1 ).
    step_can_back = temp7.
    temp8 = boolc( step_index < lines( t_steps ) ).
    step_can_next = temp8.
    temp9 = boolc( ls_step-wire_id IS NOT INITIAL OR ls_step-wire_fail_id IS NOT INITIAL ).
    step_has_wire = temp9.

    IF s_step-error IS NOT INITIAL.
      step_strip = `Error`.
      step_info = s_step-error.
      RETURN.
    ENDIF.
    step_strip = `Information`.
    IF lv_prev IS INITIAL.
      step_info = |{ s_step-app }: { s_step-fields } fields - the state after the first roundtrip of this session | &&
                  |that is still in the draft table.|.
    ELSE.
      IF lv_base <> ls_step-follows.
        temp26 = ` (pinned for comparison)`.
      ELSEIF ls_step-delta IS NOT INITIAL.
        temp26 = |, { ls_step-delta } earlier|.
      ELSE.
        CLEAR temp26.
      ENDIF.
      step_info = |{ s_step-app }: { s_step-changes } of { s_step-fields } fields differ from step | &&
                  |{ lv_base }{ temp26 }. | &&
                  |The values the user typed and what the event did to them.|.
    ENDIF.
    IF ls_step-note IS NOT INITIAL.
      step_info = |{ step_info } ({ ls_step-note })|.
    ENDIF.
    IF ls_step-did IS NOT INITIAL.
      step_info = |{ step_info } User: { ls_step-did }.|.
    ENDIF.
    IF ls_step-ms_text IS NOT INITIAL.
      step_info = |{ step_info } Time: { ls_step-ms_text }.|.
    ENDIF.
    IF ls_step-shown IS NOT INITIAL.
      step_info = |{ step_info } Shown: { ls_step-shown }.|.
      IF ls_step-shown_state = `Error`.
        step_strip = `Warning`.
      ENDIF.
    ENDIF.
    IF ls_step-monitor IS NOT INITIAL.
      step_info = |{ step_info } Monitor: { ls_step-monitor }.|.
      IF ls_step-monitor_state = `Error`.
        step_strip = `Warning`.
      ENDIF.
    ENDIF.
    IF s_step-check_capped = abap_true.
      step_info = |{ step_info } Showing { /z2ui5/cl_cockpit_session=>c_max_fields } of { s_step-shown } fields - | &&
                  |narrow them with the search.|.
    ENDIF.

  ENDMETHOD.

  METHOD outcomes_fill.

    DATA lt_id TYPE /z2ui5/cl_cockpit_session=>ty_t_id.
    DATA lv_continued TYPE i.
    DATA lv_stopped TYPE i.
    DATA lv_open TYPE i.
    DATA lv_unknown TYPE i.

    DATA ls_occ LIKE LINE OF t_occurrences.
    DATA lt_outcome TYPE /z2ui5/cl_cockpit_session=>ty_t_outcome.
    FIELD-SYMBOLS <occ> LIKE LINE OF t_occurrences.
      DATA temp27 TYPE /z2ui5/cl_cockpit_session=>ty_s_outcome.
      DATA temp28 TYPE /z2ui5/cl_cockpit_session=>ty_s_outcome.
      DATA ls_outcome LIKE temp27.
      DATA temp29 TYPE /z2ui5/cl_cockpit_stats=>ty_s_occurrence-afterwards_state.
    LOOP AT t_occurrences INTO ls_occ.
      APPEND ls_occ-draft_id_prev TO lt_id.
    ENDLOOP.
    lt_outcome = /z2ui5/cl_cockpit_session=>get_outcomes( lt_id ).

    LOOP AT t_occurrences ASSIGNING <occ>.
      CLEAR temp27.
      READ TABLE lt_outcome INTO temp28 INDEX sy-tabix.
      IF sy-subrc = 0.
        temp27 = temp28.
      ENDIF.
      ls_outcome = temp27.
      <occ>-afterwards       = ls_outcome-outcome.
      IF ls_outcome-state IS NOT INITIAL.
        temp29 = ls_outcome-state.
      ELSE.
        temp29 = `None`.
      ENDIF.
      <occ>-afterwards_state = temp29.
      CASE ls_outcome-outcome.
        WHEN /z2ui5/cl_cockpit_session=>cs_outcome-continued.
          lv_continued = lv_continued + 1.
        WHEN /z2ui5/cl_cockpit_session=>cs_outcome-stopped.
          lv_stopped = lv_stopped + 1.
        WHEN /z2ui5/cl_cockpit_session=>cs_outcome-open.
          lv_open = lv_open + 1.
        WHEN OTHERS.
          lv_unknown = lv_unknown + 1.
      ENDCASE.
    ENDLOOP.

    error_outcome = |After this error: { lv_continued } continued from the same screen, { lv_stopped } stopped | &&
                    |there (gave up, or started over in a new session), { lv_open } still open, { lv_unknown } | &&
                    |unknown (the draft is gone - drafts expire after hours, and abap2UI5 keeps only the newest | &&
                    |drafts of a session unless draft_keep_per_chain is 0).|.

  ENDMETHOD.

  METHOD failures_analyze.

    DATA lt_id TYPE /z2ui5/cl_cockpit_session=>ty_t_id.

    DATA ls_occ LIKE LINE OF t_occurrences.
    LOOP AT t_occurrences INTO ls_occ.
      APPEND ls_occ-draft_id_prev TO lt_id.
    ENDLOOP.
    s_failures = /z2ui5/cl_cockpit_session=>analyze_failures( it_id = lt_id
                                                            app   = s_error-app ).
    failures_shown = abap_true.
    failures_strip = `Information`.

    IF s_failures-error IS NOT INITIAL.
      failures_strip = `Error`.
      failures_text = |The drafts could not be read: { s_failures-error }|.
    ELSEIF s_failures-failing < 2.
      failures_strip = `Warning`.
      failures_text = |{ s_failures-failing } of the { lines( t_occurrences ) } occurrences still have the state | &&
                      |they failed in - drafts expire after a few hours, and two are needed to compare.|.
    ELSEIF s_failures-t_common IS INITIAL.
      failures_text = |No value tells the { s_failures-failing } failing states from { s_failures-others } other | &&
                      |states of { s_error-app }. The cause is not in a value the app holds - look at the event, | &&
                      |the database or the user's authorizations.|.
    ELSE.
      failures_strip = `Warning`.
      failures_text = |{ lines( s_failures-t_common ) } value(s) the { s_failures-failing } failing states share | &&
                      |and the { s_failures-others } other states of { s_error-app } rarely have - check them first. | &&
                      |A correlation, not a proof.|.
    ENDIF.

  ENDMETHOD.

  METHOD occurrence_select.

    DATA lv_owner TYPE string.

    DATA temp30 TYPE /z2ui5/cl_cockpit_stats=>ty_s_occurrence.
    DATA temp31 TYPE /z2ui5/cl_cockpit_stats=>ty_s_occurrence.
    DATA temp10 TYPE xsdboolean.
      DATA temp32 TYPE string.
    CLEAR temp30.
    READ TABLE t_occurrences INTO temp31 WITH KEY id = id.
    IF sy-subrc = 0.
      temp30 = temp31.
    ENDIF.
    s_occ = temp30. "#EC CI_SORTSEQ
    error_text = /z2ui5/cl_cockpit_stats=>get_error_text( s_occ-id ).
    CLEAR repro_enabled.
    CLEAR repro_allowed.
    temp10 = boolc( change_allowed = abap_true
AND ( s_occ-draft_id IS NOT INITIAL OR s_occ-draft_id_prev IS NOT INITIAL ) ).
    session_enabled = temp10.

    IF /z2ui5/cl_cockpit_repro=>check_available( ) = abap_false.
      repro_hint = `Reproduce needs the headless frontend (github.com/abap2UI5/headless-frontend).`.
      RETURN.
    ENDIF.
    IF change_allowed = abap_false.
      repro_hint = `Reproduce re-runs app logic - administrators only.`.
      RETURN.
    ENDIF.
    IF s_occ IS INITIAL.
      repro_hint = `Select an occurrence.`.
      RETURN.
    ENDIF.

    lv_owner = /z2ui5/cl_cockpit_stats=>get_occurrence_owner( s_occ-id ).
    repro_hint = /z2ui5/cl_cockpit_repro=>check_possible( draft_id_prev = s_occ-draft_id_prev
                                                        event         = s_occ-event
                                                        check_sticky  = s_occ-check_sticky
                                                        owner         = lv_owner ).
    IF repro_hint IS INITIAL.
      repro_allowed = abap_true.
      repro_enabled = abap_true.
      IF lv_owner = /z2ui5/cl_cockpit_repro=>cs_owner-unknown.
        temp32 = ` - works only if the draft is yours and not expired`.
      ELSE.
        CLEAR temp32.
      ENDIF.
      repro_hint = |Occurrence of { s_occ-time }: draft { s_occ-draft_id_prev }, event { s_occ-event }| &&
                   |{ temp32 }|.
    ENDIF.

  ENDMETHOD.

  METHOD on_event.

    DATA lv_flows TYPE string.
    DATA lv_newest TYPE string.
    DATA lv_app TYPE string.
            DATA lv_tile_tab TYPE string.
            DATA lv_key TYPE string.
            DATA temp33 TYPE /z2ui5/cl_cockpit_stats=>ty_s_error.
            DATA temp34 TYPE /z2ui5/cl_cockpit_stats=>ty_s_error.
            DATA temp35 TYPE /z2ui5/cl_cockpit_stats=>ty_s_occurrence-id.
            DATA temp36 TYPE /z2ui5/cl_cockpit_stats=>ty_s_occurrence.
              DATA lv_deleted TYPE i.
            DATA temp37 TYPE string.
              DATA ls_purge TYPE /z2ui5/cl_cockpit_job=>ty_s_result.
              DATA lv_sent TYPE string.
              DATA lv_removed TYPE string.
              DATA lv_draft LIKE s_occ-draft_id.
              DATA lv_session TYPE string.
              DATA lv_export TYPE string.
              DATA temp38 TYPE string_table.
              DATA temp30 LIKE LINE OF temp38.
              DATA temp31 LIKE LINE OF temp38.
                DATA temp40 TYPE string.
              DATA temp41 TYPE i.
              DATA lv_nr LIKE temp41.
              DATA temp42 TYPE /z2ui5/cl_cockpit_session=>ty_s_hit.
              DATA temp43 TYPE /z2ui5/cl_cockpit_session=>ty_s_hit.
              DATA ls_hit LIKE temp42.
            DATA temp44 TYPE /z2ui5/cl_cockpit_chart=>ty_t_edge.
            DATA f LIKE LINE OF s_flows-t_flow.
              DATA temp45 LIKE LINE OF temp44.
            DATA temp46 TYPE string.
            DATA temp47 TYPE string.
                  DATA temp48 TYPE i.
                  DATA lv_path TYPE string.
                  DATA lv_changes TYPE i.
                  DATA temp49 TYPE i.
        DATA lx TYPE REF TO cx_root.

    TRY.
        CASE client->get_event( ).

          WHEN `TAB` OR `REFRESH` OR `PERIOD`.
            load_tab( ).

          WHEN `TILE`.
            " a tile opens the tab that explains its figure - only the tabs
            " this view has, whatever the browser sends
            lv_tile_tab = to_upper( client->get_event_arg( ) ).
            IF lv_tile_tab = `APPS` OR lv_tile_tab = `PERF` OR lv_tile_tab = `ERRORS`
                OR lv_tile_tab = `DRAFTS` OR lv_tile_tab = `USERS`.
              tab = lv_tile_tab.
              IF tab = `DRAFTS` AND change_allowed = abap_true.
                sessions_shown = abap_true.
              ENDIF.
              load_tab( ).
            ENDIF.

          WHEN `APP_DETAIL`.
            detail_app = client->get_event_arg( ).
            CLEAR s_app_objects.
            CLEAR app_objects_shown.
            " the label of the roundtrips without an app stands for the
            " empty app in the figures - no app is called like that
            IF detail_app <> /z2ui5/cl_cockpit_stats=>c_no_app.
              lv_app = detail_app.
            ENDIF.
            t_events = /z2ui5/cl_cockpit_stats=>get_app_events( app  = lv_app
                                                              days = get_days( ) ).
            popup_app( ).

          WHEN `ERROR_DETAIL`.
            lv_key = client->get_event_arg( ).
            CLEAR temp33.
            READ TABLE t_errors INTO temp34 WITH KEY key = lv_key.
            IF sy-subrc = 0.
              temp33 = temp34.
            ENDIF.
            s_error = temp33. "#EC CI_SORTSEQ
            t_occurrences = /z2ui5/cl_cockpit_stats=>get_error_occurrences( is_error = s_error
                                                                          days     = get_days( ) ).
            outcomes_fill( ).
            CLEAR s_failures.
            CLEAR failures_shown.
            CLEAR temp35.
            READ TABLE t_occurrences INTO temp36 INDEX 1.
            IF sy-subrc = 0.
              temp35 = temp36-id.
            ENDIF.
            occurrence_select( temp35 ).
            popup_error( ).

          WHEN `ERROR_OCC`.
            occurrence_select( client->get_event_arg( ) ).

          WHEN `REPRODUCE`.
            IF check_change( ) = abap_true AND repro_allowed = abap_true.
              popup_confirm_reproduce( ).
            ENDIF.

          WHEN `REPRODUCE_OK`.
            IF check_change( ) = abap_true AND repro_allowed = abap_true.
              " the change log first, committed: the replayed app may roll back
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-repro
                                          text   = |{ s_error-app } event { s_occ-event } from draft | &&
                                                   |{ s_occ-draft_id_prev } (log entry { s_occ-id })| ).
              COMMIT WORK.
              s_repro = /z2ui5/cl_cockpit_repro=>run( draft_id_prev = s_occ-draft_id_prev
                                                    event         = s_occ-event ).
              popup_reproduce( ).
            ENDIF.

          WHEN `REPRODUCE_BACK`.
            popup_error( ).

          WHEN `DRAFTS_DELETE`.
            IF check_change( ) = abap_true.
              s_drafts = /z2ui5/cl_cockpit_draft=>get_info( ).
              popup_confirm_delete( ).
            ENDIF.

          WHEN `DRAFTS_DELETE_OK`.
            client->popup_destroy( ).
            IF check_change( ) = abap_true.
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-drafts
                                          text   = |expired drafts deleted, cutoff { s_drafts-cutoff } UTC| ).
              lv_deleted = /z2ui5/cl_cockpit_draft=>delete_expired( ).
              client->message_toast_display( |{ lv_deleted } expired drafts deleted| ).
              load_tab( ).
            ENDIF.

          WHEN `DRAFTS_ANALYZE`.
            s_analysis = /z2ui5/cl_cockpit_draft=>analyze( ).
            analyzed = abap_true.
            IF s_analysis-check_partial = abap_true.
              temp37 = ` (first rows only)`.
            ELSE.
              CLEAR temp37.
            ENDIF.
            analysis_text = |Draft size per app - { s_analysis-rows_analyzed } drafts, { s_analysis-kb_total } KB| &&
                            |{ temp37 }|.

          WHEN `LOG_PURGE`.
            IF check_change( ) = abap_true.
              ls_purge = /z2ui5/cl_cockpit_job=>purge_own( ).
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-purge
                                          text   = |{ ls_purge-log_deleted } log, { ls_purge-agg_deleted } aggregate, | &&
                                                   |{ ls_purge-usr_deleted } user, { ls_purge-act_deleted } activity, | &&
                                                   |{ ls_purge-aud_deleted } change log, { ls_purge-alr_deleted } alert history, | &&
                                                   |{ ls_purge-wir_deleted } recorder, { ls_purge-loc_deleted } location, | &&
                                                   |{ ls_purge-trk_deleted } session track, { ls_purge-prb_deleted } problem rows| ).
              COMMIT WORK.
              client->message_toast_display( |{ ls_purge-log_deleted } log, { ls_purge-agg_deleted } aggregate, | &&
                                             |{ ls_purge-usr_deleted } user, { ls_purge-act_deleted } activity, | &&
                                             |{ ls_purge-aud_deleted } change log, { ls_purge-alr_deleted } alert history, | &&
                                             |{ ls_purge-wir_deleted } recorder, { ls_purge-loc_deleted } location, | &&
                                             |{ ls_purge-trk_deleted } session track, { ls_purge-prb_deleted } problem rows deleted| ).
            ENDIF.

          WHEN `JOB_RUN`.
            IF check_change( ) = abap_true.
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-job
                                          text   = `full housekeeping run from the cockpit` ).
              client->message_box_display( /z2ui5/cl_cockpit_job=>run( )-message ).
              load_tab( ).
            ENDIF.

          WHEN `SETTINGS_SAVE`.
            IF check_change( ) = abap_true.
              /z2ui5/cl_cockpit_setup=>save( s_set ).
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-settings
                                          text   = |mode { s_set-mode }, user tracking { s_set-user_tracking }, | &&
                                                   |slow { s_set-slow_ms } ms, retention { s_set-retention_days }/| &&
                                                   |{ s_set-agg_retention_days } days, alerts { s_set-alert_err_pct } %/| &&
                                                   |{ s_set-alert_p95_ms } ms from { s_set-alert_min_cnt } roundtrips, | &&
                                                   |window +{ s_set-alert_hours } h, steps { s_set-clean_mode }/| &&
                                                   |{ s_set-clean_keep }, location { s_set-loc_attr }, | &&
                                                   |error details { s_set-err_details }| ).
              COMMIT WORK.
              client->message_toast_display( `Settings saved` ).
              load_head( ).
              load_tab( ).
            ENDIF.

          WHEN `ALERT_TEST`.
            IF check_change( ) = abap_true.
              lv_sent = /z2ui5/cl_cockpit_alert=>send_test( ).
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-alert
                                          text   = |test notification: { lv_sent }| ).
              " the commit sends what the notification class queued
              COMMIT WORK.
              client->message_box_display( |Test notification: { lv_sent }| ).
              load_tab( ).
            ENDIF.

          WHEN `ADMIN_ADD`.
            IF check_change( ) = abap_true AND new_admin IS NOT INITIAL.
              /z2ui5/cl_cockpit_setup=>add_admin( new_admin ).
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-add
                                          text   = |{ to_upper( new_admin ) } added| ).
              COMMIT WORK.
              CLEAR new_admin.
              load_head( ).
              load_tab( ).
            ENDIF.

          WHEN `ADMIN_REMOVE`.
            IF check_change( ) = abap_true.
              " counted as stored, not as this screen last showed them: two
              " administrators each removing the other from a stale list left
              " none, and the next user to open the cockpit could claim it
              IF lines( /z2ui5/cl_cockpit_setup=>get_admins( ) ) <= 1.
                client->message_box_display( text = `The last administrator cannot be removed - the next ` &&
                                                    `user to open the cockpit could claim it.`
                                             type = `warning` ).
                load_tab( ).
                RETURN.
              ENDIF.
              lv_removed = client->get_event_arg( ).
              /z2ui5/cl_cockpit_setup=>remove_admin( lv_removed ).
              " counted once more after the DELETE (it sees its own work)...
              IF /z2ui5/cl_cockpit_setup=>get_admins( ) IS INITIAL.
                ROLLBACK WORK.                           "#EC CI_ROLLBACK
                client->message_box_display( text = `The last administrator cannot be removed - the next ` &&
                                                    `user to open the cockpit could claim it.`
                                             type = `warning` ).
                load_tab( ).
                RETURN.
              ENDIF.
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-remove
                                          text   = |{ lv_removed } removed| ).
              COMMIT WORK.
              " ... and after the COMMIT: two administrators removing each
              " other at the same moment each still saw the other one - the
              " one who commits last finds nobody left and stays
              IF /z2ui5/cl_cockpit_setup=>get_admins( ) IS INITIAL.
                /z2ui5/cl_cockpit_setup=>add_admin( sy-uname ).
                /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-add
                                            text   = |{ sy-uname } kept as the last administrator| ).
                COMMIT WORK.
                client->message_box_display( text = |No administrator was left - { sy-uname } stays one.|
                                             type = `warning` ).
              ENDIF.
              load_head( ).
              load_tab( ).
            ENDIF.

          WHEN `LOCKS`.
            nav_lock_monitor( ).

          WHEN `SESSIONS_LOAD`.
            IF check_change( ) = abap_true.
              sessions_load( ).
            ENDIF.

          WHEN `SESSION_OPEN`.
            IF check_change( ) = abap_true.
              session_from_error = abap_false.
              session_open( client->get_event_arg( ) ).
            ENDIF.

          WHEN `SESSION_FROM_ERROR`.
            IF check_change( ) = abap_true.
              " the draft the failing roundtrip wrote, if it got that far,
              " else the one it started from - the screen the user was on
              lv_draft = s_occ-draft_id.
              lv_session = /z2ui5/cl_cockpit_session=>get_session_of( lv_draft ).
              IF lv_session IS INITIAL.
                lv_draft = s_occ-draft_id_prev.
                lv_session = /z2ui5/cl_cockpit_session=>get_session_of( lv_draft ).
              ENDIF.
              IF lv_session IS INITIAL.
                client->message_toast_display( `The drafts of this occurrence are gone - expired or pruned.` ).
              ELSE.
                session_from_error = abap_true.
                session_open( id    = lv_session
                              draft = lv_draft
                              user  = s_occ-user ).
              ENDIF.
            ENDIF.

          WHEN `SESSION_BACK`.
            session_clear( ).
            popup_error( ).

          WHEN `SESSION_CLOSE`.
            session_clear( ).
            client->popup_destroy( ).

          WHEN `SESSION_EXPORT`.
            IF check_change( ) = abap_true.
              " the change log first, committed - the file leaves the system
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-exported
                                          text   = |session { s_session-id } exported: { s_session-app }, | &&
                                                   |user { s_session-user }| ).
              COMMIT WORK.
              lv_export = /z2ui5/cl_cockpit_session=>export( id   = s_session-id
                                                                 user = s_session-user ).
              CLEAR temp38.
              temp30 = |data:text/plain;charset=utf-8;base64,| &&
/z2ui5/cl_cockpit_session=>to_base64( lv_export ).
              INSERT temp30 INTO TABLE temp38.
              temp31 = |session_{ to_lower( s_session-app ) }_{ /z2ui5/cl_cockpit_setup=>day_minus( 0 ) }.txt|.
              INSERT temp31 INTO TABLE temp38.
              client->follow_up_action(
                  val   = /z2ui5/if_client=>cs_event-download_b64_file
                  t_arg = temp38 ).
            ENDIF.

          WHEN `DRAFTS_FIND`.
            IF check_change( ) = abap_true.
              " the change log first, committed - the search reads other users' data
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-searched
                                          text   = |drafts searched for "{ draft_search }"| ).
              COMMIT WORK.
              s_find = /z2ui5/cl_cockpit_session=>search_drafts( draft_search ).
              find_shown = abap_true.
              IF s_find-error IS NOT INITIAL.
                find_text = s_find-error.
              ELSE.
                IF s_find-check_capped = abap_true.
                  temp40 = ` - the first hits only`.
                ELSE.
                  CLEAR temp40.
                ENDIF.
                find_text = |"{ draft_search }" - { lines( s_find-t_hit ) } field(s) in { s_find-matched } of | &&
                            |{ s_find-drafts } drafts{ temp40 }. Select one to open | &&
                            |its session at that step.|.
              ENDIF.
            ENDIF.

          WHEN `FIND_OPEN`.
            IF check_change( ) = abap_true.
              temp41 = client->get_event_arg( ).
              lv_nr = temp41.
              CLEAR temp42.
              READ TABLE s_find-t_hit INTO temp43 WITH KEY nr = lv_nr.
              IF sy-subrc = 0.
                temp42 = temp43.
              ENDIF.
              ls_hit = temp42. "#EC CI_SORTSEQ
              IF ls_hit IS NOT INITIAL.
                session_from_error = abap_false.
                session_open( id     = ls_hit-session
                              draft  = ls_hit-id
                              user   = ls_hit-user
                              search = draft_search ).
              ENDIF.
            ENDIF.

          WHEN `DRAFTS_FLOWS`.
            s_flows = /z2ui5/cl_cockpit_session=>get_flows( ).
            flows_shown = abap_true.
            CLEAR temp44.
            LOOP AT s_flows-t_flow INTO f.
              temp45-source = f-source.
              temp45-target = f-target.
              temp45-count = f-count.
              INSERT temp45 INTO TABLE temp44.
            ENDLOOP.
            flows_svg = chart_html( /z2ui5/cl_cockpit_chart=>flow_graph(
                temp44 ) ).
            " built ahead of the COND: inside it the 7.02 downport writes the
            " whole concatenation on one line, longer than 255 characters
            IF s_flows-check_capped = abap_true.
              lv_newest = ` (the newest)`.
            ENDIF.
            lv_flows = |How users move between apps, from { s_flows-drafts } drafts{ lv_newest } - "(start)" is | &&
                       |where a session began, "(end)" where a session without a step for 30 minutes | &&
                       |stopped, "(end after an error)" where it stopped right after a failed roundtrip|.
            IF s_flows-error IS NOT INITIAL.
              temp46 = |The draft table could not be read: { s_flows-error }|.
            ELSE.
              temp46 = lv_flows.
            ENDIF.
            flows_text = temp46.

          WHEN `OVERVIEW_FAILED`.
            IF check_change( ) = abap_true.
              tab = `DRAFTS`.
              CLEAR session_search.
              session_errors = abap_true.
              sessions_shown = abap_true.
              load_tab( ).
            ENDIF.

          WHEN `APP_OBJECTS`.
            IF detail_app = /z2ui5/cl_cockpit_stats=>c_no_app.
              client->message_toast_display( `No app was resolved for these roundtrips - nothing to read.` ).
              RETURN.
            ENDIF.
            s_app_objects = /z2ui5/cl_cockpit_session=>get_app_objects( detail_app ).
            app_objects_shown = abap_true.
            IF s_app_objects-error IS NOT INITIAL.
              temp47 = |The draft table could not be read: { s_app_objects-error }|.
            ELSEIF s_app_objects-drafts = 0.
              temp47 = |No draft of { detail_app } in the draft table - nothing to read the business objects from.|.
            ELSE.
              temp47 = |The business objects { detail_app } works with, recognized by field name in | &&
|{ s_app_objects-drafts } of its drafts.|.
            ENDIF.
            app_objects_text = temp47.

          WHEN `ERROR_ANALYZE`.
            IF check_change( ) = abap_true.
              " the change log first, committed - the analysis reads other users' drafts
              /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-analysis
                                          text   = |failures analyzed: { s_error-app } { s_error-event } | &&
                                                   |{ s_error-error_class }| ).
              COMMIT WORK.
              failures_analyze( ).
            ENDIF.

          WHEN `APP_VARIANTS`.
            IF detail_app = /z2ui5/cl_cockpit_stats=>c_no_app.
              client->message_toast_display( `No app was resolved for these roundtrips - nothing to read.` ).
              RETURN.
            ENDIF.
            variants_app = detail_app.
            popup_variants( ).

          WHEN `DRAFTS_VARIANTS`.
            CLEAR variants_app.
            popup_variants( ).

          WHEN `VARIANTS_BACK`.
            popup_app( ).

          WHEN `VARIANT_OPEN` OR `MESSAGE_SESSION`.
            IF check_change( ) = abap_true.
              session_open_draft( client->get_event_arg( ) ).
            ENDIF.

          WHEN `MESSAGES_SEARCH`.
            messages_filter( ).

          WHEN `APP_SESSIONS`.
            IF detail_app = /z2ui5/cl_cockpit_stats=>c_no_app.
              client->message_toast_display( `No app was resolved for these roundtrips - nothing to read.` ).
              RETURN.
            ENDIF.
            IF check_change( ) = abap_true.
              client->popup_destroy( ).
              tab = `DRAFTS`.
              session_search = detail_app.
              sessions_shown = abap_true.
              load_tab( ).
            ENDIF.

          WHEN `SESSION_STORY`.
            IF check_change( ) = abap_true.
              popup_story( ).
            ENDIF.

          WHEN `STEP_SCREEN` OR `SCREEN_PREV` OR `SCREEN_NEXT` OR `SCREEN_BACK` OR `STEP_WIRE` OR `WIRE_FAILED`.
            IF check_change( ) = abap_true.
              CASE client->get_event( ).
                WHEN `STEP_SCREEN`.
                  popup_screen( ).
                WHEN `SCREEN_PREV`.
                  step_show( step_index - 1 ).
                  popup_screen( ).
                WHEN `SCREEN_NEXT`.
                  step_show( step_index + 1 ).
                  popup_screen( ).
                WHEN `STEP_WIRE`.
                  popup_wire( ).
                WHEN `WIRE_FAILED`.
                  popup_wire( abap_true ).
                WHEN OTHERS.
                  " the bodies and the story are other users' data - not kept
                  " in the cockpit's own drafts once their popup is closed
                  CLEAR s_wire.
                  CLEAR story_text.
                  popup_session( ).
              ENDCASE.
            ENDIF.

          WHEN `STEP_FIRST` OR `STEP_BACK` OR `STEP_NEXT` OR `STEP_LAST` OR `STEP_GOTO` OR `STEP_REFRESH`
              OR `STEP_PIN` OR `FIELD_HISTORY` OR `HISTORY_CLOSE`.
            IF check_change( ) = abap_true.
              CASE client->get_event( ).
                WHEN `STEP_PIN`.
                  IF step_base = step_index.
                    temp48 = 0.
                  ELSE.
                    temp48 = step_index.
                  ENDIF.
                  step_base = temp48.
                  step_show( step_index ).
                WHEN `FIELD_HISTORY`.
                  lv_path = client->get_event_arg( ).
                  t_history = /z2ui5/cl_cockpit_session=>get_history( it_step   = t_steps
                                                                     path      = lv_path
                                                                     check_all = step_all
                                                                     it_secret = t_secret ).
                  lv_changes = 0.
                  LOOP AT t_history TRANSPORTING NO FIELDS WHERE change IS NOT INITIAL. "#EC CI_SORTSEQ
                    lv_changes = lv_changes + 1.
                  ENDLOOP.
                  history_title = |{ lv_path } - { lv_changes } change(s) in { lines( t_history ) } steps|.
                  history_shown = abap_true.
                WHEN `HISTORY_CLOSE`.
                  CLEAR t_history.
                  CLEAR history_shown.
                WHEN `STEP_FIRST`.
                  step_show( 1 ).
                WHEN `STEP_BACK`.
                  step_show( step_index - 1 ).
                WHEN `STEP_NEXT`.
                  step_show( step_index + 1 ).
                WHEN `STEP_LAST`.
                  step_show( lines( t_steps ) ).
                WHEN `STEP_GOTO`.
                  temp49 = client->get_event_arg( ).
                  step_show( temp49 ).
                WHEN OTHERS.
                  step_show( step_index ).
              ENDCASE.
            ENDIF.


          WHEN OTHERS.
            on_event_more( ).

        ENDCASE.

      CATCH cx_root INTO lx.
        client->message_box_display( lx ).
    ENDTRY.

  ENDMETHOD.

  METHOD on_event_more.
        DATA temp50 TYPE REF TO /z2ui5/cl_cockpit_desk.
        DATA lv_loc TYPE string.
          DATA temp51 TYPE string.
          DATA lv_scope LIKE temp51.

    CASE client->get_event( ).

      WHEN `DESK`.
        CREATE OBJECT temp50 TYPE /z2ui5/cl_cockpit_desk.
        client->nav_app_call( temp50 ).

      WHEN `USERS_LOCATION`.
        " from the table row, or the Select (its key is bound already)
        lv_loc = client->get_event_arg( ).
        IF lv_loc IS NOT INITIAL.
          users_location = lv_loc.
        ENDIF.
        load_tab( ).

      WHEN `MEMBER_ADD`.
        IF check_change( ) = abap_true AND s_new_member-uname IS NOT INITIAL.
          IF s_new_member-scope IS INITIAL.
            temp51 = `*`.
          ELSE.
            temp51 = s_new_member-scope.
          ENDIF.
          lv_scope = temp51.
          /z2ui5/cl_cockpit_setup=>add_member( role  = s_new_member-role
                                              uname = s_new_member-uname
                                              scope = lv_scope ).
          /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-role_add
                                      text   = |{ to_upper( s_new_member-uname ) } { s_new_member-role } { lv_scope }| ).
          COMMIT WORK.
          CLEAR: s_new_member-uname, s_new_member-scope.
          load_tab( ).
        ENDIF.

      WHEN `MEMBER_REMOVE`.
        IF check_change( ) = abap_true.
          /z2ui5/cl_cockpit_setup=>remove_member( role  = client->get_event_arg( )
                                                 uname = client->get_event_arg( 2 )
                                                 scope = client->get_event_arg( 3 ) ).
          /z2ui5/cl_cockpit_auth=>log( action = /z2ui5/cl_cockpit_auth=>cs_log-role_rem
                                      text   = |{ client->get_event_arg( 2 ) } { client->get_event_arg( ) } | &&
                                               |{ client->get_event_arg( 3 ) }| ).
          COMMIT WORK.
          load_tab( ).
        ENDIF.

    ENDCASE.

  ENDMETHOD.

  METHOD load_users.
    DATA temp11 TYPE xsdboolean.
    DATA temp52 TYPE /z2ui5/cl_cockpit_app=>ty_t_key.
    DATA temp53 LIKE LINE OF temp52.
    DATA ls_loc LIKE LINE OF t_locations.
      DATA temp54 TYPE /z2ui5/cl_cockpit_app=>ty_s_key.
    DATA temp55 LIKE sy-subrc.
      DATA temp56 TYPE /z2ui5/cl_cockpit_app=>ty_s_key.
    DATA temp57 TYPE string.
    DATA temp32 TYPE string.
    DATA temp58 TYPE string.
    DATA temp33 TYPE string.
    DATA lt_day TYPE /z2ui5/cl_cockpit_usage=>ty_t_day.
    DATA temp34 TYPE /z2ui5/cl_cockpit_chart=>ty_t_bar.
    DATA temp61 LIKE LINE OF lt_day.
      DATA temp35 LIKE LINE OF temp34.
    DATA temp36 TYPE /z2ui5/cl_cockpit_chart=>ty_t_bar.
    DATA d LIKE LINE OF lt_day.
      DATA temp37 LIKE LINE OF temp36.
    DATA temp38 TYPE /z2ui5/cl_cockpit_chart=>ty_t_bar.
    DATA l LIKE LINE OF t_locations.
      DATA temp39 LIKE LINE OF temp38.

    t_locations = /z2ui5/cl_cockpit_usage=>get_locations( days ).
    temp11 = boolc( t_locations IS NOT INITIAL ).
    locations_shown = temp11.
    CLEAR temp52.
    temp53-key = ``.
    temp53-text = `All locations`.
    INSERT temp53 INTO TABLE temp52.
    t_loc_keys = temp52.
    LOOP AT t_locations INTO ls_loc.
      CLEAR temp54.
      temp54-key = ls_loc-location.
      temp54-text = ls_loc-text.
      APPEND temp54 TO t_loc_keys.
    ENDLOOP.
    IF users_location IS NOT INITIAL.
      READ TABLE t_loc_keys WITH KEY key = users_location TRANSPORTING NO FIELDS.
      temp55 = sy-subrc.
    ENDIF.
    IF users_location IS NOT INITIAL AND NOT temp55 = 0.
      CLEAR temp56.
      temp56-key = users_location.
      temp56-text = users_location.
      APPEND temp56 TO t_loc_keys.
    ENDIF.
    users_period = |last { days } day(s), UTC|.

    s_users = /z2ui5/cl_cockpit_usage=>get_users( days     = days
                                                 location = users_location ).
    IF users_location IS NOT INITIAL.
      temp57 = | at { users_location }|.
    ELSE.
      CLEAR temp57.
    ENDIF.
    IF s_users-check_capped = abap_true.
      temp32 = ` (the newest rows only)`.
    ELSE.
      CLEAR temp32.
    ENDIF.
    users_title = |Users{ temp57 } - | &&
                  |{ lines( s_users-t_user ) } listed{ temp32 }|.
    IF s_users-check_none = abap_true.
      temp58 = `User tracking is NONE - no users are recorded. Settings, User tracking.`.
    ELSEIF s_users-check_names = abap_false.
      temp58 = `User tracking is HASH - a user is a pseudonym that changes every day, so the same ` &&
`person on two days is two rows. Names only with NAME (agree it with your works council).`.
    ELSE.
      temp58 = `User tracking is NAME - users are shown by name.`.
    ENDIF.
    IF locations_shown = abap_false.
      temp33 = ` No location recorded yet - name the attribute in Settings (e.g. MV_LGNUM).`.
    ELSE.
      CLEAR temp33.
    ENDIF.
    users_text = temp58 &&
                 temp33.

    lt_day = /z2ui5/cl_cockpit_usage=>get_days( days     = days
                                                     location = users_location ).
    CLEAR temp34.
    LOOP AT lt_day INTO temp61.
      temp35-label = substring( val = temp61-day off = 5 ).
      temp35-value = temp61-roundtrips.
      INSERT temp35 INTO TABLE temp34.
    ENDLOOP.
    chart_days = chart_html( /z2ui5/cl_cockpit_chart=>columns(
        temp34 ) ).
    CLEAR temp36.
    LOOP AT lt_day INTO d.
      temp37-label = substring( val = d-day off = 5 ).
      temp37-value = d-errors.
      INSERT temp37 INTO TABLE temp36.
    ENDLOOP.
    chart_errors = chart_html( /z2ui5/cl_cockpit_chart=>columns(
        it_bar = temp36
        color  = /z2ui5/cl_cockpit_chart=>cs_color-critical ) ).
    CLEAR temp38.
    LOOP AT t_locations INTO l.
      temp39-label = l-text.
      temp39-value = l-roundtrips.
      temp39-note = |{ l-err_pct } errors|.
      INSERT temp39 INTO TABLE temp38.
    ENDLOOP.
    chart_locations = chart_html( /z2ui5/cl_cockpit_chart=>bars(
        temp38 ) ).

  ENDMETHOD.

  METHOD chart_html.

    IF svg IS INITIAL.
      result = `<div style="padding:1rem 0;opacity:0.7">No data in this period.</div>`.
      RETURN.
    ENDIF.
    result = |<div style="color:var(--sapTextColor, #32363a);max-width:100%;overflow-x:auto">{ svg }</div>|.

  ENDMETHOD.

  METHOD load_head.
    DATA temp40 TYPE /z2ui5/cl_cockpit_app=>ty_s_head-platform.

    s_head-version    = /z2ui5/if_app=>version.
    IF /z2ui5/cl_cockpit_inst=>check_cloud( ) = abap_true.
      temp40 = `ABAP Cloud`.
    ELSE.
      temp40 = `Standard ABAP`.
    ENDIF.
    s_head-platform   = temp40.
    s_head-user       = sy-uname.
    s_head-auth_text  = |Administrators - access: { /z2ui5/cl_cockpit_auth=>get_mode_text( ) }|.
    change_allowed    = /z2ui5/cl_cockpit_auth=>check( /z2ui5/if_cockpit_auth=>cs_action-change ).
    s_head-can_change = change_allowed.
    s_monitor         = /z2ui5/cl_cockpit_stats=>get_monitor( ).

  ENDMETHOD.

  METHOD load_tab.

    DATA lv_capped TYPE string.
    DATA lv_inputs TYPE string.

    DATA lv_days TYPE i.
        DATA temp41 TYPE string.
        DATA temp42 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
        DATA lv_unread TYPE i.
        DATA temp44 TYPE string.
        DATA temp45 TYPE string.
          DATA temp46 TYPE string.
            DATA temp3 TYPE string.
          DATA temp47 TYPE string.
        DATA temp12 TYPE xsdboolean.
        DATA temp48 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
        DATA lv_admin LIKE LINE OF temp48.
          DATA temp49 TYPE /z2ui5/cl_cockpit_app=>ty_s_admin.
    lv_days = get_days( ).

    CASE tab.
      WHEN `OVERVIEW`.
        s_kpi       = /z2ui5/cl_cockpit_stats=>get_kpi( ).
        t_trend     = /z2ui5/cl_cockpit_stats=>get_trend( ).
        t_alert_now = /z2ui5/cl_cockpit_alert=>check( ).
        s_alerts    = /z2ui5/cl_cockpit_alert=>get_status( t_alert_now ).
        " a count only - from the monitor's log and the draft keys, no read
        " of the draft table: that read was what made the Overview slow
        sessions_failed = /z2ui5/cl_cockpit_session=>count_failed( ).
        IF sessions_failed > 0.
          temp41 = `Error`.
        ELSE.
          temp41 = `Good`.
        ENDIF.
        sessions_failed_state = temp41.
        t_alert_log = /z2ui5/cl_cockpit_alert=>get_history( ).
        CLEAR temp42.
        INSERT `*` INTO TABLE temp42.
        /z2ui5/cl_cockpit_problem=>count_open( EXPORTING it_scope = temp42
                                              IMPORTING open     = problems_open
                                                        unread   = lv_unread ).
        IF problems_open > 0.
          temp44 = `Critical`.
        ELSE.
          temp44 = `Good`.
        ENDIF.
        problems_state = temp44.
        IF lv_unread > 0.
          temp45 = |{ lv_unread } with a new message - select to open the desk|.
        ELSE.
          temp45 = `select to open the desk`.
        ENDIF.
        problems_footer = temp45.
      WHEN `APPS`.
        t_apps   = /z2ui5/cl_cockpit_stats=>get_apps( lv_days ).
        t_unused = /z2ui5/cl_cockpit_stats=>get_unused( ).
        unused_title = /z2ui5/cl_cockpit_stats=>get_unused_title( ).
      WHEN `ERRORS`.
        t_errors = /z2ui5/cl_cockpit_stats=>get_errors( lv_days ).
        errors_title = `Errors grouped by app, event, exception class and first line - select one for the details`.
        IF lines( t_errors ) >= /z2ui5/cl_cockpit_stats=>c_max_error_groups.
          errors_title = |{ errors_title } - the first { /z2ui5/cl_cockpit_stats=>c_max_error_groups } groups only, | &&
                         |choose a shorter period|.
        ENDIF.
        " the texts users saw - administrators only, they hold business data
        wire_messages_shown = change_allowed.
        CLEAR t_wire_message_all.
        IF wire_messages_shown = abap_true.
          " both from one read of the recordings
          /z2ui5/cl_cockpit_wire=>get_trouble( EXPORTING days     = lv_days
                                              IMPORTING messages = s_wire_messages
                                                        inputs   = s_wire_inputs ).
          IF s_wire_messages-error IS NOT INITIAL.
            temp46 = |Messages users saw - the recordings could not be read: { s_wire_messages-error }|.
          ELSEIF s_wire_messages-records = 0.
            temp46 = `Messages users saw - nothing recorded. The recorder runs with the roundtrip monitor - switch ` &&
`it on in your user exit (check_monitor_active); the Installation tab, row Recorder, says how.`.
          ELSE.
            IF s_wire_messages-check_capped = abap_true.
              temp3 = ` (the newest)`.
            ELSE.
              CLEAR temp3.
            ENDIF.
            temp46 = |Messages users saw - message boxes, toasts and popups of { s_wire_messages-records } recorded | &&
|roundtrips{ temp3 } - | &&
|select one for the session where it was shown last|.
          ENDIF.
          wire_messages_text = temp46.
          t_wire_message_all = s_wire_messages-t_message.
          messages_filter( ).
          " built ahead of the COND: inside it the 7.02 downport writes the
          " whole concatenation on one line, longer than 255 characters
          IF s_wire_inputs-check_capped = abap_true.
            lv_capped = ` (the newest)`.
          ENDIF.
          lv_inputs = |Inputs right before an error - the fields users typed in a roundtrip that answered with an | &&
                      |error box or failed, and how often that happened when they typed them, of | &&
                      |{ s_wire_inputs-records } recorded roundtrips{ lv_capped }|.
          IF s_wire_inputs-error IS NOT INITIAL.
            temp47 = |Inputs right before an error - the recordings could not be read: { s_wire_inputs-error }|.
          ELSE.
            temp47 = lv_inputs.
          ENDIF.
          wire_inputs_text = temp47.
        ENDIF.
      WHEN `PERF`.
        t_hints = /z2ui5/cl_cockpit_stats=>get_hints( lv_days ).
        t_slow  = /z2ui5/cl_cockpit_stats=>get_slowest( lv_days ).
      WHEN `DRAFTS`.
        s_drafts = /z2ui5/cl_cockpit_draft=>get_info( ).
        temp12 = boolc( s_drafts-check_readable = abap_false ).
        drafts_failed = temp12.
        IF sessions_shown = abap_true AND change_allowed = abap_true.
          sessions_load( ).
        ENDIF.
      WHEN `SECURITY`.
        s_install = /z2ui5/cl_cockpit_inst=>get_install( ).
        t_checks  = /z2ui5/cl_cockpit_inst=>get_checks( ).
        t_addons  = /z2ui5/cl_cockpit_inst=>get_addons( ).
      WHEN `LIVE`.
        s_live = /z2ui5/cl_cockpit_stats=>get_live( ).
        IF change_allowed = abap_true.
          s_live_sessions = /z2ui5/cl_cockpit_session=>get_sessions( max_sessions   = 50
                                                                    active_minutes = 5 ).
        ENDIF.
      WHEN `AGENTS`.
        s_agent = /z2ui5/cl_cockpit_agent=>get_info( lv_days ).
      WHEN `USERS`.
        load_users( lv_days ).
      WHEN `SETTINGS`.
        s_set = /z2ui5/cl_cockpit_setup=>get( ).
        s_alerts-notifier = /z2ui5/cl_cockpit_alert=>get_notifier_class( ).
        IF s_alerts-notifier IS INITIAL.
          s_alerts-notifier = `none - implement z2ui5_if_cockpit_notify to be told (README, Alerts)`.
        ENDIF.
        CLEAR t_admins.
        temp48 = /z2ui5/cl_cockpit_setup=>get_admins( ).
        LOOP AT temp48 INTO lv_admin.
          CLEAR temp49.
          temp49-uname = lv_admin.
          APPEND temp49 TO t_admins.
        ENDLOOP.
        t_members = /z2ui5/cl_cockpit_setup=>get_members( ).
        location_class = /z2ui5/cl_cockpit_track=>get_location_class( ).
        IF location_class IS INITIAL.
          location_class = `none - implement z2ui5_if_cockpit_location to show names (README, Locations)`.
        ENDIF.
        IF s_new_member-role IS INITIAL.
          s_new_member-role = /z2ui5/cl_cockpit_setup=>cs_role-lead.
        ENDIF.
        t_log = /z2ui5/cl_cockpit_auth=>get_log( ).
    ENDCASE.

  ENDMETHOD.

  METHOD check_change.

    result = /z2ui5/cl_cockpit_auth=>check( /z2ui5/if_cockpit_auth=>cs_action-change ).
    IF result = abap_false.
      client->message_box_display( text = `You may display the cockpit, but not change anything.`
                                   type = `error` ).
    ENDIF.

  ENDMETHOD.

  METHOD get_days.

    CASE days.
      WHEN `1`.
        result = 1.
      WHEN `30`.
        result = 30.
      WHEN OTHERS.
        result = 7.
    ENDCASE.

  ENDMETHOD.

  METHOD nav_lock_monitor.

    " the lock-manager addon is optional: created by name, never referenced -
    " Z2UI5_CL_APP_SM12 is its name before lock-manager renamed it
    DATA lo_app TYPE REF TO /z2ui5/if_app.
    DATA lv_class TYPE string.
    lv_class = /z2ui5/cl_cockpit_inst=>obj_name( `CL_LOCK_APP_SM12` ).
    TRY.
        IF /z2ui5/cl_cockpit_inst=>check_class_exists( lv_class ) = abap_false.
          lv_class = /z2ui5/cl_cockpit_inst=>obj_name( `CL_APP_SM12` ).
        ENDIF.
        CREATE OBJECT lo_app TYPE (lv_class).
        client->nav_app_call( lo_app ).
      CATCH cx_root.
        client->message_box_display( text = `The lock monitor of the lock-manager addon could not be started.`
                                     type = `warning` ).
    ENDTRY.

  ENDMETHOD.

  METHOD enum_defaults.

    " Every tab is part of the one view, so UI5 renders a MessageStrip or a
    " NumericContent of a tab whose data is loaded only when the tab is
    " opened. An empty enum value fails the property's type check ("" is
    " of type string, expected sap.ui.core.MessageType) and terminates the
    " app. Set at the end of every roundtrip, so a tab loaded later
    " overwrites the default with its own value.
    IF s_monitor-strip_type IS INITIAL.
      s_monitor-strip_type = `Information`.
    ENDIF.
    IF s_alerts-strip_type IS INITIAL.
      s_alerts-strip_type = `Information`.
    ENDIF.
    IF s_agent-strip_type IS INITIAL.
      s_agent-strip_type = `Information`.
    ENDIF.
    IF s_repro-strip_type IS INITIAL.
      s_repro-strip_type = `Information`.
    ENDIF.
    IF step_strip IS INITIAL.
      step_strip = `Information`.
    ENDIF.
    IF failures_strip IS INITIAL.
      failures_strip = `Information`.
    ENDIF.
    IF s_kpi-p95_state IS INITIAL.
      s_kpi-p95_state = `Neutral`.
    ENDIF.
    IF s_kpi-error_state IS INITIAL.
      s_kpi-error_state = `Neutral`.
    ENDIF.
    IF s_kpi-drafts_state IS INITIAL.
      s_kpi-drafts_state = `Neutral`.
    ENDIF.
    IF sessions_failed_state IS INITIAL.
      sessions_failed_state = `Neutral`.
    ENDIF.

  ENDMETHOD.

  METHOD model_init.
    DATA temp50 TYPE string.

    days = `7`.
    step_changes = abap_true.
    load_head( ).
    " without the monitor the quick win is the security tab
    IF s_monitor-check_data = abap_true.
      temp50 = `OVERVIEW`.
    ELSE.
      temp50 = `SECURITY`.
    ENDIF.
    tab = temp50.
    load_tab( ).

  ENDMETHOD.

ENDCLASS.
