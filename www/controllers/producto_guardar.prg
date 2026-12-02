#include "c:/HIX_MiApp/www/models/producto_model.prg"

FUNCTION Main()
   LOCAL oModel     := ProductoModel():New()
   LOCAL hPost      := UPost()
   LOCAL cCodigo    := AllTrim( hb_HGetDef( hPost, "codigo", "" ) )
   LOCAL cProducto  := AllTrim( hb_HGetDef( hPost, "producto", "" ) )
   LOCAL nCargoBase := Val( hb_ValToStr( hb_HGetDef( hPost, "cargo_base", "0" ) ) )
   LOCAL cProceso   := AllTrim( hb_HGetDef( hPost, "proceso", "" ) )
   LOCAL hRes

   IF Empty( cCodigo ) .OR. Empty( cProducto )
      RETURN UJson( { "ok" => .F., "mensaje" => "Código y Producto son obligatorios." } )
   ENDIF

   hRes := oModel:Guardar( cCodigo, cProducto, nCargoBase, cProceso )

RETURN UJson( hRes )
