FUNCTION Main()
   LOCAL oVal
   LOCAL oSess, hUser

  // 1. Validar campos recibidos por POST (coinciden con los atributos 'name' del formulario)
   oVal := UValidatePost( { ;
      "username" => { "required|min:3|max:30", "Usuario",    "" }, ;
      "password" => { "required|min:4",        "Contraseña", "" }  ;
   } )

   IF ! oVal:Make()
      UFlash( "login" ):Set( { "error" => oVal:GetFirstError(), "user" => oVal:Get( "username" ) } )
      URedirect( URoute( "sys.login" ) )
      RETURN NIL
   ENDIF

   // 2. Consultar credenciales en SQL Server
   hUser := ModelUser( oVal:Get( "username" ), oVal:Get( "password" ) )

   /*
   // ---> LÍNEA TEMPORAL DE DEPURACIÓN <---
   RETURN USendJson( { ;
      "recibido_user" => oVal:Get( "username" ), ;
      "recibido_pass" => oVal:Get( "password" ), ;
      "tipo_dato"     => ValType( hUser ), ;
      "contenido"     => hUser ;
   } )

   */
   
   // 3. Guarda sesión y redirige (Patrón PRG)
   IF ValType( hUser ) == "H"
      oSess := USession()
      oSess:Set( UMwConfig( "auth", "session_user_key" ), hUser )
      oSess:Save()

      URedirect( UMwConfig( "auth", "redirect_accept" ) )
   ELSE
      UFlash( "login" ):Set( { "error" => "Usuario o contraseña incorrectos.", "user" => oVal:Get( "username" ) } )
      URedirect( UMwConfig( "auth", "redirect_login" ) )
   ENDIF

RETURN NIL

#include "c:/HIX_MiApp/www/models/model_oper_tweb.prg"



