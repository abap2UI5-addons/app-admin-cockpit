"! The SVG of the charts - nothing is read or written.
CLASS ltcl_chart DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS escaped FOR TESTING.
    METHODS bars_scaled FOR TESTING.
    METHODS bars_empty FOR TESTING.
    METHODS bars_label_cut FOR TESTING.
    METHODS columns_drawn FOR TESTING.
    METHODS levels FOR TESTING.
    METHODS graph_drawn FOR TESTING.

ENDCLASS.


CLASS ltcl_chart IMPLEMENTATION.

  METHOD escaped.

    cl_abap_unit_assert=>assert_equals( exp = `a&amp;b&lt;c&gt;&quot;`
                                        act = /z2ui5/cl_cockpit_chart=>esc( `a&b<c>"` ) ).

  ENDMETHOD.

  METHOD bars_scaled.

    DATA temp1 TYPE /z2ui5/cl_cockpit_chart=>ty_t_bar.
    DATA temp2 LIKE LINE OF temp1.
    DATA lv_svg TYPE string.
    CLEAR temp1.
    CLEAR temp2.
    temp2-label = `W01`.
    temp2-value = 100.
    temp2-note = `2 errors`.
    INSERT temp2 INTO TABLE temp1.
    CLEAR temp2.
    temp2-label = `W02`.
    temp2-value = 50.
    INSERT temp2 INTO TABLE temp1.
    lv_svg = /z2ui5/cl_cockpit_chart=>bars( temp1 ).
    cl_abap_unit_assert=>assert_char_cp( exp = `<svg*width="360"*width="180"*</svg>`
                                         act = lv_svg ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>W01: 100, 2 errors</title>*`
                                         act = lv_svg ).

  ENDMETHOD.

  METHOD bars_empty.

    DATA temp3 TYPE /z2ui5/cl_cockpit_chart=>ty_t_bar.
    DATA temp4 LIKE LINE OF temp3.
    CLEAR temp3.
    temp4-label = `W01`.
    temp4-value = 0.
    INSERT temp4 INTO TABLE temp3.
    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_chart=>bars( temp3 ) ).

  ENDMETHOD.

  METHOD bars_label_cut.

    " the label column takes 26 characters - a longer label ends in "..."
    DATA temp5 TYPE /z2ui5/cl_cockpit_chart=>ty_t_bar.
    DATA temp6 LIKE LINE OF temp5.
    DATA lv_svg TYPE string.
    CLEAR temp5.
    temp6-label = `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123`.
    temp6-value = 1.
    INSERT temp6 INTO TABLE temp5.
    lv_svg = /z2ui5/cl_cockpit_chart=>bars( temp5 ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*>ABCDEFGHIJKLMNOPQRSTUVW...</text>*`
                                         act = lv_svg ).

  ENDMETHOD.

  METHOD columns_drawn.

    DATA temp7 TYPE /z2ui5/cl_cockpit_chart=>ty_t_bar.
    DATA temp8 LIKE LINE OF temp7.
    DATA lv_svg TYPE string.
    CLEAR temp7.
    temp8-label = `12-01`.
    temp8-value = 4.
    INSERT temp8 INTO TABLE temp7.
    temp8-label = `12-02`.
    temp8-value = 0.
    INSERT temp8 INTO TABLE temp7.
    temp8-label = `12-03`.
    temp8-value = 8.
    INSERT temp8 INTO TABLE temp7.
    lv_svg = /z2ui5/cl_cockpit_chart=>columns( temp7 ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>12-03: 8</title>*`
                                         act = lv_svg ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*</svg>`
                                         act = lv_svg ).

  ENDMETHOD.

  METHOD levels.

    DATA temp9 TYPE /z2ui5/cl_cockpit_chart=>ty_t_edge.
    DATA temp10 LIKE LINE OF temp9.
    DATA lt_level TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    DATA temp11 TYPE /z2ui5/cl_cockpit_setup=>ty_t_names.
    CLEAR temp9.
    temp10-source = `(start)`.
    temp10-target = `ZMENU`.
    temp10-count = 5.
    INSERT temp10 INTO TABLE temp9.
    temp10-source = `ZMENU`.
    temp10-target = `ZPICK`.
    temp10-count = 3.
    INSERT temp10 INTO TABLE temp9.
    temp10-source = `ZPICK`.
    temp10-target = `ZMENU`.
    temp10-count = 2.
    INSERT temp10 INTO TABLE temp9.
    temp10-source = `ZPICK`.
    temp10-target = `(end)`.
    temp10-count = 1.
    INSERT temp10 INTO TABLE temp9.
    temp10-source = `ZOLD`.
    temp10-target = `ZPICK`.
    temp10-count = 1.
    INSERT temp10 INTO TABLE temp9.
    lt_level = /z2ui5/cl_cockpit_chart=>levels_of( temp9 ).
    CLEAR temp11.
    INSERT `(end)=3` INTO TABLE temp11.
    INSERT `(start)=0` INTO TABLE temp11.
    INSERT `ZMENU=1` INTO TABLE temp11.
    INSERT `ZOLD=1` INTO TABLE temp11.
    INSERT `ZPICK=2` INTO TABLE temp11.
    cl_abap_unit_assert=>assert_equals( exp = temp11
                                        act = lt_level ).

  ENDMETHOD.

  METHOD graph_drawn.

    DATA temp13 TYPE /z2ui5/cl_cockpit_chart=>ty_t_edge.
    DATA temp14 LIKE LINE OF temp13.
    DATA lv_svg TYPE string.
    CLEAR temp13.
    temp14-source = `(start)`.
    temp14-target = `ZMENU`.
    temp14-count = 5.
    INSERT temp14 INTO TABLE temp13.
    temp14-source = `ZMENU`.
    temp14-target = `ZPICK`.
    temp14-count = 3.
    INSERT temp14 INTO TABLE temp13.
    temp14-source = `ZPICK`.
    temp14-target = `ZMENU`.
    temp14-count = 2.
    INSERT temp14 INTO TABLE temp13.
    lv_svg = /z2ui5/cl_cockpit_chart=>flow_graph( temp13 ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>ZMENU to ZPICK: 3</title>*`
                                         act = lv_svg ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>ZPICK</title>*`
                                         act = lv_svg ).

  ENDMETHOD.

ENDCLASS.
