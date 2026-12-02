#include "c:/HIX_MiApp/www/models/producto_model.prg"

FUNCTION Main()
   LOCAL oModel  := ProductoModel():New()
   LOCAL hPost   := UPost()
   LOCAL cCodigo := AllTrim( hb_HGetDef( hPost, "codigo", "" ) )
   LOCAL hRes

   IF Empty( cCodigo )
      RETURN UJson( { "ok" => .F., "mensaje" => "Debe indicar el código a eliminar." } )
   ENDIF

   hRes := oModel:Eliminar( cCodigo )

RETURN UJson( hRes )
