/*-----------------------------------------------------------
  File ......: main.prg
  Description: Main dashboard controller - placeholder
 -----------------------------------------------------------*/

PROCEDURE Main(...)

   LOCAL oReq  := URequest()
   LOCAL hUser := hb_HGetDef( oReq:hData, "user", { "name" => "Unknown" } )
   LOCAL cName := hUser["name"]

RETURN UView( "main.html", cName, hUser )
