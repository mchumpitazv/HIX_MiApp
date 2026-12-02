FUNCTION Main()
   LOCAL oSess      := USession()
   LOCAL hUser      := oSess:Get( "_auth_user" )
   LOCAL cNombre    := "Usuario"
   LOCAL cRolesRaw  := ""
   LOCAL hPermisos  := { => }
   LOCAL cSubtitulo := "Acceso Básico"
   LOCAL nActivos   := 0
   LOCAL cVal

   IF ValType( hUser ) == "H"
      cNombre := If( hb_HHasKey( hUser, "name" ) .AND. ValType( hUser[ "name" ] ) == "C" .AND. !Empty( hUser[ "name" ] ), ;
                     hUser[ "name" ], "Usuario" )

      // Busca el JSON tanto en la clave "roles" como en "role"
      IF hb_HHasKey( hUser, "roles" )
         cRolesRaw := hUser[ "roles" ]
      ELSEIF hb_HHasKey( hUser, "role" )
         cRolesRaw := hUser[ "role" ]
      ENDIF

      IF ValType( cRolesRaw ) == "C" .AND. !Empty( cRolesRaw )
         hb_jsonDecode( cRolesRaw, @hPermisos )
      ELSEIF ValType( cRolesRaw ) == "H"
         hPermisos := cRolesRaw
      ENDIF
   ENDIF

   IF ValType( hPermisos ) != "H"
      hPermisos := { => }
   ENDIF

   // Cuenta cuántos módulos tienen permisos no vacíos
   FOR EACH cVal IN hPermisos
      IF !Empty( cVal )
         nActivos++
      ENDIF
   NEXT

   cSubtitulo := If( nActivos > 0, hb_ntos( nActivos ) + " Módulos activos", "Sin módulos asignados" )

RETURN UView( "sys/menu_tweb.html", cNombre, cSubtitulo, hPermisos )







