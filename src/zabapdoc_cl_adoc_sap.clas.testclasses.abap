CLASS ltcl_test DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS map FOR TESTING.
    METHODS names_the_row FOR TESTING.
ENDCLASS.
CLASS ltcl_test IMPLEMENTATION.
  METHOD map.
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_positions( (
      document = h-order_ref position = `000010` currency = h-currency
      quantity = 2 net_price = 15 iso_unit = `C62` vat_category = `S` vat_rate = 19 description = `Test` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `35.70` ).
    rows[ 1 ]-currency = `USD`.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD names_the_row.
    " the message names the row that repeats a position, not the one it repeats
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(row) = VALUE zabapdoc_cl_adoc_sap=>ty_position(
      document = h-order_ref position = `000010` currency = h-currency
      quantity = 1 net_price = 15 iso_unit = `C62` vat_category = `S` vat_rate = 19 ).
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_positions( ( row ) ).
    row-position = `000020`.
    INSERT row INTO TABLE rows.
    row-position = `000010`.
    INSERT row INTO TABLE rows.
    DATA(r) = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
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

  METHOD unknown_unit.
    " the message names the row of the unit without a code
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_legacy_items(
      waerk = h-currency vbeln = h-number fkimg = 1 netwr = 10 vat_category = `S` vat_rate = 19
      ( posnr = `10` vrkme = `ST` ) ( posnr = `20` vrkme = `KAR` ) ).
    DATA(units) = VALUE zabapdoc_cl_adoc_sap=>ty_units( ( source = `H` code = `HUR` ) ( source = `ST` code = `C62` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*row 2` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD small_unit_price.
    " six decimals of a price per piece do not give the net amount back: the price is the one of 1000 pieces
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_legacy_items( ( vbeln = h-number posnr = `10`
      fkimg = 3000000 netwr = 1 waerk = h-currency vrkme = `ST` vat_category = `S` vat_rate = 19 ) ).
    DATA(units) = VALUE zabapdoc_cl_adoc_sap=>ty_units( ( source = `ST` code = `C62` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    DATA(line) = r-invoice-t_line[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = line-net_amount exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = line-quantity exp = 3000000 ).
    cl_abap_unit_assert=>assert_equals( act = line-net_price exp = `0.000333` ).
    cl_abap_unit_assert=>assert_equals( act = line-price_base_quantity exp = 1000 ).
    cl_abap_unit_assert=>assert_equals( act = line-price_base_unit exp = `C62` ).
    " a price that does is left as it is
    rows[ 1 ]-fkimg = 3.
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 1 ]-net_price exp = `0.333333` ).
    cl_abap_unit_assert=>assert_initial( r-invoice-t_line[ 1 ]-price_base_quantity ).
  ENDMETHOD.

  METHOD price_of_the_whole_quantity.
    " no power of ten is enough: the net amount is the price of the whole quantity
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_legacy_items( ( vbeln = h-number posnr = `10`
      fkimg = `7000000000` netwr = `99999999.99` waerk = h-currency vrkme = `ST` vat_category = `S` vat_rate = 19 ) ).
    DATA(units) = VALUE zabapdoc_cl_adoc_sap=>ty_units( ( source = `ST` code = `C62` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 1 ]-net_amount exp = `99999999.99` ).
    " the XML has the base quantity: a reader of it comes to the same amount
    DATA(parsed) = zabapdoc_cl_adoc_einv=>read( zabapdoc_cl_adoc_einv=>write(
      invoice = r-invoice
      profile = zabapdoc_cl_adoc_einv=>profiles-en16931 ) ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_line[ 1 ]-price_base_quantity exp = `7000000000` ).
    parsed = zabapdoc_cl_adoc_einv=>calculate( parsed ).
    cl_abap_unit_assert=>assert_equals( act = parsed-t_line[ 1 ]-net_amount exp = `99999999.99` ).
  ENDMETHOD.

  METHOD price_base_of_a_position.
    " the pricing unit of a condition: 4.50 for 100 pieces
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_positions( (
      document = h-order_ref position = `000010` currency = h-currency quantity = 250
      net_price = `4.50` price_base = 100 iso_unit = `C62` vat_category = `S` vat_rate = 19 ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 1 ]-net_amount exp = `11.25` ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 1 ]-price_base_quantity exp = 100 ).
    rows[ 1 ]-price_base = -1.
    r = zabapdoc_cl_adoc_sap=>map( header = h positions = rows ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*row 1` ).
  ENDMETHOD.

  METHOD header_adjustment.
    " an allowance of the header would change the amount that was billed
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    h-t_allowance_charge = VALUE #( ( amount = 5 vat_category = `S` vat_rate = 19 ) ).
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_legacy_items( ( vbeln = h-number posnr = `10`
      fkimg = 2 netwr = 30 waerk = h-currency vrkme = `ST` vat_category = `S` vat_rate = 19 ) ).
    DATA(units) = VALUE zabapdoc_cl_adoc_sap=>ty_units( ( source = `ST` code = `C62` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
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
      INSERT VALUE #( type = 'E' message = failure ) INTO TABLE et_bapiret.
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
    zabapdoc_cl_adoc_sap=>gt_currency = VALUE #(
      ( currency = `EUR` decimals = 2 ) ( currency = `JPY` decimals = 0 ) ( currency = `KWD` decimals = 3 ) ).
    header = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR header-t_allowance_charge.
    header-number = `90000001`.
    reader = NEW #( ).
    reader->document = VALUE #( vbeln = `0090000001` waerk = header-currency ).
    reader->items = VALUE #(
      ( vbeln = `0090000001` posnr = `000010` matnr = `PUMP` arktx = `Pump` fkimg = 2 vrkme = `ST` netwr = 30 )
      ( vbeln = `0090000001` posnr = `000020` matnr = `SEAL` arktx = `Seal` fkimg = 4 vrkme = `ST` netwr = 20 ) ).
    units = VALUE #( ( source = `ST` code = `C62` ) ).
    taxes = VALUE #( ( posnr = `000010` vat_category = `S` vat_rate = 19 )
                     ( posnr = `000020` vat_category = `S` vat_rate = 19 ) ).
  ENDMETHOD.

  METHOD reads_and_maps.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = reader->asked exp = `90000001` ).
    cl_abap_unit_assert=>assert_equals( act = lines( r-invoice-t_line ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ id = `000020` ]-seller_item_id exp = `SEAL` ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ id = `000020` ]-unit exp = `C62` ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = `59.50` ).
  ENDMETHOD.

  METHOD passes_the_reader_error.
    reader->failure = `No authorization for sales organization 1000`.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*No authorization for sales organization 1000` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD rejects_cancelled_and_foreign.
    reader->document-fksto = 'X'.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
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
    reader->items[ 2 ]-vbeln = `0090000002`.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*000020*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD rejects_a_cancellation.
    " the document that cancels another one: FKSTO stands on the cancelled one only
    reader->document-sfakn = `0090000000`.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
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
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*credit memo*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
    header-type_code = `381`.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = lines( r-invoice-t_line ) exp = 2 ).
  ENDMETHOD.

  METHOD needs_tax_data_per_item.
    DELETE taxes WHERE posnr = `000020`.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*000020*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD needs_a_reader.
    CLEAR reader.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_not_initial( r-error ).
  ENDMETHOD.

  METHOD teardown.
    CLEAR zabapdoc_cl_adoc_sap=>gt_currency.
  ENDMETHOD.

  METHOD currency_without_decimals.
    " VBRP holds 3000 JPY as 30.00
    header-currency = `JPY`.
    reader->document-waerk = 'JPY'.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 1 ]-net_amount exp = 3000 ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 1 ]-net_price exp = 1500 ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 5000 ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-due exp = 5950 ).
  ENDMETHOD.

  METHOD currency_with_three_decimals.
    " VBRP holds 3.000 KWD as 30.00, and 2.005 KWD as 20.05: an invoice has no third decimal
    header-currency = `KWD`.
    reader->document-waerk = 'KWD'.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 5 ).
    reader->items[ 2 ]-netwr = `20.05`.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*000020*2 decimals*KWD*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD rejects_pro_forma.
    reader->document-vbtyp = 'U'.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*pro forma*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD compares_the_net_value.
    " VBRK-NETWR is the sum of the items
    reader->document-netwr = 50.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_initial( r-error ).
    " 30 less a return item of 20
    reader->document-netwr = 10.
    r = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `*do not add up*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
  ENDMETHOD.

  METHOD material_without_zeros.
    " the table has a numeric material number with leading zeros, one with letters as it is
    reader->items[ 1 ]-matnr = `000000000000001234`.
    reader->items[ 2 ]-matnr = `00A7`.
    DATA(r) = zabapdoc_cl_adoc_sap=>from_billing( header = header reader = reader units = units taxes = taxes ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 1 ]-seller_item_id exp = `1234` ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-t_line[ 2 ]-seller_item_id exp = `00A7` ).
  ENDMETHOD.

  METHOD stored_rows.
    " rows of from_vbrp are taken as they are, unless the caller says they are those of the table
    header-currency = `JPY`.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_legacy_items( ( vbeln = header-number posnr = `10`
      fkimg = 2 netwr = 30 waerk = `JPY` vrkme = `ST` vat_category = `S` vat_rate = 10 ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>from_vbrp( header = header items = rows units = units ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 30 ).
    r = zabapdoc_cl_adoc_sap=>from_vbrp( header = header items = rows units = units stored = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = r-invoice-totals-net_total exp = 3000 ).
  ENDMETHOD.
ENDCLASS.
