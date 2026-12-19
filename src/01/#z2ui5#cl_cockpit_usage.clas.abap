"! <p class="shorttext synchronized">admin cockpit - users and locations</p>
"!
"! The figures of the Users tab: per user (Z2UI5_T_27), per location
"! (Z2UI5_T_38) and per day (Z2UI5_T_22). A user is shown by name only in
"! privacy mode NAME; in mode HASH the key is a pseudonym of the day, so the
"! same person on two days is two rows - by design, nothing joins them. In
"! mode NONE there are no users to show.
CLASS /z2ui5/cl_cockpit_usage DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_user,
        user       TYPE string,
        days       TYPE i,
        roundtrips TYPE i,
        errors     TYPE i,
        err_pct    TYPE string,
        state      TYPE string,
        avg_ms     TYPE i,
        apps       TYPE i,
        top_app    TYPE string,
        location   TYPE string,
        last_seen  TYPE string,
      END OF ty_s_user.
    TYPES ty_t_user TYPE STANDARD TABLE OF ty_s_user WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_location,
        location   TYPE string,
        text       TYPE string,
        roundtrips TYPE i,
        errors     TYPE i,
        err_pct    TYPE string,
        state      TYPE string,
        slow       TYPE i,
        avg_ms     TYPE i,
        apps       TYPE i,
      END OF ty_s_location.
    TYPES ty_t_location TYPE STANDARD TABLE OF ty_s_location WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_day,
        day        TYPE string,
        roundtrips TYPE i,
        errors     TYPE i,
      END OF ty_s_day.
    TYPES ty_t_day TYPE STANDARD TABLE OF ty_s_day WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_users,
        t_user      TYPE ty_t_user,
        check_names TYPE abap_bool,
        check_none  TYPE abap_bool,
        check_capped TYPE abap_bool,
      END OF ty_s_users.

    " rows of the user table read and users listed at most
    CONSTANTS c_max_rows TYPE i VALUE 50000.
    CONSTANTS c_max_users TYPE i VALUE 500.

    "! The users of the last days, most roundtrips first.
    "! @parameter location | only this location, empty for all
    CLASS-METHODS get_users
      IMPORTING
        days          TYPE i
        location      TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_s_users.

    "! The locations of the last days, most roundtrips first.
    CLASS-METHODS get_locations
      IMPORTING
        days          TYPE i
      RETURNING
        VALUE(result) TYPE ty_t_location.

    "! Roundtrips and errors per UTC day, oldest first, days without any too.
    "! @parameter location | only this location (Z2UI5_T_38), empty for all (Z2UI5_T_22)
    CLASS-METHODS get_days
      IMPORTING
        days          TYPE i
        location      TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE ty_t_day.

    "! An error share as text and its state: Error from 5 %, Warning below
    "! it with at least one error, else None.
    CLASS-METHODS rate
      IMPORTING
        errors TYPE i
        total  TYPE i
      EXPORTING
        text   TYPE string
        state  TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_row,
        utc_day   TYPE c LENGTH 8,
        app       TYPE c LENGTH 30,
        user_key  TYPE c LENGTH 64,
        cnt       TYPE i,
        cnt_err   TYPE i,
        ms_sum    TYPE p LENGTH 8 DECIMALS 0,
        last_seen TYPE timestampl,
        loc_id    TYPE c LENGTH 30,
      END OF ty_s_row.
    TYPES ty_t_row TYPE STANDARD TABLE OF ty_s_row WITH EMPTY KEY.

    CLASS-METHODS users_of
      IMPORTING
        it_row        TYPE ty_t_row
        check_names   TYPE abap_bool
      RETURNING
        VALUE(result) TYPE ty_t_user.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_usage IMPLEMENTATION.

  METHOD rate.

    CLEAR: text, state.
    state = `None`.
    IF total <= 0.
      text = `-`.
      RETURN.
    ENDIF.
    DATA(lv_tenth) = errors * 1000 DIV total.
    text = |{ lv_tenth DIV 10 }.{ lv_tenth MOD 10 } %|.
    IF lv_tenth >= 50.
      state = `Error`.
    ELSEIF errors > 0.
      state = `Warning`.
    ENDIF.

  ENDMETHOD.

  METHOD get_users.

    DATA lt_row TYPE ty_t_row.
    " named like no column - the 7.02 downport drops the @
    DATA lv_from TYPE c LENGTH 8.
    DATA lv_loc TYPE c LENGTH 30.

    DATA(ls_set) = /z2ui5/cl_cockpit_setup=>get( ).
    result-check_names = xsdbool( ls_set-user_tracking = /z2ui5/cl_cockpit_setup=>cs_users-name ).
    result-check_none = xsdbool( ls_set-user_tracking = /z2ui5/cl_cockpit_setup=>cs_users-none ).
    lv_from = /z2ui5/cl_cockpit_setup=>day_minus( days ).
    lv_loc = to_upper( location ).
    IF lv_loc IS INITIAL.
      SELECT utc_day, app, user_key, cnt, cnt_err, ms_sum, last_seen, loc_id FROM /z2ui5/t_27
        WHERE utc_day >= @lv_from
        INTO CORRESPONDING FIELDS OF TABLE @lt_row
        UP TO @c_max_rows ROWS.
    ELSE.
      SELECT utc_day, app, user_key, cnt, cnt_err, ms_sum, last_seen, loc_id FROM /z2ui5/t_27
        WHERE utc_day >= @lv_from
          AND loc_id  =  @lv_loc
        INTO CORRESPONDING FIELDS OF TABLE @lt_row
        UP TO @c_max_rows ROWS.
    ENDIF.
    result-check_capped = xsdbool( lines( lt_row ) >= c_max_rows ).
    result-t_user = users_of( it_row      = lt_row
                              check_names = result-check_names ).

  ENDMETHOD.

  METHOD users_of.

    TYPES:
      BEGIN OF ty_s_app,
        user_key TYPE string,
        app      TYPE string,
        cnt      TYPE i,
      END OF ty_s_app.
    DATA lt_app TYPE SORTED TABLE OF ty_s_app WITH UNIQUE KEY user_key app.
    DATA lt_sum TYPE SORTED TABLE OF ty_s_row WITH UNIQUE KEY user_key.
    DATA lt_days TYPE SORTED TABLE OF ty_s_row WITH UNIQUE KEY user_key utc_day.

    LOOP AT it_row INTO DATA(ls_row) WHERE user_key IS NOT INITIAL.
      READ TABLE lt_sum ASSIGNING FIELD-SYMBOL(<ls_sum>) WITH TABLE KEY user_key = ls_row-user_key.
      IF sy-subrc <> 0.
        INSERT ls_row INTO TABLE lt_sum ASSIGNING <ls_sum>.
        CLEAR: <ls_sum>-cnt, <ls_sum>-cnt_err, <ls_sum>-ms_sum.
      ENDIF.
      <ls_sum>-cnt = <ls_sum>-cnt + ls_row-cnt.
      <ls_sum>-cnt_err = <ls_sum>-cnt_err + ls_row-cnt_err.
      <ls_sum>-ms_sum = <ls_sum>-ms_sum + ls_row-ms_sum.
      IF ls_row-last_seen > <ls_sum>-last_seen.
        <ls_sum>-last_seen = ls_row-last_seen.
        <ls_sum>-loc_id = COND #( WHEN ls_row-loc_id IS NOT INITIAL THEN ls_row-loc_id ELSE <ls_sum>-loc_id ).
      ENDIF.
      INSERT VALUE #( user_key = ls_row-user_key utc_day = ls_row-utc_day ) INTO TABLE lt_days.
      READ TABLE lt_app ASSIGNING FIELD-SYMBOL(<ls_app>) WITH TABLE KEY user_key = CONV string( ls_row-user_key )
                                                                         app      = CONV string( ls_row-app ).
      IF sy-subrc <> 0.
        INSERT VALUE #( user_key = ls_row-user_key app = ls_row-app ) INTO TABLE lt_app ASSIGNING <ls_app>.
      ENDIF.
      <ls_app>-cnt = <ls_app>-cnt + ls_row-cnt.
    ENDLOOP.

    LOOP AT lt_sum INTO DATA(ls_sum).
      DATA(ls_user) = VALUE ty_s_user( user       = COND #( WHEN check_names = abap_true THEN condense( ls_sum-user_key )
                                                            ELSE /z2ui5/cl_cockpit_setup=>pseudonym_text( ls_sum-user_key ) )
                                       roundtrips = ls_sum-cnt
                                       errors     = ls_sum-cnt_err
                                       avg_ms     = COND #( WHEN ls_sum-cnt > 0 THEN ls_sum-ms_sum / ls_sum-cnt )
                                       location   = /z2ui5/cl_cockpit_track=>location_text( condense( ls_sum-loc_id ) )
                                       last_seen  = /z2ui5/cl_cockpit_setup=>ts_text( ls_sum-last_seen ) ).
      rate( EXPORTING errors = ls_sum-cnt_err
                      total  = ls_sum-cnt
            IMPORTING text   = ls_user-err_pct
                      state  = ls_user-state ).
      DATA(lv_top) = 0.
      LOOP AT lt_app INTO DATA(ls_app) WHERE user_key = ls_sum-user_key.
        ls_user-apps = ls_user-apps + 1.
        IF ls_app-cnt > lv_top.
          lv_top = ls_app-cnt.
          ls_user-top_app = ls_app-app.
        ENDIF.
      ENDLOOP.
      LOOP AT lt_days TRANSPORTING NO FIELDS WHERE user_key = ls_sum-user_key.
        ls_user-days = ls_user-days + 1.
      ENDLOOP.
      APPEND ls_user TO result.
    ENDLOOP.
    SORT result BY roundtrips DESCENDING user.
    DELETE result FROM c_max_users + 1.

  ENDMETHOD.

  METHOD get_locations.

    TYPES:
      BEGIN OF ty_s_sum,
        loc_id   TYPE c LENGTH 30,
        app      TYPE c LENGTH 30,
        cnt      TYPE i,
        cnt_err  TYPE i,
        cnt_slow TYPE i,
        ms_sum   TYPE p LENGTH 8 DECIMALS 0,
      END OF ty_s_sum.
    DATA lt_sum TYPE STANDARD TABLE OF ty_s_sum WITH EMPTY KEY.
    " named like no column - the 7.02 downport drops the @
    DATA lv_from TYPE c LENGTH 8.

    lv_from = /z2ui5/cl_cockpit_setup=>day_minus( days ).
    SELECT loc_id, app, SUM( cnt ) AS cnt, SUM( cnt_err ) AS cnt_err, SUM( cnt_slow ) AS cnt_slow,
           SUM( ms_sum ) AS ms_sum
      FROM /z2ui5/t_38
      WHERE utc_day >= @lv_from
      GROUP BY loc_id, app
      INTO CORRESPONDING FIELDS OF TABLE @lt_sum.
    SORT lt_sum BY loc_id.
    LOOP AT lt_sum INTO DATA(ls_sum).
      DATA(lv_loc) = condense( ls_sum-loc_id ).
      READ TABLE result ASSIGNING FIELD-SYMBOL(<ls_loc>) WITH KEY location = lv_loc.
      IF sy-subrc <> 0.
        APPEND VALUE #( location = lv_loc ) TO result ASSIGNING <ls_loc>.
        <ls_loc>-text = /z2ui5/cl_cockpit_track=>location_text( <ls_loc>-location ).
      ENDIF.
      <ls_loc>-roundtrips = <ls_loc>-roundtrips + ls_sum-cnt.
      <ls_loc>-errors = <ls_loc>-errors + ls_sum-cnt_err.
      <ls_loc>-slow = <ls_loc>-slow + ls_sum-cnt_slow.
      " the sum of the milliseconds kept in avg_ms until the end
      <ls_loc>-avg_ms = <ls_loc>-avg_ms + nmin( val1 = ls_sum-ms_sum
                                                val2 = 2000000000 - <ls_loc>-avg_ms ).
      <ls_loc>-apps = <ls_loc>-apps + 1.
    ENDLOOP.
    LOOP AT result ASSIGNING <ls_loc>.
      <ls_loc>-avg_ms = COND #( WHEN <ls_loc>-roundtrips > 0 THEN <ls_loc>-avg_ms / <ls_loc>-roundtrips ).
      rate( EXPORTING errors = <ls_loc>-errors
                      total  = <ls_loc>-roundtrips
            IMPORTING text   = <ls_loc>-err_pct
                      state  = <ls_loc>-state ).
    ENDLOOP.
    SORT result BY roundtrips DESCENDING location.

  ENDMETHOD.

  METHOD get_days.

    TYPES:
      BEGIN OF ty_s_sum,
        utc_day TYPE c LENGTH 8,
        cnt     TYPE i,
        cnt_err TYPE i,
      END OF ty_s_sum.
    DATA lt_sum TYPE SORTED TABLE OF ty_s_sum WITH UNIQUE KEY utc_day.
    " named like no column - the 7.02 downport drops the @
    DATA lv_from TYPE c LENGTH 8.
    DATA lv_loc TYPE c LENGTH 30.
    DATA ls_sum TYPE ty_s_sum.

    lv_from = /z2ui5/cl_cockpit_setup=>day_minus( days ).
    lv_loc = to_upper( location ).
    IF lv_loc IS INITIAL.
      SELECT utc_day, SUM( cnt ) AS cnt, SUM( cnt_err ) AS cnt_err FROM /z2ui5/t_22
        WHERE utc_day >= @lv_from
        GROUP BY utc_day
        INTO CORRESPONDING FIELDS OF TABLE @lt_sum.
    ELSE.
      SELECT utc_day, SUM( cnt ) AS cnt, SUM( cnt_err ) AS cnt_err FROM /z2ui5/t_38
        WHERE utc_day >= @lv_from
          AND loc_id  =  @lv_loc
        GROUP BY utc_day
        INTO CORRESPONDING FIELDS OF TABLE @lt_sum.
    ENDIF.
    " every day of the period, the quiet ones as 0
    DO days + 1 TIMES.
      DATA(lv_day) = CONV ty_s_sum-utc_day( /z2ui5/cl_cockpit_setup=>day_minus( days + 1 - sy-index ) ).
      CLEAR ls_sum.
      READ TABLE lt_sum INTO ls_sum WITH TABLE KEY utc_day = lv_day ##SUBRC_OK.
      APPEND VALUE #( day        = /z2ui5/cl_cockpit_setup=>day_text( lv_day )
                      roundtrips = ls_sum-cnt
                      errors     = ls_sum-cnt_err ) TO result.
    ENDDO.

  ENDMETHOD.

ENDCLASS.
