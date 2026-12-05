FUNCTION Main()
   LOCAL cDuns    := AllTrim( UGet( "duns" ) )
   LOCAL cRuc     := AllTrim( UGet( "ruc" ) )
   LOCAL hEmpresa := Duns_Obtener( cDuns, cRuc )

RETURN UView( "duns_secciones.html", "Secciones del Informe", hEmpresa )

#include "c:/HIX_MiApp/www/models/duns_model.prg"
