# abap-sap-integration

Business data mapping.

## Installation

Install these dependencies with abapGit first. Use matching 702 branches on older systems.

- [abap-einvoice](https://github.com/abap-documents/abap-einvoice/tree/7a7e9f77cb7de1fb05c9c5b2bef984bfc271e27f)

Install this repository in its own package. Run `npm ci && npm test` for Standard and Cloud syntax and transpiled unit tests. CI also checks a downport. SAP activation, output devices and live services remain unverified.

## Mapping contract

Pass an authorized invoice header with parties, order reference and currency. Map source rows to `ty_positions` with the same reference and currency. Supply the agreed price per unit, or the price of the quantity `price_base`, the invoice code for the unit and the actual tax category and rate. The mapper replaces existing lines, retains explicit header adjustments and recalculates totals. Check `error` before using `invoice` and run the invoice validator before delivery.

| Area | Source data to supply |
| --- | --- |
| SD | Sales or billing reference, position, material, agreed quantity and unit price |
| MM | Purchase order and item, order unit and price, with the pricing unit in `price_base` |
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

## Billing documents through a reader

`from_billing` reads a billing document through the interface `zabapdoc_if_adoc_sap_bill` and maps it. The class holds no table read and no function call: you pass the reader.

```abap
DATA(mapped) = zabapdoc_cl_adoc_sap=>from_billing(
  header = header reader = reader units = units taxes = taxes ).
```

- `header`: `number` is the billing document, `order_ref` the source order; parties and currency as for `from_vbrp`.
- `reader`: an object that implements `read( )`. It returns the header (fields of VBRK) and the items (fields of VBRP), or `ev_is_error` with a message.
- `units`: the invoice code for each sales unit of the items.
- `taxes`: tax category and rate for each item number. The billing items carry neither, so an item without an entry is an error.

The mapper rejects a document the reader could not read, a cancelled one (`fksto`), one that cancels another (`sfakn`, or category `N` or `S` in `vbtyp`), a credit memo (category `O` or `6`) under a header whose type is not 381 or 261, a pro forma invoice (category `U`), one whose items do not add up to its net value (`netwr`, where the reader fills it), one with another number than asked for, one with an item of another document and one without items. The first error message of the reader is part of `error`. Everything else is the check of `from_vbrp`.

The reader returns the net amounts as VBRP stores them, and `from_billing` converts them. SAP stores every currency with two decimals: 1000 JPY stand in the table as 10.00, 1.000 KWD as 10.00. The decimals of the currency come from the system (table TCURX, through the option `CURRENCY` of a string template). Do not convert in the reader. An invoice has two decimals, so an amount such as 2.005 KWD is an error. The transpiled tests replace the decimals of the system; the option itself has not run on an SAP system. A numeric material number loses its leading zeros: the item number of the seller is `1234`, not `000000000000001234`.

`from_vbrp` takes `netwr` as it is, as before. Pass `stored = abap_true` when the rows come from the table unconverted. `from_api` never converts: an OData service returns the real amount.

The VAT amount is calculated with two decimals in every currency. Compare it with the billing document: SAP rounds the VAT of each item, the invoice rounds that of the sum per rate, as EN 16931 asks for, so the two can differ by some cents. For a currency without decimals they differ more often.

The interface is a copy of the billing contract of [business-api](https://github.com/abap-util/business-api) (`zabaputil_if_bus_sd_bill`), trimmed to `read` and the types it names. On a system with business-api and its implementations, a reader passes the call on to its factory - see [examples/classic.abap](examples/classic.abap). Without it, implement `read( )` with your own authorized access. The unit tests use a reader with fixed rows; no reader has run on an SAP system.

The copy is never edited here. `node .github/scripts/vendor-business.mjs <business-api checkout>` writes it, `--check` compares it; [.github/business-api.json](.github/business-api.json) names the commit it was taken from. Notices: [LICENSES-THIRD-PARTY.txt](LICENSES-THIRD-PARTY.txt).

## 0.2.0

Add typed billing adapters for OData item projections and classic VBRP rows with amount reconciliation.

Pass authorized item data to `from_api` or `from_vbrp`. Supply a header whose number is the billing document key and whose order reference is the source order. Map each unit to its invoicing code and enrich rows with the applicable tax category and rate. The adapter handles positive quantity invoices with line-level net amounts already adjusted. It rejects additional document allowances. Where a price per unit of six decimals does not give the net amount back, the line has the price of 10, 100, 1000 or 10000 units, or else of the whole quantity, as its price base quantity (BT-149). Check the returned error and reconcile taxes before delivery.

Use the [SAP billing item model](https://help.sap.com/docs/SAP_S4HANA_ON-PREMISE/19d48293097f4a2589433856b034dfa5/39c3ffc02fd64176bad654dc0cc79482.html) for the item projection. The tax fields are application inputs. Use released APIs in your tenant. The optional [source readers](examples/) run outside the portable core. They require a configured communication arrangement, an installed business-api or an authorized application context.
