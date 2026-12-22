CLASS z2ui5_cl_demo_data DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CLASS-METHODS seed RAISING cx_static_check.
ENDCLASS.

CLASS z2ui5_cl_demo_data IMPLEMENTATION.
  METHOD seed.
    DATA rt TYPE z2ui5_cl_cockpit_rec=>ty_s_roundtrip.
    DATA claimed TYPE abap_bool.
    claimed = z2ui5_cl_cockpit_auth=>claim( ).
    GET TIME STAMP FIELD rt-timestampl.
    DO 24 TIMES.
      rt-app = 'ZDEMO_ORDERS'.
      rt-event = 'SEARCH'.
      rt-uname = 'DEMO_BUYER'.
      rt-ms_total = 85 + sy-index * 4.
      IF sy-index > 15.
        rt-app = 'ZDEMO_DELIVERIES'.
        rt-event = 'DISPLAY'.
        rt-uname = 'DEMO_PLANNER'.
        rt-ms_total = 240 + sy-index * 12.
      ENDIF.
      IF sy-index = 24.
        rt-check_error = abap_true.
        rt-error_class = 'ZCX_DEMO_DELIVERY'.
        rt-error_text = 'Delivery 80004711 was not found'.
      ENDIF.
      z2ui5_cl_cockpit_rec=>write( rt ).
    ENDDO.
  ENDMETHOD.
ENDCLASS.
