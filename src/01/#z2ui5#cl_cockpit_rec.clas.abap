"! <p class="shorttext synchronized">admin cockpit - roundtrip recorder</p>
"!
"! Everything the roundtrip monitor persists, without naming the core's
"! monitor interface: z2ui5_cl_cockpit_monitor (package 02) maps the core's
"! structure onto ty_s_roundtrip and calls record( ). That keeps the logic in
"! the package that activates on every abap2UI5 release, and it is the door
"! for an installation that already has a monitor of its own - only one
"! implementer of z2ui5_if_ui5_monitor is called, so that one forwards here.
"!
"! What is written per roundtrip:
"! - Z2UI5_T_22 - one row per UTC day, hour, app and event, updated
"!   in place and lock-free (UPDATE ... SET col = col + n): counts, sums
"!   (DEC 15, saturated), maxima and a latency histogram (p95)
"! - Z2UI5_T_27 - the user key per day and app, inserted once
"! - Z2UI5_T_20 - the user key per app with the last-seen timestamp
"!   (the Live tab)
"! - Z2UI5_T_25 - only for errors and for slow roundtrips: one raw row
"!   with the phase breakdown and the full error text
"! - Z2UI5_T_38 - only for a roundtrip with a location (loc_attr): the
"!   figures per UTC day, app and location, lock-free like Z2UI5_T_22
CLASS /z2ui5/cl_cockpit_rec DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! The roundtrip as the core reports it (Contract A of
      "! z2ui5_if_ui5_monitor=&gt;ty_s_roundtrip, field by field). The monitor
      "! fills it with MOVE-CORRESPONDING, so a field the core renames arrives
      "! empty here instead of breaking the activation.
      BEGIN OF ty_s_roundtrip,
        app            TYPE string,
        event          TYPE string,
        draft_id       TYPE string,
        draft_id_prev  TYPE string,
        uname          TYPE string,
        check_sticky   TYPE abap_bool,
        check_start    TYPE abap_bool,
        timestampl     TYPE timestampl,
        ms_total       TYPE i,
        ms_load        TYPE i,
        ms_main        TYPE i,
        ms_render      TYPE i,
        bytes_request  TYPE i,
        bytes_response TYPE i,
        bytes_model    TYPE i,
        ms_client_prev TYPE i,
        check_error    TYPE abap_bool,
        error_text     TYPE string,
        error_class    TYPE string,
        " not the core's: the location z2ui5_cl_cockpit_track found for the
        " roundtrip (loc_attr), empty when none is set up
        location       TYPE string,
      END OF ty_s_roundtrip.

    "! Persist one roundtrip according to the settings, and commit. A sticky
    "! roundtrip is buffered instead and written with the next one that is
    "! not sticky. Never raises - a monitor must not break an app.
    CLASS-METHODS record
      IMPORTING
        is_roundtrip TYPE ty_s_roundtrip.

    "! The same without the commit and without the error handling - the
    "! unit of work a test or a forwarding monitor wants to control itself.
    CLASS-METHODS write
      IMPORTING
        is_roundtrip TYPE ty_s_roundtrip
      RAISING
        cx_static_check.

    "! An error an app caught and showed itself (z2ui5_cl_cockpit_error) -
    "! the roundtrip succeeded, so the monitor counts it without the error.
    "! This adds the error to the figures of its hour (no roundtrip more) and
    "! writes the raw log row. No commit: it runs in the app's roundtrip,
    "! which the framework commits. Never raises.
    CLASS-METHODS record_error
      IMPORTING
        is_roundtrip TYPE ty_s_roundtrip.

  PROTECTED SECTION.

  PRIVATE SECTION.

    " a sum column: DEC 15, no decimals (INT4 overflows on a busy system)
    TYPES ty_sum TYPE p LENGTH 8 DECIMALS 0.
    CONSTANTS c_dec_max TYPE ty_sum VALUE 999999999999999.
    " entries of sticky roundtrips waiting for a roundtrip that may commit
    CONSTANTS c_buffer_max TYPE i VALUE 500.

    CLASS-DATA gt_buffer TYPE STANDARD TABLE OF ty_s_roundtrip WITH DEFAULT KEY.

    CLASS-METHODS write_agg
      IMPORTING
        is_rt  TYPE ty_s_roundtrip
        day    TYPE clike
        hour   TYPE clike
        weight TYPE i
        slow   TYPE abap_bool.

    CLASS-METHODS write_user
      IMPORTING
        is_rt    TYPE ty_s_roundtrip
        day      TYPE clike
        user_key TYPE clike
        weight   TYPE i.

    "! The figures per UTC day, app and location (Z2UI5_T_38) - only for a
    "! roundtrip with a location.
    CLASS-METHODS write_loc
      IMPORTING
        is_rt  TYPE ty_s_roundtrip
        day    TYPE clike
        weight TYPE i
        slow   TYPE abap_bool.

    CLASS-METHODS write_log
      IMPORTING
        is_rt    TYPE ty_s_roundtrip
        day      TYPE clike
        user_key TYPE clike
        slow     TYPE abap_bool
      RAISING
        cx_static_check.

    "! The increment of a sum column: val times weight, saturated at the
    "! largest DEC 15 - never an overflow dump, whatever the core reports.
    CLASS-METHODS sum_inc
      IMPORTING
        val           TYPE i
        weight        TYPE i
      RETURNING
        VALUE(result) TYPE ty_sum.

    CLASS-METHODS first_line
      IMPORTING
        val           TYPE string
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_rec IMPLEMENTATION.

  METHOD record.
        DATA lt_buffer LIKE gt_buffer.
        DATA ls_buffered LIKE LINE OF lt_buffer.
        DATA ls_rt LIKE is_roundtrip.

    " The LUW this runs in, as z2ui5_if_ui5_monitor documents it:
    " - not sticky: empty - the framework committed its draft save on
    "   success and rolled back before the call on failure. COMMIT WORK
    "   commits the monitor's rows and nothing of the app.
    " - sticky: the app's own - it may hold uncommitted work, update task
    "   registrations and locks across roundtrips. Nothing is written then:
    "   the entry waits in the roll area (which a sticky session keeps) and
    "   is written with the first roundtrip of this roll area that is not
    "   sticky. A session that ends while still sticky loses its buffered
    "   entries - the price of never touching the app's LUW. A secondary
    "   database connection would avoid that, but exists on Standard ABAP
    "   only, and the cockpit runs on ABAP Cloud as well.
    TRY.
        IF is_roundtrip-check_sticky = abap_true.
          IF lines( gt_buffer ) < c_buffer_max.
            APPEND is_roundtrip TO gt_buffer.
          ENDIF.
          RETURN.
        ENDIF.

        " once per UTC day: the own tables follow their retention without a
        " background job - the claim of the day is committed on its own
        IF /z2ui5/cl_cockpit_setup=>get( )-mode <> /z2ui5/cl_cockpit_setup=>cs_mode-off.
          /z2ui5/cl_cockpit_job=>purge_daily( ).
        ENDIF.

        lt_buffer = gt_buffer.
        CLEAR gt_buffer.
        LOOP AT lt_buffer INTO ls_buffered.
          write( ls_buffered ).
        ENDLOOP.
        " the location of the roundtrip and the cleanup of the draft table -
        " in this LUW, which holds nothing of the app
        ls_rt = is_roundtrip.
        ls_rt-location = /z2ui5/cl_cockpit_track=>on_roundtrip( app           = is_roundtrip-app
                                                               draft_id      = is_roundtrip-draft_id
                                                               draft_id_prev = is_roundtrip-draft_id_prev
                                                               uname         = is_roundtrip-uname
                                                               check_error   = is_roundtrip-check_error )-location.
        write( ls_rt ).
        COMMIT WORK.
      CATCH cx_root.
        " never break an app because of the monitor - and the LUW held
        " nothing but the monitor's own rows, so nothing else is undone
        TRY.
            ROLLBACK WORK.                               "#EC CI_ROLLBACK
          CATCH cx_root ##NO_HANDLER.
        ENDTRY.
    ENDTRY.

  ENDMETHOD.

  METHOD write.

    DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
    DATA ls_rt LIKE is_roundtrip.
    DATA lv_slow TYPE abap_bool.
    DATA temp1 TYPE xsdboolean.
    DATA lv_weight TYPE i.
          DATA temp7 TYPE i.
          DATA lv_ms LIKE temp7.
    DATA lv_day TYPE string.
    DATA lv_hour TYPE string.
    DATA lv_user_key TYPE string.
    ls_set = /z2ui5/cl_cockpit_setup=>get( ).
    IF ls_set-mode = /z2ui5/cl_cockpit_setup=>cs_mode-off.
      RETURN.
    ENDIF.

    ls_rt = is_roundtrip.
    IF ls_rt-timestampl IS INITIAL.
      ls_rt-timestampl = /z2ui5/cl_cockpit_setup=>now( ).
    ENDIF.
    ls_rt-app = to_upper( ls_rt-app ).

    temp1 = boolc( ls_rt-ms_total >= ls_set-slow_ms ).
    lv_slow = temp1.
    lv_weight = 1.

    CASE ls_set-mode.
      WHEN /z2ui5/cl_cockpit_setup=>cs_mode-errors.
        IF ls_rt-check_error = abap_false.
          RETURN.
        ENDIF.
      WHEN /z2ui5/cl_cockpit_setup=>cs_mode-sample.
        " errors are always recorded; of the rest a share, decided on the
        " milliseconds of the start time - cheap, evenly spread, and every
        " platform's clock has them (not every one has the microseconds,
        " where the decision would always say yes). Each recorded roundtrip
        " then counts for 100 / pct, so counts and sums stay estimates of
        " the real totals
        IF ls_rt-check_error = abap_false.
          temp7 = trunc( frac( ls_rt-timestampl ) * 1000 ).
          lv_ms = temp7.
          IF lv_ms MOD 100 >= ls_set-sample_pct.
            RETURN.
          ENDIF.
          lv_weight = 100 DIV ls_set-sample_pct.
        ENDIF.
    ENDCASE.

    lv_day = /z2ui5/cl_cockpit_setup=>day_of( ls_rt-timestampl ).
    lv_hour = /z2ui5/cl_cockpit_setup=>hour_of( ls_rt-timestampl ).

    write_agg( is_rt  = ls_rt
               day    = lv_day
               hour   = lv_hour
               weight = lv_weight
               slow   = lv_slow ).

    lv_user_key = /z2ui5/cl_cockpit_setup=>user_key( uname = ls_rt-uname
                                                          day   = lv_day ).
    write_user( is_rt    = ls_rt
                day      = lv_day
                user_key = lv_user_key
                weight   = lv_weight ).
    write_loc( is_rt  = ls_rt
               day    = lv_day
               weight = lv_weight
               slow   = lv_slow ).

    IF ls_rt-check_error = abap_true OR lv_slow = abap_true.
      write_log( is_rt    = ls_rt
                 day      = lv_day
                 user_key = lv_user_key
                 slow     = lv_slow ).
    ENDIF.

  ENDMETHOD.

  METHOD write_agg.

    " Lock-free: one UPDATE adds this roundtrip to the row of its hour
    " (SET col = col + n is atomic on every database), an INSERT creates the
    " row when there is none, and the UPDATE runs once more when another work
    " process created it in between. No SELECT ... FOR UPDATE - nothing waits
    " for a row lock, and the statement is the same on ABAP Cloud.
    DATA ls_agg TYPE /z2ui5/t_22.
    TYPES temp1 TYPE STANDARD TABLE OF i WITH DEFAULT KEY.
DATA lt_h TYPE temp1.

    " host variables named like no column - after the 7.02 downport drops
    " the @ escapes, a host variable named like a column compares it to itself
    DATA temp8 TYPE /z2ui5/t_22-utc_day.
    DATA lv_day LIKE temp8.
    DATA temp9 TYPE /z2ui5/t_22-utc_hour.
    DATA lv_hour LIKE temp9.
    DATA temp10 TYPE /z2ui5/t_22-event.
    DATA lv_event LIKE temp10.
    DATA temp11 TYPE /z2ui5/t_22-app.
    DATA lv_app LIKE temp11.
    DATA lv_cnt LIKE weight.
    DATA temp12 TYPE i.
    DATA lv_start LIKE temp12.
    DATA temp13 TYPE i.
    DATA lv_err LIKE temp13.
    DATA temp14 TYPE i.
    DATA lv_slow LIKE temp14.
    DATA lv_ms_sum TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    DATA lv_ms_load TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    DATA lv_ms_main TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    DATA lv_ms_render TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    DATA lv_ms_client TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    DATA temp15 TYPE i.
    DATA lv_cnt_client LIKE temp15.
    DATA lv_kb_req TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    DATA lv_kb_res TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    FIELD-SYMBOLS <temp16> LIKE LINE OF lt_h.
    DATA temp17 LIKE sy-tabix.
    DATA lv_h01 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp3> LIKE LINE OF lt_h.
    DATA temp4 LIKE sy-tabix.
    DATA lv_h02 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp5> LIKE LINE OF lt_h.
    DATA temp6 LIKE sy-tabix.
    DATA lv_h03 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lt_h.
    DATA temp16 LIKE sy-tabix.
    DATA lv_h04 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp17> LIKE LINE OF lt_h.
    DATA temp18 LIKE sy-tabix.
    DATA lv_h05 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp19> LIKE LINE OF lt_h.
    DATA temp20 LIKE sy-tabix.
    DATA lv_h06 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp21> LIKE LINE OF lt_h.
    DATA temp22 LIKE sy-tabix.
    DATA lv_h07 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp23> LIKE LINE OF lt_h.
    DATA temp24 LIKE sy-tabix.
    DATA lv_h08 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp25> LIKE LINE OF lt_h.
    DATA temp26 LIKE sy-tabix.
    DATA lv_h09 LIKE LINE OF lt_h.
    FIELD-SYMBOLS <temp27> LIKE LINE OF lt_h.
    DATA temp28 LIKE sy-tabix.
    DATA lv_ms_max LIKE is_rt-ms_total.
    DATA lv_res_max LIKE is_rt-bytes_response.
    DATA lv_mod_max LIKE is_rt-bytes_model.
    temp8 = day.
    lv_day = temp8.
    temp9 = hour.
    lv_hour = temp9.
    temp10 = is_rt-event.
    lv_event = temp10.
    temp11 = is_rt-app.
    lv_app = temp11.

    " the increments - counts in INT4, sums in DEC 15, each saturated
    lv_cnt = weight.
    IF is_rt-check_start = abap_true.
      temp12 = weight.
    ELSE.
      CLEAR temp12.
    ENDIF.
    lv_start = temp12.
    IF is_rt-check_error = abap_true.
      temp13 = 1.
    ELSE.
      CLEAR temp13.
    ENDIF.
    lv_err = temp13.
    IF slow = abap_true.
      temp14 = weight.
    ELSE.
      CLEAR temp14.
    ENDIF.
    lv_slow = temp14.
    lv_ms_sum = sum_inc( val    = is_rt-ms_total
                               weight = weight ).
    lv_ms_load = sum_inc( val    = is_rt-ms_load
                                weight = weight ).
    lv_ms_main = sum_inc( val    = is_rt-ms_main
                                weight = weight ).
    lv_ms_render = sum_inc( val    = is_rt-ms_render
                                  weight = weight ).
    lv_ms_client = sum_inc( val    = is_rt-ms_client_prev
                                  weight = weight ).
    IF is_rt-ms_client_prev > 0.
      temp15 = weight.
    ELSE.
      CLEAR temp15.
    ENDIF.
    lv_cnt_client = temp15.
    lv_kb_req = sum_inc( val    = is_rt-bytes_request DIV 1024
                               weight = weight ).
    lv_kb_res = sum_inc( val    = is_rt-bytes_response DIV 1024
                               weight = weight ).
    DO 9 TIMES.
      APPEND 0 TO lt_h.
    ENDDO.
    temp17 = sy-tabix.
    READ TABLE lt_h INDEX /z2ui5/cl_cockpit_setup=>bucket_index( is_rt-ms_total ) ASSIGNING <temp16>.
    sy-tabix = temp17.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp16> = weight.
    temp4 = sy-tabix.
    READ TABLE lt_h INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h01 = <temp3>.
    temp6 = sy-tabix.
    READ TABLE lt_h INDEX 2 ASSIGNING <temp5>.
    sy-tabix = temp6.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h02 = <temp5>.
    temp16 = sy-tabix.
    READ TABLE lt_h INDEX 3 ASSIGNING <temp7>.
    sy-tabix = temp16.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h03 = <temp7>.
    temp18 = sy-tabix.
    READ TABLE lt_h INDEX 4 ASSIGNING <temp17>.
    sy-tabix = temp18.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h04 = <temp17>.
    temp20 = sy-tabix.
    READ TABLE lt_h INDEX 5 ASSIGNING <temp19>.
    sy-tabix = temp20.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h05 = <temp19>.
    temp22 = sy-tabix.
    READ TABLE lt_h INDEX 6 ASSIGNING <temp21>.
    sy-tabix = temp22.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h06 = <temp21>.
    temp24 = sy-tabix.
    READ TABLE lt_h INDEX 7 ASSIGNING <temp23>.
    sy-tabix = temp24.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h07 = <temp23>.
    temp26 = sy-tabix.
    READ TABLE lt_h INDEX 8 ASSIGNING <temp25>.
    sy-tabix = temp26.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h08 = <temp25>.
    temp28 = sy-tabix.
    READ TABLE lt_h INDEX 9 ASSIGNING <temp27>.
    sy-tabix = temp28.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_h09 = <temp27>.

    DO 2 TIMES.
      UPDATE /z2ui5/t_22
        SET cnt        = cnt + lv_cnt,
            cnt_start  = cnt_start + lv_start,
            cnt_err    = cnt_err + lv_err,
            cnt_slow   = cnt_slow + lv_slow,
            ms_sum     = ms_sum + lv_ms_sum,
            ms_load    = ms_load + lv_ms_load,
            ms_main    = ms_main + lv_ms_main,
            ms_render  = ms_render + lv_ms_render,
            ms_client  = ms_client + lv_ms_client,
            cnt_client = cnt_client + lv_cnt_client,
            kb_req     = kb_req + lv_kb_req,
            kb_res     = kb_res + lv_kb_res,
            h01        = h01 + lv_h01,
            h02        = h02 + lv_h02,
            h03        = h03 + lv_h03,
            h04        = h04 + lv_h04,
            h05        = h05 + lv_h05,
            h06        = h06 + lv_h06,
            h07        = h07 + lv_h07,
            h08        = h08 + lv_h08,
            h09        = h09 + lv_h09
        WHERE utc_day  = lv_day
          AND utc_hour = lv_hour
          AND app      = lv_app
          AND event    = lv_event.
      IF sy-dbcnt > 0.
        EXIT.
      ENDIF.

      CLEAR ls_agg.
      ls_agg-utc_day = lv_day.
      ls_agg-utc_hour = lv_hour.
      ls_agg-app = lv_app.
      ls_agg-event = lv_event.
      ls_agg-cnt = lv_cnt.
      ls_agg-cnt_start = lv_start.
      ls_agg-cnt_err = lv_err.
      ls_agg-cnt_slow = lv_slow.
      ls_agg-ms_sum = lv_ms_sum.
      ls_agg-ms_max = is_rt-ms_total.
      ls_agg-ms_load = lv_ms_load.
      ls_agg-ms_main = lv_ms_main.
      ls_agg-ms_render = lv_ms_render.
      ls_agg-ms_client = lv_ms_client.
      ls_agg-cnt_client = lv_cnt_client.
      ls_agg-kb_req = lv_kb_req.
      ls_agg-kb_res = lv_kb_res.
      ls_agg-bytes_res_max = is_rt-bytes_response.
      ls_agg-bytes_mod_max = is_rt-bytes_model.
      ls_agg-h01 = lv_h01.
      ls_agg-h02 = lv_h02.
      ls_agg-h03 = lv_h03.
      ls_agg-h04 = lv_h04.
      ls_agg-h05 = lv_h05.
      ls_agg-h06 = lv_h06.
      ls_agg-h07 = lv_h07.
      ls_agg-h08 = lv_h08.
      ls_agg-h09 = lv_h09.
      INSERT /z2ui5/t_22 FROM ls_agg.
      IF sy-subrc = 0.
        " the maxima are in the new row already
        RETURN.
      ENDIF.
      " lost the race for the first row of this hour - the next pass adds
      " this roundtrip to the row the other process created
    ENDDO.

    " the maxima: a conditional UPDATE each, atomic as well
    lv_ms_max = is_rt-ms_total.
    lv_res_max = is_rt-bytes_response.
    lv_mod_max = is_rt-bytes_model.
    IF lv_ms_max > 0.
      UPDATE /z2ui5/t_22 SET ms_max = lv_ms_max
        WHERE utc_day = lv_day AND utc_hour = lv_hour AND app = lv_app AND event = lv_event
          AND ms_max < lv_ms_max.
    ENDIF.
    IF lv_res_max > 0.
      UPDATE /z2ui5/t_22 SET bytes_res_max = lv_res_max
        WHERE utc_day = lv_day AND utc_hour = lv_hour AND app = lv_app AND event = lv_event
          AND bytes_res_max < lv_res_max.
    ENDIF.
    IF lv_mod_max > 0.
      UPDATE /z2ui5/t_22 SET bytes_mod_max = lv_mod_max
        WHERE utc_day = lv_day AND utc_hour = lv_hour AND app = lv_app AND event = lv_event
          AND bytes_mod_max < lv_mod_max.
    ENDIF.

  ENDMETHOD.

  METHOD write_user.

    DATA ls_act TYPE /z2ui5/t_20.
    DATA ls_usr TYPE /z2ui5/t_27.
    DATA temp18 TYPE /z2ui5/t_27-app.
    DATA lv_app LIKE temp18.
    DATA lv_now TYPE timestampl.
      DATA temp19 TYPE /z2ui5/t_27-utc_day.
      DATA lv_day LIKE temp19.
      DATA temp20 TYPE /z2ui5/t_27-user_key.
      DATA lv_key LIKE temp20.
      DATA lv_cnt LIKE weight.
      DATA temp21 TYPE i.
      DATA lv_err LIKE temp21.
      DATA lv_ms TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
      DATA temp22 TYPE /z2ui5/t_27-loc_id.
      DATA lv_loc LIKE temp22.
    temp18 = is_rt-app.
    lv_app = temp18.
    lv_now = /z2ui5/cl_cockpit_setup=>now( ).

    IF user_key IS NOT INITIAL.
      " lock-free like the hour rows: add to the row of the user, day and
      " app, create it when there is none, add once more when another work
      " process created it in between
      temp19 = day.
      lv_day = temp19.
      temp20 = user_key.
      lv_key = temp20.
      lv_cnt = weight.
      IF is_rt-check_error = abap_true.
        temp21 = 1.
      ELSE.
        CLEAR temp21.
      ENDIF.
      lv_err = temp21.
      lv_ms = sum_inc( val    = is_rt-ms_total
                             weight = weight ).
      temp22 = is_rt-location.
      lv_loc = temp22.
      DO 2 TIMES.
        UPDATE /z2ui5/t_27
          SET cnt       = cnt + lv_cnt,
              cnt_err   = cnt_err + lv_err,
              ms_sum    = ms_sum + lv_ms,
              last_seen = lv_now,
              loc_id    = lv_loc
          WHERE utc_day  = lv_day
            AND app      = lv_app
            AND user_key = lv_key.
        IF sy-dbcnt > 0.
          EXIT.
        ENDIF.
        CLEAR ls_usr.
        ls_usr-utc_day = lv_day.
        ls_usr-app = lv_app.
        ls_usr-user_key = lv_key.
        ls_usr-first_seen = lv_now.
        ls_usr-last_seen = lv_now.
        ls_usr-cnt = lv_cnt.
        ls_usr-cnt_err = lv_err.
        ls_usr-ms_sum = lv_ms.
        ls_usr-loc_id = lv_loc.
        INSERT /z2ui5/t_27 FROM ls_usr.
        IF sy-subrc = 0.
          EXIT.
        ENDIF.
      ENDDO.
    ENDIF.

    " an error the app caught counts in the figures, not as activity
    IF weight = 0.
      RETURN.
    ENDIF.
    ls_act-user_key  = user_key.
    ls_act-app       = lv_app.
    ls_act-last_seen = lv_now.
    ls_act-event     = is_rt-event.
    " column CNT stays empty: the row is replaced per roundtrip and the Live
    " tab counts rows (users), never roundtrips - the column is unused
    MODIFY /z2ui5/t_20 FROM ls_act.

  ENDMETHOD.

  METHOD write_loc.

    DATA ls_loc TYPE /z2ui5/t_38.
    DATA temp23 TYPE /z2ui5/t_38-utc_day.
    DATA lv_day LIKE temp23.
    DATA temp24 TYPE /z2ui5/t_38-app.
    DATA lv_app LIKE temp24.
    DATA temp25 TYPE /z2ui5/t_38-loc_id.
    DATA lv_loc LIKE temp25.
    DATA lv_cnt LIKE weight.
    DATA temp26 TYPE i.
    DATA lv_err LIKE temp26.
    DATA temp27 TYPE i.
    DATA lv_slow LIKE temp27.
    DATA lv_ms TYPE /z2ui5/cl_cockpit_rec=>ty_sum.
    IF is_rt-location IS INITIAL.
      RETURN.
    ENDIF.
    temp23 = day.
    lv_day = temp23.
    temp24 = is_rt-app.
    lv_app = temp24.
    temp25 = is_rt-location.
    lv_loc = temp25.
    lv_cnt = weight.
    IF is_rt-check_error = abap_true.
      temp26 = 1.
    ELSE.
      CLEAR temp26.
    ENDIF.
    lv_err = temp26.
    IF slow = abap_true.
      temp27 = weight.
    ELSE.
      CLEAR temp27.
    ENDIF.
    lv_slow = temp27.
    lv_ms = sum_inc( val    = is_rt-ms_total
                           weight = weight ).
    DO 2 TIMES.
      UPDATE /z2ui5/t_38
        SET cnt      = cnt + lv_cnt,
            cnt_err  = cnt_err + lv_err,
            cnt_slow = cnt_slow + lv_slow,
            ms_sum   = ms_sum + lv_ms
        WHERE utc_day = lv_day
          AND app     = lv_app
          AND loc_id  = lv_loc.
      IF sy-dbcnt > 0.
        EXIT.
      ENDIF.
      CLEAR ls_loc.
      ls_loc-utc_day = lv_day.
      ls_loc-app = lv_app.
      ls_loc-loc_id = lv_loc.
      ls_loc-cnt = lv_cnt.
      ls_loc-cnt_err = lv_err.
      ls_loc-cnt_slow = lv_slow.
      ls_loc-ms_sum = lv_ms.
      INSERT /z2ui5/t_38 FROM ls_loc.
      IF sy-subrc = 0.
        EXIT.
      ENDIF.
    ENDDO.

  ENDMETHOD.

  METHOD record_error.
        DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
        DATA ls_rt LIKE is_roundtrip.
        DATA lv_day TYPE string.
        DATA lv_user_key TYPE string.

    TRY.
        ls_set = /z2ui5/cl_cockpit_setup=>get( ).
        IF ls_set-mode = /z2ui5/cl_cockpit_setup=>cs_mode-off.
          RETURN.
        ENDIF.
        ls_rt = is_roundtrip.
        ls_rt-check_error = abap_true.
        ls_rt-app = to_upper( ls_rt-app ).
        IF ls_rt-timestampl IS INITIAL.
          ls_rt-timestampl = /z2ui5/cl_cockpit_setup=>now( ).
        ENDIF.
        lv_day = /z2ui5/cl_cockpit_setup=>day_of( ls_rt-timestampl ).
        " weight 0: the error counts, the roundtrip was counted by the monitor
        write_agg( is_rt  = ls_rt
                   day    = lv_day
                   hour   = /z2ui5/cl_cockpit_setup=>hour_of( ls_rt-timestampl )
                   weight = 0
                   slow   = abap_false ).
        lv_user_key = /z2ui5/cl_cockpit_setup=>user_key( uname = ls_rt-uname
                                                              day   = lv_day ).
        write_user( is_rt    = ls_rt
                    day      = lv_day
                    user_key = lv_user_key
                    weight   = 0 ).
        write_loc( is_rt  = ls_rt
                   day    = lv_day
                   weight = 0
                   slow   = abap_false ).
        write_log( is_rt    = ls_rt
                   day      = lv_day
                   user_key = lv_user_key
                   slow     = abap_false ).
      CATCH cx_root ##NO_HANDLER.
        " the error popup must show, whatever the log does
    ENDTRY.

  ENDMETHOD.

  METHOD write_log.

    DATA ls_log TYPE /z2ui5/t_25.

    ls_log-id             = cl_system_uuid=>create_uuid_c32_static( ).
    ls_log-timestampl     = is_rt-timestampl.
    ls_log-utc_day        = day.
    ls_log-app            = is_rt-app.
    ls_log-event          = is_rt-event.
    ls_log-user_key       = user_key.
    IF /z2ui5/cl_cockpit_setup=>check_privacy( ) = abap_false.
      ls_log-uname = is_rt-uname.
    ENDIF.
    ls_log-draft_id       = is_rt-draft_id.
    ls_log-draft_id_prev  = is_rt-draft_id_prev.
    ls_log-check_start    = is_rt-check_start.
    ls_log-check_sticky   = is_rt-check_sticky.
    ls_log-check_error    = is_rt-check_error.
    ls_log-check_slow     = slow.
    ls_log-ms_total       = is_rt-ms_total.
    ls_log-ms_load        = is_rt-ms_load.
    ls_log-ms_main        = is_rt-ms_main.
    ls_log-ms_render      = is_rt-ms_render.
    ls_log-ms_client_prev = is_rt-ms_client_prev.
    ls_log-bytes_request  = is_rt-bytes_request.
    ls_log-bytes_response = is_rt-bytes_response.
    ls_log-bytes_model    = is_rt-bytes_model.
    ls_log-error_class    = is_rt-error_class.
    ls_log-error_head     = first_line( is_rt-error_text ).
    ls_log-error_text     = is_rt-error_text.
    ls_log-loc_id         = is_rt-location.

    INSERT /z2ui5/t_25 FROM ls_log.

  ENDMETHOD.

  METHOD sum_inc.

    DATA lv_sum TYPE p LENGTH 16 DECIMALS 0.
    IF val <= 0 OR weight <= 0.
      RETURN.
    ENDIF.
    lv_sum = val.
    lv_sum = lv_sum * weight.
    IF lv_sum > c_dec_max.
      result = c_dec_max.
    ELSE.
      result = lv_sum.
    ENDIF.

  ENDMETHOD.

  METHOD first_line.
    DATA lv_off TYPE i.

    result = val.
    FIND FIRST OCCURRENCE OF cl_abap_char_utilities=>newline IN result MATCH OFFSET lv_off.
    IF sy-subrc = 0.
      result = result(lv_off).
    ENDIF.
    IF strlen( result ) > 200.
      result = result(200).
    ENDIF.

  ENDMETHOD.

ENDCLASS.
