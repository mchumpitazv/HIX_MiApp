/*-----------------------------------------------------------
  Módulo: Clientes
 -----------------------------------------------------------*/
PROCEDURE Customer(...)

   LOCAL oReq  := URequest()
   LOCAL hUser := hb_HGetDef( oReq:hData, "user", { "name" => "Unknown" } )
   LOCAL cName := hUser["name"]

RETURN UView( "masters/customer/customer.html", cName, hUser )
