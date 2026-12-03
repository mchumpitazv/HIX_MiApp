FUNCTION Main()
   LOCAL cUrl    := Lower( AllTrim( UPath() ) )
   LOCAL cCodigo := AllTrim( UGet( "codigo" ) )
   LOCAL cModo   := "new"
   LOCAL cTitulo := "Nuevo Producto"
   LOCAL hReg    := { "CODIGO" => "", "PRODUCTO" => "", "CARGO_BASE" => 0.00, "PROCESO" => "" }
   LOCAL aLista, hItem

   // Determinar el modo según el path devuelto por UPath()
   IF "/edit" $ cUrl
      cModo   := "edit"
      cTitulo := "Editar Producto"
   ELSEIF "/view" $ cUrl
      cModo   := "view"
      cTitulo := "Detalle del Producto"
   ENDIF

   // Si es edición o vista, cargar los datos actuales usando Producto_Listar()
   IF cModo != "new" .AND. !Empty( cCodigo )
      aLista := Producto_Listar()
      IF ValType( aLista ) == "A"
         FOR EACH hItem IN aLista
            IF ValType( hItem ) == "H" .AND. AllTrim( hItem[ "CODIGO" ] ) == cCodigo
               hReg := hItem
               EXIT
            ENDIF
         NEXT
      ENDIF
   ENDIF

RETURN UView( "producto_form.html", cTitulo, hReg, cModo )

#include "c:/HIX_MiApp/www/models/producto_model.prg"