#include "c:/HIX_MiApp/www/models/db_conn.prg"

#define adCmdStoredProc    4
#define adParamInput       1
#define adParamReturnValue 4
#define adInteger          3
#define adVarChar        200

STATIC FUNCTION Duns_Paginado( nPage, nSize, cTag, cSearch )
   LOCAL oConn, oRs, oErr
   LOCAL aRows := {}, hRow
   LOCAL nTotal := 0, nLastPage := 1
   LOCAL cTagSql, cSearchSql

   hb_Default( @nPage, 1 )
   hb_Default( @nSize, 15 )
   hb_Default( @cTag, "NOMBRE" )
   hb_Default( @cSearch, "" )

   IF nPage < 1 ; nPage := 1 ; ENDIF
   IF nSize < 1 ; nSize := 15 ; ENDIF

   cTagSql    := StrTran( Upper( AllTrim( cTag ) ), "'", "''" )
   cSearchSql := StrTran( hb_UTF8ToStr( AllTrim( cSearch ) ), "'", "''" )

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oRs   := win_oleCreateObject( "ADODB.Recordset" )

      oRs:Open( "EXEC sp_GetDunsNumeroDePaginas " + hb_ntos( nSize ) + ",'" + cTagSql + "','" + cSearchSql + "'", oConn )
      IF ! oRs:Eof()
         nTotal := Val( hb_ValToStr( oRs:Fields( "totalFilas" ):Value ) )
      ENDIF
      oRs:Close()

      nLastPage := Max( 1, Int( ( nTotal + nSize - 1 ) / nSize ) )

      oRs:Open( "EXEC sp_GetDunsPaginado " + hb_ntos( nPage ) + "," + hb_ntos( nSize ) + ",'" + cTagSql + "','" + cSearchSql + "'", oConn )
      WHILE ! oRs:Eof()
         hRow := { => }
         hRow[ "RUC" ]     := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "RUC" ):Value ) ) )
         hRow[ "DUNSNUM" ] := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "DUNSNUM" ):Value ) ) )
         hRow[ "NOMBRE" ]  := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "NOMBRE" ):Value ) ) )
         AAdd( aRows, hRow )
         oRs:MoveNext()
      END
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
      RETURN { "error_sql" => oErr:Description, "last_page" => 1, "data" => {} }
   END SEQUENCE

RETURN { "last_page" => nLastPage, "total" => nTotal, "data" => aRows }

STATIC FUNCTION Duns_Obtener( cDuns, cRuc )
   LOCAL oConn, oRs, oErr
   LOCAL hEmpresa := { "RUC" => cRuc, "DUNSNUM" => cDuns, "NOMBRE" => "", "VIGENCIA" => "", "BALANCE" => "" }

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oRs   := win_oleCreateObject( "ADODB.Recordset" )
      oRs:Open( "EXEC sp_DunsGet '" + cDuns + "','" + cRuc + "'", oConn )
      IF ! oRs:Eof()
         hEmpresa[ "RUC" ]      := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "RUC" ):Value ) ) )
         hEmpresa[ "DUNSNUM" ]  := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "DUNSNUM" ):Value ) ) )
         hEmpresa[ "NOMBRE" ]   := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "NOMBRE" ):Value ) ) )
         hEmpresa[ "VIGENCIA" ] := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "VIGENCIA" ):Value ) ) )
         hEmpresa[ "BALANCE" ]  := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "BALANCE" ):Value ) ) )
      ENDIF
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
   END SEQUENCE

RETURN hEmpresa

STATIC FUNCTION Duns_Secciones( cDuns )
   LOCAL oConn, oRs, oErr
   LOCAL aRows := {}, hRow

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oRs   := win_oleCreateObject( "ADODB.Recordset" )
      oRs:Open( "EXEC sp_SeccionDuns '" + cDuns + "'", oConn )
      WHILE ! oRs:Eof()
         hRow := { => }
         hRow[ "SECCION" ] := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "SECCION" ):Value ) ) )
         hRow[ "NOMBRE" ]  := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "NOMBRE" ):Value ) ) )
         hRow[ "EXISTE" ]  := ( Upper( AllTrim( hb_ValToStr( oRs:Fields( "EXISTE" ):Value ) ) ) == "S" )
         AAdd( aRows, hRow )
         oRs:MoveNext()
      END
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
      RETURN { "error_sql" => oErr:Description }
   END SEQUENCE

RETURN aRows

STATIC FUNCTION Duns_CamposSeccion( cSeccion )
   LOCAL oConn, oRs, oErr
   LOCAL aRows := {}, hRow

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oRs   := win_oleCreateObject( "ADODB.Recordset" )
      oRs:Open( "EXEC sp_StringSeccion '" + cSeccion + "'", oConn )
      WHILE ! oRs:Eof()
         hRow := { => }
         hRow[ "SECCION" ] := cSeccion
         hRow[ "CAMPO" ]   := AllTrim( hb_ValToStr( oRs:Fields( "CAMPO" ):Value ) )
         hRow[ "DESC" ]    := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "DESC" ):Value ) ) )
         hRow[ "TIPO" ]    := AllTrim( hb_ValToStr( oRs:Fields( "TIPO" ):Value ) )
         hRow[ "LONG" ]    := oRs:Fields( "LONG" ):Value
         hRow[ "TABLA" ]   := AllTrim( hb_ValToStr( oRs:Fields( "TABLA" ):Value ) )
         hRow[ "FORMULA" ] := AllTrim( hb_ValToStr( oRs:Fields( "FORMULA" ):Value ) )
         hRow[ "FLFOR" ]   := oRs:Fields( "FLFOR" ):Value
         AAdd( aRows, hRow )
         oRs:MoveNext()
      END
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
   END SEQUENCE

RETURN aRows

STATIC FUNCTION Duns_DatoCadena( cDuns, cSeccion )
   LOCAL oConn, oRs, oErr
   LOCAL cDato := ""

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oRs   := win_oleCreateObject( "ADODB.Recordset" )
      oRs:Open( "EXEC sp_DatSeccion '" + cDuns + "','" + cSeccion + "'", oConn )
      WHILE ! oRs:Eof()
         cDato += AllTrim( hb_StrToUTF8( hb_ValToStr( oRs:Fields( "DATO" ):Value ) ) )
         oRs:MoveNext()
      END
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
   END SEQUENCE

RETURN cDato

STATIC FUNCTION Duns_ExtraerValor( hFila, nPosAt, cDato )
   LOCAL cCampo    := AllTrim( hFila[ "CAMPO" ] )
   LOCAL nInicio   := nPosAt + Len( "æ" ) + Len( cCampo )
   LOCAL cResto    := SubStr( cDato, nInicio )
   LOCAL nPosFin   := At( "æ", cResto )
   LOCAL cExtracto := IIf( nPosFin > 0, Left( cResto, nPosFin - 1 ), cResto )

   cExtracto := AllTrim( cExtracto )

   IF hFila[ "TIPO" ] == "D" .AND. Len( cExtracto ) == 10
      RETURN Right( cExtracto, 4 ) + "-" + SubStr( cExtracto, 4, 2 ) + "-" + Left( cExtracto, 2 )
   ENDIF

RETURN cExtracto

STATIC FUNCTION Duns_Listas()
   LOCAL oConn, oRs, oErr
   LOCAL aListas := {}, hRow

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oRs   := win_oleCreateObject( "ADODB.Recordset" )
      oRs:Open( "EXEC sp_ListaGetAll", oConn )
      WHILE ! oRs:Eof()
         hRow := { => }
         hRow[ "NOMBRE" ]  := AllTrim( hb_ValToStr( oRs:Fields( "NOMBRE" ):Value ) )
         hRow[ "CLAVE" ]   := AllTrim( hb_ValToStr( oRs:Fields( "CLAVE" ):Value ) )
         hRow[ "DESCRIP" ] := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "DESCRIP" ):Value ) ) )
         AAdd( aListas, hRow )
         oRs:MoveNext()
      END
      oRs:Close()
      oConn:Close()
   RECOVER USING oErr
   END SEQUENCE

RETURN aListas

STATIC FUNCTION Duns_GuardarSeccion( cDuns, cSeccion, cCadena, cUsuario )
   LOCAL oConn, oCmd, oErr
   LOCAL hResult := { "ok" => .F., "mensaje" => "" }

   hb_Default( @cUsuario, "LCV" )

   IF ! Empty( cCadena )
      cCadena += "æzz0100æzz05" + cUsuario + "æzz02" + cUsuario + "æzz03" + DToC( Date() ) + "æzz04" + Time() + "æ"
   ENDIF

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()
      oCmd  := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_DunsSave"

      oCmd:Parameters:Append( oCmd:CreateParameter( "Return_Value", adInteger, adParamReturnValue ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@Duns",    adVarChar, adParamInput, 9, cDuns ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@seccion", adVarChar, adParamInput, 2, cSeccion ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@cadena",  adVarChar, adParamInput, Max( 1, Len( hb_UTF8ToStr( cCadena ) ) ), hb_UTF8ToStr( cCadena ) ) )

      oCmd:Execute()

      hResult[ "ok" ]      := ( oCmd:Parameters( "Return_Value" ):Value == 0 )
      hResult[ "mensaje" ] := IIf( hResult[ "ok" ], "Sección guardada correctamente.", "No se pudo guardar la sección." )
      oConn:Close()
   RECOVER USING oErr
      hResult[ "ok" ]      := .F.
      hResult[ "mensaje" ] := "Error SQL Server: " + oErr:Description
   END SEQUENCE

RETURN hResult
