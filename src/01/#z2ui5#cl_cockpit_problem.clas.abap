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
    TYPES ty_t_problem TYPE STANDARD TABLE OF ty_s_problem WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_msg,
        time       TYPE string,
        uname      TYPE string,
        check_lead TYPE abap_bool,
        text       TYPE string,
      END OF ty_s_msg.
    TYPES ty_t_msg TYPE STANDARD TABLE OF ty_s_msg WITH DEFAULT KEY.

    TYPES:
      "! One logged roundtrip of the user, as a line of the report.
      BEGIN OF ty_s_action,
        timestampl  TYPE timestampl,
        app         TYPE string,
        event       TYPE string,
        ms_total    TYPE i,
        check_error TYPE abap_bool,
      END OF ty_s_action.
    TYPES ty_t_action TYPE STANDARD TABLE OF ty_s_action WITH DEFAULT KEY.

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

    DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
    DATA temp25 LIKE ls_row-prb_kind.
    ls_set = /z2ui5/cl_cockpit_setup=>get( ).
    result = cl_system_uuid=>create_uuid_c32_static( ).
    ls_row-id          = result.
    ls_row-created_at  = /z2ui5/cl_cockpit_setup=>now( ).
    ls_row-uname       = to_upper( is_new-uname ).
    ls_row-app         = to_upper( is_new-app ).
    ls_row-event       = is_new-event.
    ls_row-draft_id    = is_new-draft_id.
    ls_row-loc_id      = is_new-location.
    ls_row-prb_state   = cs_state-new.
    IF is_new-kind IS INITIAL.
      temp25 = cs_kind-user.
    ELSE.
      temp25 = is_new-kind.
    ENDIF.
    ls_row-prb_kind    = temp25.
    ls_row-unread_lead = abap_true.
    ls_row-text        = is_new-text.
    ls_row-error_text  = is_new-error_text.
    ls_row-actions     = actions_text( get_actions( uname = is_new-uname
                                                    max   = ls_set-actions_max ) ).
    INSERT /z2ui5/t_35 FROM ls_row.

  ENDMETHOD.

  METHOD list.

    TYPES temp1 TYPE STANDARD TABLE OF /z2ui5/t_35 WITH DEFAULT KEY.
DATA lt_row TYPE temp1.
    " named like no column - the 7.02 downport drops the @
    DATA lv_done TYPE c LENGTH 10.
    DATA ls_row LIKE LINE OF lt_row.

    IF it_scope IS INITIAL.
      RETURN.
    ENDIF.
    lv_done = cs_state-done.
    " the texts of the error and the actions only with get( )
    IF check_done = abap_true.
      SELECT id created_at uname app event draft_id loc_id prb_state prb_kind assigned
               changed_at changed_by done_at ticket unread_user unread_lead text
        FROM /z2ui5/t_35 UP TO c_max_list ROWS INTO CORRESPONDING FIELDS OF TABLE lt_row
        ORDER BY created_at DESCENDING.
    ELSE.
      SELECT id created_at uname app event draft_id loc_id prb_state prb_kind assigned
               changed_at changed_by done_at ticket unread_user unread_lead text
        FROM /z2ui5/t_35 UP TO c_max_list ROWS INTO CORRESPONDING FIELDS OF TABLE lt_row
        WHERE prb_state <> lv_done
        ORDER BY created_at DESCENDING.
    ENDIF.
    " not done first, each newest first as selected
    LOOP AT lt_row INTO ls_row WHERE prb_state <> lv_done.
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

    TYPES temp2 TYPE STANDARD TABLE OF /z2ui5/t_35 WITH DEFAULT KEY.
DATA lt_row TYPE temp2.
    " named like no column - the 7.02 downport drops the @
    DATA lv_user TYPE c LENGTH 12.
    DATA ls_row LIKE LINE OF lt_row.

    lv_user = to_upper( uname ).
    SELECT id created_at uname app event draft_id loc_id prb_state prb_kind assigned
             changed_at changed_by done_at ticket unread_user unread_lead text
      FROM /z2ui5/t_35 UP TO c_max_list ROWS INTO CORRESPONDING FIELDS OF TABLE lt_row
      WHERE uname = lv_user
      ORDER BY created_at DESCENDING.
    LOOP AT lt_row INTO ls_row.
      APPEND to_problem( ls_row ) TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD get.

    DATA ls_row TYPE /z2ui5/t_35.
    " named like no column - the 7.02 downport drops the @
    DATA lv_key TYPE c LENGTH 32.

    lv_key = id.
    SELECT SINGLE id created_at uname app event draft_id loc_id prb_state prb_kind assigned
                  changed_at changed_by done_at ticket unread_user unread_lead text error_text actions
      FROM /z2ui5/t_35 INTO CORRESPONDING FIELDS OF ls_row
      WHERE id = lv_key.
    IF sy-subrc = 0.
      result = to_problem( ls_row ).
    ENDIF.

  ENDMETHOD.

  METHOD check_scope.

    DATA temp26 LIKE sy-subrc.
    DATA lv_loc TYPE string.
    DATA temp27 LIKE sy-subrc.
    DATA temp1 TYPE xsdboolean.
    READ TABLE it_scope WITH KEY table_line = `*` TRANSPORTING NO FIELDS.
    temp26 = sy-subrc.
    IF temp26 = 0.
      result = abap_true.
      RETURN.
    ENDIF.
    lv_loc = to_upper( condense( location ) ).
    READ TABLE it_scope WITH KEY table_line = lv_loc TRANSPORTING NO FIELDS.
    temp27 = sy-subrc.
    temp1 = boolc( lv_loc IS NOT INITIAL AND temp27 = 0 ).
    result = temp1.

  ENDMETHOD.

  METHOD set_state.

    DATA lv_done TYPE timestampl.

    DATA ls_problem TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem.
    DATA temp28 TYPE /z2ui5/t_35-id.
    DATA lv_key LIKE temp28.
    DATA temp29 TYPE /z2ui5/t_35-prb_state.
    DATA lv_state LIKE temp29.
    DATA temp30 TYPE /z2ui5/t_35-changed_by.
    DATA lv_user LIKE temp30.
    DATA lv_now TYPE timestampl.
    DATA temp31 TYPE /z2ui5/t_35-assigned.
    DATA lv_assigned LIKE temp31.
    ls_problem = get( id ).
    IF ls_problem-id IS INITIAL.
      RETURN.
    ENDIF.
    temp28 = id.
    lv_key = temp28.
    temp29 = to_upper( state ).
    lv_state = temp29.
    temp30 = to_upper( uname ).
    lv_user = temp30.
    lv_now = /z2ui5/cl_cockpit_setup=>now( ).
    IF lv_state = cs_state-done.
      lv_done = lv_now.
    ENDIF.
    temp31 = ls_problem-assigned.
    lv_assigned = temp31.
    IF lv_assigned IS INITIAL AND lv_state = cs_state-progress.
      lv_assigned = lv_user.
    ENDIF.
    UPDATE /z2ui5/t_35
      SET prb_state   = lv_state,
          changed_at  = lv_now,
          changed_by  = lv_user,
          done_at     = lv_done,
          assigned    = lv_assigned,
          unread_user = abap_true
      WHERE id = lv_key.

  ENDMETHOD.

  METHOD set_ticket.

    DATA temp32 TYPE /z2ui5/t_35-id.
    DATA lv_key LIKE temp32.
    DATA temp33 TYPE /z2ui5/t_35-ticket.
    DATA lv_ticket LIKE temp33.
    DATA temp34 TYPE /z2ui5/t_35-changed_by.
    DATA lv_user LIKE temp34.
    DATA lv_now TYPE timestampl.
    temp32 = id.
    lv_key = temp32.
    temp33 = ticket.
    lv_ticket = temp33.
    temp34 = to_upper( uname ).
    lv_user = temp34.
    lv_now = /z2ui5/cl_cockpit_setup=>now( ).
    UPDATE /z2ui5/t_35
      SET ticket     = lv_ticket,
          changed_at = lv_now,
          changed_by = lv_user
      WHERE id = lv_key.

  ENDMETHOD.

  METHOD add_message.

    DATA ls_msg TYPE /z2ui5/t_36.

    DATA lv_text TYPE string.
    DATA temp35 TYPE /z2ui5/t_35-id.
    DATA lv_key LIKE temp35.
    lv_text = condense( text ).
    IF lv_text IS INITIAL.
      RETURN.
    ENDIF.
    ls_msg-id         = cl_system_uuid=>create_uuid_c32_static( ).
    ls_msg-problem_id = id.
    ls_msg-timestampl = /z2ui5/cl_cockpit_setup=>now( ).
    ls_msg-uname      = to_upper( uname ).
    ls_msg-check_lead = check_lead.
    ls_msg-text       = text.
    INSERT /z2ui5/t_36 FROM ls_msg.

    temp35 = id.
    lv_key = temp35.
    IF check_lead = abap_true.
      UPDATE /z2ui5/t_35
        SET unread_user = abap_true
        WHERE id = lv_key.
    ELSE.
      UPDATE /z2ui5/t_35
        SET unread_lead = abap_true
        WHERE id = lv_key.
    ENDIF.

  ENDMETHOD.

  METHOD get_messages.

    TYPES temp3 TYPE STANDARD TABLE OF /z2ui5/t_36 WITH DEFAULT KEY.
DATA lt_row TYPE temp3.
    " named like no column - the 7.02 downport drops the @
    DATA lv_problem TYPE c LENGTH 32.
    DATA ls_row LIKE LINE OF lt_row.
      DATA temp36 TYPE /z2ui5/cl_cockpit_problem=>ty_s_msg.

    lv_problem = id.
    SELECT timestampl uname check_lead text FROM /z2ui5/t_36 INTO CORRESPONDING FIELDS OF TABLE lt_row
      WHERE problem_id = lv_problem
      ORDER BY timestampl.
    LOOP AT lt_row INTO ls_row.
      CLEAR temp36.
      temp36-time = /z2ui5/cl_cockpit_setup=>ts_text( ls_row-timestampl ).
      temp36-uname = ls_row-uname.
      temp36-check_lead = ls_row-check_lead.
      temp36-text = ls_row-text.
      APPEND temp36 TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD mark_read.

    DATA temp37 TYPE /z2ui5/t_35-id.
    DATA lv_key LIKE temp37.
    temp37 = id.
    lv_key = temp37.
    IF check_lead = abap_true.
      UPDATE /z2ui5/t_35
        SET unread_lead = abap_false
        WHERE id = lv_key.
    ELSE.
      UPDATE /z2ui5/t_35
        SET unread_user = abap_false
        WHERE id = lv_key.
    ENDIF.

  ENDMETHOD.

  METHOD count_open.
    DATA lt_problem TYPE /z2ui5/cl_cockpit_problem=>ty_t_problem.

    CLEAR: open, unread.
    lt_problem = list( it_scope ).
    open = lines( lt_problem ).
    LOOP AT lt_problem TRANSPORTING NO FIELDS WHERE unread_lead = abap_true.
      unread = unread + 1.
    ENDLOOP.

  ENDMETHOD.

  METHOD count_unread_own.

    " named like no column - the 7.02 downport drops the @
    DATA lv_user TYPE c LENGTH 12.

    lv_user = to_upper( uname ).
    SELECT COUNT( * ) FROM /z2ui5/t_35 INTO result
      WHERE uname       = lv_user
        AND unread_user = abap_true.

  ENDMETHOD.

  METHOD get_actions.

    TYPES temp4 TYPE STANDARD TABLE OF /z2ui5/t_25 WITH DEFAULT KEY.
DATA lt_log TYPE temp4.
    " named like no column - the 7.02 downport drops the @
    DATA lv_key TYPE /z2ui5/t_25-user_key.
    DATA lv_day TYPE /z2ui5/t_25-utc_day.
    DATA ls_log LIKE LINE OF lt_log.
      DATA temp38 TYPE /z2ui5/cl_cockpit_problem=>ty_s_action.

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
    SELECT timestampl app event ms_total check_error FROM /z2ui5/t_25 UP TO max ROWS INTO CORRESPONDING FIELDS OF TABLE lt_log
      WHERE utc_day  = lv_day
        AND user_key = lv_key
      ORDER BY timestampl DESCENDING.
    LOOP AT lt_log INTO ls_log.
      CLEAR temp38.
      temp38-timestampl = ls_log-timestampl.
      temp38-app = ls_log-app.
      temp38-event = ls_log-event.
      temp38-ms_total = ls_log-ms_total.
      temp38-check_error = ls_log-check_error.
      APPEND temp38 TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD actions_text.

    DATA ls_action LIKE LINE OF it_action.
      DATA temp39 TYPE string.
      DATA temp1 TYPE string.
      DATA lv_line TYPE string.
      DATA temp40 TYPE string.
    LOOP AT it_action INTO ls_action.
      IF ls_action-event IS NOT INITIAL.
        temp39 = | / { ls_action-event }|.
      ELSE.
        CLEAR temp39.
      ENDIF.
      IF ls_action-check_error = abap_true.
        temp1 = `  ERROR`.
      ELSE.
        CLEAR temp1.
      ENDIF.
      lv_line = |{ /z2ui5/cl_cockpit_setup=>ts_text( ls_action-timestampl ) }  { ls_action-app }| &&
                      |{ temp39 }| &&
                      |  { ls_action-ms_total } ms| &&
                      |{ temp1 }|.
      IF result IS INITIAL.
        temp40 = lv_line.
      ELSE.
        temp40 = |{ result }\n{ lv_line }|.
      ENDIF.
      result = temp40.
    ENDLOOP.

  ENDMETHOD.

  METHOD purge.

    TYPES temp5 TYPE STANDARD TABLE OF /z2ui5/t_35-id WITH DEFAULT KEY.
DATA lt_id TYPE temp5.
    TYPES temp6 TYPE RANGE OF /z2ui5/t_36-problem_id.
DATA lt_range TYPE temp6.
    " named like no column - the 7.02 downport drops the @
    DATA lv_done TYPE c LENGTH 10.
    DATA lv_empty TYPE timestampl.
        DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
        DATA lv_ts TYPE timestampl.
        DATA temp41 LIKE lt_range.
        DATA lv_id LIKE LINE OF lt_id.
          DATA temp42 LIKE LINE OF temp41.

    TRY.
        ls_set = /z2ui5/cl_cockpit_setup=>get( ).
        lv_ts = /z2ui5/cl_cockpit_setup=>now_minus_days( ls_set-problem_days ).
        lv_done = cs_state-done.
        SELECT id FROM /z2ui5/t_35 UP TO 1000 ROWS INTO TABLE lt_id
          WHERE prb_state = lv_done
            AND done_at   < lv_ts
            AND done_at   > lv_empty.
        IF lt_id IS INITIAL.
          RETURN.
        ENDIF.
        CLEAR temp41.
        LOOP AT lt_id INTO lv_id.
          temp42-sign = `I`.
          temp42-option = `EQ`.
          temp42-low = lv_id.
          INSERT temp42 INTO TABLE temp41.
        ENDLOOP.
        lt_range = temp41.
        DELETE FROM /z2ui5/t_36 WHERE problem_id IN lt_range.
        DELETE FROM /z2ui5/t_35 WHERE id IN lt_range.
        result = sy-dbcnt.
      CATCH cx_root ##NO_HANDLER.
        " the next run tries again
    ENDTRY.

  ENDMETHOD.

  METHOD to_problem.
    DATA temp2 TYPE /z2ui5/cl_cockpit_problem=>ty_s_problem-changed.

    CLEAR result.
    result-id = is_row-id.
    result-created = /z2ui5/cl_cockpit_setup=>ts_text( is_row-created_at ).
    result-created_at = is_row-created_at.
    result-uname = is_row-uname.
    result-app = is_row-app.
    result-event = is_row-event.
    result-draft_id = is_row-draft_id.
    result-location = is_row-loc_id.
    result-state = is_row-prb_state.
    result-kind = is_row-prb_kind.
    result-assigned = is_row-assigned.
    IF is_row-changed_at IS NOT INITIAL.
      temp2 = /z2ui5/cl_cockpit_setup=>ts_text( is_row-changed_at ).
    ELSE.
      CLEAR temp2.
    ENDIF.
    result-changed = temp2.
    result-changed_by = is_row-changed_by.
    result-ticket = is_row-ticket.
    result-unread_user = is_row-unread_user.
    result-unread_lead = is_row-unread_lead.
    result-text = is_row-text.
    result-error_text = is_row-error_text.
    result-actions = is_row-actions.

  ENDMETHOD.

ENDCLASS.
