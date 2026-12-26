" A reader for zabapdoc_cl_adoc_sap=>from_billing on a system where business-api and its
" implementations are installed: it passes the call on. Both interfaces have the same
" fields, so CORRESPONDING moves every one of them. The implementation behind the factory
" checks the document and the authorization (BAPI_BILLINGDOC_GETDETAIL) and reads VBRK
" and VBRP; this repository reads no table itself.
"
" Without business-api, implement read( ) with your own authorized access instead:
" clear the four results, fill es_vbrk and et_vbrp, and report a failure with
" ev_is_error and a message of type E in et_bapiret. Return the amounts as VBRP stores
" them: from_billing converts those of a currency without two decimals, such as JPY.
CLASS zcl_my_billing_reader DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zabapdoc_if_adoc_sap_bill.
ENDCLASS.

CLASS zcl_my_billing_reader IMPLEMENTATION.
  METHOD zabapdoc_if_adoc_sap_bill~read.
    zabaputil_cl_bus_factory=>sd_bill( )->read(
      EXPORTING iv_vbeln    = iv_vbeln
      IMPORTING es_vbrk     = DATA(header)
                et_vbrp     = DATA(items)
                ev_is_error = ev_is_error
                et_bapiret  = et_bapiret ).
    es_vbrk = CORRESPONDING #( header ).
    et_vbrp = CORRESPONDING #( items ).
  ENDMETHOD.
ENDCLASS.

" The caller: units and taxes are application inputs, the billing items carry neither
" an invoice unit code nor a tax category.
DATA(mapped) = zabapdoc_cl_adoc_sap=>from_billing(
  header = header                       " number = the billing document, order_ref, parties, currency
  reader = NEW zcl_my_billing_reader( )
  units  = VALUE #( ( source = `ST` code = `C62` ) )
  taxes  = VALUE #( ( posnr = `000010` vat_category = `S` vat_rate = 19 ) ) ).
