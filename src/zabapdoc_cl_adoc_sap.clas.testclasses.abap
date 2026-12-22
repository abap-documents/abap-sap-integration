CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS map FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD map.
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp1 TYPE zabapdoc_cl_adoc_sap=>ty_positions.
    CLEAR temp1.
    DATA temp2 LIKE LINE OF temp1.
    temp2-document = h-order_ref.
    temp2-position = `000010`.
    temp2-currency = h-currency.
    temp2-quantity = 2.
    temp2-net_price = 15.
    temp2-iso_unit = `C62`.
    temp2-vat_category = `S`.
    temp2-vat_rate = 19.
    temp2-description = `Test`.
    INSERT temp2 INTO TABLE temp1.
    DATA rows LIKE temp1.
    rows = temp1.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `35.70` ).
    FIELD-SYMBOLS <temp3> LIKE LINE OF rows.
    DATA temp4 LIKE sy-tabix.
    temp4 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp3>.
    sy-tabix = temp4.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp3>-currency = `USD`.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.
ENDCLASS.
