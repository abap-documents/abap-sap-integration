CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS map FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD map.
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_positions( ( document = h-order_ref position = `000010` currency = h-currency
      quantity = 2 net_price = 15 iso_unit = `C62` vat_category = `S` vat_rate = 19 description = `Test` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `35.70` ).
    rows[ 1 ]-currency = `USD`.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.
ENDCLASS.
