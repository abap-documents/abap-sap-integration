# abap-sap-integration

Business data mapping.

## Installation

Install these dependencies with abapGit first. Use matching 702 branches on older systems.

- [abap-einvoice](https://github.com/abap-documents/abap-einvoice/tree/288297592800784e25571c2d1a8ca217858141eb)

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

## 0.2.0

Add typed billing adapters for OData item projections and classic VBRP rows with amount reconciliation.

Pass authorized item data to `from_api` or `from_vbrp`. Supply a header whose number is the billing document key and whose order reference is the source order. Map each unit to its invoicing code and enrich rows with the applicable tax category and rate. The adapter handles positive quantity invoices with line-level net amounts already adjusted. It rejects additional document allowances and precision loss. Check the returned error and reconcile taxes before delivery.

Use the [SAP billing item model](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/19d48293097f4a2589433856b034dfa5/39c3ffc02fd64176bad654dc0cc79482.html) for the item projection. The tax fields are application inputs. Use released APIs in your tenant. The optional [source readers](examples/) run outside the portable core. They require a configured communication arrangement or an authorized application context.
