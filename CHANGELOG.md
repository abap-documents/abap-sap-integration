# Changes

## 0.3.0

Add `from_billing`: read a billing document through `zabapdoc_if_adoc_sap_bill`, a trimmed copy of the billing contract of business-api, and map it with `from_vbrp`. The classic example passes the call on to business-api instead of selecting from VBRK and VBRP. Declare the result types before the methods that return them.

`from_billing` rejects an item of another billing document, as `from_vbrp` does. It put the number of the header on every item, so a foreign item became a line of the invoice.

## 0.2.1

Pin the billing adapter tests to abap-einvoice 0.6.0 and its matching 702 downport. No API changes.

## 0.2.0

Add typed billing adapters for OData item projections and classic VBRP rows with amount reconciliation.

## 0.1.0

Business data mapping. Initial release with synthetic tests.
