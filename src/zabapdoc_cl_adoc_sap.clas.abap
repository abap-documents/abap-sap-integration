CLASS zabapdoc_cl_adoc_sap DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_position,
             document     TYPE string,
             position     TYPE string,
             material     TYPE string,
             description  TYPE string,
             quantity     TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             iso_unit     TYPE string,
             net_price    TYPE zabapdoc_cl_adoc_einv=>ty_price,
             currency     TYPE string,
             vat_category TYPE string,
             vat_rate     TYPE p LENGTH 6 DECIMALS 2,
             price_base   TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
           END OF ty_position,
           ty_positions TYPE STANDARD TABLE OF ty_position WITH DEFAULT KEY,
           BEGIN OF ty_result,
             error   TYPE string,
             invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice,
           END OF ty_result.
    TYPES: BEGIN OF ty_api_item,
             billingdocument         TYPE string,
             billingdocumentitem     TYPE string,
             material                TYPE string,
             billingdocumentitemtext TYPE string,
             billingquantity         TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             billingquantityunit     TYPE string,
             netamount               TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             transactioncurrency     TYPE string,
             vat_category            TYPE string,
             vat_rate                TYPE p LENGTH 6 DECIMALS 2,
           END OF ty_api_item,
           ty_api_items TYPE STANDARD TABLE OF ty_api_item WITH DEFAULT KEY,
           BEGIN OF ty_legacy,
             vbeln        TYPE string,
             posnr        TYPE string,
             matnr        TYPE string,
             arktx        TYPE string,
             fkimg        TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             vrkme        TYPE string,
             netwr        TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             waerk        TYPE string,
             vat_category TYPE string,
             vat_rate     TYPE p LENGTH 6 DECIMALS 2,
           END OF ty_legacy,
           ty_legacy_items TYPE STANDARD TABLE OF ty_legacy WITH DEFAULT KEY,
           BEGIN OF ty_unit,
             source TYPE string,
             code   TYPE string,
           END OF ty_unit,
           ty_units TYPE SORTED TABLE OF ty_unit WITH UNIQUE KEY source.
    TYPES: BEGIN OF ty_tax,
             posnr        TYPE n LENGTH 6,
             vat_category TYPE string,
             vat_rate     TYPE p LENGTH 6 DECIMALS 2,
           END OF ty_tax,
           ty_taxes TYPE SORTED TABLE OF ty_tax WITH UNIQUE KEY posnr.

    "! Map the billing items of an OData projection. The header number is the billing document.
    CLASS-METHODS from_api
      IMPORTING
        header        TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
        items         TYPE ty_api_items
        units         TYPE ty_units
      RETURNING
        VALUE(result) TYPE ty_result.

    "! Map rows with the fields of VBRP. The checks are those of from_api.
    "! @parameter stored | abap_true: netwr is what the table holds, with the decimal point shifted for JPY or KWD
    CLASS-METHODS from_vbrp
      IMPORTING
        header        TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
        items         TYPE ty_legacy_items
        units         TYPE ty_units
        stored        TYPE abap_bool DEFAULT abap_false
      RETURNING
        VALUE(result) TYPE ty_result.

    "! Read the billing document of the header number through a reader and map it.
    "! The reader returns the amounts as VBRP stores them; they are converted here.
    CLASS-METHODS from_billing
      IMPORTING
        header        TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
        reader        TYPE REF TO zabapdoc_if_adoc_sap_bill
        units         TYPE ty_units
        taxes         TYPE ty_taxes
      RETURNING
        VALUE(result) TYPE ty_result.

    "! Map positions with agreed unit prices and recalculate the totals. Check error before using invoice.
    CLASS-METHODS map
      IMPORTING
        header        TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
        positions     TYPE ty_positions
      RETURNING
        VALUE(result) TYPE ty_result.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_currency,
             currency TYPE string,
             decimals TYPE i,
           END OF ty_currency.
    "! The currencies asked for so far
    CLASS-DATA gt_currency TYPE SORTED TABLE OF ty_currency WITH UNIQUE KEY currency.

    "! The decimals of a currency on this system (table TCURX), 2 for one without an entry
    CLASS-METHODS decimals_of
      IMPORTING
        currency      TYPE string
      RETURNING
        VALUE(result) TYPE i.

    "! The price of an item: per unit, or for a base quantity where that price does not give the net amount back
    CLASS-METHODS set_price
      IMPORTING
        amount   TYPE zabapdoc_cl_adoc_einv=>ty_amount
      CHANGING
        position TYPE ty_position.
ENDCLASS.

CLASS zabapdoc_cl_adoc_sap IMPLEMENTATION.
  METHOD map.
    IF header-order_ref IS INITIAL OR header-currency IS INITIAL OR positions IS INITIAL.
      result-error = `Order reference, currency and items are required`.
      RETURN.
    ENDIF.
    DATA invoice LIKE header.
    invoice = header.
    CLEAR invoice-t_line.
    DATA row LIKE LINE OF positions.
    LOOP AT positions INTO row.
      DATA temp79 LIKE sy-subrc.
      DATA temp80 LIKE sy-tabix.
      IF NOT ( row-document <> header-order_ref ) AND NOT ( row-currency <> header-currency ) AND NOT ( row-position IS INITIAL ) AND NOT ( row-quantity <= 0 ) AND NOT ( row-iso_unit IS INITIAL ) AND NOT ( row-net_price < 0 ) AND NOT ( row-vat_category IS INITIAL ) AND NOT ( row-price_base < 0 ).
        temp80 = sy-tabix.
        READ TABLE invoice-t_line WITH KEY id = row-position TRANSPORTING NO FIELDS.
        temp79 = sy-subrc.
        sy-tabix = temp80.
      ENDIF.
      IF row-document <> header-order_ref OR row-currency <> header-currency OR row-position IS INITIAL
          OR row-quantity <= 0 OR row-iso_unit IS INITIAL OR row-net_price < 0 OR row-vat_category IS INITIAL
          OR row-price_base < 0
          OR temp79 = 0.
        result-error = |Invalid or duplicate position at row { sy-tabix }|.
        RETURN.
      ENDIF.
      DATA temp81 TYPE zabapdoc_cl_adoc_einv=>ty_s_line.
      CLEAR temp81.
      temp81-id = row-position.
      temp81-seller_item_id = row-material.
      temp81-name = row-description.
      temp81-quantity = row-quantity.
      temp81-unit = row-iso_unit.
      temp81-net_price = row-net_price.
      temp81-vat_category = row-vat_category.
      temp81-vat_rate = row-vat_rate.
      temp81-price_base_quantity = row-price_base.
      DATA temp3 TYPE zabapdoc_cl_adoc_einv=>ty_s_line-price_base_unit.
      IF row-price_base IS NOT INITIAL.
        temp3 = row-iso_unit.
      ELSE.
        CLEAR temp3.
      ENDIF.
      temp81-price_base_unit = temp3.
      INSERT temp81 INTO TABLE invoice-t_line.
    ENDLOOP.
    result-invoice = zabapdoc_cl_adoc_einv=>calculate( invoice ).
  ENDMETHOD.

  METHOD from_vbrp.
    TYPES ty_exact TYPE p LENGTH 16 DECIMALS 7.
    DATA rows LIKE items.
    rows = items.
    IF stored = abap_true.
      FIELD-SYMBOLS <row> LIKE LINE OF rows.
      LOOP AT rows ASSIGNING <row>.
        " the table has two decimals for every currency: 1000 JPY stand there as 10.00
        DATA temp82 TYPE ty_exact.
        temp82 = <row>-netwr * 100.
        DATA exact LIKE temp82.
        exact = temp82.
        DO decimals_of( <row>-waerk ) TIMES.
          exact = exact / 10.
        ENDDO.
        <row>-netwr = exact.
        IF <row>-netwr <> exact.
          result-error = |Item { <row>-posnr }: an invoice has 2 decimals, the amount in { <row>-waerk } needs more|.
          RETURN.
        ENDIF.
      ENDLOOP.
    ENDIF.
    DATA temp83 TYPE ty_api_items.
    CLEAR temp83.
    DATA item LIKE LINE OF rows.
    LOOP AT rows INTO item.
      DATA temp84 LIKE LINE OF temp83.
      temp84-billingdocument = item-vbeln.
      temp84-billingdocumentitem = item-posnr.
      temp84-material = item-matnr.
      temp84-billingdocumentitemtext = item-arktx.
      temp84-billingquantity = item-fkimg.
      temp84-billingquantityunit = item-vrkme.
      temp84-netamount = item-netwr.
      temp84-transactioncurrency = item-waerk.
      temp84-vat_category = item-vat_category.
      temp84-vat_rate = item-vat_rate.
      INSERT temp84 INTO TABLE temp83.
    ENDLOOP.
    DATA api LIKE temp83.
    api = temp83.
    result = from_api( header = header items = api units = units ).
  ENDMETHOD.

  METHOD from_billing.
    DATA items TYPE ty_legacy_items.
    IF reader IS NOT BOUND OR header-number IS INITIAL.
      result-error = `Supply a billing reader and a billing number`.
      RETURN.
    ENDIF.
    DATA document TYPE zabapdoc_if_adoc_sap_bill=>ty_s_vbrk.
    DATA rows TYPE zabapdoc_if_adoc_sap_bill=>ty_t_vbrp.
    DATA failed TYPE abap_bool.
    DATA messages TYPE bapirettab.
    reader->read(
      EXPORTING
        iv_vbeln    = header-number
      IMPORTING
        es_vbrk     = document
        et_vbrp     = rows
        ev_is_error = failed
        et_bapiret  = messages ).
    IF failed = abap_true.
      result-error = |Billing document { header-number } could not be read|.
      DATA message LIKE LINE OF messages.
      LOOP AT messages INTO message WHERE type = 'E' OR type = 'A' OR type = 'X'.
        result-error = |{ result-error }: { message-message }|.
        EXIT.
      ENDLOOP.
      RETURN.
    ENDIF.
    DATA expected LIKE header-number.
    expected = header-number.
    DATA temp85 TYPE string.
    temp85 = document-vbeln.
    DATA found LIKE temp85.
    found = temp85.
    SHIFT expected LEFT DELETING LEADING `0`.
    SHIFT found LEFT DELETING LEADING `0`.
    IF found <> expected OR rows IS INITIAL OR document-fksto IS NOT INITIAL.
      result-error = |Billing document { header-number } is missing, cancelled or has no items|.
      RETURN.
    ENDIF.
    " the document that cancels another one is no invoice, and a credit memo is one
    " with the opposite sign: its amounts are positive in VBRP too
    IF document-sfakn IS NOT INITIAL OR document-vbtyp = 'N' OR document-vbtyp = 'S'.
      result-error = |Billing document { header-number } is the cancellation of another one|.
      RETURN.
    ENDIF.
    IF ( document-vbtyp = 'O' OR document-vbtyp = '6' ) AND header-type_code <> `381` AND header-type_code <> `261`.
      result-error = |Billing document { header-number } is a credit memo: |
        && |it needs a credit note type, not { header-type_code }|.
      RETURN.
    ENDIF.
    DATA row LIKE LINE OF rows.
    LOOP AT rows INTO row.
      found = row-vbeln.
      SHIFT found LEFT DELETING LEADING `0`.
      IF found <> expected.
        result-error = |Billing item { row-posnr } does not belong to billing document { header-number }|.
        RETURN.
      ENDIF.
      DATA tax TYPE zabapdoc_cl_adoc_sap=>ty_tax.
      READ TABLE taxes INTO tax WITH TABLE KEY posnr = row-posnr.
      IF sy-subrc <> 0.
        result-error = |No tax data for billing item { row-posnr }|.
        RETURN.
      ENDIF.
      DATA temp86 TYPE zabapdoc_cl_adoc_sap=>ty_legacy.
      CLEAR temp86.
      temp86-vbeln = header-number.
      temp86-posnr = row-posnr.
      temp86-matnr = row-matnr.
      temp86-arktx = row-arktx.
      temp86-fkimg = row-fkimg.
      temp86-vrkme = row-vrkme.
      temp86-netwr = row-netwr.
      temp86-waerk = document-waerk.
      temp86-vat_category = tax-vat_category.
      temp86-vat_rate = tax-vat_rate.
      INSERT temp86 INTO TABLE items.
    ENDLOOP.
    result = from_vbrp( header = header items = items units = units stored = abap_true ).
  ENDMETHOD.

  METHOD from_api.
    DATA rows TYPE ty_positions.
    IF header-number IS INITIAL OR header-t_allowance_charge IS NOT INITIAL.
      result-error = `Supply a billing number and a header without additional adjustments`.
      RETURN.
    ENDIF.
    DATA item LIKE LINE OF items.
    LOOP AT items INTO item.
      DATA temp87 LIKE sy-subrc.
      DATA temp88 LIKE sy-tabix.
      IF NOT ( item-billingdocument <> header-number ) AND NOT ( item-billingquantity <= 0 ) AND NOT ( item-netamount < 0 ).
        temp88 = sy-tabix.
        READ TABLE units WITH KEY source = item-billingquantityunit TRANSPORTING NO FIELDS.
        temp87 = sy-subrc.
        sy-tabix = temp88.
      ENDIF.
      IF item-billingdocument <> header-number OR item-billingquantity <= 0 OR item-netamount < 0
          OR NOT temp87 = 0.
        result-error = |Invalid billing item or unit at row { sy-tabix }|.
        RETURN.
      ENDIF.
      DATA temp89 TYPE ty_position.
      CLEAR temp89.
      temp89-document = header-order_ref.
      temp89-position = item-billingdocumentitem.
      temp89-material = item-material.
      temp89-description = item-billingdocumentitemtext.
      temp89-quantity = item-billingquantity.
      FIELD-SYMBOLS <temp4> LIKE LINE OF units.
      DATA temp5 LIKE sy-tabix.
      temp5 = sy-tabix.
      READ TABLE units WITH KEY source = item-billingquantityunit ASSIGNING <temp4>.
      sy-tabix = temp5.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      temp89-iso_unit = <temp4>-code.
      temp89-currency = item-transactioncurrency.
      temp89-vat_category = item-vat_category.
      temp89-vat_rate = item-vat_rate.
      DATA row LIKE temp89.
      row = temp89.
      set_price( EXPORTING amount = item-netamount CHANGING position = row ).
      INSERT row INTO TABLE rows.
    ENDLOOP.
    result = map( header = header positions = rows ).
    IF result-error IS NOT INITIAL.
      RETURN.
    ENDIF.
    LOOP AT items INTO item.
      FIELD-SYMBOLS <temp90> LIKE LINE OF result-invoice-t_line.
      DATA temp91 LIKE sy-tabix.
      temp91 = sy-tabix.
      READ TABLE result-invoice-t_line WITH KEY id = item-billingdocumentitem ASSIGNING <temp90>.
      sy-tabix = temp91.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      IF <temp90>-net_amount <> item-netamount.
        CLEAR result-invoice.
        result-error = |Price precision loss at item { item-billingdocumentitem }|.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_price.
    position-net_price = amount / position-quantity.
    DATA temp92 TYPE zabapdoc_cl_adoc_einv=>ty_amount.
    temp92 = position-net_price * position-quantity.
    DATA net LIKE temp92.
    net = temp92.
    IF net = amount.
      RETURN.
    ENDIF.
    position-price_base = 1.
    WHILE position-price_base < 10000.
      position-price_base = position-price_base * 10.
      position-net_price = amount * position-price_base / position-quantity.
      net = position-net_price * position-quantity / position-price_base.
      IF net = amount.
        RETURN.
      ENDIF.
    ENDWHILE.
    position-price_base = position-quantity.
    position-net_price = amount.
  ENDMETHOD.

  METHOD decimals_of.
    CONSTANTS probe TYPE p LENGTH 5 DECIMALS 2 VALUE '1.00'.
    DATA entry TYPE zabapdoc_cl_adoc_sap=>ty_currency.
    READ TABLE gt_currency INTO entry WITH TABLE KEY currency = currency.
    IF sy-subrc <> 0.
      " the option CURRENCY writes a number with the decimals of the currency
      DATA text TYPE string.
      text = |{ probe CURRENCY = currency NUMBER = RAW }|.
      entry-currency = currency.
      DATA point TYPE i.
      point = find( val = text sub = `.` ).
      IF point >= 0.
        entry-decimals = strlen( text ) - point - 1.
      ENDIF.
      INSERT entry INTO TABLE gt_currency.
    ENDIF.
    result = entry-decimals.
  ENDMETHOD.
ENDCLASS.
