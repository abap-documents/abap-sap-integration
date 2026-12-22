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

CLASS ltcl_billing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS billing FOR TESTING.
ENDCLASS.
CLASS ltcl_billing IMPLEMENTATION.
  METHOD billing.
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_legacy_items( ( vbeln = h-number posnr = `10`
      fkimg = 2 netwr = 30 waerk = h-currency vrkme = `ST` vat_category = `S` vat_rate = 19 ) ).
    DATA(units) = VALUE zabapdoc_cl_adoc_sap=>ty_units( ( source = `ST` code = `C62` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `35.70` ).
    rows[ 1 ]-vrkme = `UNKNOWN`.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    rows[ 1 ]-vrkme = `ST`.
    rows[ 1 ]-vbeln = `other`.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
  ENDMETHOD.
ENDCLASS.
