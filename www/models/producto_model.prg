// C:\HIX_MiApp\www\models\producto_model.prg
#include "c:/HIX_MiApp/www/models/db_conn.prg"

#define adCmdStoredProc  4
#define adParamInput     1
#define adDouble         5
#define adVarChar      200

STATIC FUNCTION Producto_Listar()

   LOCAL oConn, oCmd, oRs, oErr
   LOCAL aRows := {}
   LOCAL hRow

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }

      oConn := Db_OpenConn()

      oCmd := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Producto_Listar"

      oRs := oCmd:Execute()

      WHILE ! oRs:Eof()
         hRow := { => }
         hRow[ "CODIGO" ]   := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "CODIGO" ):Value ) ) )
         hRow[ "PRODUCTO" ] := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "PRODUCTO" ):Value ) ) )
         hRow[ "PROCESO" ]  := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "PROCESO" ):Value ) ) )         
         hRow[ "CARGO_BASE" ] := oRs:Fields( "CARGO_BASE" ):Value         

         AAdd( aRows, hRow )
         oRs:MoveNext()
      END

      oRs:Close()
      oConn:Close()

   RECOVER USING oErr
      RETURN { "error_sql" => oErr:Description }
   END SEQUENCE

RETURN aRows

// ------------------------------------------------------------- //

STATIC FUNCTION Producto_Guardar( cCodigo, cProducto, nCargoBase, cProceso )

   LOCAL oConn, oCmd, oErr
   LOCAL hResult := { "ok" => .F., "mensaje" => "" }

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }

      oConn := Db_OpenConn()

      oCmd := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Producto_Guardar"

      oCmd:Parameters:Append( oCmd:CreateParameter( "@CODIGO",     adVarChar, adParamInput,  1, Left( hb_UTF8ToStr( cCodigo ), 1 ) ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@PRODUCTO",   adVarChar, adParamInput, 30, Left( hb_UTF8ToStr( cProducto ), 30 ) ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@CARGO_BASE", adDouble,  adParamInput,  8, nCargoBase ) )
      oCmd:Parameters:Append( oCmd:CreateParameter( "@PROCESO",    adVarChar, adParamInput,  8, Left( hb_UTF8ToStr( cProceso ), 8 ) ) )


      oCmd:Execute()

      hResult[ "ok" ]      := .T.
      hResult[ "mensaje" ] := "Producto guardado correctamente."

      oConn:Close()

   RECOVER USING oErr
      hResult[ "ok" ]      := .F.
      hResult[ "mensaje" ] := "Error SQL Server: " + oErr:Description
   END SEQUENCE

RETURN hResult

// ------------------------------------------------------------- //

STATIC FUNCTION Producto_Eliminar( cCodigo )

   LOCAL oConn, oCmd, oErr
   LOCAL hResult := { "ok" => .F., "mensaje" => "" }

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }

      oConn := Db_OpenConn()

      oCmd := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Producto_Eliminar"

      oCmd:Parameters:Append( oCmd:CreateParameter( "@CODIGO", adVarChar, adParamInput, 1, Left( cCodigo, 1 ) ) )

      oCmd:Execute()

      hResult[ "ok" ]      := .T.
      hResult[ "mensaje" ] := "Producto eliminado correctamente."

      oConn:Close()

   RECOVER USING oErr
      hResult[ "ok" ]      := .F.
      hResult[ "mensaje" ] := "Error SQL Server: " + oErr:Description
   END SEQUENCE

RETURN hResult
