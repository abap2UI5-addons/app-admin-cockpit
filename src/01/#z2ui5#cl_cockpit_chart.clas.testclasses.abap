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

    DATA(lv_svg) = /z2ui5/cl_cockpit_chart=>bars( VALUE #( ( label = `W01` value = 100 note = `2 errors` )
                                                          ( label = `W02` value = 50 ) ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `<svg*width="360"*width="180"*</svg>`
                                         act = lv_svg ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>W01: 100, 2 errors</title>*`
                                         act = lv_svg ).

  ENDMETHOD.

  METHOD bars_empty.

    cl_abap_unit_assert=>assert_initial( /z2ui5/cl_cockpit_chart=>bars( VALUE #( ( label = `W01` value = 0 ) ) ) ).

  ENDMETHOD.

  METHOD bars_label_cut.

    " the label column takes 26 characters - a longer label ends in "..."
    DATA(lv_svg) = /z2ui5/cl_cockpit_chart=>bars( VALUE #( ( label = `ABCDEFGHIJKLMNOPQRSTUVWXYZ0123` value = 1 ) ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*>ABCDEFGHIJKLMNOPQRSTUVW...</text>*`
                                         act = lv_svg ).

  ENDMETHOD.

  METHOD columns_drawn.

    DATA(lv_svg) = /z2ui5/cl_cockpit_chart=>columns( VALUE #( ( label = `12-01` value = 4 )
                                                             ( label = `12-02` value = 0 )
                                                             ( label = `12-03` value = 8 ) ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>12-03: 8</title>*`
                                         act = lv_svg ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*</svg>`
                                         act = lv_svg ).

  ENDMETHOD.

  METHOD levels.

    DATA(lt_level) = /z2ui5/cl_cockpit_chart=>levels_of( VALUE #( ( source = `(start)` target = `ZMENU` count = 5 )
                                                                 ( source = `ZMENU` target = `ZPICK` count = 3 )
                                                                 ( source = `ZPICK` target = `ZMENU` count = 2 )
                                                                 ( source = `ZPICK` target = `(end)` count = 1 )
                                                                 ( source = `ZOLD` target = `ZPICK` count = 1 ) ) ).
    cl_abap_unit_assert=>assert_equals( exp = VALUE /z2ui5/cl_cockpit_setup=>ty_t_names( ( `(end)=3` )
                                                                                         ( `(start)=0` )
                                                                                         ( `ZMENU=1` )
                                                                                         ( `ZOLD=1` )
                                                                                         ( `ZPICK=2` ) )
                                        act = lt_level ).

  ENDMETHOD.

  METHOD graph_drawn.

    DATA(lv_svg) = /z2ui5/cl_cockpit_chart=>flow_graph( VALUE #( ( source = `(start)` target = `ZMENU` count = 5 )
                                                                ( source = `ZMENU` target = `ZPICK` count = 3 )
                                                                ( source = `ZPICK` target = `ZMENU` count = 2 ) ) ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>ZMENU to ZPICK: 3</title>*`
                                         act = lv_svg ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*<title>ZPICK</title>*`
                                         act = lv_svg ).

  ENDMETHOD.

ENDCLASS.
