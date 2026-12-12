"! <p class="shorttext synchronized">admin cockpit - reported problems</p>
"!
"! The problems users report from an app (the support button, the error
"! popup) and what the shift leads and administrators do with them: the
"! state, the messages between both sides and a ticket. A report keeps the
"! user name in clear text - the user sent it to be answered - with the
"! app, the draft to take the session over from, the location and the last
"! actions of the user as the monitor logged them (Z2UI5_T_25, by the user
"! key of the day, so it follows the privacy mode: none with NONE). A
"! problem marked done is deleted with its messages after problem_days.
"! Tables Z2UI5_T_35 (problems) and Z2UI5_T_36 (messages). No method
"! commits - the caller does.
CLASS /z2ui5/cl_cockpit_problem DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    CONSTANTS:
      BEGIN OF cs_state,
        new      TYPE string VALUE `NEW`,
        progress TYPE string VALUE `PROGRESS`,
        done     TYPE string VALUE `DONE`,
      END OF cs_state.

    CONSTANTS:
      BEGIN OF cs_kind,
        " the support button of an app
        user  TYPE string VALUE `USER`,
        " the error popup
        error TYPE string VALUE `ERROR`,
      END OF cs_kind.

    TYPES:
      "! What a user reports.
      BEGIN OF ty_s_new,
        uname      TYPE string,
        app        TYPE string,
        event      TYPE string,
        draft_id   TYPE string,
        location   TYPE string,
        kind       TYPE string,
        text       TYPE string,
        error_text TYPE string,
      END OF ty_s_new.

    TYPES:
      BEGIN OF ty_s_problem,
        id          TYPE string,
        created     TYPE string,
        created_at  TYPE timestampl,
        uname       TYPE string,
        app         TYPE string,
        event       TYPE string,
        draft_id    TYPE string,
        location    TYPE string,
        state       TYPE string,
        kind        TYPE string,
        assigned    TYPE string,
        changed     TYPE string,
        changed_by  TYPE string,
        ticket      TYPE string,
        unread_user TYPE abap_bool,
        unread_lead TYPE abap_bool,
        text        TYPE string,
        error_text  TYPE string,
        actions     TYPE string,
      END OF ty_s_problem.
    TYPES ty_t_problem TYPE STANDARD TABLE OF ty_s_problem WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_msg,
        time       TYPE string,
        uname      TYPE string,
        check_lead TYPE abap_bool,
        text       TYPE string,
      END OF ty_s_msg.
    TYPES ty_t_msg TYPE STANDARD TABLE OF ty_s_msg WITH EMPTY KEY.

    TYPES:
      "! One logged roundtrip of the user, as a line of the report.
      BEGIN OF ty_s_action,
        timestampl  TYPE timestampl,
        app         TYPE string,
        event       TYPE string,
        ms_total    TYPE i,
        check_error TYPE abap_bool,
      END OF ty_s_action.
    TYPES ty_t_action TYPE STANDARD TABLE OF ty_s_action WITH EMPTY KEY.

    " problems listed at most - the open ones first
    CONSTANTS c_max_list TYPE i VALUE 500.

    "! Save a report - with the last actions of the user. Returns its id.
    CLASS-METHODS create
      IMPORTING
        is_new        TYPE ty_s_new
      RETURNING
        VALUE(result) TYPE string
      RAISING
        cx_static_check.

    "! The problems a user may see: all of them with scope *, else those of
    "! the locations in it_scope. Not done first, newest first.
    "! @parameter it_scope   | locations, or * for all
    "! @parameter check_done | the ones marked done too
    CLASS-METHODS list
      IMPORTING
        it_scope      TYPE /z2ui5/cl_cockpit_setup=>ty_t_names
        check_done    TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_t_problem.

    "! The reports of one user, newest first.
    CLASS-METHODS list_own
      IMPORTING
        uname         TYPE clike DEFAULT sy-uname
      RETURNING
        VALUE(result) TYPE ty_t_problem.

    "! One problem - empty when there is none.
    CLASS-METHODS get
      IMPORTING
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_problem.

    "! Whether a location is in a scope - * covers all of them.
    CLASS-METHODS check_scope
      IMPORTING
        it_scope      TYPE /z2ui5/cl_cockpit_setup=>ty_t_names
        location      TYPE clike
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! Set the state; DONE starts the retention. Assigns the problem to the
    "! user who takes it into PROGRESS when nobody has it yet.
    CLASS-METHODS set_state
      IMPORTING
        id    TYPE clike
        state TYPE clike
        uname TYPE clike DEFAULT sy-uname.

    CLASS-METHODS set_ticket
      IMPORTING
        id     TYPE clike
        ticket TYPE clike
        uname  TYPE clike DEFAULT sy-uname.

    "! Add a message - from the lead side (check_lead) or the user side;
    "! the other side gets it as unread.
    CLASS-METHODS add_message
      IMPORTING
        id         TYPE clike
        text       TYPE clike
        check_lead TYPE abap_bool
        uname      TYPE clike DEFAULT sy-uname
      RAISING
        cx_static_check.

    CLASS-METHODS get_messages
      IMPORTING
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_msg.

    "! The side reading the messages has read them.
    CLASS-METHODS mark_read
      IMPORTING
        id         TYPE clike
        check_lead TYPE abap_bool.

    "! Problems not done in a scope, and those with an unread message.
    CLASS-METHODS count_open
      IMPORTING
        it_scope    TYPE /z2ui5/cl_cockpit_setup=>ty_t_names
      EXPORTING
        open        TYPE i
        unread      TYPE i.

    "! The reports of a user with an answer not read yet.
    CLASS-METHODS count_unread_own
      IMPORTING
        uname         TYPE clike DEFAULT sy-uname
      RETURNING
        VALUE(result) TYPE i.

    "! The last logged roundtrips of a user today, newest first.
    CLASS-METHODS get_actions
      IMPORTING
        uname         TYPE clike
        max           TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_action.

    "! The actions as the text of the report, one line each.
    CLASS-METHODS actions_text
      IMPORTING
        it_action     TYPE ty_t_action
      RETURNING
        VALUE(result) TYPE string.

    "! Delete the problems done longer than problem_days ago, with their
    "! messages. Returns the problems deleted.
    CLASS-METHODS purge
      RETURNING
        VALUE(result) TYPE i.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CLASS-METHODS to_problem
      IMPORTING
        is_row        TYPE /z2ui5/t_35
      RETURNING
        VALUE(result) TYPE ty_s_problem.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_problem IMPLEMENTATION.

  METHOD create.

    DATA ls_row TYPE /z2ui5/t_35.

    DATA(ls_set) = /z2ui5/cl_cockpit_setup=>get( ).
    result = cl_system_uuid=>create_uuid_c32_static( ).
    ls_row-id          = result.
    ls_row-created_at  = /z2ui5/cl_cockpit_setup=>now( ).
    ls_row-uname       = to_upper( is_new-uname ).
    ls_row-app         = to_upper( is_new-app ).
    ls_row-event       = is_new-event.
    ls_row-draft_id    = is_new-draft_id.
    ls_row-loc_id      = is_new-location.
    ls_row-prb_state   = cs_state-new.
    ls_row-prb_kind    = COND #( WHEN is_new-kind IS INITIAL THEN cs_kind-user ELSE is_new-kind ).
    ls_row-unread_lead = abap_true.
    ls_row-text        = is_new-text.
    ls_row-error_text  = is_new-error_text.
    ls_row-actions     = actions_text( get_actions( uname = is_new-uname
                                                    max   = ls_set-actions_max ) ).
    INSERT /z2ui5/t_35 FROM @ls_row.

  ENDMETHOD.

  METHOD list.

    DATA lt_row TYPE STANDARD TABLE OF /z2ui5/t_35 WITH EMPTY KEY.
    " named like no column - the 7.02 downport drops the @
    DATA lv_done TYPE c LENGTH 10.

    IF it_scope IS INITIAL.
      RETURN.
    ENDIF.
    lv_done = cs_state-done.
    " the texts of the error and the actions only with get( )
    IF check_done = abap_true.
      SELECT id, created_at, uname, app, event, draft_id, loc_id, prb_state, prb_kind, assigned,
               changed_at, changed_by, done_at, ticket, unread_user, unread_lead, text
        FROM /z2ui5/t_35
        ORDER BY created_at DESCENDING
        INTO CORRESPONDING FIELDS OF TABLE @lt_row
        UP TO @c_max_list ROWS.
    ELSE.
      SELECT id, created_at, uname, app, event, draft_id, loc_id, prb_state, prb_kind, assigned,
               changed_at, changed_by, done_at, ticket, unread_user, unread_lead, text
        FROM /z2ui5/t_35
        WHERE prb_state <> @lv_done
        ORDER BY created_at DESCENDING
        INTO CORRESPONDING FIELDS OF TABLE @lt_row
        UP TO @c_max_list ROWS.
    ENDIF.
    " not done first, each newest first as selected
    LOOP AT lt_row INTO DATA(ls_row) WHERE prb_state <> lv_done.
      IF check_scope( it_scope = it_scope
                      location = ls_row-loc_id ) = abap_true.
        APPEND to_problem( ls_row ) TO result.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_row INTO ls_row WHERE prb_state = lv_done.
      IF check_scope( it_scope = it_scope
                      location = ls_row-loc_id ) = abap_true.
        APPEND to_problem( ls_row ) TO result.
      ENDIF.
    ENDLOOP.

  ENDMETHOD.

  METHOD list_own.

    DATA lt_row TYPE STANDARD TABLE OF /z2ui5/t_35 WITH EMPTY KEY.
    " named like no column - the 7.02 downport drops the @
    DATA lv_user TYPE c LENGTH 12.

    lv_user = to_upper( uname ).
    SELECT id, created_at, uname, app, event, draft_id, loc_id, prb_state, prb_kind, assigned,
             changed_at, changed_by, done_at, ticket, unread_user, unread_lead, text
      FROM /z2ui5/t_35
      WHERE uname = @lv_user
      ORDER BY created_at DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @lt_row
      UP TO @c_max_list ROWS.
    LOOP AT lt_row INTO DATA(ls_row).
      APPEND to_problem( ls_row ) TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD get.

    DATA ls_row TYPE /z2ui5/t_35.
    " named like no column - the 7.02 downport drops the @
    DATA lv_key TYPE c LENGTH 32.

    lv_key = id.
    SELECT SINGLE id, created_at, uname, app, event, draft_id, loc_id, prb_state, prb_kind, assigned,
                  changed_at, changed_by, done_at, ticket, unread_user, unread_lead, text, error_text, actions
      FROM /z2ui5/t_35
      WHERE id = @lv_key
      INTO CORRESPONDING FIELDS OF @ls_row.
    IF sy-subrc = 0.
      result = to_problem( ls_row ).
    ENDIF.

  ENDMETHOD.

  METHOD check_scope.

    IF line_exists( it_scope[ table_line = `*` ] ).
      result = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_loc) = to_upper( condense( location ) ).
    result = xsdbool( lv_loc IS NOT INITIAL AND line_exists( it_scope[ table_line = lv_loc ] ) ).

  ENDMETHOD.

  METHOD set_state.

    DATA lv_done TYPE timestampl.

    DATA(ls_problem) = get( id ).
    IF ls_problem-id IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lv_key) = CONV /z2ui5/t_35-id( id ).
    DATA(lv_state) = CONV /z2ui5/t_35-prb_state( to_upper( state ) ).
    DATA(lv_user) = CONV /z2ui5/t_35-changed_by( to_upper( uname ) ).
    DATA(lv_now) = /z2ui5/cl_cockpit_setup=>now( ).
    IF lv_state = cs_state-done.
      lv_done = lv_now.
    ENDIF.
    DATA(lv_assigned) = CONV /z2ui5/t_35-assigned( ls_problem-assigned ).
    IF lv_assigned IS INITIAL AND lv_state = cs_state-progress.
      lv_assigned = lv_user.
    ENDIF.
    UPDATE /z2ui5/t_35
      SET prb_state   = @lv_state,
          changed_at  = @lv_now,
          changed_by  = @lv_user,
          done_at     = @lv_done,
          assigned    = @lv_assigned,
          unread_user = @abap_true
      WHERE id = @lv_key.

  ENDMETHOD.

  METHOD set_ticket.

    DATA(lv_key) = CONV /z2ui5/t_35-id( id ).
    DATA(lv_ticket) = CONV /z2ui5/t_35-ticket( ticket ).
    DATA(lv_user) = CONV /z2ui5/t_35-changed_by( to_upper( uname ) ).
    DATA(lv_now) = /z2ui5/cl_cockpit_setup=>now( ).
    UPDATE /z2ui5/t_35
      SET ticket     = @lv_ticket,
          changed_at = @lv_now,
          changed_by = @lv_user
      WHERE id = @lv_key.

  ENDMETHOD.

  METHOD add_message.

    DATA ls_msg TYPE /z2ui5/t_36.

    DATA(lv_text) = condense( text ).
    IF lv_text IS INITIAL.
      RETURN.
    ENDIF.
    ls_msg-id         = cl_system_uuid=>create_uuid_c32_static( ).
    ls_msg-problem_id = id.
    ls_msg-timestampl = /z2ui5/cl_cockpit_setup=>now( ).
    ls_msg-uname      = to_upper( uname ).
    ls_msg-check_lead = check_lead.
    ls_msg-text       = text.
    INSERT /z2ui5/t_36 FROM @ls_msg.

    DATA(lv_key) = CONV /z2ui5/t_35-id( id ).
    IF check_lead = abap_true.
      UPDATE /z2ui5/t_35
        SET unread_user = @abap_true
        WHERE id = @lv_key.
    ELSE.
      UPDATE /z2ui5/t_35
        SET unread_lead = @abap_true
        WHERE id = @lv_key.
    ENDIF.

  ENDMETHOD.

  METHOD get_messages.

    DATA lt_row TYPE STANDARD TABLE OF /z2ui5/t_36 WITH EMPTY KEY.
    " named like no column - the 7.02 downport drops the @
    DATA lv_problem TYPE c LENGTH 32.

    lv_problem = id.
    SELECT timestampl, uname, check_lead, text FROM /z2ui5/t_36
      WHERE problem_id = @lv_problem
      ORDER BY timestampl
      INTO CORRESPONDING FIELDS OF TABLE @lt_row.
    LOOP AT lt_row INTO DATA(ls_row).
      APPEND VALUE #( time       = /z2ui5/cl_cockpit_setup=>ts_text( ls_row-timestampl )
                      uname      = ls_row-uname
                      check_lead = ls_row-check_lead
                      text       = ls_row-text ) TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD mark_read.

    DATA(lv_key) = CONV /z2ui5/t_35-id( id ).
    IF check_lead = abap_true.
      UPDATE /z2ui5/t_35
        SET unread_lead = @abap_false
        WHERE id = @lv_key.
    ELSE.
      UPDATE /z2ui5/t_35
        SET unread_user = @abap_false
        WHERE id = @lv_key.
    ENDIF.

  ENDMETHOD.

  METHOD count_open.

    CLEAR: open, unread.
    DATA(lt_problem) = list( it_scope ).
    open = lines( lt_problem ).
    LOOP AT lt_problem TRANSPORTING NO FIELDS WHERE unread_lead = abap_true.
      unread = unread + 1.
    ENDLOOP.

  ENDMETHOD.

  METHOD count_unread_own.

    " named like no column - the 7.02 downport drops the @
    DATA lv_user TYPE c LENGTH 12.

    lv_user = to_upper( uname ).
    SELECT COUNT( * ) FROM /z2ui5/t_35
      WHERE uname       = @lv_user
        AND unread_user = @abap_true
      INTO @result.

  ENDMETHOD.

  METHOD get_actions.

    DATA lt_log TYPE STANDARD TABLE OF /z2ui5/t_25 WITH EMPTY KEY.
    " named like no column - the 7.02 downport drops the @
    DATA lv_key TYPE /z2ui5/t_25-user_key.
    DATA lv_day TYPE /z2ui5/t_25-utc_day.

    IF max <= 0.
      RETURN.
    ENDIF.
    lv_day = /z2ui5/cl_cockpit_setup=>day_of( /z2ui5/cl_cockpit_setup=>now( ) ).
    lv_key = /z2ui5/cl_cockpit_setup=>user_key( uname = to_upper( uname )
                                               day   = lv_day ).
    " privacy mode NONE keeps no user - nothing to find
    IF lv_key IS INITIAL.
      RETURN.
    ENDIF.
    SELECT timestampl, app, event, ms_total, check_error FROM /z2ui5/t_25
      WHERE utc_day  = @lv_day
        AND user_key = @lv_key
      ORDER BY timestampl DESCENDING
      INTO CORRESPONDING FIELDS OF TABLE @lt_log
      UP TO @max ROWS.
    LOOP AT lt_log INTO DATA(ls_log).
      APPEND VALUE #( timestampl  = ls_log-timestampl
                      app         = ls_log-app
                      event       = ls_log-event
                      ms_total    = ls_log-ms_total
                      check_error = ls_log-check_error ) TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD actions_text.

    LOOP AT it_action INTO DATA(ls_action).
      DATA(lv_line) = |{ /z2ui5/cl_cockpit_setup=>ts_text( ls_action-timestampl ) }  { ls_action-app }| &&
                      |{ COND #( WHEN ls_action-event IS NOT INITIAL THEN | / { ls_action-event }| ) }| &&
                      |  { ls_action-ms_total } ms| &&
                      |{ COND #( WHEN ls_action-check_error = abap_true THEN `  ERROR` ) }|.
      result = COND #( WHEN result IS INITIAL THEN lv_line ELSE |{ result }\n{ lv_line }| ).
    ENDLOOP.

  ENDMETHOD.

  METHOD purge.

    DATA lt_id TYPE STANDARD TABLE OF /z2ui5/t_35-id WITH EMPTY KEY.
    DATA lt_range TYPE RANGE OF /z2ui5/t_36-problem_id.
    " named like no column - the 7.02 downport drops the @
    DATA lv_done TYPE c LENGTH 10.
    DATA lv_empty TYPE timestampl.

    TRY.
        DATA(ls_set) = /z2ui5/cl_cockpit_setup=>get( ).
        DATA(lv_ts) = /z2ui5/cl_cockpit_setup=>now_minus_days( ls_set-problem_days ).
        lv_done = cs_state-done.
        SELECT id FROM /z2ui5/t_35
          WHERE prb_state = @lv_done
            AND done_at   < @lv_ts
            AND done_at   > @lv_empty
          INTO TABLE @lt_id
          UP TO 1000 ROWS.
        IF lt_id IS INITIAL.
          RETURN.
        ENDIF.
        lt_range = VALUE #( FOR lv_id IN lt_id ( sign = `I` option = `EQ` low = lv_id ) ).
        DELETE FROM /z2ui5/t_36 WHERE problem_id IN @lt_range.
        DELETE FROM /z2ui5/t_35 WHERE id IN @lt_range.
        result = sy-dbcnt.
      CATCH cx_root ##NO_HANDLER.
        " the next run tries again
    ENDTRY.

  ENDMETHOD.

  METHOD to_problem.

    result = VALUE #( id          = is_row-id
                      created     = /z2ui5/cl_cockpit_setup=>ts_text( is_row-created_at )
                      created_at  = is_row-created_at
                      uname       = is_row-uname
                      app         = is_row-app
                      event       = is_row-event
                      draft_id    = is_row-draft_id
                      location    = is_row-loc_id
                      state       = is_row-prb_state
                      kind        = is_row-prb_kind
                      assigned    = is_row-assigned
                      changed     = COND #( WHEN is_row-changed_at IS NOT INITIAL
                                            THEN /z2ui5/cl_cockpit_setup=>ts_text( is_row-changed_at ) )
                      changed_by  = is_row-changed_by
                      ticket      = is_row-ticket
                      unread_user = is_row-unread_user
                      unread_lead = is_row-unread_lead
                      text        = is_row-text
                      error_text  = is_row-error_text
                      actions     = is_row-actions ).

  ENDMETHOD.

ENDCLASS.
