FUNCTION Main()
   LOCAL cDuns    := AllTrim( UGet( "duns" ) )
   LOCAL cRuc     := AllTrim( UGet( "ruc" ) )
   LOCAL cSeccion := AllTrim( UGet( "seccion" ) )
   LOCAL aCampos  := Duns_CamposSeccion( cSeccion )
   LOCAL cDato    := Duns_DatoCadena( cDuns, cSeccion )
   LOCAL aListas  := Duns_Listas()
   LOCAL aSecc    := Duns_Secciones( cDuns )
   LOCAL cNomSec  := "", nI, nPos

   FOR nI := 1 TO Len( aSecc )
      IF aSecc[ nI ][ "SECCION" ] == cSeccion
         cNomSec := aSecc[ nI ][ "NOMBRE" ]
         EXIT
      ENDIF
   NEXT

   FOR nI := 1 TO Len( aCampos )
      nPos := At( "æ" + aCampos[ nI ][ "CAMPO" ], cDato )
      aCampos[ nI ][ "VALOR" ] := IIf( nPos > 0, Duns_ExtraerValor( aCampos[ nI ], nPos, cDato ), "" )
   NEXT


   IF ! Empty( cNomSec )
      cNomSec := cSeccion + " - " + cNomSec
   ELSE
      cNomSec := cSeccion
   ENDIF

RETURN UView( "duns_form.html", "Edición de Sección " + cNomSec, cDuns, cRuc, cSeccion, aCampos, aListas )

#include "c:/HIX_MiApp/www/models/duns_model.prg"
