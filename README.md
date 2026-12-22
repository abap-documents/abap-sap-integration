# abap-sap-integration

Business data mapping.

## Installation

Install these dependencies with abapGit first. Use matching 702 branches on older systems.

- [abap-einvoice](https://github.com/abap-documents/abap-einvoice/tree/8d5f9558a381cf601a88dcc8733a0f4a401def79)

Install this repository in its own package. Run `npm ci && npm test` for Standard and Cloud syntax and transpiled unit tests. CI also checks a downport. SAP activation, output devices and live services remain unverified.

## Mapping contract

Pass an authorized invoice header with parties, order reference and currency. Map source rows to `ty_positions` with the same reference and currency. Supply the agreed per-unit price after conversion, the invoice code for the unit and the actual tax category and rate. The mapper replaces existing lines, retains explicit header adjustments and recalculates totals. Check `error` before using `invoice` and run the invoice validator before delivery.

| Area | Source data to supply |
| --- | --- |
| SD | Sales or billing reference, position, material, agreed quantity and unit price |
| MM | Purchase order and item, order unit and price converted from the pricing unit |
| FI | Billing reference, posting currency, terms and reconciled tax data |
| EWM | Delivery and handling unit identifier for the shipping label |
| Business partner | Seller and buyer addresses and electronic endpoints |
| Material | Localized material description, unit mapping and item ID |

### Standard ABAP example

Use an already authorized billing work area. A single example mapping follows. Your pricing, tax and authorization logic must run before this step.

```abap
APPEND VALUE #( document = header-order_ref position = item-posnr
  material = item-matnr description = item-arktx quantity = item-fkimg
  iso_unit = invoice_unit net_price = price_per_unit currency = header-currency
  vat_category = category vat_rate = tax_rate ) TO positions.
DATA(mapped) = zabapdoc_cl_adoc_sap=>map( header = header positions = positions ).
```

### Cloud example

Use the released business object or API available on your tenant. The mapper only consumes its projected fields. No direct table reads or communication arrangements are embedded.

```abap
APPEND VALUE #( document = sales_order position = sales_order_item
  material = product description = item_text quantity = requested_quantity
  iso_unit = invoice_unit net_price = price_per_unit currency = transaction_currency
  vat_category = category vat_rate = tax_rate ) TO positions.
```
