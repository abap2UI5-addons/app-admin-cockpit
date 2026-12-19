"! <p class="shorttext synchronized">admin cockpit - draft table</p>
"!
"! Size, age and owners of the abap2UI5 draft table, and its cleanup.
"!
"! The draft table and the draft service are framework internals, not
"! released API - so they are only ever named in literals and reached with
"! dynamic SQL and dynamic calls. If a later abap2UI5 release renames them,
"! this class reports "not readable" instead of the whole cockpit failing to
"! activate after a pull.
CLASS /z2ui5/cl_cockpit_draft DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    " the framework's draft table without the prefix -
    " z2ui5_cl_cockpit_inst=>obj_name( ) puts it in front
    CONSTANTS c_table TYPE string VALUE `T_01`.

    TYPES:
      BEGIN OF ty_s_user,
        user    TYPE string,
        drafts  TYPE i,
        oldest  TYPE string,
        newest  TYPE string,
      END OF ty_s_user.
    TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_app,
        app    TYPE string,
        drafts TYPE i,
        kb     TYPE i,
        kb_avg TYPE i,
        kb_max TYPE i,
      END OF ty_s_app.
    TYPES ty_t_app TYPE STANDARD TABLE OF ty_s_app WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_info,
        check_readable TYPE abap_bool,
        error          TYPE string,
        rows           TYPE i,
        rows_expired   TYPE i,
        rows_active    TYPE i,
        users_active   TYPE i,
        users          TYPE i,
        oldest         TYPE string,
        newest         TYPE string,
        expiry_hours   TYPE i,
        cutoff         TYPE string,
        check_backlog  TYPE abap_bool,
        t_user         TYPE ty_t_user,
      END OF ty_s_info.

    TYPES:
      BEGIN OF ty_s_analysis,
        rows_analyzed TYPE i,
        check_partial TYPE abap_bool,
        kb_total      TYPE i,
        t_app         TYPE ty_t_app,
      END OF ty_s_analysis.

    "! Counts, ages and owners. Never raises - check_readable / error say
    "! whether the table could be read.
    "! @parameter active_minutes | a draft written within this many minutes
    "! counts as an active session
    CLASS-METHODS get_info
      IMPORTING
        active_minutes TYPE i DEFAULT 5
      RETURNING
        VALUE(result)  TYPE ty_s_info.

    "! The size of the draft table and whether its cleanup keeps up - one
    "! COUNT and MIN over the table instead of the three statements of
    "! get_info( ): the draft table has no index but its key, so every
    "! statement over it is a scan, and on a big table a scan takes long.
    "! Fills rows, oldest, expiry_hours, cutoff and check_backlog;
    "! rows_expired only when there is a backlog.
    CLASS-METHODS get_summary
      RETURNING
        VALUE(result) TYPE ty_s_info.

    "! Drafts and owners written in the last minutes - one statement.
    "! Fills rows_active and users_active.
    CLASS-METHODS get_active
      IMPORTING
        active_minutes TYPE i DEFAULT 5
      RETURNING
        VALUE(result)  TYPE ty_s_info.

    "! Reads the serialized state of up to max_rows drafts and reports size
    "! per app. The app is taken from the serialized object graph - an
    "! estimate, see z2ui5_cl_cockpit_session=&gt;app_of. Reads every owner's
    "! drafts, reports sizes and class names only, never content.
    CLASS-METHODS analyze
      IMPORTING
        max_rows      TYPE i DEFAULT 20000
      RETURNING
        VALUE(result) TYPE ty_s_analysis
      RAISING
        cx_static_check.

    "! Deletes the drafts older than the expiry the framework computes, via
    "! the framework's own draft store (which honours a host-installed
    "! store), with a direct DELETE as fallback. Commits.
    "! @parameter result | the number of drafts that are gone
    CLASS-METHODS delete_expired
      RETURNING
        VALUE(result) TYPE i
      RAISING
        cx_static_check.

    "! A copy of a draft that belongs to uname - to take a session over: the
    "! copy is a draft of its own with a new id, the state of the original,
    "! no link back to the steps and the apps of the other user (those stay
    "! his - the framework hands a draft to its owner only). Empty when the
    "! draft is gone. No commit.
    CLASS-METHODS copy_draft
      IMPORTING
        id            TYPE clike
        uname         TYPE clike DEFAULT sy-uname
      RETURNING
        VALUE(result) TYPE string
      RAISING
        cx_static_check.

    "! The draft expiry in hours, as the framework computes it (default 4,
    "! or what the user exit sets).
    CLASS-METHODS get_expiry_hours
      RETURNING
        VALUE(result) TYPE i.

    "! The app class of a serialized draft - the first global class in the
    "! asXML object graph that is not part of the framework itself.
    "! Deprecated - z2ui5_cl_cockpit_session=&gt;app_of( ) answers the same;
    "! kept for callers of its own.
    CLASS-METHODS app_of_draft
      IMPORTING
        data          TYPE string
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    " the owners listed on the Drafts tab, the biggest first
    CONSTANTS c_max_users TYPE i VALUE 500.

    "! Whether the oldest draft is a day past the expiry - a cleanup that
    "! does not keep up.
    CLASS-METHODS backlog_of
      IMPORTING
        oldest        TYPE timestampl
        expiry_hours  TYPE i
      RETURNING
        VALUE(result) TYPE abap_bool.

    CLASS-METHODS count_rows
      IMPORTING
        before        TYPE timestampl OPTIONAL
      RETURNING
        VALUE(result) TYPE i
      RAISING
        cx_static_check.

    CLASS-METHODS cutoff
      RETURNING
        VALUE(result) TYPE timestampl.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_draft IMPLEMENTATION.

  METHOD get_info.

    TYPES:
      BEGIN OF ty_s_grp,
        uname  TYPE c LENGTH 32,
        cnt    TYPE i,
        oldest TYPE timestampl,
        newest TYPE timestampl,
      END OF ty_s_grp.
    TYPES temp2 TYPE STANDARD TABLE OF ty_s_grp WITH DEFAULT KEY.
DATA lt_grp TYPE temp2.
    DATA lv_min TYPE timestampl.
    DATA lv_max TYPE timestampl.
    DATA lv_tab TYPE string.
    DATA lv_cutoff TYPE timestampl.
    DATA lv_active TYPE timestampl.
        DATA lx TYPE REF TO cx_root.
    DATA ls_grp LIKE LINE OF lt_grp.
    DATA lv_privacy TYPE abap_bool.
      DATA temp1 TYPE ty_s_user.
      DATA ls_user LIKE temp1.

    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( c_table ).
    result-expiry_hours = get_expiry_hours( ).
    lv_cutoff = cutoff( ).
    result-cutoff = /z2ui5/cl_cockpit_setup=>ts_text( lv_cutoff ).
    lv_active = /z2ui5/cl_cockpit_setup=>now_minus_seconds( active_minutes * 60 ).

    " three statements over the table, each a scan (no index but the key):
    " the owners with count, oldest and newest - rows, oldest and newest of
    " the whole table follow from it - and the two counts by age
    TRY.
        SELECT uname COUNT( * ) AS cnt MIN( timestampl ) AS oldest MAX( timestampl ) AS newest
          FROM (lv_tab) INTO CORRESPONDING FIELDS OF TABLE lt_grp
          GROUP BY uname.   "#EC CI_NOWHERE
        result-rows_expired = count_rows( lv_cutoff ).
        result-check_readable = abap_true.
      CATCH cx_root INTO lx.
        result-error = lx->get_text( ).
        RETURN.
    ENDTRY.

    LOOP AT lt_grp INTO ls_grp.
      result-rows = result-rows + ls_grp-cnt.
      IF lv_min IS INITIAL OR ls_grp-oldest < lv_min.
        lv_min = ls_grp-oldest.
      ENDIF.
      IF ls_grp-newest > lv_max.
        lv_max = ls_grp-newest.
      ENDIF.
      IF ls_grp-newest >= lv_active.
        result-users_active = result-users_active + 1.
      ENDIF.
    ENDLOOP.
    TRY.
        result-rows_active = result-rows - count_rows( lv_active ).
      CATCH cx_root ##NO_HANDLER.
        " the figure stays 0 - the rest of the tab is shown
    ENDTRY.

    result-oldest = /z2ui5/cl_cockpit_setup=>ts_text( lv_min ).
    result-newest = /z2ui5/cl_cockpit_setup=>ts_text( lv_max ).
    result-users  = lines( lt_grp ).
    result-check_backlog = backlog_of( oldest       = lv_min
                                       expiry_hours = result-expiry_hours ).
    IF result-rows_expired = 0.
      result-check_backlog = abap_false.
    ENDIF.

    SORT lt_grp BY cnt DESCENDING.
    lv_privacy = /z2ui5/cl_cockpit_setup=>check_privacy( ).
    LOOP AT lt_grp INTO ls_grp.
      " a table of thousands of owners helps nobody - the biggest ones
      IF sy-tabix > c_max_users.
        EXIT.
      ENDIF.
      CLEAR temp1.
      temp1-drafts = ls_grp-cnt.
      temp1-oldest = /z2ui5/cl_cockpit_setup=>ts_text( ls_grp-oldest ).
      temp1-newest = /z2ui5/cl_cockpit_setup=>ts_text( ls_grp-newest ).
      ls_user = temp1.
      IF lv_privacy = abap_true.
        ls_user-user = |User { sy-tabix }|.
      ELSE.
        ls_user-user = ls_grp-uname.
      ENDIF.
      APPEND ls_user TO result-t_user.
    ENDLOOP.

  ENDMETHOD.

  METHOD get_summary.

    DATA lv_min TYPE timestampl.
    DATA lv_rows TYPE i.
    DATA lv_tab TYPE string.
    DATA lv_cutoff TYPE timestampl.
        DATA lx TYPE REF TO cx_root.

    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( c_table ).
    result-expiry_hours = get_expiry_hours( ).
    lv_cutoff = cutoff( ).
    result-cutoff = /z2ui5/cl_cockpit_setup=>ts_text( lv_cutoff ).

    TRY.
        SELECT COUNT( * ) MIN( timestampl ) FROM (lv_tab)
          INTO (lv_rows, lv_min).                     "#EC CI_NOWHERE
        result-rows = lv_rows.
        result-check_readable = abap_true.
        result-check_backlog = backlog_of( oldest       = lv_min
                                           expiry_hours = result-expiry_hours ).
        " the second scan only when it says something: how many are behind
        IF result-check_backlog = abap_true.
          result-rows_expired = count_rows( lv_cutoff ).
        ENDIF.
      CATCH cx_root INTO lx.
        result-error = lx->get_text( ).
        RETURN.
    ENDTRY.
    result-oldest = /z2ui5/cl_cockpit_setup=>ts_text( lv_min ).

  ENDMETHOD.

  METHOD get_active.

    TYPES:
      BEGIN OF ty_s_grp,
        uname TYPE c LENGTH 32,
        cnt   TYPE i,
      END OF ty_s_grp.
    TYPES temp3 TYPE STANDARD TABLE OF ty_s_grp WITH DEFAULT KEY.
DATA lt_grp TYPE temp3.
    DATA lv_tab TYPE string.
    DATA lv_active TYPE timestampl.
        DATA lx TYPE REF TO cx_root.
    DATA ls_grp LIKE LINE OF lt_grp.

    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( c_table ).
    lv_active = /z2ui5/cl_cockpit_setup=>now_minus_seconds( active_minutes * 60 ).
    TRY.
        SELECT uname COUNT( * ) AS cnt FROM (lv_tab) INTO CORRESPONDING FIELDS OF TABLE lt_grp
          WHERE timestampl >= lv_active
          GROUP BY uname.
        result-check_readable = abap_true.
      CATCH cx_root INTO lx.
        result-error = lx->get_text( ).
        RETURN.
    ENDTRY.
    LOOP AT lt_grp INTO ls_grp.
      result-rows_active = result-rows_active + ls_grp-cnt.
    ENDLOOP.
    result-users_active = lines( lt_grp ).

  ENDMETHOD.

  METHOD backlog_of.
    DATA temp1 TYPE xsdboolean.

    " expired rows that are still there a day after their expiry mean
    " nobody deletes them - the framework cleans up on its own, so such a
    " backlog points at a failing cleanup
    IF oldest IS INITIAL.
      RETURN.
    ENDIF.
    temp1 = boolc( oldest < /z2ui5/cl_cockpit_setup=>now_minus_seconds( ( expiry_hours + 24 ) * 3600 ) ).
    result = temp1.

  ENDMETHOD.

  METHOD analyze.

    DATA lt_rows TYPE /z2ui5/cl_cockpit_session=>ty_t_page.
    DATA lv_last TYPE c LENGTH 32.
    TYPES temp4 TYPE SORTED TABLE OF ty_s_app WITH UNIQUE KEY app.
DATA lt_app TYPE temp4.
    DATA lv_bytes_total TYPE p LENGTH 16 DECIMALS 0.
      DATA ls_row LIKE LINE OF lt_rows.
        DATA lv_len TYPE i.
        DATA lv_app TYPE string.
        FIELD-SYMBOLS <app> TYPE /z2ui5/cl_cockpit_draft=>ty_s_app.
          DATA temp2 TYPE /z2ui5/cl_cockpit_draft=>ty_s_app.

    DO.
      lt_rows = /z2ui5/cl_cockpit_session=>read_page( lv_last ).
      IF lt_rows IS INITIAL.
        EXIT.
      ENDIF.

      LOOP AT lt_rows INTO ls_row.
        lv_len = strlen( ls_row-data ).
        lv_bytes_total = lv_bytes_total + lv_len.
        lv_app = /z2ui5/cl_cockpit_session=>app_of( ls_row-data ).
        IF lv_app IS INITIAL.
          lv_app = `(unknown)`.
        ENDIF.
        READ TABLE lt_app WITH TABLE KEY app = lv_app ASSIGNING <app>.
        IF sy-subrc <> 0.
          CLEAR temp2.
          temp2-app = lv_app.
          INSERT temp2 INTO TABLE lt_app ASSIGNING <app>.
        ENDIF.
        <app>-drafts = <app>-drafts + 1.
        <app>-kb = <app>-kb + lv_len DIV 1024.
        IF lv_len DIV 1024 > <app>-kb_max.
          <app>-kb_max = lv_len DIV 1024.
        ENDIF.
        result-rows_analyzed = result-rows_analyzed + 1.
        lv_last = ls_row-id.
      ENDLOOP.

      IF result-rows_analyzed >= max_rows.
        result-check_partial = abap_true.
        EXIT.
      ENDIF.
    ENDDO.

    result-kb_total = lv_bytes_total / 1024.
    LOOP AT lt_app ASSIGNING <app>.
      IF <app>-drafts > 0.
        <app>-kb_avg = <app>-kb / <app>-drafts.
      ENDIF.
    ENDLOOP.
    result-t_app = lt_app.
    SORT result-t_app BY kb DESCENDING.

  ENDMETHOD.

  METHOD app_of_draft.

    result = /z2ui5/cl_cockpit_session=>app_of( data ).

  ENDMETHOD.

  METHOD delete_expired.

    DATA lv_tab TYPE string.
    DATA lv_cutoff TYPE timestampl.
    DATA lv_before TYPE i.
    DATA lo_store TYPE REF TO object.
    DATA lv_class TYPE string.
    DATA lv_cleanup TYPE string.
    lv_cutoff = cutoff( ).
    lv_before = count_rows( lv_cutoff ).

    lv_class = /z2ui5/cl_cockpit_inst=>obj_name( `CL_UI5_SRV_DRAFT` ).
    lv_cleanup = /z2ui5/cl_cockpit_inst=>obj_name( `IF_UI5_DRAFT_STORE~CLEANUP` ).
    TRY.
        CALL METHOD (lv_class)=>(`GET_INSTANCE`)
          RECEIVING
            result = lo_store.
        CALL METHOD lo_store->(lv_cleanup).
      CATCH cx_root.
        " the framework's store is not reachable under that name - delete
        " directly, with the same cutoff
        lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( c_table ).
        DELETE FROM (lv_tab) WHERE timestampl < lv_cutoff.
        COMMIT WORK.
    ENDTRY.

    result = lv_before - count_rows( lv_cutoff ).
    IF result < 0.
      result = 0.
    ENDIF.

  ENDMETHOD.

  METHOD copy_draft.

    DATA lr_row TYPE REF TO data.
    DATA lv_ts TYPE timestampl.
    " named like no column - the 7.02 downport drops the @
    DATA lv_key TYPE c LENGTH 32.
    FIELD-SYMBOLS <ls_row> TYPE any.
    FIELD-SYMBOLS <lv_field> TYPE any.

    DATA lv_tab TYPE string.
    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( c_table ).
    CREATE DATA lr_row TYPE (lv_tab).
    ASSIGN lr_row->* TO <ls_row>.
    lv_key = id.
    SELECT SINGLE id id_prev id_prev_app id_prev_app_stack uname timestampl data FROM (lv_tab) INTO CORRESPONDING FIELDS OF <ls_row>
      WHERE id = lv_key.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    result = cl_system_uuid=>create_uuid_c32_static( ).
    GET TIME STAMP FIELD lv_ts.
    ASSIGN COMPONENT `ID` OF STRUCTURE <ls_row> TO <lv_field>.
    <lv_field> = result.
    ASSIGN COMPONENT `UNAME` OF STRUCTURE <ls_row> TO <lv_field>.
    <lv_field> = to_upper( uname ).
    ASSIGN COMPONENT `TIMESTAMPL` OF STRUCTURE <ls_row> TO <lv_field>.
    <lv_field> = lv_ts.
    ASSIGN COMPONENT `ID_PREV` OF STRUCTURE <ls_row> TO <lv_field>.
    CLEAR <lv_field>.
    ASSIGN COMPONENT `ID_PREV_APP` OF STRUCTURE <ls_row> TO <lv_field>.
    CLEAR <lv_field>.
    ASSIGN COMPONENT `ID_PREV_APP_STACK` OF STRUCTURE <ls_row> TO <lv_field>.
    CLEAR <lv_field>.
    INSERT (lv_tab) FROM <ls_row>.

  ENDMETHOD.

  METHOD get_expiry_hours.

    result = /z2ui5/cl_cockpit_inst=>get_config_post( )-draft_exp_time_in_hours.
    IF result <= 0.
      result = 4.
    ENDIF.

  ENDMETHOD.

  METHOD count_rows.

    DATA lv_tab TYPE string.
    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( c_table ).
    IF before IS SUPPLIED.
      SELECT COUNT( * ) FROM (lv_tab) INTO result
        WHERE timestampl < before.
    ELSE.
      SELECT COUNT( * ) FROM (lv_tab)
        INTO result.                                   "#EC CI_NOWHERE
    ENDIF.

  ENDMETHOD.

  METHOD cutoff.

    result = /z2ui5/cl_cockpit_setup=>now_minus_seconds( get_expiry_hours( ) * 3600 ).

  ENDMETHOD.

ENDCLASS.
