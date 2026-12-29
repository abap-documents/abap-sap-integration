CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS map FOR TESTING.
    METHODS names_the_row FOR TESTING.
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

  METHOD names_the_row.
    " the message names the row that repeats a position, not the one it repeats
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp5 TYPE zabapdoc_cl_adoc_sap=>ty_position.
    CLEAR temp5.
    temp5-document = h-order_ref.
    temp5-position = `000010`.
    temp5-currency = h-currency.
    temp5-quantity = 1.
    temp5-net_price = 15.
    temp5-iso_unit = `C62`.
    temp5-vat_category = `S`.
    temp5-vat_rate = 19.
    DATA row LIKE temp5.
    row = temp5.
    DATA temp6 TYPE zabapdoc_cl_adoc_sap=>ty_positions.
    CLEAR temp6.
    INSERT row INTO TABLE temp6.
    DATA rows LIKE temp6.
    rows = temp6.
    row-position = `000020`.
    INSERT row INTO TABLE rows.
    row-position = `000010`.
    INSERT row INTO TABLE rows.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*row 3` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_billing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS billing FOR TESTING.
    METHODS unknown_unit FOR TESTING.
    METHODS small_unit_price FOR TESTING.
    METHODS price_of_the_whole_quantity FOR TESTING.
    METHODS price_base_of_a_position FOR TESTING.
    METHODS header_adjustment FOR TESTING.
ENDCLASS.
CLASS ltcl_billing IMPLEMENTATION.
  METHOD billing.
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp8 TYPE zabapdoc_cl_adoc_sap=>ty_legacy_items.
    CLEAR temp8.
    DATA temp9 LIKE LINE OF temp8.
    temp9-vbeln = h-number.
    temp9-posnr = `10`.
    temp9-fkimg = 2.
    temp9-netwr = 30.
    temp9-waerk = h-currency.
    temp9-vrkme = `ST`.
    temp9-vat_category = `S`.
    temp9-vat_rate = 19.
    INSERT temp9 INTO TABLE temp8.
    DATA rows LIKE temp8.
    rows = temp8.
    DATA temp10 TYPE zabapdoc_cl_adoc_sap=>ty_units.
    CLEAR temp10.
    DATA temp11 LIKE LINE OF temp10.
    temp11-source = `ST`.
    temp11-code = `C62`.
    INSERT temp11 INTO TABLE temp10.
    DATA units LIKE temp10.
    units = temp10.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `35.70` ).
    FIELD-SYMBOLS <temp12> LIKE LINE OF rows.
    DATA temp13 LIKE sy-tabix.
    temp13 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp12>.
    sy-tabix = temp13.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp12>-vrkme = `UNKNOWN`.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    FIELD-SYMBOLS <temp14> LIKE LINE OF rows.
    DATA temp15 LIKE sy-tabix.
    temp15 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp14>.
    sy-tabix = temp15.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp14>-vrkme = `ST`.
    FIELD-SYMBOLS <temp16> LIKE LINE OF rows.
    DATA temp17 LIKE sy-tabix.
    temp17 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp16>.
    sy-tabix = temp17.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp16>-vbeln = `other`.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
  ENDMETHOD.

  METHOD unknown_unit.
    " the message names the row of the unit without a code
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp18 TYPE zabapdoc_cl_adoc_sap=>ty_legacy_items.
    CLEAR temp18.
    DATA temp19 LIKE LINE OF temp18.
    temp19-waerk = h-currency.
    temp19-vbeln = h-number.
    temp19-fkimg = 1.
    temp19-netwr = 10.
    temp19-vat_category = `S`.
    temp19-vat_rate = 19.
    temp19-posnr = `10`.
    temp19-vrkme = `ST`.
    INSERT temp19 INTO TABLE temp18.
    temp19-posnr = `20`.
    temp19-vrkme = `KAR`.
    INSERT temp19 INTO TABLE temp18.
    DATA rows LIKE temp18.
    rows = temp18.
    DATA temp20 TYPE zabapdoc_cl_adoc_sap=>ty_units.
    CLEAR temp20.
    DATA temp21 LIKE LINE OF temp20.
    temp21-source = `H`.
    temp21-code = `HUR`.
    INSERT temp21 INTO TABLE temp20.
    temp21-source = `ST`.
    temp21-code = `C62`.
    INSERT temp21 INTO TABLE temp20.
    DATA units LIKE temp20.
    units = temp20.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*row 2` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD small_unit_price.
    " six decimals of a price per piece do not give the net amount back: the price is the one of 1000 pieces
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp22 TYPE zabapdoc_cl_adoc_sap=>ty_legacy_items.
    CLEAR temp22.
    DATA temp23 LIKE LINE OF temp22.
    temp23-vbeln = h-number.
    temp23-posnr = `10`.
    temp23-fkimg = 3000000.
    temp23-netwr = 1.
    temp23-waerk = h-currency.
    temp23-vrkme = `ST`.
    temp23-vat_category = `S`.
    temp23-vat_rate = 19.
    INSERT temp23 INTO TABLE temp22.
    DATA rows LIKE temp22.
    rows = temp22.
    DATA temp24 TYPE zabapdoc_cl_adoc_sap=>ty_units.
    CLEAR temp24.
    DATA temp25 LIKE LINE OF temp24.
    temp25-source = `ST`.
    temp25-code = `C62`.
    INSERT temp25 INTO TABLE temp24.
    DATA units LIKE temp24.
    units = temp24.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    DATA line TYPE zabapdoc_cl_adoc_einv=>ty_s_line.
    FIELD-SYMBOLS <temp1> LIKE LINE OF r-invoice-t_line.
    DATA temp2 LIKE sy-tabix.
    temp2 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp1>.
    sy-tabix = temp2.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    line = <temp1>.
    cl_abap_unit_assert=>assert_equals( act = line-net_amount exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = line-quantity exp = 3000000 ).
    cl_abap_unit_assert=>assert_equals( act = line-net_price exp = `0.000333` ).
    cl_abap_unit_assert=>assert_equals( act = line-price_base_quantity exp = 1000 ).
    cl_abap_unit_assert=>assert_equals( act = line-price_base_unit exp = `C62` ).
    " a price that does is left as it is
    FIELD-SYMBOLS <temp26> LIKE LINE OF rows.
    DATA temp27 LIKE sy-tabix.
    temp27 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp26>.
    sy-tabix = temp27.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp26>-fkimg = 3.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    FIELD-SYMBOLS <temp28> LIKE LINE OF r-invoice-t_line.
    DATA temp29 LIKE sy-tabix.
    temp29 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp28>.
    sy-tabix = temp29.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp28>-net_price exp = `0.333333` ).
    FIELD-SYMBOLS <temp30> LIKE LINE OF r-invoice-t_line.
    DATA temp31 LIKE sy-tabix.
    temp31 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp30>.
    sy-tabix = temp31.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_initial( <temp30>-price_base_quantity ).
  ENDMETHOD.

  METHOD price_of_the_whole_quantity.
    " no power of ten is enough: the net amount is the price of the whole quantity
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp32 TYPE zabapdoc_cl_adoc_sap=>ty_legacy_items.
    CLEAR temp32.
    DATA temp33 LIKE LINE OF temp32.
    temp33-vbeln = h-number.
    temp33-posnr = `10`.
    temp33-fkimg = `7000000000`.
    temp33-netwr = `99999999.99`.
    temp33-waerk = h-currency.
    temp33-vrkme = `ST`.
    temp33-vat_category = `S`.
    temp33-vat_rate = 19.
    INSERT temp33 INTO TABLE temp32.
    DATA rows LIKE temp32.
    rows = temp32.
    DATA temp34 TYPE zabapdoc_cl_adoc_sap=>ty_units.
    CLEAR temp34.
    DATA temp35 LIKE LINE OF temp34.
    temp35-source = `ST`.
    temp35-code = `C62`.
    INSERT temp35 INTO TABLE temp34.
    DATA units LIKE temp34.
    units = temp34.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    FIELD-SYMBOLS <temp36> LIKE LINE OF r-invoice-t_line.
    DATA temp37 LIKE sy-tabix.
    temp37 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp36>.
    sy-tabix = temp37.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp36>-net_amount exp = `99999999.99` ).
    " the XML has the base quantity: a reader of it comes to the same amount
    DATA parsed TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    parsed = zabapdoc_cl_adoc_einv=>read( zabapdoc_cl_adoc_einv=>write(
      invoice = r-invoice
      profile = zabapdoc_cl_adoc_einv=>profiles-en16931 ) ).
    FIELD-SYMBOLS <temp38> LIKE LINE OF parsed-t_line.
    DATA temp39 LIKE sy-tabix.
    temp39 = sy-tabix.
    READ TABLE parsed-t_line INDEX 1 ASSIGNING <temp38>.
    sy-tabix = temp39.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp38>-price_base_quantity exp = `7000000000` ).
    parsed = zabapdoc_cl_adoc_einv=>calculate( parsed ).
    FIELD-SYMBOLS <temp40> LIKE LINE OF parsed-t_line.
    DATA temp41 LIKE sy-tabix.
    temp41 = sy-tabix.
    READ TABLE parsed-t_line INDEX 1 ASSIGNING <temp40>.
    sy-tabix = temp41.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp40>-net_amount exp = `99999999.99` ).
  ENDMETHOD.

  METHOD price_base_of_a_position.
    " the pricing unit of a condition: 4.50 for 100 pieces
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA temp42 TYPE zabapdoc_cl_adoc_sap=>ty_positions.
    CLEAR temp42.
    DATA temp43 LIKE LINE OF temp42.
    temp43-document = h-order_ref.
    temp43-position = `000010`.
    temp43-currency = h-currency.
    temp43-quantity = 250.
    temp43-net_price = `4.50`.
    temp43-price_base = 100.
    temp43-iso_unit = `C62`.
    temp43-vat_category = `S`.
    temp43-vat_rate = 19.
    INSERT temp43 INTO TABLE temp42.
    DATA rows LIKE temp42.
    rows = temp42.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    FIELD-SYMBOLS <temp44> LIKE LINE OF r-invoice-t_line.
    DATA temp45 LIKE sy-tabix.
    temp45 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp44>.
    sy-tabix = temp45.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp44>-net_amount exp = `11.25` ).
    FIELD-SYMBOLS <temp46> LIKE LINE OF r-invoice-t_line.
    DATA temp47 LIKE sy-tabix.
    temp47 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp46>.
    sy-tabix = temp47.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp46>-price_base_quantity exp = 100 ).
    FIELD-SYMBOLS <temp48> LIKE LINE OF rows.
    DATA temp49 LIKE sy-tabix.
    temp49 = sy-tabix.
    READ TABLE rows INDEX 1 ASSIGNING <temp48>.
    sy-tabix = temp49.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp48>-price_base = -1.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*row 1` ).
  ENDMETHOD.

  METHOD header_adjustment.
    " an allowance of the header would change the amount that was billed
    DATA h TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    h = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    DATA temp50 TYPE zabapdoc_cl_adoc_einv=>ty_t_allowance_charge.
    CLEAR temp50.
    DATA temp51 LIKE LINE OF temp50.
    temp51-amount = 5.
    temp51-vat_category = `S`.
    temp51-vat_rate = 19.
    INSERT temp51 INTO TABLE temp50.
    h-t_allowance_charge = temp50.
    DATA temp52 TYPE zabapdoc_cl_adoc_sap=>ty_legacy_items.
    CLEAR temp52.
    DATA temp53 LIKE LINE OF temp52.
    temp53-vbeln = h-number.
    temp53-posnr = `10`.
    temp53-fkimg = 2.
    temp53-netwr = 30.
    temp53-waerk = h-currency.
    temp53-vrkme = `ST`.
    temp53-vat_category = `S`.
    temp53-vat_rate = 19.
    INSERT temp53 INTO TABLE temp52.
    DATA rows LIKE temp52.
    rows = temp52.
    DATA temp54 TYPE zabapdoc_cl_adoc_sap=>ty_units.
    CLEAR temp54.
    DATA temp55 LIKE LINE OF temp54.
    temp55-source = `ST`.
    temp55-code = `C62`.
    INSERT temp55 INTO TABLE temp54.
    DATA units LIKE temp54.
    units = temp54.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*without additional adjustments` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_reader DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zabapdoc_if_adoc_sap_bill.
    DATA document TYPE zabapdoc_if_adoc_sap_bill=>ty_s_vbrk.
    DATA items TYPE zabapdoc_if_adoc_sap_bill=>ty_t_vbrp.
    DATA failure TYPE string.
    DATA asked TYPE string.
ENDCLASS.
CLASS ltcl_reader IMPLEMENTATION.
  METHOD zabapdoc_if_adoc_sap_bill~read.
    CLEAR: es_vbrk, et_vbrp, ev_is_error, et_bapiret.
    asked = iv_vbeln.
    IF failure IS NOT INITIAL.
      ev_is_error = abap_true.
      DATA temp56 TYPE bapiret2.
      CLEAR temp56.
      temp56-type = 'E'.
      temp56-message = failure.
      INSERT temp56 INTO TABLE et_bapiret.
      RETURN.
    ENDIF.
    es_vbrk = document.
    et_vbrp = items.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_contract DEFINITION DEFERRED.
CLASS zabapdoc_cl_adoc_sap DEFINITION LOCAL FRIENDS ltcl_contract.
CLASS ltcl_contract DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA header TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice.
    DATA reader TYPE REF TO ltcl_reader.
    DATA units TYPE zabapdoc_cl_adoc_sap=>ty_units.
    DATA taxes TYPE zabapdoc_cl_adoc_sap=>ty_taxes.
    METHODS setup.
    METHODS reads_and_maps FOR TESTING.
    METHODS passes_the_reader_error FOR TESTING.
    METHODS rejects_cancelled_and_foreign FOR TESTING.
    METHODS rejects_a_foreign_item FOR TESTING.
    METHODS rejects_a_cancellation FOR TESTING.
    METHODS needs_the_type_of_a_credit FOR TESTING.
    METHODS needs_tax_data_per_item FOR TESTING.
    METHODS needs_a_reader FOR TESTING.
    METHODS currency_without_decimals FOR TESTING.
    METHODS currency_with_three_decimals FOR TESTING.
    METHODS stored_rows FOR TESTING.
    METHODS rejects_pro_forma FOR TESTING.
    METHODS compares_the_net_value FOR TESTING.
    METHODS material_without_zeros FOR TESTING.
    METHODS teardown.
ENDCLASS.
CLASS ltcl_contract IMPLEMENTATION.
  METHOD setup.
    " the currencies of the system: the transpiled run has no TCURX
    DATA temp57 LIKE zabapdoc_cl_adoc_sap=>gt_currency.
    CLEAR temp57.
    DATA temp58 LIKE LINE OF temp57.
    temp58-currency = `EUR`.
    temp58-decimals = 2.
    INSERT temp58 INTO TABLE temp57.
    temp58-currency = `JPY`.
    temp58-decimals = 0.
    INSERT temp58 INTO TABLE temp57.
    temp58-currency = `KWD`.
    temp58-decimals = 3.
    INSERT temp58 INTO TABLE temp57.
    zabapdoc_cl_adoc_sap=>gt_currency = temp57.
    header = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR header-t_allowance_charge.
    header-number = `90000001`.
    CREATE OBJECT reader.
    CLEAR reader->document.
    reader->document-vbeln = `0090000001`.
    reader->document-waerk = header-currency.
    DATA temp59 TYPE zabapdoc_if_adoc_sap_bill=>ty_t_vbrp.
    CLEAR temp59.
    DATA temp60 LIKE LINE OF temp59.
    temp60-vbeln = `0090000001`.
    temp60-posnr = `000010`.
    temp60-matnr = `PUMP`.
    temp60-arktx = `Pump`.
    temp60-fkimg = 2.
    temp60-vrkme = `ST`.
    temp60-netwr = 30.
    INSERT temp60 INTO TABLE temp59.
    temp60-vbeln = `0090000001`.
    temp60-posnr = `000020`.
    temp60-matnr = `SEAL`.
    temp60-arktx = `Seal`.
    temp60-fkimg = 4.
    temp60-vrkme = `ST`.
    temp60-netwr = 20.
    INSERT temp60 INTO TABLE temp59.
    reader->items = temp59.
    DATA temp61 TYPE zabapdoc_cl_adoc_sap=>ty_units.
    CLEAR temp61.
    DATA temp62 LIKE LINE OF temp61.
    temp62-source = `ST`.
    temp62-code = `C62`.
    INSERT temp62 INTO TABLE temp61.
    units = temp61.
    DATA temp63 TYPE zabapdoc_cl_adoc_sap=>ty_taxes.
    CLEAR temp63.
    DATA temp64 LIKE LINE OF temp63.
    temp64-posnr = `000010`.
    temp64-vat_category = `S`.
    temp64-vat_rate = 19.
    INSERT temp64 INTO TABLE temp63.
    temp64-posnr = `000020`.
    temp64-vat_category = `S`.
    temp64-vat_rate = 19.
    INSERT temp64 INTO TABLE temp63.
    taxes = temp63.
  ENDMETHOD.

  METHOD reads_and_maps.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = reader->asked exp = `90000001` ).
    cl_abap_unit_assert=>assert_equals( act = lines( r-invoice-t_line ) exp = 2 ).
    FIELD-SYMBOLS <temp65> LIKE LINE OF r-invoice-t_line.
    DATA temp66 LIKE sy-tabix.
    temp66 = sy-tabix.
    READ TABLE r-invoice-t_line WITH KEY id = `000020` ASSIGNING <temp65>.
    sy-tabix = temp66.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp65>-seller_item_id exp = `SEAL` ).
    FIELD-SYMBOLS <temp67> LIKE LINE OF r-invoice-t_line.
    DATA temp68 LIKE sy-tabix.
    temp68 = sy-tabix.
    READ TABLE r-invoice-t_line WITH KEY id = `000020` ASSIGNING <temp67>.
    sy-tabix = temp68.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp67>-unit exp = `C62` ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `59.50` ).
  ENDMETHOD.

  METHOD passes_the_reader_error.
    reader->failure = `No authorization for sales organization 1000`.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*No authorization for sales organization 1000` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD rejects_cancelled_and_foreign.
    reader->document-fksto = 'X'.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    CLEAR reader->document-fksto.
    reader->document-vbeln = `0090000002`.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    reader->document-vbeln = `0090000001`.
    CLEAR reader->items.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD rejects_a_foreign_item.
    " an item of another billing document is an error, as in from_vbrp
    FIELD-SYMBOLS <temp69> LIKE LINE OF reader->items.
    DATA temp70 LIKE sy-tabix.
    temp70 = sy-tabix.
    READ TABLE reader->items INDEX 2 ASSIGNING <temp69>.
    sy-tabix = temp70.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp69>-vbeln = `0090000002`.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*000020*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD rejects_a_cancellation.
    " the document that cancels another one: FKSTO stands on the cancelled one only
    reader->document-sfakn = `0090000000`.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*cancellation*` ).
    CLEAR reader->document-sfakn.
    reader->document-vbtyp = 'N'.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*cancellation*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD needs_the_type_of_a_credit.
    " a credit memo under the type of an invoice would bill what it gives back
    reader->document-vbtyp = 'O'.
    header-type_code = `380`.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*credit memo*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
    header-type_code = `381`.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = lines( r-invoice-t_line ) exp = 2 ).
  ENDMETHOD.

  METHOD needs_tax_data_per_item.
    DELETE taxes WHERE posnr = `000020`.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*000020*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD needs_a_reader.
    CLEAR reader.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
  ENDMETHOD.

  METHOD teardown.
    CLEAR zabapdoc_cl_adoc_sap=>gt_currency.
  ENDMETHOD.

  METHOD currency_without_decimals.
    " VBRP holds 3000 JPY as 30.00
    header-currency = `JPY`.
    reader->document-waerk = 'JPY'.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    FIELD-SYMBOLS <temp71> LIKE LINE OF r-invoice-t_line.
    DATA temp72 LIKE sy-tabix.
    temp72 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp71>.
    sy-tabix = temp72.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp71>-net_amount exp = 3000 ).
    FIELD-SYMBOLS <temp73> LIKE LINE OF r-invoice-t_line.
    DATA temp74 LIKE sy-tabix.
    temp74 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp73>.
    sy-tabix = temp74.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp73>-net_price exp = 1500 ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 5000 ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = 5950 ).
  ENDMETHOD.

  METHOD currency_with_three_decimals.
    " VBRP holds 3.000 KWD as 30.00, and 2.005 KWD as 20.05: an invoice has no third decimal
    header-currency = `KWD`.
    reader->document-waerk = 'KWD'.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 5 ).
    FIELD-SYMBOLS <temp75> LIKE LINE OF reader->items.
    DATA temp76 LIKE sy-tabix.
    temp76 = sy-tabix.
    READ TABLE reader->items INDEX 2 ASSIGNING <temp75>.
    sy-tabix = temp76.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp75>-netwr = `20.05`.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*000020*2 decimals*KWD*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD rejects_pro_forma.
    reader->document-vbtyp = 'U'.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*pro forma*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD compares_the_net_value.
    " VBRK-NETWR is the sum of the items
    reader->document-netwr = 50.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    " 30 less a return item of 20
    reader->document-netwr = 10.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*do not add up*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD material_without_zeros.
    " the table has a numeric material number with leading zeros, one with letters as it is
    FIELD-SYMBOLS <temp77> LIKE LINE OF reader->items.
    DATA temp78 LIKE sy-tabix.
    temp78 = sy-tabix.
    READ TABLE reader->items INDEX 1 ASSIGNING <temp77>.
    sy-tabix = temp78.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp77>-matnr = `000000000000001234`.
    FIELD-SYMBOLS <temp79> LIKE LINE OF reader->items.
    DATA temp80 LIKE sy-tabix.
    temp80 = sy-tabix.
    READ TABLE reader->items INDEX 2 ASSIGNING <temp79>.
    sy-tabix = temp80.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    <temp79>-matnr = `00A7`.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    FIELD-SYMBOLS <temp81> LIKE LINE OF r-invoice-t_line.
    DATA temp82 LIKE sy-tabix.
    temp82 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 1 ASSIGNING <temp81>.
    sy-tabix = temp82.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp81>-seller_item_id exp = `1234` ).
    FIELD-SYMBOLS <temp83> LIKE LINE OF r-invoice-t_line.
    DATA temp84 LIKE sy-tabix.
    temp84 = sy-tabix.
    READ TABLE r-invoice-t_line INDEX 2 ASSIGNING <temp83>.
    sy-tabix = temp84.
    IF sy-subrc <> 0.
      ASSERT 1 = 0.
    ENDIF.
    cl_abap_unit_assert=>assert_equals( act = <temp83>-seller_item_id exp = `00A7` ).
  ENDMETHOD.

  METHOD stored_rows.
    " rows of from_vbrp are taken as they are, unless the caller says they are those of the table
    header-currency = `JPY`.
    DATA temp85 TYPE zabapdoc_cl_adoc_sap=>ty_legacy_items.
    CLEAR temp85.
    DATA temp86 LIKE LINE OF temp85.
    temp86-vbeln = header-number.
    temp86-posnr = `10`.
    temp86-fkimg = 2.
    temp86-netwr = 30.
    temp86-waerk = `JPY`.
    temp86-vrkme = `ST`.
    temp86-vat_category = `S`.
    temp86-vat_rate = 10.
    INSERT temp86 INTO TABLE temp85.
    DATA rows LIKE temp85.
    rows = temp85.
    DATA r TYPE zabapdoc_cl_adoc_sap=>ty_result.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = header items = rows units = units ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 30 ).
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = header items = rows units = units stored = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 3000 ).
  ENDMETHOD.
ENDCLASS.
