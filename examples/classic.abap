" Run inside an authorized billing transaction after checking the document and sales area.
" iv_vbeln has type vbrk-vbeln. Do not expose this query as an unrestricted endpoint.
SELECT p~vbeln p~posnr p~matnr p~arktx p~fkimg p~vrkme p~netwr k~waerk
  FROM vbrp AS p INNER JOIN vbrk AS k ON k~vbeln = p~vbeln
  INTO CORRESPONDING FIELDS OF TABLE items
  WHERE p~vbeln = iv_vbeln AND k~fksto = space.
" Enrich VAT and normalize decimals for the document currency before calling from_vbrp.
