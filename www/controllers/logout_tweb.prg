FUNCTION Main()
   LOCAL oSess := USession()

   IF ValType( oSess ) == "O"
      oSess:Set( "_auth_user", NIL )      
   ENDIF

   URedirect( URoute( "sys.login" ) )

RETURN NIL

