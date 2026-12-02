FUNCTION Main()
   LOCAL hParams := UPost()
   LOCAL cAccion := Lower( AllTrim( hb_HGetDef( hParams, "accion", "" ) ) )
   LOCAL uRes

   DO CASE
      CASE cAccion == "listar"
         uRes := Producto_Listar()
      CASE cAccion == "guardar"
         uRes := Producto_Guardar( ;
            AllTrim( hb_HGetDef( hParams, "CODIGO", "" ) ), ;
            AllTrim( hb_HGetDef( hParams, "PRODUCTO", "" ) ), ;
            Val( hb_ValToStr( hb_HGetDef( hParams, "CARGO_BASE", "0" ) ) ), ;
            AllTrim( hb_HGetDef( hParams, "PROCESO", "" ) ) )
      CASE cAccion == "eliminar"
         uRes := Producto_Eliminar( AllTrim( hb_HGetDef( hParams, "CODIGO", "" ) ) )
      OTHERWISE
         uRes := { "ok" => .F., "mensaje" => "Acción no válida" }
   ENDCASE

RETURN USendJson( uRes )

#include "c:/HIX_MiApp/www/models/producto_model.prg"

