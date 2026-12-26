"! Billing documents (SD): the invoice of an outbound delivery, its reading and its
"! cancellation. A billing document of an outbound delivery is created with
"! BAPI_BILLINGDOC_CREATEMULTIPLE and cancelled with BAPI_BILLINGDOC_CANCEL1; both
"! leave the document flow (VBFA) from the delivery to the invoice (category M) and
"! from the invoice to its cancellation (category N).
INTERFACE zabapdoc_if_adoc_sap_bill
  PUBLIC.

    " A copy of the billing contract of business-api, under the name of this
    " repository and trimmed to the members the mapper uses: read.
    " origin: https://github.com/abap-util/business-api
    " license: MIT. Never edited here - see .github/scripts/vendor-business.mjs.

    TYPES:
      "! The header of a billing document: fields of VBRK
      BEGIN OF ty_s_vbrk,
        vbeln TYPE c LENGTH 10,
        fkart TYPE c LENGTH 4,
        fktyp TYPE c LENGTH 1,
        vbtyp TYPE c LENGTH 4,
        waerk TYPE c LENGTH 5,
        vkorg TYPE c LENGTH 4,
        vtweg TYPE c LENGTH 2,
        spart TYPE c LENGTH 2,
        fkdat TYPE d,
        bukrs TYPE c LENGTH 4,
        kunrg TYPE c LENGTH 10,
        kunag TYPE c LENGTH 10,
        land1 TYPE c LENGTH 3,
        zterm TYPE c LENGTH 4,
        netwr TYPE p LENGTH 13 DECIMALS 2,
        mwsbk TYPE p LENGTH 13 DECIMALS 2,
        xblnr TYPE c LENGTH 16,
        rfbsk TYPE c LENGTH 1,
        fksto TYPE c LENGTH 1,
        sfakn TYPE c LENGTH 10,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
        erzet TYPE t,
        aedat TYPE d,
      END OF ty_s_vbrk.

    TYPES:
      "! An item of a billing document: fields of VBRP
      BEGIN OF ty_s_vbrp,
        vbeln TYPE c LENGTH 10,
        posnr TYPE n LENGTH 6,
        fkimg TYPE p LENGTH 13 DECIMALS 3,
        vrkme TYPE c LENGTH 3,
        meins TYPE c LENGTH 3,
        fklmg TYPE p LENGTH 13 DECIMALS 3,
        netwr TYPE p LENGTH 13 DECIMALS 2,
        mwsbp TYPE p LENGTH 13 DECIMALS 2,
        vgbel TYPE c LENGTH 10,
        vgpos TYPE n LENGTH 6,
        vgtyp TYPE c LENGTH 4,
        aubel TYPE c LENGTH 10,
        aupos TYPE n LENGTH 6,
        matnr TYPE c LENGTH 40,
        arktx TYPE c LENGTH 40,
        charg TYPE c LENGTH 10,
        werks TYPE c LENGTH 4,
        prsdt TYPE d,
        ernam TYPE c LENGTH 12,
        erdat TYPE d,
      END OF ty_s_vbrp.
    "! Items of billing documents
    TYPES ty_t_vbrp TYPE STANDARD TABLE OF ty_s_vbrp WITH DEFAULT KEY.

    "! Reads header and items of a billing document (BAPI_BILLINGDOC_GETDETAIL, the items
    "! from VBRP)
    "! @parameter es_vbrk | the header
    "! @parameter et_vbrp | the items
    METHODS read
      IMPORTING
        iv_vbeln    TYPE clike
      EXPORTING
        es_vbrk     TYPE ty_s_vbrk
        et_vbrp     TYPE ty_t_vbrp
        ev_is_error TYPE abap_bool
        et_bapiret  TYPE bapirettab.

ENDINTERFACE.
