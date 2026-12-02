FUNCTION Main()
   LOCAL oFlash, cError, cUser, cHtml, oSess

   oSess := USession()

   // En la primera carga absoluta (sin cookie previa), marcamos la sesión,
   // la guardamos para emitir Set-Cookie: HIXNEW3SID y recargamos /login una vez.
   IF Empty( oSess:Get( "_ready" ) )
      oSess:Set( "_ready", .T. )
      oSess:Save()
      URedirect( URoute( "sys.login" ) )
      RETURN NIL
   ENDIF

   oFlash := UFlash( "login" )
   cError := oFlash:Get( "error" )
   cUser  := oFlash:Get( "user"  )
   oFlash:Save()

   IF Empty( cError )
      oFlash := UFlash( "csrf" )
      cError := oFlash:Get( "error" )
      oFlash:Save()
   ENDIF

   cHtml := UView( "sys/login_tweb.html", cUser, cError )
   USession():Save()

RETURN cHtml






