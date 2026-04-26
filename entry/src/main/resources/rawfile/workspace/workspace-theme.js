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

    function setEditorPreferences(fontSize, lineHeight) {
      var nextFontSize = Math.max(11, Math.min(24, Number(fontSize) || 14));
      var nextLineHeight = Math.max(16, Math.min(36, Number(lineHeight) || 22));
      document.body.style.setProperty('--workspace-editor-font-size-base', nextFontSize + 'px');
      document.body.style.setProperty('--workspace-editor-line-height-base', nextLineHeight + 'px');
      onZoomChange();
    }

    return {
      setTheme: setTheme,
      setZoom: setZoom,
      setEditorPreferences: setEditorPreferences
    };
  }

  window.createWorkspaceTheme = createWorkspaceTheme;
})();
