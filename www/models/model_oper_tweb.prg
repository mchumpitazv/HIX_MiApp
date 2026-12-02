// C:\HIX_MiApp\www\models\modeluser.prg
#include "c:/HIX_MiApp/www/models/db_conn.prg"

#define adCmdStoredProc  4
#define adParamInput     1
#define adVarChar      200

STATIC FUNCTION ModelUser( cUsuario, cPassword )
   LOCAL oConn, oCmd, oRs, oErr
   LOCAL hUser := NIL
   LOCAL cStoredPass

   BEGIN SEQUENCE WITH {| oE | oErr := oE, Break( oE ) }
      oConn := Db_OpenConn()

      //confirma que Db_OpenConn() y Sql_Log() funcionan
      Sql_Log( "OK: Conexión SQL abierta correctamente (State = " + hb_ntos( oConn:State ) + ")" )

      oCmd  := win_oleCreateObject( "ADODB.Command" )
      oCmd:ActiveConnection := oConn
      oCmd:CommandType      := adCmdStoredProc
      oCmd:CommandText      := "dbo.sp_Operador_ValidarLogin"

      oCmd:Parameters:Append( oCmd:CreateParameter( "@USUARIO",  adVarChar, adParamInput, 30, Left( hb_UTF8ToStr( cUsuario ), 30 ) ) )
      //oCmd:Parameters:Append( oCmd:CreateParameter( "@PASSWORD", adVarChar, adParamInput, 60, Left( hb_UTF8ToStr( cPassword ), 60 ) ) )

      oRs := oCmd:Execute()
      IF ! oRs:Eof()
         cStoredPass := AllTrim( hb_ValToStr( oRs:Fields( "PASSWORD" ):Value ) )

         Sql_Log( "HASH_ADMIN: " + Password_Hash( "1234" ) )

         // Verificamos la contraseña ingresada contra el hash de la base de datos
         IF Password_Verify( hb_UTF8ToStr( cPassword ), cStoredPass )
            hUser := { => }
            //hUser[ "id" ]       := oRs:Fields( "ID" ):Value
            hUser[ "username" ] := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "CODIGO" ):Value ) ) )
            hUser[ "name" ]     := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "NOMBRE" ):Value ) ) )
            hUser[ "pass" ]     := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "PASSWORD" ):Value ) ) )
            hUser[ "roles" ]    := hb_StrToUTF8( AllTrim( hb_ValToStr( oRs:Fields( "ROL" ):Value ) ) )
         ENDIF
      ENDIF

   RECOVER USING oErr
      // Registrar fallo real para diagnóstico sin confundirlo con clave inválida
      Sql_Log( "Error SQL en ModelUser: " + oErr:Description )
      hUser := NIL

   ALWAYS
      // Se ejecuta SIEMPRE (haya error o no), devolviendo la conexión limpia al Pool
      IF ValType( oRs ) == "O" .AND. oRs:State == 1
         oRs:Close()
      ENDIF
      IF ValType( oConn ) == "O" .AND. oConn:State == 1
         oConn:Close()
      ENDIF
   END SEQUENCE

RETURN hUser

// Genera un hash seguro con salt aleatorio para guardar nuevos usuarios
STATIC FUNCTION Password_Hash( cPlain )
   LOCAL cSalt := hb_StrToHex( hb_randStr( 8 ) )
   LOCAL cHash := Upper( hb_SHA256( cSalt + cPlain ) )
RETURN cSalt + "$" + cHash

// Verifica si la contraseña coincide con el hash guardado ("SALT$HASH")
STATIC FUNCTION Password_Verify( cPlain, cStored )
   LOCAL nPos := At( "$", cStored )
   LOCAL cSalt, cExpected

   IF nPos == 0
      RETURN .F.
   ENDIF

   cSalt     := Left( cStored, nPos - 1 )
   cExpected := Upper( hb_SHA256( cSalt + cPlain ) )

RETURN ( cSalt + "$" + cExpected ) == Upper( AllTrim( cStored ) )
