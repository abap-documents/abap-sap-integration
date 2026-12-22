" io_client is the remote OData V2 client proxy for API_BILLING_DOCUMENT_SRV.
" Pass an already authorized billing document key. Use your generated entity-set name.
DATA(resource) = io_client->create_resource_for_entity_set( 'A_BILLING_DOCUMENT_ITEM' ).
DATA(request) = resource->create_request_for_read( ).
DATA(filters) = request->create_filter_factory( ).
DATA billing_range TYPE RANGE OF string.
billing_range = VALUE #( ( sign = 'I' option = 'EQ' low = billing_number ) ).
request->set_filter( filters->create_by_range( iv_property_path = 'BILLING_DOCUMENT' it_range = billing_range ) ).
DATA(response) = request->execute( ).
response->get_business_data( IMPORTING et_business_data = generated_items ).
" Resolve any server paging before mapping. Use the generated property names,
" normalize currency and tax fields, then pass ty_api_items to from_api.
