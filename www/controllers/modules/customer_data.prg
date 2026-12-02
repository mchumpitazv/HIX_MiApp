/*-----------------------------------------------------------
  API: Datos de Customer.dbf
 -----------------------------------------------------------*/
PROCEDURE CustomerData(...)

   LOCAL aCustomers := {}
   LOCAL hCustomer
   LOCAL cFile :=  hb_dirbase() + UConfig( "paths", "data", "data" ) + "/customers.dbf"
   LOCAL cAlias := "CUSTOMER"

   USetHeader( "Content-Type",     "application/json; charset=utf-8" )

   IF ! File( cFile )
      USendJson( hb_jsonEncode( aCustomers ) )
      RETURN
   ENDIF

   BEGIN SEQUENCE

      dbUseArea( .T., "DBFCDX", cFile, cAlias, .T., .T. )

      IF Select( cAlias ) > 0

         ( cAlias )->( dbGoTop() )

         DO WHILE !( cAlias )->( Eof() )

            IF !( cAlias )->( Deleted() )

               hCustomer := {=>}
               hCustomer["ID"]       := ( cAlias )->ID
               hCustomer["FIRST"]    := AllTrim( ( cAlias )->FIRST )
               hCustomer["LAST"]     := AllTrim( ( cAlias )->LAST )
               hCustomer["STREET"]   := AllTrim( ( cAlias )->STREET )
               hCustomer["CITY"]     := AllTrim( ( cAlias )->CITY )
               hCustomer["STATE"]    := AllTrim( ( cAlias )->STATE )
               hCustomer["ZIP"]      := AllTrim( ( cAlias )->ZIP )
               hCustomer["HIREDATE"] := DToC( ( cAlias )->HIREDATE )
               hCustomer["MARRIED"]  := ( cAlias )->MARRIED

               AAdd( aCustomers, hCustomer )

            ENDIF

            ( cAlias )->( dbSkip() )

         ENDDO

         ( cAlias )->( dbCloseArea() )

      ENDIF

   RECOVER
      aCustomers := {}
   END SEQUENCE

   USendJson( hb_jsonEncode( aCustomers ) )

RETURN
