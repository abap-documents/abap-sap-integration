# Changes

## 0.3.0

Add `from_billing`: read a billing document through `zabapdoc_if_adoc_sap_bill`, a trimmed copy of the billing contract of business-api, and map it with `from_vbrp`. The classic example passes the call on to business-api instead of selecting from VBRK and VBRP. Declare the result types before the methods that return them.

`from_billing` rejects an item of another billing document, as `from_vbrp` does. It put the number of the header on every item, so a foreign item became a line of the invoice.

`from_billing` also rejects a document that cancels another one, and a credit memo under a header with the type of an invoice. Both were mapped as an invoice.

`from_billing` converts the amounts of currencies without two decimals: VBRP stores 1000 JPY as 10.00, and the invoice was made out for 10.00. The reader returns the amounts as the table stores them. `from_vbrp` has the parameter `stored` for rows taken from the table; without it the amounts are taken as they are, as before.

A small unit price no longer ends in "Price precision loss": the line gets the price of 10, 100, 1000 or 10000 units, or of the whole quantity, with that quantity as its price base quantity. `ty_position` has the field `price_base` for a price that is agreed per 100 pieces.

`from_billing` rejects a pro forma invoice (category `U`), and a document whose items do not add up to its net value, such as one with a return item. Both were mapped as an invoice to be paid.

The rows of the table give a numeric material number without its leading zeros. `000000000000001234` stood on the invoice as the item number of the seller.

Build against abap-einvoice 0.7.1. Pull that version with this one.

## 0.2.1

Pin the billing adapter tests to abap-einvoice 0.6.0 and its matching 702 downport. No API changes.

## 0.2.0

Add typed billing adapters for OData item projections and classic VBRP rows with amount reconciliation.

## 0.1.0

Business data mapping. Initial release with synthetic tests.
