#include "include/tweb.ch"
FUNCTION Main()

   LOCAL cTitulo  := "Mi Primera Pantalla con HIX + TWeb"
   LOCAL cUsuario := "Carlos"

RETURN UView( "prueba_tweb.html", cTitulo, cUsuario )