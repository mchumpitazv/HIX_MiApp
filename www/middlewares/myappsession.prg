FUNCTION MyAppSession( oCtx )

   LOCAL o := UBaseMiddleware():New( oCtx )

   o:Add( UMiddleware():New( "HIX_MwSession" ) )

RETURN o:Run()
