CLASS zabapdoc_cl_adoc_sap DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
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
      DATA temp5 LIKE sy-subrc.
      DATA temp6 LIKE sy-tabix.
      IF NOT ( row-document <> header-order_ref ) AND NOT ( row-currency <> header-currency ) AND NOT ( row-position IS INITIAL ) AND NOT ( row-quantity <= 0 ) AND NOT ( row-iso_unit IS INITIAL ) AND NOT ( row-net_price < 0 ) AND NOT ( row-vat_category IS INITIAL ).
        temp6 = sy-tabix.
        READ TABLE invoice-t_line WITH KEY id = row-position TRANSPORTING NO FIELDS.
        temp5 = sy-subrc.
        sy-tabix = temp6.
      ENDIF.
      IF row-document <> header-order_ref OR row-currency <> header-currency OR row-position IS INITIAL
         OR row-quantity <= 0 OR row-iso_unit IS INITIAL OR row-net_price < 0 OR row-vat_category IS INITIAL
         OR temp5 = 0.
        result-error = |Invalid or duplicate position at row { sy-tabix }|.
        RETURN.
      ENDIF.
      DATA temp7 TYPE zabapdoc_cl_adoc_einv=>ty_s_line.
      CLEAR temp7.
      temp7-id = row-position.
      temp7-seller_item_id = row-material.
      temp7-name = row-description.
      temp7-quantity = row-quantity.
      temp7-unit = row-iso_unit.
      temp7-net_price = row-net_price.
      temp7-vat_category = row-vat_category.
      temp7-vat_rate = row-vat_rate.
      INSERT temp7 INTO TABLE invoice-t_line.
    ENDLOOP.
    result-invoice = zabapdoc_cl_adoc_einv=>calculate( invoice ).
  ENDMETHOD.
ENDCLASS.
