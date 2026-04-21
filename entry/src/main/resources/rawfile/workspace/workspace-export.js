(function() {
  function createWorkspaceExport(options) {
    var md = options.md;
    var exportRootEl = document.getElementById('pdf-export-root');
    if (!exportRootEl) {
      exportRootEl = document.createElement('div');
      exportRootEl.id = 'pdf-export-root';
      exportRootEl.className = 'pdf-export-root';
      document.body.appendChild(exportRootEl);
    }

    function beginExport(markdownText) {
      exportRootEl.innerHTML = '<main class="pdf-export-document preview-content">' +
        md.render(markdownText || '') +
        '</main>';
      document.documentElement.classList.add('pdf-exporting');
      document.body.classList.add('pdf-exporting');
      return 'ready';
    }

    function endExport() {
      document.documentElement.classList.remove('pdf-exporting');
      document.body.classList.remove('pdf-exporting');
      exportRootEl.innerHTML = '';
      return 'done';
    }

    window.beginPdfExport = beginExport;
    window.endPdfExport = endExport;

    return {
      beginExport: beginExport,
      endExport: endExport
    };
  }

  window.createWorkspaceExport = createWorkspaceExport;
})();
