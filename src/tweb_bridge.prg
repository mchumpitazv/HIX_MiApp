#include "common.ch"

REQUEST WIN_OLECREATEOBJECT, WIN_OLEAUTO
REQUEST HB_HGETDEF, HB_VALTOSTR, HB_JSONENCODE, HB_JSONDECODE

// ------------------------------------------------------------- //
// Puente limpio entre TWeb (UT) y HIX Server
// ------------------------------------------------------------- //

FUNCTION UDo_ErrorMsg( cDescription, cSubsystem )

   LOCAL oError := ErrorNew()

   hb_default( @cSubsystem, "TWeb" )

   oError:Subsystem   := cSubsystem
   oError:SubCode     := 666
   oError:Severity    := 2
   oError:Description := cDescription

   Eval( ErrorBlock(), oError )

   RETURN NIL

// ------------------------------------------------------------- //

FUNCTION ULoadHtml( cFileHtml, ... )

   RETURN UView( cFileHtml, ... )

// ------------------------------------------------------------- //

FUNCTION UReplaceBlocks( cCode, cStartBlock, cEndBlock, cParams, ... )

   LOCAL nStart, nEnd, cBlock
   LOCAL lReplaced := .F.
   LOCAL uValue, oError

   hb_default( @cEndBlock, "}}" )
   hb_default( @cParams, "" )

   BEGIN SEQUENCE WITH {| oErr | oError := oErr, Break( oErr ) }

      WHILE ( nStart := At( cStartBlock, cCode ) ) != 0 .AND. ;
            ( nEnd := At( cEndBlock, cCode ) ) != 0

         cBlock := SubStr( cCode, nStart + Len( cStartBlock ), nEnd - nStart - Len( cEndBlock ) )
         uValue := Eval( &( "{ |" + cParams + "| " + cBlock + " }" ), ... )

         cCode := SubStr( cCode, 1, nStart - 1 ) + ;
                  hb_ValToStr( uValue ) + ;
                  SubStr( cCode, nEnd + Len( cEndBlock ) )

         lReplaced := .T.
      END

   RECOVER USING oError
      cCode := "Error en bloque TWeb: " + oError:description
   END SEQUENCE

   RETURN If( hb_PIsByRef( 1 ), lReplaced, cCode )

   FUNCTION UInlinePrg( cHtml ); RETURN cHtml