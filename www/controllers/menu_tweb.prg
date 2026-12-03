FUNCTION Main()
   LOCAL oSess      := USession()
   LOCAL hUser      := oSess:Get( "_auth_user" )
   LOCAL cNombre    := "Usuario"
   LOCAL cRolesRaw  := ""
   LOCAL hPermisos  := { => }
   LOCAL cSubtitulo := "Acceso Básico"
   LOCAL nActivos   := 0
   LOCAL cVal

   // 1. Verificar que exista un usuario autenticado en la sesión
   IF ValType( hUser ) == "H"
      cNombre := If( hb_HHasKey( hUser, "name" ) .AND. ValType( hUser[ "name" ] ) == "C" .AND. !Empty( hUser[ "name" ] ), ;
                     hUser[ "name" ], "Usuario" )

      // 2. Obtener el texto JSON de permisos (puede venir como "roles" o "role")
      IF hb_HHasKey( hUser, "roles" )
         cRolesRaw := hUser[ "roles" ]
      ELSEIF hb_HHasKey( hUser, "role" )
         cRolesRaw := hUser[ "role" ]
      ENDIF

      // 3. Convertir el JSON string en un Hash de Harbour para pasarlo a la vista
      IF ValType( cRolesRaw ) == "C" .AND. !Empty( cRolesRaw )
         hb_jsonDecode( cRolesRaw, @hPermisos )
      ELSEIF ValType( cRolesRaw ) == "H"
         hPermisos := cRolesRaw
      ENDIF
   ENDIF

   IF ValType( hPermisos ) != "H"
      hPermisos := { => }
   ENDIF

   // 4. Contar cuántos módulos tiene habilitados (con permisos no vacíos)
   FOR EACH cVal IN hPermisos
      IF !Empty( cVal )
         nActivos++
      ENDIF
   NEXT

   cSubtitulo := If( nActivos > 0, hb_ntos( nActivos ) + " Módulos activos", "Sin módulos asignados" )

// 5. Renderizar la vista TWeb enviando los 3 parámetros
RETURN UView( "sys/menu_tweb.html", cNombre, cSubtitulo, hPermisos )








