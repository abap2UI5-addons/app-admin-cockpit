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
    TYPES ty_t_bar TYPE STANDARD TABLE OF ty_s_bar WITH DEFAULT KEY.

    TYPES:
      BEGIN OF ty_s_edge,
        source TYPE string,
        target TYPE string,
        count  TYPE i,
      END OF ty_s_edge.
    TYPES ty_t_edge TYPE STANDARD TABLE OF ty_s_edge WITH DEFAULT KEY.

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

    DATA ls_bar LIKE LINE OF it_bar.
    DATA lv_rows TYPE i.
      DATA lv_y TYPE i.
      DATA lv_w TYPE i.
      DATA temp15 TYPE string.
      DATA temp1 TYPE string.
    LOOP AT it_bar INTO ls_bar TO c_max_bars.
      lv_max = nmax( val1 = lv_max
                     val2 = ls_bar-value ).
    ENDLOOP.
    IF lv_max <= 0.
      RETURN.
    ENDIF.
    lv_rows = nmin( val1 = lines( it_bar )
                          val2 = c_max_bars ).
    result = svg_open( width  = lc_label_w + lc_bar_w + 160
                       height = lv_rows * lc_row + 8 ).
    LOOP AT it_bar INTO ls_bar TO c_max_bars.
      lv_y = lv_row * lc_row + 4.
      lv_w = nmax( val1 = 2
                         val2 = ls_bar-value * lc_bar_w DIV lv_max ).
      IF ls_bar-note IS NOT INITIAL.
        temp15 = |, { esc( ls_bar-note ) }|.
      ELSE.
        CLEAR temp15.
      ENDIF.
      IF ls_bar-note IS NOT INITIAL.
        temp1 = | ({ esc( ls_bar-note ) })|.
      ELSE.
        CLEAR temp1.
      ENDIF.
      result = |{ result }<g><title>{ esc( ls_bar-label ) }: { ls_bar-value }| &&
               |{ temp15 }</title>| &&
               |<text x="{ lc_label_w - 8 }" y="{ lv_y + 13 }" text-anchor="end" fill="currentColor">| &&
               |{ esc( cut( val = ls_bar-label
                            len = 26 ) ) }</text>| &&
               |<rect x="{ lc_label_w }" y="{ lv_y + 2 }" width="{ lv_w }" height="14" rx="3" fill="{ color }"/>| &&
               |<text x="{ lc_label_w + lv_w + 6 }" y="{ lv_y + 13 }" fill="currentColor">{ ls_bar-value }| &&
               |{ temp1 }</text></g>|.
      lv_row = lv_row + 1.
    ENDLOOP.
    result = |{ result }</svg>|.

  ENDMETHOD.

  METHOD columns.

    CONSTANTS lc_w TYPE i VALUE 640.
    CONSTANTS lc_h TYPE i VALUE 160.
    CONSTANTS lc_left TYPE i VALUE 40.
    DATA lv_max TYPE i.

    DATA ls_bar LIKE LINE OF it_bar.
    DATA lv_n TYPE i.
    DATA lv_step TYPE i.
    DATA lv_bw TYPE i.
    DATA lv_every TYPE i.
      DATA lv_i TYPE i.
      DATA lv_x TYPE i.
      DATA temp16 TYPE i.
      DATA lv_bh LIKE temp16.
    LOOP AT it_bar INTO ls_bar.
      lv_max = nmax( val1 = lv_max
                     val2 = ls_bar-value ).
    ENDLOOP.
    lv_n = lines( it_bar ).
    IF lv_n = 0.
      RETURN.
    ENDIF.
    lv_step = ( lc_w - lc_left ) DIV lv_n.
    " thin marks - a few days do not make fat bars
    lv_bw = nmin( val1 = 28
                        val2 = nmax( val1 = 2
                                     val2 = lv_step - 2 ) ).
    " every k-th day labelled, at most about 8 labels
    lv_every = nmax( val1 = 1
                           val2 = ( lv_n + 7 ) DIV 8 ).
    result = |{ svg_open( width  = lc_w
                          height = lc_h + 24 ) }| &&
             |<line x1="{ lc_left }" y1="{ lc_h }" x2="{ lc_w }" y2="{ lc_h }" stroke="{ cs_color-grid }" stroke-width="1"/>| &&
             |<text x="{ lc_left - 6 }" y="12" text-anchor="end" fill="currentColor">{ lv_max }</text>| &&
             |<line x1="{ lc_left }" y1="8" x2="{ lc_w }" y2="8" stroke="{ cs_color-grid }" stroke-width="0.5" | &&
             |stroke-dasharray="2 3"/>|.
    LOOP AT it_bar INTO ls_bar.
      lv_i = sy-tabix - 1.
      lv_x = lc_left + lv_i * lv_step + ( lv_step - lv_bw ) DIV 2.
      IF lv_max > 0.
        temp16 = ls_bar-value * ( lc_h - 8 ) DIV lv_max.
      ELSE.
        CLEAR temp16.
      ENDIF.
      lv_bh = temp16.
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

    TYPES temp1 TYPE SORTED TABLE OF ty_s_node WITH UNIQUE KEY name.
DATA lt_level TYPE temp1.
    DATA lv_max TYPE i.

    DATA temp17 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node.
      DATA lv_changed LIKE abap_false.
      DATA ls_edge LIKE LINE OF it_edge.
        DATA ls_src TYPE /z2ui5/cl_cockpit_chart=>ty_s_node.
        FIELD-SYMBOLS <ls_tgt> TYPE /z2ui5/cl_cockpit_chart=>ty_s_node.
          DATA temp18 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node.
    DATA ls_level LIKE LINE OF lt_level.
      DATA temp19 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
      DATA lt_name LIKE temp19.
      DATA lv_name LIKE LINE OF lt_name.
        DATA temp21 LIKE sy-subrc.
          DATA temp22 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node.
          DATA temp2 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-level.
      DATA temp23 LIKE LINE OF result.
    CLEAR temp17.
    temp17-name = `(start)`.
    temp17-level = 0.
    INSERT temp17 INTO TABLE lt_level.
    " relax along the edges - a node one step behind its nearest source
    DO lines( it_edge ) + 1 TIMES.
      lv_changed = abap_false.
      LOOP AT it_edge INTO ls_edge.
        READ TABLE lt_level INTO ls_src WITH TABLE KEY name = ls_edge-source.
        IF sy-subrc <> 0 OR ls_edge-target CP `(end*`.
          CONTINUE.
        ENDIF.
        READ TABLE lt_level ASSIGNING <ls_tgt> WITH TABLE KEY name = ls_edge-target.
        IF sy-subrc <> 0.
          CLEAR temp18.
          temp18-name = ls_edge-target.
          temp18-level = ls_src-level + 1.
          INSERT temp18 INTO TABLE lt_level.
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
    LOOP AT lt_level INTO ls_level.
      lv_max = nmax( val1 = lv_max
                     val2 = ls_level-level ).
    ENDLOOP.
    " not reached from the start (a session older than the drafts read) -
    " the first column of apps; the ends of a session after everything
    LOOP AT it_edge INTO ls_edge.
      CLEAR temp19.
      INSERT ls_edge-source INTO TABLE temp19.
      INSERT ls_edge-target INTO TABLE temp19.
      lt_name = temp19.
      LOOP AT lt_name INTO lv_name.
        READ TABLE lt_level WITH KEY name = lv_name TRANSPORTING NO FIELDS.
        temp21 = sy-subrc.
        IF NOT temp21 = 0.
          CLEAR temp22.
          temp22-name = lv_name.
          IF lv_name CP `(end*`.
            temp2 = lv_max + 1.
          ELSE.
            temp2 = 1.
          ENDIF.
          temp22-level = temp2.
          INSERT temp22 INTO TABLE lt_level.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    LOOP AT lt_level INTO ls_level.
      temp23 = |{ ls_level-name }={ ls_level-level }|.
      APPEND temp23 TO result.
    ENDLOOP.

  ENDMETHOD.

  METHOD layout.

    TYPES temp2 TYPE STANDARD TABLE OF i WITH DEFAULT KEY.
DATA lt_rows TYPE temp2.

    DATA temp24 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA lv_entry LIKE LINE OF temp24.
      DATA lv_name TYPE string.
      DATA lv_level TYPE string.
      DATA lv_eq TYPE i.
        DATA lv_pos TYPE i.
      DATA temp25 TYPE i.
      DATA lv_col LIKE temp25.
      DATA lv_row LIKE LINE OF lt_rows.
      FIELD-SYMBOLS <temp3> LIKE LINE OF lt_rows.
      DATA temp4 LIKE sy-tabix.
      FIELD-SYMBOLS <temp26> LIKE LINE OF lt_rows.
      DATA temp27 LIKE sy-tabix.
      DATA temp28 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node.
    temp24 = levels_of( it_edge ).
    LOOP AT temp24 INTO lv_entry.
      SPLIT lv_entry AT `=` INTO lv_name lv_level.
      " a name with "=" in it - the level is after the last one
      FIND ALL OCCURRENCES OF `=` IN lv_entry MATCH COUNT lv_eq.
      IF lv_eq > 1.
        lv_pos = find( val = lv_entry
                             sub = `=`
                             occ = -1 ).
        lv_name = substring( val = lv_entry
                             len = lv_pos ).
        lv_level = substring( val = lv_entry
                              off = lv_pos + 1 ).
      ENDIF.
      temp25 = lv_level.
      lv_col = temp25.
      WHILE lines( lt_rows ) <= lv_col.
        APPEND 0 TO lt_rows.
      ENDWHILE.
      temp4 = sy-tabix.
      READ TABLE lt_rows INDEX lv_col + 1 ASSIGNING <temp3>.
      sy-tabix = temp4.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      lv_row = <temp3>.
      temp27 = sy-tabix.
      READ TABLE lt_rows INDEX lv_col + 1 ASSIGNING <temp26>.
      sy-tabix = temp27.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      <temp26> = lv_row + 1.
      CLEAR temp28.
      temp28-name = lv_name.
      temp28-level = lv_col.
      temp28-row = lv_row.
      temp28-x = 10 + lv_col * c_col_w.
      temp28-y = 10 + lv_row * c_row_h.
      INSERT temp28 INTO TABLE result.
    ENDLOOP.

  ENDMETHOD.

  METHOD edge_svg.

    DATA lv_w TYPE i.
      DATA lv_x1 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-x.
      DATA lv_y1 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-y.
      DATA lv_x2 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-x.
      DATA lv_y2 TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-y.
      DATA lv_c1x TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-x.
      DATA lv_c1y LIKE lv_y1.
      DATA lv_c2x TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-x.
      DATA lv_c2y LIKE lv_y2.
      DATA lv_ly TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-y.
      DATA lv_low TYPE i.
    DATA lv_lx TYPE /z2ui5/cl_cockpit_chart=>ty_s_node-x.
    DATA temp29 TYPE string.
    lv_w = 1 + is_edge-count * 5 DIV nmax( val1 = 1
                                                 val2 = max ).
    IF lane = 0.
      " to the next column: right side to left side
      lv_x1 = is_from-x + c_node_w.
      lv_y1 = is_from-y + c_node_h DIV 2.
      lv_x2 = is_to-x - 2.
      lv_y2 = is_to-y + c_node_h DIV 2.
      lv_c1x = lv_x1 + 40.
      lv_c1y = lv_y1.
      lv_c2x = lv_x2 - 40.
      lv_c2y = lv_y2.
      lv_ly = ( lv_y1 + lv_y2 ) DIV 2 - 6.
    ELSE.
      " back, within a column or past one: in a lane of its own below all
      " boxes, from the bottom of one to the bottom of the other
      lv_low = bottom + lane * 18.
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
    lv_lx = ( lv_x1 + 3 * lv_c1x + 3 * lv_c2x + lv_x2 ) DIV 8.
    IF is_edge-target CP `*error*`.
      temp29 = cs_color-critical.
    ELSE.
      temp29 = cs_color-series.
    ENDIF.
    result = |<g><title>{ esc( is_edge-source ) } to { esc( is_edge-target ) }: { is_edge-count }</title>| &&
             |<path d="M{ lv_x1 },{ lv_y1 } C{ lv_c1x },{ lv_c1y } { lv_c2x },{ lv_c2y } { lv_x2 },{ lv_y2 }" | &&
             |fill="none" stroke="{ temp29 }" stroke-opacity="0.6" | &&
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
    DATA lt_node TYPE /z2ui5/cl_cockpit_chart=>ty_t_node.
    DATA ls_node LIKE LINE OF lt_node.
    DATA ls_count LIKE LINE OF lt_edge.
      FIELD-SYMBOLS <temp30> LIKE LINE OF lt_node.
      DATA temp31 LIKE sy-tabix.
      FIELD-SYMBOLS <temp5> LIKE LINE OF lt_node.
      DATA temp6 LIKE sy-tabix.
    DATA lv_max TYPE /z2ui5/cl_cockpit_chart=>ty_s_edge-count.
    FIELD-SYMBOLS <temp7> LIKE LINE OF lt_edge.
    DATA temp8 LIKE sy-tabix.
    DATA lv_lane TYPE i.
    DATA ls_edge LIKE LINE OF lt_edge.
      DATA ls_from LIKE LINE OF lt_node.
      FIELD-SYMBOLS <temp9> LIKE LINE OF lt_node.
      DATA temp10 LIKE sy-tabix.
      DATA ls_to LIKE LINE OF lt_node.
      FIELD-SYMBOLS <temp11> LIKE LINE OF lt_node.
      DATA temp12 LIKE sy-tabix.
      DATA lv_this TYPE i.
      DATA lv_end TYPE abap_bool.
      DATA temp2 TYPE xsdboolean.
      DATA temp32 TYPE string.
      DATA temp13 TYPE string.
      DATA temp1 TYPE string.

    lt_edge = it_edge.
    SORT lt_edge BY count DESCENDING.
    DELETE lt_edge FROM c_max_edges + 1.
    IF lt_edge IS INITIAL.
      RETURN.
    ENDIF.
    lt_node = layout( lt_edge ).
    LOOP AT lt_node INTO ls_node.
      lv_w = nmax( val1 = lv_w
                   val2 = ls_node-x + c_node_w + 20 ).
      lv_bottom = nmax( val1 = lv_bottom
                        val2 = ls_node-y + c_node_h + 16 ).
    ENDLOOP.
    LOOP AT lt_edge INTO ls_count.
      temp31 = sy-tabix.
      READ TABLE lt_node WITH KEY name = ls_count-target ASSIGNING <temp30>.
      sy-tabix = temp31.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      temp6 = sy-tabix.
      READ TABLE lt_node WITH KEY name = ls_count-source ASSIGNING <temp5>.
      sy-tabix = temp6.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      IF <temp30>-level <> <temp5>-level + 1.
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
    temp8 = sy-tabix.
    READ TABLE lt_edge INDEX 1 ASSIGNING <temp7>.
    sy-tabix = temp8.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    lv_max = <temp7>-count.
    lv_lane = 0.
    LOOP AT lt_edge INTO ls_edge.
      temp10 = sy-tabix.
      READ TABLE lt_node WITH KEY name = ls_edge-source ASSIGNING <temp9>.
      sy-tabix = temp10.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      ls_from = <temp9>.
      temp12 = sy-tabix.
      READ TABLE lt_node WITH KEY name = ls_edge-target ASSIGNING <temp11>.
      sy-tabix = temp12.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      ls_to = <temp11>.
      lv_this = 0.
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
      temp2 = boolc( ls_node-name CP `(*` ).
      lv_end = temp2.
      IF lv_end = abap_true.
        temp32 = `transparent`.
      ELSE.
        temp32 = `#257de01f`.
      ENDIF.
      IF ls_node-name CP `*error*`.
        temp13 = cs_color-critical.
      ELSE.
        temp13 = cs_color-series.
      ENDIF.
      IF lv_end = abap_true.
        temp1 = ` stroke-dasharray="4 3"`.
      ELSE.
        CLEAR temp1.
      ENDIF.
      result = |{ result }<g><title>{ esc( ls_node-name ) }</title>| &&
               |<rect x="{ ls_node-x }" y="{ ls_node-y }" width="{ c_node_w }" height="{ c_node_h }" rx="6" | &&
               |fill="{ temp32 }" | &&
               |stroke="{ temp13 }" | &&
               |stroke-width="1.5"{ temp1 }/>| &&
               |<text x="{ ls_node-x + c_node_w DIV 2 }" y="{ ls_node-y + 19 }" text-anchor="middle" | &&
               |fill="currentColor">{ esc( cut( val = ls_node-name
                                                len = 24 ) ) }</text></g>|.
    ENDLOOP.
    result = |{ result }</svg>|.

  ENDMETHOD.

ENDCLASS.
