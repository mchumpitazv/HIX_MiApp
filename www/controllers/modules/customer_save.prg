/*-----------------------------------------------------------
  API/Form: Guardar cliente
  Nuevo o actualización de Customer.dbf
 -----------------------------------------------------------*/
FUNCTION Main()

   LOCAL oVal
   LOCAL cFile
   LOCAL cAlias := "CUSTOMER"
   LOCAL nId
   LOCAL lEdit := .F.
   LOCAL nNext := 0
   LOCAL dHire := CToD( "" )

   oVal := UValidatePost( { ;
      "ID"       => { "max:12", "ID", "" }, ;
      "FIRST"    => { "required|max:20", "Nombre", "" }, ;
      "LAST"     => { "required|max:20", "Apellido", "" }, ;
      "STREET"   => { "max:30", "Dirección", "" }, ;
      "CITY"     => { "max:30", "Ciudad", "" }, ;
      "STATE"    => { "max:2", "Estado", "" }, ;
      "ZIP"      => { "max:15", "Código postal", "" }, ;
      "HIREDATE" => { "max:10", "Fecha", "" }, ;
      "MARRIED"  => { "required", "Estado civil", "" } ;
   } )

   IF ! oVal:Make()
      UFlash( "customer" ):Set( { "error" => oVal:GetFirstError() } )
      URedirect( "/customer/search" )
      RETURN NIL
   ENDIF

   cFile := hb_dirbase() + "data/customers.dbf"

   IF ! File( cFile )
      UFlash( "customer" ):Set( { "error" => "No se encontró customers.dbf" } )
      URedirect( "/customer/search" )
      RETURN NIL
   ENDIF

   nId := Val( oVal:Get( "ID" ) )

   IF ! Empty( oVal:Get( "HIREDATE" ) )
      dHire := STOD( StrTran( oVal:Get( "HIREDATE" ), "-", "" ) )
   ENDIF

   BEGIN SEQUENCE

      dbUseArea( .T., "DBFCDX", cFile, cAlias, .T., .F. )

      IF nId > 0
         ( cAlias )->( dbGoTop() )
         LOCATE FOR ( cAlias )->ID == nId
         lEdit := Found()
      ENDIF

      IF lEdit
         IF !( cAlias )->( RLock() )
            BREAK
         ENDIF
      ELSE
         ( cAlias )->( dbGoTop() )
         DO WHILE !( cAlias )->( Eof() )
            nNext := Max( nNext, ( cAlias )->ID )
            ( cAlias )->( dbSkip() )
         ENDDO
         nId := nNext + 1
         ( cAlias )->( dbAppend() )
      ENDIF

      REPLACE ( cAlias )->ID       WITH nId
      REPLACE ( cAlias )->FIRST    WITH Left( AllTrim( oVal:Get( "FIRST" ) ), 20 )
      REPLACE ( cAlias )->LAST     WITH Left( AllTrim( oVal:Get( "LAST" ) ), 20 )
      REPLACE ( cAlias )->STREET   WITH Left( AllTrim( oVal:Get( "STREET" ) ), 30 )
      REPLACE ( cAlias )->CITY     WITH Left( AllTrim( oVal:Get( "CITY" ) ), 30 )
      REPLACE ( cAlias )->STATE    WITH Left( AllTrim( oVal:Get( "STATE" ) ), 2 )
      REPLACE ( cAlias )->ZIP      WITH Left( AllTrim( oVal:Get( "ZIP" ) ), 15 )
      REPLACE ( cAlias )->HIREDATE WITH dHire
      REPLACE ( cAlias )->MARRIED  WITH ( oVal:Get( "MARRIED" ) == "1" )

      IF lEdit
         ( cAlias )->( dbUnlock() )
      ENDIF

      ( cAlias )->( dbCloseArea() )

   RECOVER
      IF Select( cAlias ) > 0
         ( cAlias )->( dbCloseArea() )
      ENDIF
      UFlash( "customer" ):Set( { "error" => "No fue posible guardar el cliente." } )
      URedirect( "/customer/search" )
      RETURN NIL
   END SEQUENCE

   UFlash( "customer" ):Set( { "success" => IF( lEdit, "Cliente actualizado correctamente.", "Cliente creado correctamente." ) } )
   URedirect( "/customer/search" )

RETURN NIL
