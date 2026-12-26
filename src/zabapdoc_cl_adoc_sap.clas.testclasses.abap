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
    METHODS precision_loss FOR TESTING.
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

  METHOD precision_loss.
    " a unit price of six decimals does not give the net amount back
    DATA(h) = zabapdoc_cl_adoc_einv_demo=>invoice( ).
    CLEAR h-t_allowance_charge.
    DATA(rows) = VALUE zabapdoc_cl_adoc_sap=>ty_legacy_items( ( vbeln = h-number posnr = `10`
      fkimg = 3000000 netwr = 1 waerk = h-currency vrkme = `ST` vat_category = `S` vat_rate = 19 ) ).
    DATA(units) = VALUE zabapdoc_cl_adoc_sap=>ty_units( ( source = `ST` code = `C62` ) ).
    DATA(r) = zabapdoc_cl_adoc_sap=>from_vbrp( header = h items = rows units = units ).
    cl_abap_unit_assert=>assert_char_cp( act = r-error exp = `Price precision loss*` ).
    cl_abap_unit_assert=>assert_initial( r-invoice ).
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
ENDCLASS.
CLASS ltcl_contract IMPLEMENTATION.
  METHOD setup.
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
ENDCLASS.
