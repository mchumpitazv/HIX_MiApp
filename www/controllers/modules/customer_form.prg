/*-----------------------------------------------------------
  Formulario ERP de Clientes
  Modos: nuevo, editar, consultar
 -----------------------------------------------------------*/
PROCEDURE CustomerForm(...)

   LOCAL oReq  := URequest()
   LOCAL hUser := hb_HGetDef( oReq:hData, "user", { "name" => "Unknown" } )
   LOCAL cName := hUser["name"]

RETURN UView( "masters/customer/customer_form.html", cName, hUser )
