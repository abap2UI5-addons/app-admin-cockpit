"! What the error popup shows of an exception - nothing is read or written.
CLASS ltcl_error DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.

  PRIVATE SECTION.

    METHODS short_text FOR TESTING.
    METHODS details_chain FOR TESTING.
    METHODS factory_without_error FOR TESTING.

ENDCLASS.


CLASS ltcl_error IMPLEMENTATION.

  METHOD short_text.

    DATA lv_short TYPE string.
    DATA temp1 TYPE REF TO cx_sy_zerodivide.
    CREATE OBJECT temp1 TYPE cx_sy_zerodivide.
    lv_short = /z2ui5/cl_cockpit_error=>short_of( temp1 ).
    cl_abap_unit_assert=>assert_not_initial( lv_short ).
    cl_abap_unit_assert=>assert_equals( exp = -1
                                        act = find( val = lv_short
                                                    sub = |\n| ) ).

  ENDMETHOD.

  METHOD details_chain.

    DATA lx TYPE REF TO cx_sy_conversion_no_number.
    DATA temp1 TYPE REF TO cx_sy_zerodivide.
    CREATE OBJECT temp1 TYPE cx_sy_zerodivide.
    CREATE OBJECT lx TYPE cx_sy_conversion_no_number EXPORTING previous = temp1.
    cl_abap_unit_assert=>assert_char_cp( exp = `*CX_SY_CONVERSION_NO_NUMBER*caused by CX_SY_ZERODIVIDE*`
                                         act = /z2ui5/cl_cockpit_error=>details_of( lx ) ).

  ENDMETHOD.

  METHOD factory_without_error.

    DATA lx TYPE REF TO cx_root.
    DATA lo_app TYPE REF TO /z2ui5/cl_cockpit_error.
    lo_app = /z2ui5/cl_cockpit_error=>factory( lx ).
    cl_abap_unit_assert=>assert_equals( exp = `An error occurred.`
                                        act = lo_app->short_text ).
    cl_abap_unit_assert=>assert_initial( lo_app->details ).

  ENDMETHOD.

ENDCLASS.
