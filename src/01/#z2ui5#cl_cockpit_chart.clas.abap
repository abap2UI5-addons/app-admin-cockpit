"! <p class="shorttext synchronized">admin cockpit - charts as SVG</p>
"!
"! The cockpit's charts, drawn as plain SVG and shown in a core:HTML - no
"! chart library, so they render the same with OpenUI5 and SAPUI5 and on
"! every release the cockpit supports. Each mark carries its value as a
"! title, so hovering it shows the figure; the tables next to the charts
"! hold the same numbers. One hue for the figures, the status red only for
"! errors, the text in the theme's text color (currentColor).
CLASS /z2ui5/cl_cockpit_chart DEFINITION PUBLIC FINAL CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_s_bar,
        label TYPE string,
        value TYPE i,
        " shown after the value, e.g. "3 errors"
        note  TYPE string,
      END OF ty_s_bar.
    TYPES ty_t_bar TYPE STANDARD TABLE OF ty_s_bar WITH EMPTY KEY.

    TYPES:
      BEGIN OF ty_s_edge,
        source TYPE string,
        target TYPE string,
        count  TYPE i,
      END OF ty_s_edge.
    TYPES ty_t_edge TYPE STANDARD TABLE OF ty_s_edge WITH EMPTY KEY.

    CONSTANTS:
      BEGIN OF cs_color,
        series   TYPE string VALUE `#257de0`,
        critical TYPE string VALUE `#dc3c3d`,
        grid     TYPE string VALUE `#8c8c8c`,
      END OF cs_color.

    " bars and nodes drawn at most - the rest is in the table
    CONSTANTS c_max_bars TYPE i VALUE 25.
    CONSTANTS c_max_edges TYPE i VALUE 30.

    "! Horizontal bars, largest first as given - for categories.
    CLASS-METHODS bars
      IMPORTING
        it_bar        TYPE ty_t_bar
        color         TYPE clike DEFAULT cs_color-series
      RETURNING
        VALUE(result) TYPE string.

    "! Vertical columns in the order given - for days.
    CLASS-METHODS columns
      IMPORTING
        it_bar        TYPE ty_t_bar
        color         TYPE clike DEFAULT cs_color-series
      RETURNING
        VALUE(result) TYPE string.

    "! The navigation between apps as a graph: a box per app, an arrow per
    "! way with how often it was taken, laid out in columns by the steps
    "! from "(start)". The busiest c_max_edges ways.
    CLASS-METHODS flow_graph
      IMPORTING
        it_edge       TYPE ty_t_edge
      RETURNING
        VALUE(result) TYPE string.

    "! The column of each node: steps from "(start)" along the edges, the
    "! ends of a session after all others.
    CLASS-METHODS levels_of
      IMPORTING
        it_edge       TYPE ty_t_edge
      RETURNING
        VALUE(result) TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.

    "! Text for XML - &amp; &lt; &gt; &quot;
    CLASS-METHODS esc
      IMPORTING
        val           TYPE clike
      RETURNING
        VALUE(result) TYPE string.

  PROTECTED SECTION.

  PRIVATE SECTION.

    TYPES:
      BEGIN OF ty_s_node,
        name  TYPE string,
        level TYPE i,
        row   TYPE i,
        x     TYPE i,
        y     TYPE i,
      END OF ty_s_node.
    TYPES ty_t_node TYPE SORTED TABLE OF ty_s_node WITH UNIQUE KEY name.

    CONSTANTS c_node_w TYPE i VALUE 170.
    CONSTANTS c_node_h TYPE i VALUE 30.
    CONSTANTS c_col_w TYPE i VALUE 250.
    CONSTANTS c_row_h TYPE i VALUE 56.

    CLASS-METHODS layout
      IMPORTING
        it_edge       TYPE ty_t_edge
      RETURNING
        VALUE(result) TYPE ty_t_node.

    CLASS-METHODS edge_svg
      IMPORTING
        is_edge       TYPE ty_s_edge
        is_from       TYPE ty_s_node
        is_to         TYPE ty_s_node
        max           TYPE i
        lane          TYPE i
        bottom        TYPE i
      RETURNING
        VALUE(result) TYPE string.

    CLASS-METHODS svg_open
      IMPORTING
        width         TYPE i
        height        TYPE i
      RETURNING
        VALUE(result) TYPE string.

    "! A text cut to len characters, the last three of them "...".
    CLASS-METHODS cut
      IMPORTING
        val           TYPE clike
        len           TYPE i
      RETURNING
        VALUE(result) TYPE string.

ENDCLASS.


CLASS /z2ui5/cl_cockpit_chart IMPLEMENTATION.

  METHOD esc.

    result = val.
    result = replace( val  = result
                      sub  = `&`
                      with = `&amp;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `<`
                      with = `&lt;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `>`
                      with = `&gt;`
                      occ  = 0 ).
    result = replace( val  = result
                      sub  = `"`
                      with = `&quot;`
                      occ  = 0 ).

  ENDMETHOD.

  METHOD cut.

    result = val.
    IF strlen( result ) > len AND len > 3.
      result = |{ substring( val = result
                             len = len - 3 ) }...|.
    ENDIF.

  ENDMETHOD.

  METHOD svg_open.

    result = |<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 { width } { height }" | &&
             |width="100%" style="max-width:{ width }px;font-family:inherit;font-size:12px" role="img">|.

  ENDMETHOD.

  METHOD bars.

    CONSTANTS lc_label_w TYPE i VALUE 180.
    CONSTANTS lc_bar_w TYPE i VALUE 360.
    CONSTANTS lc_row TYPE i VALUE 24.
    DATA lv_max TYPE i.
    DATA lv_row TYPE i.

    LOOP AT it_bar INTO DATA(ls_bar) TO c_max_bars.
      lv_max = nmax( val1 = lv_max
                     val2 = ls_bar-value ).
    ENDLOOP.
    IF lv_max <= 0.
      RETURN.
    ENDIF.
    DATA(lv_rows) = nmin( val1 = lines( it_bar )
                          val2 = c_max_bars ).
    result = svg_open( width  = lc_label_w + lc_bar_w + 160
                       height = lv_rows * lc_row + 8 ).
    LOOP AT it_bar INTO ls_bar TO c_max_bars.
      DATA(lv_y) = lv_row * lc_row + 4.
      DATA(lv_w) = nmax( val1 = 2
                         val2 = ls_bar-value * lc_bar_w DIV lv_max ).
      result = |{ result }<g><title>{ esc( ls_bar-label ) }: { ls_bar-value }| &&
               |{ COND #( WHEN ls_bar-note IS NOT INITIAL THEN |, { esc( ls_bar-note ) }| ) }</title>| &&
               |<text x="{ lc_label_w - 8 }" y="{ lv_y + 13 }" text-anchor="end" fill="currentColor">| &&
               |{ esc( cut( val = ls_bar-label
                            len = 26 ) ) }</text>| &&
               |<rect x="{ lc_label_w }" y="{ lv_y + 2 }" width="{ lv_w }" height="14" rx="3" fill="{ color }"/>| &&
               |<text x="{ lc_label_w + lv_w + 6 }" y="{ lv_y + 13 }" fill="currentColor">{ ls_bar-value }| &&
               |{ COND #( WHEN ls_bar-note IS NOT INITIAL THEN | ({ esc( ls_bar-note ) })| ) }</text></g>|.
      lv_row = lv_row + 1.
    ENDLOOP.
    result = |{ result }</svg>|.

  ENDMETHOD.

  METHOD columns.

    CONSTANTS lc_w TYPE i VALUE 640.
    CONSTANTS lc_h TYPE i VALUE 160.
    CONSTANTS lc_left TYPE i VALUE 40.
    DATA lv_max TYPE i.

    LOOP AT it_bar INTO DATA(ls_bar).
      lv_max = nmax( val1 = lv_max
                     val2 = ls_bar-value ).
    ENDLOOP.
    DATA(lv_n) = lines( it_bar ).
    IF lv_n = 0.
      RETURN.
    ENDIF.
    DATA(lv_step) = ( lc_w - lc_left ) DIV lv_n.
    " thin marks - a few days do not make fat bars
    DATA(lv_bw) = nmin( val1 = 28
                        val2 = nmax( val1 = 2
                                     val2 = lv_step - 2 ) ).
    " every k-th day labelled, at most about 8 labels
    DATA(lv_every) = nmax( val1 = 1
                           val2 = ( lv_n + 7 ) DIV 8 ).
    result = |{ svg_open( width  = lc_w
                          height = lc_h + 24 ) }| &&
             |<line x1="{ lc_left }" y1="{ lc_h }" x2="{ lc_w }" y2="{ lc_h }" stroke="{ cs_color-grid }" stroke-width="1"/>| &&
             |<text x="{ lc_left - 6 }" y="12" text-anchor="end" fill="currentColor">{ lv_max }</text>| &&
             |<line x1="{ lc_left }" y1="8" x2="{ lc_w }" y2="8" stroke="{ cs_color-grid }" stroke-width="0.5" | &&
             |stroke-dasharray="2 3"/>|.
    LOOP AT it_bar INTO ls_bar.
      DATA(lv_i) = sy-tabix - 1.
      DATA(lv_x) = lc_left + lv_i * lv_step + ( lv_step - lv_bw ) DIV 2.
      DATA(lv_bh) = COND i( WHEN lv_max > 0 THEN ls_bar-value * ( lc_h - 8 ) DIV lv_max ).
      result = |{ result }<g><title>{ esc( ls_bar-label ) }: { ls_bar-value }</title>| &&
               |<rect x="{ lc_left + lv_i * lv_step }" y="0" width="{ lv_step }" height="{ lc_h }" fill="transparent"/>|.
      IF lv_bh > 0.
        result = |{ result }<rect x="{ lv_x }" y="{ lc_h - lv_bh }" width="{ lv_bw }" height="{ lv_bh }" | &&
                 |rx="2" fill="{ color }"/>|.
      ENDIF.
      result = |{ result }</g>|.
      IF lv_i MOD lv_every = 0.
        result = |{ result }<text x="{ lv_x + lv_bw DIV 2 }" y="{ lc_h + 16 }" text-anchor="middle" | &&
                 |fill="currentColor" opacity="0.7">{ esc( ls_bar-label ) }</text>|.
      ENDIF.
    ENDLOOP.
    result = |{ result }</svg>|.

  ENDMETHOD.

  METHOD levels_of.

    DATA lt_level TYPE SORTED TABLE OF ty_s_node WITH UNIQUE KEY name.
    DATA lv_max TYPE i.

    INSERT VALUE #( name  = `(start)`
                    level = 0 ) INTO TABLE lt_level.
    " relax along the edges - a node one step behind its nearest source
    DO lines( it_edge ) + 1 TIMES.
      DATA(lv_changed) = abap_false.
      LOOP AT it_edge INTO DATA(ls_edge).
        READ TABLE lt_level INTO DATA(ls_src) WITH TABLE KEY name = ls_edge-source.
        IF sy-subrc <> 0 OR ls_edge-target CP `(end*`.
          CONTINUE.
        ENDIF.
        READ TABLE lt_level ASSIGNING FIELD-SYMBOL(<ls_tgt>) WITH TABLE KEY name = ls_edge-target.
        IF sy-subrc <> 0.
          INSERT VALUE #( name  = ls_edge-target
                          level = ls_src-level + 1 ) INTO TABLE lt_level.
          lv_changed = abap_true.
        ELSEIF <ls_tgt>-level > ls_src-level + 1.
          <ls_tgt>-level = ls_src-level + 1.
          lv_changed = abap_true.
        ENDIF.
      ENDLOOP.
      IF lv_changed = abap_false.
        EXIT.
      ENDIF.
    ENDDO.
    LOOP AT lt_level INTO DATA(ls_level).
      lv_max = nmax( val1 = lv_max
                     val2 = ls_level-level ).
    ENDLOOP.
    " not reached from the start (a session older than the drafts read) -
    " the first column of apps; the ends of a session after everything
    LOOP AT it_edge INTO ls_edge.
      DATA(lt_name) = VALUE /z2ui5/cl_cockpit_setup=>ty_t_names( ( ls_edge-source ) ( ls_edge-target ) ).
      LOOP AT lt_name INTO DATA(lv_name).
        IF NOT line_exists( lt_level[ name = lv_name ] ).
          INSERT VALUE #( name  = lv_name
                          level = COND #( WHEN lv_name CP `(end*` THEN lv_max + 1 ELSE 1 ) ) INTO TABLE lt_level.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    LOOP AT lt_level INTO ls_level.
      APPEND |{ ls_level-name }={ ls_level-level }| TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD layout.

    DATA lt_rows TYPE STANDARD TABLE OF i WITH EMPTY KEY.

    LOOP AT levels_of( it_edge ) INTO DATA(lv_entry).
      SPLIT lv_entry AT `=` INTO DATA(lv_name) DATA(lv_level).
      " a name with "=" in it - the level is after the last one
      FIND ALL OCCURRENCES OF `=` IN lv_entry MATCH COUNT DATA(lv_eq).
      IF lv_eq > 1.
        DATA(lv_pos) = find( val = lv_entry
                             sub = `=`
                             occ = -1 ).
        lv_name = substring( val = lv_entry
                             len = lv_pos ).
        lv_level = substring( val = lv_entry
                              off = lv_pos + 1 ).
      ENDIF.
      DATA(lv_col) = CONV i( lv_level ).
      WHILE lines( lt_rows ) <= lv_col.
        APPEND 0 TO lt_rows.
      ENDWHILE.
      DATA(lv_row) = lt_rows[ lv_col + 1 ].
      lt_rows[ lv_col + 1 ] = lv_row + 1.
      INSERT VALUE #( name  = lv_name
                      level = lv_col
                      row   = lv_row
                      x     = 10 + lv_col * c_col_w
                      y     = 10 + lv_row * c_row_h ) INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD edge_svg.

    DATA(lv_w) = 1 + is_edge-count * 5 DIV nmax( val1 = 1
                                                 val2 = max ).
    IF lane = 0.
      " to the next column: right side to left side
      DATA(lv_x1) = is_from-x + c_node_w.
      DATA(lv_y1) = is_from-y + c_node_h DIV 2.
      DATA(lv_x2) = is_to-x - 2.
      DATA(lv_y2) = is_to-y + c_node_h DIV 2.
      DATA(lv_c1x) = lv_x1 + 40.
      DATA(lv_c1y) = lv_y1.
      DATA(lv_c2x) = lv_x2 - 40.
      DATA(lv_c2y) = lv_y2.
      DATA(lv_ly) = ( lv_y1 + lv_y2 ) DIV 2 - 6.
    ELSE.
      " back, within a column or past one: in a lane of its own below all
      " boxes, from the bottom of one to the bottom of the other
      DATA(lv_low) = bottom + lane * 18.
      lv_x1 = is_from-x + c_node_w DIV 2 + 12.
      lv_y1 = is_from-y + c_node_h.
      lv_x2 = is_to-x + c_node_w DIV 2 - 12.
      lv_y2 = is_to-y + c_node_h + 2.
      lv_c1x = lv_x1.
      lv_c1y = lv_low.
      lv_c2x = lv_x2.
      lv_c2y = lv_low.
      lv_ly = ( lv_y1 + 3 * lv_low + 3 * lv_low + lv_y2 ) DIV 8 + 4.
    ENDIF.
    DATA(lv_lx) = ( lv_x1 + 3 * lv_c1x + 3 * lv_c2x + lv_x2 ) DIV 8.
    result = |<g><title>{ esc( is_edge-source ) } to { esc( is_edge-target ) }: { is_edge-count }</title>| &&
             |<path d="M{ lv_x1 },{ lv_y1 } C{ lv_c1x },{ lv_c1y } { lv_c2x },{ lv_c2y } { lv_x2 },{ lv_y2 }" | &&
             |fill="none" stroke="{ COND string( WHEN is_edge-target CP `*error*` THEN cs_color-critical
                                                 ELSE cs_color-series ) }" stroke-opacity="0.6" | &&
             |stroke-width="{ lv_w }" marker-end="url(#z2ui5ckArrow)"/>| &&
             |<text x="{ lv_lx }" y="{ lv_ly }" text-anchor="middle" fill="currentColor" | &&
             |paint-order="stroke" stroke="var(--sapBackgroundColor, #fff)" stroke-width="3">{ is_edge-count }</text></g>|.

  ENDMETHOD.

  METHOD flow_graph.

    DATA lt_edge TYPE ty_t_edge.
    DATA lv_w TYPE i.
    DATA lv_h TYPE i.
    DATA lv_bottom TYPE i.
    DATA lv_lanes TYPE i.

    lt_edge = it_edge.
    SORT lt_edge BY count DESCENDING.
    DELETE lt_edge FROM c_max_edges + 1.
    IF lt_edge IS INITIAL.
      RETURN.
    ENDIF.
    DATA(lt_node) = layout( lt_edge ).
    LOOP AT lt_node INTO DATA(ls_node).
      lv_w = nmax( val1 = lv_w
                   val2 = ls_node-x + c_node_w + 20 ).
      lv_bottom = nmax( val1 = lv_bottom
                        val2 = ls_node-y + c_node_h + 16 ).
    ENDLOOP.
    LOOP AT lt_edge INTO DATA(ls_count).
      IF lt_node[ name = ls_count-target ]-level <> lt_node[ name = ls_count-source ]-level + 1.
        lv_lanes = lv_lanes + 1.
      ENDIF.
    ENDLOOP.
    lv_h = lv_bottom + lv_lanes * 18 + 16.
    result = |{ svg_open( width  = lv_w
                          height = lv_h ) }| &&
             |<defs><marker id="z2ui5ckArrow" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" | &&
             |markerHeight="6" markerUnits="userSpaceOnUse" orient="auto"><path d="M0,0 L10,5 L0,10 z" | &&
             |fill="{ cs_color-grid }"/>| &&
             |</marker></defs>|.
    DATA(lv_max) = lt_edge[ 1 ]-count.
    DATA(lv_lane) = 0.
    LOOP AT lt_edge INTO DATA(ls_edge).
      DATA(ls_from) = lt_node[ name = ls_edge-source ].
      DATA(ls_to) = lt_node[ name = ls_edge-target ].
      DATA(lv_this) = 0.
      IF ls_to-level <> ls_from-level + 1.
        lv_lane = lv_lane + 1.
        lv_this = lv_lane.
      ENDIF.
      result = result && edge_svg( is_edge = ls_edge
                                   is_from = ls_from
                                   is_to   = ls_to
                                   max     = lv_max
                                   lane    = lv_this
                                   bottom  = lv_bottom ).
    ENDLOOP.
    LOOP AT lt_node INTO ls_node.
      DATA(lv_end) = xsdbool( ls_node-name CP `(*` ).
      result = |{ result }<g><title>{ esc( ls_node-name ) }</title>| &&
               |<rect x="{ ls_node-x }" y="{ ls_node-y }" width="{ c_node_w }" height="{ c_node_h }" rx="6" | &&
               |fill="{ COND string( WHEN lv_end = abap_true THEN `transparent` ELSE `#257de01f` ) }" | &&
               |stroke="{ COND string( WHEN ls_node-name CP `*error*` THEN cs_color-critical ELSE cs_color-series ) }" | &&
               |stroke-width="1.5"{ COND string( WHEN lv_end = abap_true THEN ` stroke-dasharray="4 3"` ) }/>| &&
               |<text x="{ ls_node-x + c_node_w DIV 2 }" y="{ ls_node-y + 19 }" text-anchor="middle" | &&
               |fill="currentColor">{ esc( cut( val = ls_node-name
                                                len = 24 ) ) }</text></g>|.
    ENDLOOP.
    result = |{ result }</svg>|.

  ENDMETHOD.

ENDCLASS.
