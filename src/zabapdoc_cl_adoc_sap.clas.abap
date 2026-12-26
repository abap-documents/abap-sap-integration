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
           END OF ty_position,
           ty_positions TYPE STANDARD TABLE OF ty_position WITH EMPTY KEY,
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
           ty_api_items TYPE STANDARD TABLE OF ty_api_item WITH EMPTY KEY,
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
           ty_legacy_items TYPE STANDARD TABLE OF ty_legacy WITH EMPTY KEY,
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
    CLASS-METHODS from_vbrp
      IMPORTING
        header        TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
        items         TYPE ty_legacy_items
        units         TYPE ty_units
      RETURNING
        VALUE(result) TYPE ty_result.

    "! Read the billing document of the header number through a reader and map it.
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
ENDCLASS.

CLASS zabapdoc_cl_adoc_sap IMPLEMENTATION.
  METHOD map.
    IF header-order_ref IS INITIAL OR header-currency IS INITIAL OR positions IS INITIAL.
      result-error = `Order reference, currency and items are required`.
      RETURN.
    ENDIF.
    DATA(invoice) = header.
    CLEAR invoice-t_line.
    LOOP AT positions INTO DATA(row).
      IF row-document <> header-order_ref OR row-currency <> header-currency OR row-position IS INITIAL
          OR row-quantity <= 0 OR row-iso_unit IS INITIAL OR row-net_price < 0 OR row-vat_category IS INITIAL
          OR line_exists( invoice-t_line[ id = row-position ] ).
        result-error = |Invalid or duplicate position at row { sy-tabix }|.
        RETURN.
      ENDIF.
      INSERT VALUE #( id = row-position seller_item_id = row-material name = row-description
        quantity = row-quantity unit = row-iso_unit net_price = row-net_price
        vat_category = row-vat_category vat_rate = row-vat_rate ) INTO TABLE invoice-t_line.
    ENDLOOP.
    result-invoice = zabapdoc_cl_adoc_einv=>calculate( invoice ).
  ENDMETHOD.

  METHOD from_vbrp.
    DATA(api) = VALUE ty_api_items( FOR item IN items (
      billingdocument = item-vbeln billingdocumentitem = item-posnr material = item-matnr
      billingdocumentitemtext = item-arktx billingquantity = item-fkimg billingquantityunit = item-vrkme
      netamount = item-netwr transactioncurrency = item-waerk
      vat_category = item-vat_category vat_rate = item-vat_rate ) ).
    result = from_api( header = header items = api units = units ).
  ENDMETHOD.

  METHOD from_billing.
    DATA items TYPE ty_legacy_items.
    IF reader IS NOT BOUND OR header-number IS INITIAL.
      result-error = `Supply a billing reader and a billing number`.
      RETURN.
    ENDIF.
    reader->read(
      EXPORTING
        iv_vbeln    = header-number
      IMPORTING
        es_vbrk     = DATA(document)
        et_vbrp     = DATA(rows)
        ev_is_error = DATA(failed)
        et_bapiret  = DATA(messages) ).
    IF failed = abap_true.
      result-error = |Billing document { header-number } could not be read|.
      LOOP AT messages INTO DATA(message) WHERE type = 'E' OR type = 'A' OR type = 'X'.
        result-error = |{ result-error }: { message-message }|.
        EXIT.
      ENDLOOP.
      RETURN.
    ENDIF.
    DATA(expected) = header-number.
    DATA(found) = CONV string( document-vbeln ).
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
    LOOP AT rows INTO DATA(row).
      found = row-vbeln.
      SHIFT found LEFT DELETING LEADING `0`.
      IF found <> expected.
        result-error = |Billing item { row-posnr } does not belong to billing document { header-number }|.
        RETURN.
      ENDIF.
      READ TABLE taxes INTO DATA(tax) WITH TABLE KEY posnr = row-posnr.
      IF sy-subrc <> 0.
        result-error = |No tax data for billing item { row-posnr }|.
        RETURN.
      ENDIF.
      INSERT VALUE #( vbeln = header-number posnr = row-posnr matnr = row-matnr arktx = row-arktx
        fkimg = row-fkimg vrkme = row-vrkme netwr = row-netwr waerk = document-waerk
        vat_category = tax-vat_category vat_rate = tax-vat_rate ) INTO TABLE items.
    ENDLOOP.
    result = from_vbrp( header = header items = items units = units ).
  ENDMETHOD.

  METHOD from_api.
    DATA rows TYPE ty_positions.
    IF header-number IS INITIAL OR header-t_allowance_charge IS NOT INITIAL.
      result-error = `Supply a billing number and a header without additional adjustments`.
      RETURN.
    ENDIF.
    LOOP AT items INTO DATA(item).
      IF item-billingdocument <> header-number OR item-billingquantity <= 0 OR item-netamount < 0
          OR NOT line_exists( units[ source = item-billingquantityunit ] ).
        result-error = |Invalid billing item or unit at row { sy-tabix }|.
        RETURN.
      ENDIF.
      INSERT VALUE #(
        document     = header-order_ref
        position     = item-billingdocumentitem
        material     = item-material
        description  = item-billingdocumentitemtext
        quantity     = item-billingquantity
        iso_unit     = units[ source = item-billingquantityunit ]-code
        net_price    = item-netamount / item-billingquantity
        currency     = item-transactioncurrency
        vat_category = item-vat_category
        vat_rate     = item-vat_rate ) INTO TABLE rows.
    ENDLOOP.
    result = map( header = header positions = rows ).
    IF result-error IS NOT INITIAL.
      RETURN.
    ENDIF.
    LOOP AT items INTO item.
      IF result-invoice-t_line[ id = item-billingdocumentitem ]-net_amount <> item-netamount.
        CLEAR result-invoice.
        result-error = |Price precision loss at item { item-billingdocumentitem }|.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
