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
           ty_positions TYPE STANDARD TABLE OF ty_position WITH EMPTY KEY,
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
ENDCLASS.
