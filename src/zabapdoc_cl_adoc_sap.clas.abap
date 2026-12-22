CLASS zabapdoc_cl_adoc_sap DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_api_item,
             billingdocument TYPE string,
             billingdocumentitem TYPE string,
             material TYPE string,
             billingdocumentitemtext TYPE string,
             billingquantity TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             billingquantityunit TYPE string,
             netamount TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             transactioncurrency TYPE string,
             vat_category TYPE string,
             vat_rate TYPE p LENGTH 6 DECIMALS 2,
           END OF ty_api_item,
           ty_api_items TYPE STANDARD TABLE OF ty_api_item WITH DEFAULT KEY,
           BEGIN OF ty_legacy,
             vbeln TYPE string,
             posnr TYPE string,
             matnr TYPE string,
             arktx TYPE string,
             fkimg TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             vrkme TYPE string,
             netwr TYPE zabapdoc_cl_adoc_einv=>ty_amount,
             waerk TYPE string,
             vat_category TYPE string,
             vat_rate TYPE p LENGTH 6 DECIMALS 2,
           END OF ty_legacy,
           ty_legacy_items TYPE STANDARD TABLE OF ty_legacy WITH DEFAULT KEY,
           BEGIN OF ty_unit,
             source TYPE string,
             code TYPE string,
           END OF ty_unit,
           ty_units TYPE SORTED TABLE OF ty_unit WITH UNIQUE KEY source.
    CLASS-METHODS from_api IMPORTING header TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      items TYPE ty_api_items units TYPE ty_units RETURNING VALUE(result) TYPE ty_result.
    CLASS-METHODS from_vbrp IMPORTING header TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      items TYPE ty_legacy_items units TYPE ty_units RETURNING VALUE(result) TYPE ty_result.

    TYPES: BEGIN OF ty_position,
             document TYPE string,
             position TYPE string,
             material TYPE string,
             description TYPE string,
             quantity TYPE zabapdoc_cl_adoc_einv=>ty_quantity,
             iso_unit TYPE string,
             net_price TYPE zabapdoc_cl_adoc_einv=>ty_price,
             currency TYPE string,
             vat_category TYPE string,
             vat_rate TYPE p LENGTH 6 DECIMALS 2,
           END OF ty_position,
           ty_positions TYPE STANDARD TABLE OF ty_position WITH DEFAULT KEY,
           BEGIN OF ty_result,
             error TYPE string,
             invoice TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice,
           END OF ty_result.
    CLASS-METHODS map IMPORTING header TYPE zabapdoc_cl_adoc_einv=>ty_s_invoice
      positions TYPE ty_positions RETURNING VALUE(result) TYPE ty_result.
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
      DATA temp15 LIKE sy-subrc.
      DATA temp16 LIKE sy-tabix.
      IF NOT ( row-document <> header-order_ref ) AND NOT ( row-currency <> header-currency ) AND NOT ( row-position IS INITIAL ) AND NOT ( row-quantity <= 0 ) AND NOT ( row-iso_unit IS INITIAL ) AND NOT ( row-net_price < 0 ) AND NOT ( row-vat_category IS INITIAL ).
        temp16 = sy-tabix.
        READ TABLE invoice-t_line WITH KEY id = row-position TRANSPORTING NO FIELDS.
        temp15 = sy-subrc.
        sy-tabix = temp16.
      ENDIF.
      IF row-document <> header-order_ref OR row-currency <> header-currency OR row-position IS INITIAL
         OR row-quantity <= 0 OR row-iso_unit IS INITIAL OR row-net_price < 0 OR row-vat_category IS INITIAL
         OR temp15 = 0.
        result-error = |Invalid or duplicate position at row { sy-tabix }|.
        RETURN.
      ENDIF.
      DATA temp17 TYPE zabapdoc_cl_adoc_einv=>ty_s_line.
      CLEAR temp17.
      temp17-id = row-position.
      temp17-seller_item_id = row-material.
      temp17-name = row-description.
      temp17-quantity = row-quantity.
      temp17-unit = row-iso_unit.
      temp17-net_price = row-net_price.
      temp17-vat_category = row-vat_category.
      temp17-vat_rate = row-vat_rate.
      INSERT temp17 INTO TABLE invoice-t_line.
    ENDLOOP.
    result-invoice = zabapdoc_cl_adoc_einv=>calculate( invoice ).
  ENDMETHOD.

  METHOD from_vbrp.
    DATA temp18 TYPE ty_api_items.
    CLEAR temp18.
    DATA item LIKE LINE OF items.
    LOOP AT items INTO item.
      DATA temp19 LIKE LINE OF temp18.
      temp19-billingdocument = item-vbeln.
      temp19-billingdocumentitem = item-posnr.
      temp19-material = item-matnr.
      temp19-billingdocumentitemtext = item-arktx.
      temp19-billingquantity = item-fkimg.
      temp19-billingquantityunit = item-vrkme.
      temp19-netamount = item-netwr.
      temp19-transactioncurrency = item-waerk.
      temp19-vat_category = item-vat_category.
      temp19-vat_rate = item-vat_rate.
      INSERT temp19 INTO TABLE temp18.
    ENDLOOP.
    DATA api LIKE temp18.
    api = temp18.
    result = from_api( header = header items = api units = units ).
  ENDMETHOD.

  METHOD from_api.
    DATA rows TYPE ty_positions.
    IF header-number IS INITIAL OR header-t_allowance_charge IS NOT INITIAL.
      result-error = `Supply a billing number and a header without additional adjustments`.
      RETURN.
    ENDIF.
    DATA item LIKE LINE OF items.
    LOOP AT items INTO item.
      DATA temp20 LIKE sy-subrc.
      DATA temp21 LIKE sy-tabix.
      IF NOT ( item-billingdocument <> header-number ) AND NOT ( item-billingquantity <= 0 ) AND NOT ( item-netamount < 0 ).
        temp21 = sy-tabix.
        READ TABLE units WITH KEY source = item-billingquantityunit TRANSPORTING NO FIELDS.
        temp20 = sy-subrc.
        sy-tabix = temp21.
      ENDIF.
      IF item-billingdocument <> header-number OR item-billingquantity <= 0 OR item-netamount < 0
         OR NOT temp20 = 0.
        result-error = |Invalid billing item or unit at row { sy-tabix }|.
        RETURN.
      ENDIF.
      DATA temp22 TYPE zabapdoc_cl_adoc_sap=>ty_position.
      CLEAR temp22.
      temp22-document = header-order_ref.
      temp22-position = item-billingdocumentitem.
      temp22-material = item-material.
      temp22-description = item-billingdocumentitemtext.
      temp22-quantity = item-billingquantity.
      FIELD-SYMBOLS <temp1> LIKE LINE OF units.
      DATA temp2 LIKE sy-tabix.
      temp2 = sy-tabix.
      READ TABLE units WITH KEY source = item-billingquantityunit ASSIGNING <temp1>.
      sy-tabix = temp2.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      temp22-iso_unit = <temp1>-code.
      temp22-net_price = item-netamount / item-billingquantity.
      temp22-currency = item-transactioncurrency.
      temp22-vat_category = item-vat_category.
      temp22-vat_rate = item-vat_rate.
      INSERT temp22 INTO TABLE rows.
    ENDLOOP.
    result = map( header = header positions = rows ).
    IF result-error IS NOT INITIAL.
      RETURN.
    ENDIF.
    LOOP AT items INTO item.
      FIELD-SYMBOLS <temp23> LIKE LINE OF result-invoice-t_line.
      DATA temp24 LIKE sy-tabix.
      temp24 = sy-tabix.
      READ TABLE result-invoice-t_line WITH KEY id = item-billingdocumentitem ASSIGNING <temp23>.
      sy-tabix = temp24.
      IF sy-subrc <> 0.
        ASSERT 1 = 0.
      ENDIF.
      IF <temp23>-net_amount <> item-netamount.
        CLEAR result-invoice.
        result-error = |Price precision loss at item { item-billingdocumentitem }|.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
