(function() {
  function createWorkspaceTheme(options) {
    var onZoomChange = options.onZoomChange || function() {};
    var onThemeChange = options.onThemeChange || function() {};

    function setTheme(colorMode) {
      var nextColorMode = colorMode === 'light' ? 'light' : 'dark';
      document.body.dataset.colorMode = nextColorMode;
      onThemeChange(nextColorMode);
    }

    function setZoom(zoomPercent) {
      var nextZoom = Math.max(80, Math.min(125, Number(zoomPercent) || 84));
      document.body.style.setProperty('--workspace-scale', String(nextZoom / 100));
      onZoomChange(nextZoom);
    }

    return {
      setTheme: setTheme,
      setZoom: setZoom
    };
  }

  window.createWorkspaceTheme = createWorkspaceTheme;
})();
