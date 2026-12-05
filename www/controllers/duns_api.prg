FUNCTION Main()
   LOCAL hPost   := UPost()
   LOCAL cAccion := Lower( AllTrim( hb_HGetDef( hPost, "accion", "" ) ) )
   LOCAL cDuns, cSeccion, cCadena, hRes

   DO CASE
      CASE cAccion == "listar" .OR. Empty( cAccion )
         USendJson( Duns_Paginado( Val( hb_ValToStr( hb_HGetDef( hPost, "page", "1" ) ) ), ;
                                   Val( hb_ValToStr( hb_HGetDef( hPost, "size", "15" ) ) ), ;
                                   hb_HGetDef( hPost, "tag", "NOMBRE" ), ;
                                   hb_HGetDef( hPost, "search", "" ) ) )

      CASE cAccion == "secciones"
         cDuns := AllTrim( hb_HGetDef( hPost, "duns", "" ) )
         USendJson( Duns_Secciones( cDuns ) )

      CASE cAccion == "guardar"
         cDuns    := AllTrim( hb_HGetDef( hPost, "duns", "" ) )
         cSeccion := AllTrim( hb_HGetDef( hPost, "seccion", "" ) )
         cCadena  := hb_HGetDef( hPost, "datacadena", "" )

         hRes := Duns_GuardarSeccion( cDuns, cSeccion, cCadena )

         IF hRes[ "ok" ] .AND. cSeccion == "06"
            Duns_RecalcularBalance( cDuns, "33" )
            Duns_RecalcularBalance( cDuns, "34" )
         ENDIF

         USendJson( hRes )

      OTHERWISE
         USendJson( { "ok" => .F., "mensaje" => "Acción no válida." } )
   ENDCASE

RETURN NIL

STATIC FUNCTION Duns_RecalcularBalance( cDuns, cSecDest )
   LOCAL aCampos := Duns_CamposSeccion( cSecDest )
   LOCAL cDato   := Duns_DatoCadena( cDuns, cSecDest )
   LOCAL cNueva  := "", nI, nPos, cVal, cForm
   PUBLIC valor := Array( Len( aCampos ) )

   FOR nI := 1 TO Len( aCampos )
      nPos := At( "æ" + aCampos[ nI ][ "CAMPO" ], cDato )
      cVal := IIf( nPos > 0, Duns_ExtraerValor( aCampos[ nI ], nPos, cDato ), "" )
      DO CASE
         CASE aCampos[ nI ][ "TIPO" ] == "N"
            valor[ nI ] := Val( cVal )
         CASE aCampos[ nI ][ "TIPO" ] == "D"
            valor[ nI ] := IIf( Len( cVal ) == 10, Right( cVal, 2 ) + "/" + SubStr( cVal, 6, 2 ) + "/" + Left( cVal, 4 ), cVal )
         OTHERWISE
            valor[ nI ] := cVal
      ENDCASE

      cForm := aCampos[ nI ][ "FORMULA" ]
      IF ! Empty( cForm ) .AND. ! Empty( aCampos[ nI ][ "FLFOR" ] )
         valor[ nI ] := &( cForm )
      ENDIF

      DO CASE
         CASE aCampos[ nI ][ "TIPO" ] == "N"
            cVal := IIf( valor[ nI ] <> 0, AllTrim( Str( valor[ nI ], 12, IIf( cSecDest == "33", 2, 0 ) ) ), "" )
         OTHERWISE
            cVal := IIf( valor[ nI ] <> NIL, AllTrim( hb_ValToStr( valor[ nI ] ) ), "" )
      ENDCASE

      IF ! Empty( cVal )
         cNueva += "æ" + aCampos[ nI ][ "CAMPO" ] + cVal
      ENDIF
   NEXT

   Duns_GuardarSeccion( cDuns, cSecDest, cNueva )
RETURN NIL

#include "c:/HIX_MiApp/www/models/duns_model.prg"
