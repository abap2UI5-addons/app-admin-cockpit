"! <p class="shorttext synchronized">admin cockpit - location and cleanup</p>
"!
"! What the roundtrip monitor does per roundtrip besides counting it, both
"! switched by the settings and off by default:
"!
"! - the location of a session (a warehouse, a site): the attribute the
"!   Settings tab names (loc_attr, for example MV_LGNUM) is read from the
"!   app's draft once, on the first roundtrip of an app in a session, and
"!   handed on from step to step in Z2UI5_T_37 (draft id to app and
"!   location, one keyed read and one INSERT per roundtrip). A customer
"!   class implementing z2ui5_if_cockpit_location may map and name it.
"! - the cleanup of the draft table (clean_mode): APP_SWITCH deletes the
"!   steps behind the current one when the user changed the app, APPS when
"!   the user entered one of clean_apps (a menu). Never deleted: the current
"!   draft, the one it continued (the retry of a lost response needs it)
"!   and the drafts of the app stack (Back, popups). Only drafts of the
"!   user of the roundtrip, found along the id_prev chain by key - no scan
"!   of the draft table. FRAMEWORK and NEVER leave it to abap2UI5
"!   (draft_keep_per_chain, see z2ui5_cl_cockpit_exit).
"!
"! Called by z2ui5_cl_cockpit_rec=>record( ) for a roundtrip that is not
"! sticky, in its LUW and before its COMMIT WORK - never for a sticky one,
"! whose LUW belongs to the app.
CLASS /z2ui5/cl_cockpit_track DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      "! One draft of the draft table as the cleanup sees it - the ids only.
      BEGIN OF ty_s_link,
        id                TYPE string,
        id_prev           TYPE string,
        id_prev_app       TYPE string,
        id_prev_app_stack TYPE string,
        uname             TYPE string,
      END OF ty_s_link.
    TYPES ty_t_link TYPE STANDARD TABLE OF ty_s_link WITH DEFAULT KEY.
    TYPES ty_t_id TYPE STANDARD TABLE OF string WITH DEFAULT KEY.

    TYPES:
      "! What one roundtrip did, as tracked.
      BEGIN OF ty_s_result,
        location TYPE string,
        app_prev TYPE string,
        deleted  TYPE i,
      END OF ty_s_result.

    " how far the cleanup walks back along a chain - abap2UI5 prunes the
    " chains itself, a longer one is a chain nobody pruned
    CONSTANTS c_max_walk TYPE i VALUE 500.
    " drafts deleted by one roundtrip at most - one range, one statement
    CONSTANTS c_max_delete TYPE i VALUE 100.

    "! Track one roundtrip that is not sticky. No commit, never raises.
    "! @parameter app           | the app class that answered
    "! @parameter draft_id      | the draft the roundtrip saved, empty on failure
    "! @parameter draft_id_prev | the draft it started from
    "! @parameter uname         | the user
    "! @parameter check_error   | the roundtrip failed - nothing is deleted
    CLASS-METHODS on_roundtrip
      IMPORTING
        app           TYPE clike
        draft_id      TYPE clike
        draft_id_prev TYPE clike OPTIONAL
        uname         TYPE clike
        check_error   TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_s_result.

    "! The value of an attribute in a serialized draft (asXML) - the first
    "! element of that name, unescaped, condensed, upper case, at most 30
    "! characters. Empty when it is not there.
    CLASS-METHODS value_of
      IMPORTING
        xml           TYPE string
        attr          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! Whether a roundtrip cleans up behind it, by the settings.
    "! @parameter app_prev   | the app of the draft it started from
    "! @parameter check_prev | the draft it started from is known
    CLASS-METHODS check_clean
      IMPORTING
        mode          TYPE clike
        it_apps       TYPE /z2ui5/cl_cockpit_setup=>ty_t_names OPTIONAL
        app           TYPE clike
        app_prev      TYPE clike OPTIONAL
        check_prev    TYPE abap_bool
      RETURNING
        VALUE(result) TYPE abap_bool.

    "! The drafts a cleanup deletes: the id_prev chain behind draft_id_prev,
    "! of the user only, without the drafts of the app stack and the apps
    "! they came from. it_link holds the rows read along the way.
    CLASS-METHODS prune_plan
      IMPORTING
        it_link       TYPE ty_t_link
        draft_id      TYPE clike
        draft_id_prev TYPE clike
        uname         TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_id.

    "! The location recorded for a draft - from Z2UI5_T_37, else read from
    "! the draft itself. Empty when none is set up or found.
    CLASS-METHODS get_location
      IMPORTING
        draft_id      TYPE clike
        app           TYPE clike OPTIONAL
      RETURNING
        VALUE(result) TYPE string.

    "! A location with its name, when a z2ui5_if_cockpit_location class
    "! knows one: "0001 - Hamburg".
    CLASS-METHODS location_text
      IMPORTING
        location      TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    "! The customer class implementing z2ui5_if_cockpit_location, if any.
    CLASS-METHODS get_location_class
      RETURNING
        VALUE(result) TYPE string.

    "! Delete the tracked drafts older than a day. No commit.
    CLASS-METHODS purge
      RETURNING
        VALUE(result) TYPE i.

  PROTECTED SECTION.

  PRIVATE SECTION.

    CONSTANTS c_location_intf TYPE string VALUE `IF_COCKPIT_LOCATION`.

    CLASS-DATA gv_location_class TYPE string.
    CLASS-DATA gv_location_known TYPE abap_bool.
    CLASS-DATA go_location TYPE REF TO /z2ui5/if_cockpit_location.

    CLASS-METHODS read_link
      IMPORTING
        id            TYPE clike
      RETURNING
        VALUE(result) TYPE ty_s_link.

    "! The rows the cleanup needs: the current draft, its app stack and the
    "! id_prev chain behind draft_id_prev - by key, one at a time.
    CLASS-METHODS read_links
      IMPORTING
        draft_id      TYPE clike
        draft_id_prev TYPE clike
        uname         TYPE clike
      RETURNING
        VALUE(result) TYPE ty_t_link.

    CLASS-METHODS read_location
      IMPORTING
        draft_id      TYPE clike
        app           TYPE clike
        attr          TYPE clike
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS delete_drafts
      IMPORTING
        it_id         TYPE ty_t_id
        uname         TYPE clike
      RETURNING
        VALUE(result) TYPE i.

    CLASS-METHODS get_location_impl
      RETURNING
        VALUE(result) TYPE REF TO /z2ui5/if_cockpit_location.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_track IMPLEMENTATION.

  METHOD on_roundtrip.

    DATA ls_prev TYPE /z2ui5/t_37.
    DATA ls_row TYPE /z2ui5/t_37.
    DATA lv_prev_found TYPE abap_bool.
        DATA ls_set TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings.
        DATA lv_switch TYPE abap_bool.
        DATA temp1 TYPE xsdboolean.
        DATA lv_app TYPE string.
        DATA temp15 TYPE /z2ui5/t_37-draft_id.
        DATA lv_prev_id LIKE temp15.
          DATA temp2 TYPE xsdboolean.
        DATA lt_link TYPE /z2ui5/cl_cockpit_track=>ty_t_link.

    TRY.
        ls_set = /z2ui5/cl_cockpit_setup=>get( ).
        temp1 = boolc( ls_set-clean_mode = /z2ui5/cl_cockpit_setup=>cs_clean-app_switch
OR ls_set-clean_mode = /z2ui5/cl_cockpit_setup=>cs_clean-apps ).
        lv_switch = temp1.
        IF ls_set-loc_attr IS INITIAL AND lv_switch = abap_false.
          RETURN.
        ENDIF.
        lv_app = to_upper( app ).

        " host variables named like no column (the 7.02 downport drops the @)
        temp15 = draft_id_prev.
        lv_prev_id = temp15.
        IF lv_prev_id IS NOT INITIAL.
          SELECT SINGLE * FROM /z2ui5/t_37 INTO ls_prev
            WHERE draft_id = lv_prev_id.
          temp2 = boolc( sy-subrc = 0 ).
          lv_prev_found = temp2.
        ENDIF.
        result-app_prev = ls_prev-app.

        " the location: handed on within an app, read anew when the app changes
        IF ls_set-loc_attr IS NOT INITIAL.
          IF lv_prev_found = abap_true AND ls_prev-app = lv_app.
            result-location = ls_prev-loc_id.
          ELSEIF draft_id IS NOT INITIAL.
            result-location = read_location( draft_id = draft_id
                                             app      = lv_app
                                             attr     = ls_set-loc_attr ).
          ENDIF.
          IF result-location IS INITIAL.
            result-location = ls_prev-loc_id.
          ENDIF.
        ENDIF.

        " a failed roundtrip saved no draft - nothing to hand on, nothing to clean
        IF draft_id IS INITIAL OR check_error = abap_true.
          RETURN.
        ENDIF.
        ls_row-draft_id   = draft_id.
        ls_row-app        = lv_app.
        ls_row-loc_id     = result-location.
        ls_row-timestampl = /z2ui5/cl_cockpit_setup=>now( ).
        " a duplicate key is a retry of the same roundtrip - nothing to add
        INSERT /z2ui5/t_37 FROM ls_row ##SUBRC_OK.

        IF check_clean( mode       = ls_set-clean_mode
                        it_apps    = /z2ui5/cl_cockpit_setup=>split_list( ls_set-clean_apps )
                        app        = lv_app
                        app_prev   = ls_prev-app
                        check_prev = lv_prev_found ) = abap_false.
          RETURN.
        ENDIF.
        lt_link = read_links( draft_id      = draft_id
                                    draft_id_prev = draft_id_prev
                                    uname         = uname ).
        result-deleted = delete_drafts( it_id = prune_plan( it_link       = lt_link
                                                            draft_id      = draft_id
                                                            draft_id_prev = draft_id_prev
                                                            uname         = uname )
                                        uname = uname ).
      CATCH cx_root ##NO_HANDLER.
        " never break a roundtrip - a draft that stays expires by age
    ENDTRY.

  ENDMETHOD.

  METHOD check_clean.
        DATA temp3 TYPE xsdboolean.
        DATA temp16 TYPE string.
        DATA temp1 LIKE sy-subrc.
        DATA temp4 TYPE xsdboolean.

    CASE mode.
      WHEN /z2ui5/cl_cockpit_setup=>cs_clean-app_switch.
        temp3 = boolc( check_prev = abap_true AND app_prev <> app ).
        result = temp3.
      WHEN /z2ui5/cl_cockpit_setup=>cs_clean-apps.
        temp16 = to_upper( app ).
        READ TABLE it_apps WITH KEY table_line = temp16 TRANSPORTING NO FIELDS.
        temp1 = sy-subrc.
        IF NOT temp1 = 0.
          RETURN.
        ENDIF.
        " on entering it - not on every roundtrip inside it
        temp4 = boolc( check_prev = abap_false OR app_prev <> app ).
        result = temp4.
    ENDCASE.

  ENDMETHOD.

  METHOD prune_plan.

    TYPES temp5 TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
DATA lt_keep TYPE temp5.
    TYPES temp6 TYPE HASHED TABLE OF ty_s_link WITH UNIQUE KEY id.
DATA lt_by_id TYPE temp6.
    DATA lv_id TYPE string.

    DATA ls_link LIKE LINE OF it_link.
    DATA temp17 LIKE LINE OF lt_keep.
    DATA temp18 LIKE LINE OF lt_keep.
      DATA temp19 LIKE sy-subrc.
      DATA temp20 LIKE sy-subrc.
    DATA temp21 TYPE string.
      DATA temp22 LIKE sy-subrc.
      DATA temp23 LIKE sy-subrc.
      DATA temp2 LIKE sy-subrc.
      DATA temp3 LIKE sy-subrc.
      DATA temp1 LIKE sy-subrc.
      DATA temp4 LIKE sy-subrc.
    LOOP AT it_link INTO ls_link.
      INSERT ls_link INTO TABLE lt_by_id.
    ENDLOOP.

    temp17 = draft_id.
    INSERT temp17 INTO TABLE lt_keep.
    temp18 = draft_id_prev.
    INSERT temp18 INTO TABLE lt_keep.

    " the app stack of the current draft, and the app each stack draft
    " came from - Back and the popups return there
    lv_id = draft_id.
    DO c_max_walk TIMES.
      READ TABLE lt_by_id INTO ls_link WITH TABLE KEY id = lv_id.
      IF sy-subrc <> 0.
        EXIT.
      ENDIF.
      INSERT ls_link-id_prev_app INTO TABLE lt_keep.
      IF NOT ( ls_link-id_prev_app_stack IS INITIAL ).
        temp20 = sy-subrc.
        READ TABLE lt_keep WITH KEY table_line = ls_link-id_prev_app_stack TRANSPORTING NO FIELDS.
        temp19 = sy-subrc.
        sy-subrc = temp20.
      ENDIF.
      IF ls_link-id_prev_app_stack IS INITIAL OR temp19 = 0.
        EXIT.
      ENDIF.
      INSERT ls_link-id_prev_app_stack INTO TABLE lt_keep.
      lv_id = ls_link-id_prev_app_stack.
    ENDDO.

    " the chain behind the draft the roundtrip continued
    temp21 = draft_id_prev.
    READ TABLE lt_by_id INTO ls_link WITH TABLE KEY id = temp21.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.
    lv_id = ls_link-id_prev.
    DO c_max_walk TIMES.
      IF lv_id IS INITIAL.
        EXIT.
      ENDIF.
      READ TABLE lt_by_id INTO ls_link WITH TABLE KEY id = lv_id.
      IF sy-subrc <> 0 OR to_upper( ls_link-uname ) <> to_upper( uname ).
        EXIT.
      ENDIF.
      temp23 = sy-subrc.
      READ TABLE lt_keep WITH KEY table_line = lv_id TRANSPORTING NO FIELDS.
      temp22 = sy-subrc.
      sy-subrc = temp23.
      IF NOT temp22 = 0.
        temp3 = sy-subrc.
        READ TABLE result WITH KEY table_line = lv_id TRANSPORTING NO FIELDS.
        temp2 = sy-subrc.
        sy-subrc = temp3.
      ENDIF.
      temp4 = sy-subrc.
      READ TABLE result WITH KEY table_line = lv_id TRANSPORTING NO FIELDS.
      temp1 = sy-subrc.
      sy-subrc = temp4.
      IF NOT temp22 = 0 AND NOT temp2 = 0.
        APPEND lv_id TO result.
      ELSEIF temp1 = 0.
        " a cycle no framework writes - end it where it closes
        EXIT.
      ENDIF.
      lv_id = ls_link-id_prev.
    ENDDO.

  ENDMETHOD.

  METHOD read_links.

    TYPES temp7 TYPE HASHED TABLE OF string WITH UNIQUE KEY table_line.
DATA lt_seen TYPE temp7.
    DATA lv_id TYPE string.
      DATA temp26 LIKE sy-subrc.
      DATA ls_link TYPE /z2ui5/cl_cockpit_track=>ty_s_link.
      DATA temp27 LIKE sy-subrc.

    " the current draft and its app stack
    lv_id = draft_id.
    DO c_max_walk TIMES.
      IF NOT ( lv_id IS INITIAL ).
        READ TABLE lt_seen WITH KEY table_line = lv_id TRANSPORTING NO FIELDS.
        temp26 = sy-subrc.
      ENDIF.
      IF lv_id IS INITIAL OR temp26 = 0.
        EXIT.
      ENDIF.
      INSERT lv_id INTO TABLE lt_seen.
      ls_link = read_link( lv_id ).
      IF ls_link-id IS INITIAL.
        EXIT.
      ENDIF.
      APPEND ls_link TO result.
      lv_id = ls_link-id_prev_app_stack.
    ENDDO.

    " the chain behind the draft the roundtrip continued
    lv_id = draft_id_prev.
    DO c_max_walk TIMES.
      IF NOT ( lv_id IS INITIAL ).
        READ TABLE lt_seen WITH KEY table_line = lv_id TRANSPORTING NO FIELDS.
        temp27 = sy-subrc.
      ENDIF.
      IF lv_id IS INITIAL OR temp27 = 0.
        EXIT.
      ENDIF.
      INSERT lv_id INTO TABLE lt_seen.
      ls_link = read_link( lv_id ).
      IF ls_link-id IS INITIAL OR to_upper( ls_link-uname ) <> to_upper( uname ).
        EXIT.
      ENDIF.
      APPEND ls_link TO result.
      lv_id = ls_link-id_prev.
    ENDDO.

  ENDMETHOD.

  METHOD read_link.

    DATA lv_tab TYPE string.
    DATA:
      BEGIN OF ls_row,
        id                TYPE c LENGTH 32,
        id_prev           TYPE c LENGTH 32,
        id_prev_app       TYPE c LENGTH 32,
        id_prev_app_stack TYPE c LENGTH 32,
        uname             TYPE c LENGTH 32,
      END OF ls_row.
    " named like no column - the 7.02 downport drops the @
    DATA lv_key TYPE c LENGTH 32.

    lv_key = id.
    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( /z2ui5/cl_cockpit_draft=>c_table ).
    TRY.
        SELECT SINGLE id id_prev id_prev_app id_prev_app_stack uname FROM (lv_tab) INTO CORRESPONDING FIELDS OF ls_row
          WHERE id = lv_key.
        IF sy-subrc <> 0.
          RETURN.
        ENDIF.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    CLEAR result.
    result-id = ls_row-id.
    result-id_prev = ls_row-id_prev.
    result-id_prev_app = ls_row-id_prev_app.
    result-id_prev_app_stack = ls_row-id_prev_app_stack.
    result-uname = ls_row-uname.

  ENDMETHOD.

  METHOD delete_drafts.

    TYPES temp8 TYPE RANGE OF /z2ui5/t_37-draft_id.
DATA lt_range TYPE temp8.
    DATA lv_tab TYPE string.
    " named like no column - the 7.02 downport drops the @
    DATA lv_owner TYPE c LENGTH 32.
    DATA lv_id LIKE LINE OF it_id.
      DATA temp28 LIKE LINE OF lt_range.

    IF it_id IS INITIAL.
      RETURN.
    ENDIF.
    lv_owner = to_upper( uname ).
    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( /z2ui5/cl_cockpit_draft=>c_table ).
    " one statement for all of them - the first roundtrip after the switch
    " may find a long chain; what is left over goes with the next roundtrip,
    " and with the expiry at the latest
    LOOP AT it_id INTO lv_id TO c_max_delete.
      CLEAR temp28.
      temp28-sign = `I`.
      temp28-option = `EQ`.
      temp28-low = lv_id.
      APPEND temp28 TO lt_range.
    ENDLOOP.
    " the owner too - a cleanup never touches another user's draft
    DELETE FROM (lv_tab)
      WHERE id    IN lt_range
        AND uname =  lv_owner.
    result = sy-dbcnt.
    DELETE FROM /z2ui5/t_37 WHERE draft_id IN lt_range.

  ENDMETHOD.

  METHOD read_location.

    DATA lv_tab TYPE string.
    DATA lv_data TYPE string.
    " named like no column - the 7.02 downport drops the @
    DATA lv_key TYPE c LENGTH 32.
    DATA lv_val TYPE string.
    DATA lo_loc TYPE REF TO /z2ui5/if_cockpit_location.
        DATA temp29 TYPE string.

    lv_key = draft_id.
    lv_tab = /z2ui5/cl_cockpit_inst=>obj_name( /z2ui5/cl_cockpit_draft=>c_table ).
    TRY.
        SELECT SINGLE data FROM (lv_tab) INTO lv_data
          WHERE id = lv_key.
      CATCH cx_root.
        RETURN.
    ENDTRY.
    lv_val = value_of( xml  = lv_data
                             attr = attr ).
    IF lv_val IS INITIAL.
      RETURN.
    ENDIF.
    result = lv_val.

    lo_loc = get_location_impl( ).
    IF lo_loc IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        temp29 = app.
        result = to_upper( lo_loc->get_location( val = lv_val
                                                 app = temp29 ) ).
      CATCH cx_root.
        " a customer class that raises is ignored - the value as it is
        result = lv_val.
    ENDTRY.
    IF strlen( result ) > 30.
      result = result(30).
    ENDIF.

  ENDMETHOD.

  METHOD value_of.
    DATA lv_attr TYPE string.
    DATA lv_open TYPE string.
    DATA lv_pos TYPE i.
    DATA lv_end TYPE i.

    IF xml IS INITIAL OR attr IS INITIAL.
      RETURN.
    ENDIF.
    lv_attr = to_upper( condense( attr ) ).
    lv_open = |<{ lv_attr }>|.
    lv_pos = find( val = xml
                         sub = lv_open ).
    IF lv_pos < 0.
      RETURN.
    ENDIF.
    lv_pos = lv_pos + strlen( lv_open ).
    lv_end = find( val = xml
                         sub = `<`
                         off = lv_pos ).
    IF lv_end < 0.
      RETURN.
    ENDIF.
    result = substring( val = xml
                        off = lv_pos
                        len = lv_end - lv_pos ).
    result = replace( val  = result
                      sub  = `&lt;`
                      with = `<`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `&gt;`
                      with = `>`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `&quot;`
                      with = `"`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `&apos;`
                      with = `'`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `&amp;`
                      with = `&`
                      occ  = 0 ).
    result = to_upper( condense( result ) ).
    IF strlen( result ) > 30.
      result = result(30).
    ENDIF.

  ENDMETHOD.

  METHOD get_location.

    DATA ls_row TYPE /z2ui5/t_37.
    DATA temp30 TYPE /z2ui5/t_37-draft_id.
    DATA lv_key LIKE temp30.
    DATA lv_attr TYPE /z2ui5/cl_cockpit_setup=>ty_s_settings-loc_attr.
    temp30 = draft_id.
    lv_key = temp30.
    IF lv_key IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        SELECT SINGLE * FROM /z2ui5/t_37 INTO ls_row
          WHERE draft_id = lv_key.
        IF sy-subrc = 0.
          result = ls_row-loc_id.
          RETURN.
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.
    lv_attr = /z2ui5/cl_cockpit_setup=>get( )-loc_attr.
    IF lv_attr IS INITIAL.
      RETURN.
    ENDIF.
    result = read_location( draft_id = draft_id
                            app      = app
                            attr     = lv_attr ).

  ENDMETHOD.

  METHOD location_text.
    DATA lo_loc TYPE REF TO /z2ui5/if_cockpit_location.
        DATA temp31 TYPE string.
        DATA lv_text TYPE string.

    result = location.
    IF location IS INITIAL.
      RETURN.
    ENDIF.
    lo_loc = get_location_impl( ).
    IF lo_loc IS NOT BOUND.
      RETURN.
    ENDIF.
    TRY.
        temp31 = location.
        lv_text = lo_loc->get_text( temp31 ).
        IF lv_text IS NOT INITIAL.
          result = |{ location } - { lv_text }|.
        ENDIF.
      CATCH cx_root ##NO_HANDLER.
        " a customer class that raises is ignored - the key as it is
    ENDTRY.

  ENDMETHOD.

  METHOD get_location_class.
        DATA lt_classes TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
        DATA temp32 TYPE string.
        DATA temp33 TYPE string.

    IF gv_location_known = abap_true.
      result = gv_location_class.
      RETURN.
    ENDIF.
    TRY.
        lt_classes = /z2ui5/cl_cockpit_inst=>get_implementers( /z2ui5/cl_cockpit_inst=>obj_name( c_location_intf ) ).
        CLEAR temp32.
        READ TABLE lt_classes INTO temp33 INDEX 1.
        IF sy-subrc = 0.
          temp32 = temp33.
        ENDIF.
        gv_location_class = temp32.
      CATCH cx_root.
        CLEAR gv_location_class.
    ENDTRY.
    gv_location_known = abap_true.
    result = gv_location_class.

  ENDMETHOD.

  METHOD get_location_impl.
    DATA lv_class TYPE string.

    IF go_location IS BOUND.
      result = go_location.
      RETURN.
    ENDIF.
    lv_class = get_location_class( ).
    IF lv_class IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        CREATE OBJECT go_location TYPE (lv_class).
        result = go_location.
      CATCH cx_root.
        CLEAR go_location.
    ENDTRY.

  ENDMETHOD.

  METHOD purge.

    DATA lv_ts TYPE timestampl.
    lv_ts = /z2ui5/cl_cockpit_setup=>now_minus_seconds( 86400 ).
    TRY.
        DELETE FROM /z2ui5/t_37 WHERE timestampl < lv_ts.
        result = sy-dbcnt.
      CATCH cx_root ##NO_HANDLER.
    ENDTRY.

  ENDMETHOD.

ENDCLASS.
