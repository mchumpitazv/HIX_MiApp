Vistas comunes de HIX New3

sidebar.html
  Se incluye con:
    @view 'common/sidebar.html'

navbar.html
  Se incluye con:
    @view 'common/navbar.html'

Patrón recomendado para nuevos módulos:

<div class="app-shell">
  @view 'common/sidebar.html'

  <div class="content-panel">
    @view 'common/navbar.html'

    <main class="page-content">
      ...
    </main>
  </div>
</div>
