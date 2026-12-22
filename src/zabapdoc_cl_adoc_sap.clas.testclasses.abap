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

CLASS ltcl_billing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS billing FOR TESTING.
ENDCLASS.
CLASS ltcl_billing IMPLEMENTATION.
  METHOD billing.
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp5 TYPE zabapdoc_cl_adoc_sap=>ty_legacy_items.
    CLEAR temp5.
    DATA temp6 LIKE LINE OF temp5.
    temp6-vbeln = h-number.
    temp6-posnr = `10`.
    temp6-fkimg = 2.
    temp6-netwr = 30.
    temp6-waerk = h-currency.
    temp6-vrkme = `ST`.
    temp6-vat_category = `S`.
    temp6-vat_rate = 19.
    INSERT temp6 INTO TABLE temp5.
    DATA rows LIKE temp5.
    rows = temp5.
    DATA temp7 TYPE zabapdoc_cl_adoc_sap=>ty_units.
    CLEAR temp7.
    DATA temp8 LIKE LINE OF temp7.
    temp8-source = `ST`.
    temp8-code = `C62`.
    INSERT temp8 INTO TABLE temp7.
    DATA units LIKE temp7.
    units = temp7.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `35.70` ).
    FIELD-SYMBOLS <temp9> LIKE LINE OF rows.
    DATA temp10 LIKE sy-tabix.
    temp10 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp9>.
    sy-tabix = temp10.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp9>-vrkme = `UNKNOWN`.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    FIELD-SYMBOLS <temp11> LIKE LINE OF rows.
    DATA temp12 LIKE sy-tabix.
    temp12 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp11>.
    sy-tabix = temp12.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp11>-vrkme = `ST`.
    FIELD-SYMBOLS <temp13> LIKE LINE OF rows.
    DATA temp14 LIKE sy-tabix.
    temp14 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp13>.
    sy-tabix = temp14.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp13>-vbeln = `other`.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
  ENDMETHOD.
ENDCLASS.
