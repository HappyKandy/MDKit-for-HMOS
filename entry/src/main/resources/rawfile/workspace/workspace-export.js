(function() {
  function createWorkspaceExport(options) {
    var md = options.md;
    var exportRootEl = document.getElementById('pdf-export-root');
    var exportVersion = 0;
    if (!exportRootEl) {
      exportRootEl = document.createElement('div');
      exportRootEl.id = 'pdf-export-root';
      exportRootEl.className = 'pdf-export-root';
      document.body.appendChild(exportRootEl);
    }

    function clampNumber(value, min, max, fallback) {
      var nextValue = Number(value);
      if (!isFinite(nextValue)) {
        return fallback;
      }
      return Math.max(min, Math.min(max, nextValue));
    }

    function setExportPreferences(marginVertical, marginHorizontal, fontSize, lineHeightPercent) {
      var rootStyle = document.documentElement.style;
      rootStyle.setProperty('--pdf-export-margin-vertical',
        clampNumber(marginVertical, 0, 60, 26) + 'mm');
      rootStyle.setProperty('--pdf-export-margin-horizontal',
        clampNumber(marginHorizontal, 0, 60, 30) + 'mm');
      rootStyle.setProperty('--pdf-export-font-size',
        clampNumber(fontSize, 10, 24, 14) + 'px');
      rootStyle.setProperty('--pdf-export-line-height',
        String(clampNumber(lineHeightPercent, 120, 220, 162) / 100));
      return 'done';
    }

    function escapeHtml(value) {
      return String(value || '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#39;');
    }

    function normalizeLanguage(language) {
      var lower = String(language || '').toLowerCase();
      if (!lower) {
        return '';
      }
      var aliasMap = {
        js: 'javascript',
        jsx: 'javascript',
        ts: 'typescript',
        tsx: 'typescript',
        py: 'python',
        sh: 'bash',
        shell: 'bash',
        zsh: 'bash',
        yml: 'yaml',
        htm: 'html',
        cxx: 'cpp',
        cc: 'cpp',
        hpp: 'cpp',
        hh: 'cpp',
        ps1: 'powershell',
        psm1: 'powershell',
        psd1: 'powershell',
        rs: 'rust',
        kt: 'kotlin',
        kts: 'kotlin',
        cs: 'csharp',
        conf: 'ini',
        properties: 'ini'
      };
      return aliasMap[lower] || lower;
    }

    function renderCodeHtml(fileName, content, language) {
      var normalized = normalizeLanguage(language);
      var highlighted = escapeHtml(content);
      if (normalized && window.hljs && typeof hljs.getLanguage === 'function' && hljs.getLanguage(normalized)) {
        try {
          highlighted = hljs.highlight(content || '', { language: normalized, ignoreIllegals: true }).value;
        } catch (_) {
          highlighted = escapeHtml(content);
        }
      }
      var languageClass = normalized ? ' language-' + normalized : '';
      var title = fileName ? '<div class="pdf-export-code-title">' + escapeHtml(fileName) + '</div>' : '';
      return '<main class="pdf-export-document">' +
        title +
        '<pre class="hljs"><code class="hljs' + languageClass + '">' + highlighted + '</code></pre>' +
        '</main>';
    }

    function waitForImages(version) {
      var images = exportRootEl.querySelectorAll('img');
      if (!images.length) {
        return Promise.resolve('ready');
      }
      return Promise.all(Array.prototype.map.call(images, function(imageEl) {
        return new Promise(function(resolve) {
          if (version !== exportVersion || imageEl.complete) {
            resolve('ready');
            return;
          }
          var done = function() {
            imageEl.removeEventListener('load', done);
            imageEl.removeEventListener('error', done);
            resolve('ready');
          };
          imageEl.addEventListener('load', done, { once: true });
          imageEl.addEventListener('error', done, { once: true });
        });
      }));
    }

    function waitForExportReady(version) {
      return new Promise(function(resolve) {
        requestAnimationFrame(function() {
          requestAnimationFrame(function() {
            if (version !== exportVersion) {
              resolve('stale');
              return;
            }
            waitForImages(version).then(function() {
              if (version !== exportVersion) {
                resolve('stale');
                return;
              }
              if (document.fonts && typeof document.fonts.ready === 'object' &&
                typeof document.fonts.ready.then === 'function') {
                document.fonts.ready.then(function() {
                  if (version !== exportVersion) {
                    resolve('stale');
                    return;
                  }
                  void exportRootEl.offsetHeight;
                  resolve('ready');
                }, function() {
                  void exportRootEl.offsetHeight;
                  resolve('ready');
                });
                return;
              }
              void exportRootEl.offsetHeight;
              resolve('ready');
            });
          });
        });
      });
    }

    function beginExport(markdownText) {
      endExport(false);
      exportVersion++;
      var version = exportVersion;
      exportRootEl.innerHTML = '<main class="pdf-export-document">' +
        md.render(markdownText || '') +
        '</main>';
      document.documentElement.classList.add('pdf-exporting');
      document.body.classList.add('pdf-exporting');
      return waitForExportReady(version);
    }

    function beginCodeExport(fileName, content, language) {
      endExport(false);
      exportVersion++;
      var version = exportVersion;
      exportRootEl.innerHTML = renderCodeHtml(fileName, content || '', language || '');
      document.documentElement.classList.add('pdf-exporting');
      document.body.classList.add('pdf-exporting');
      return waitForExportReady(version);
    }

    function endExport(invalidatePendingWork) {
      if (invalidatePendingWork !== false) {
        exportVersion++;
      }
      document.documentElement.classList.remove('pdf-exporting');
      document.body.classList.remove('pdf-exporting');
      exportRootEl.innerHTML = '';
      return 'done';
    }

    window.beginPdfExport = beginExport;
    window.beginPdfCodeExport = beginCodeExport;
    window.endPdfExport = endExport;
    window.setPdfExportPreferences = setExportPreferences;
    window.waitForPdfExportReady = waitForExportReady;

    return {
      beginExport: beginExport,
      beginCodeExport: beginCodeExport,
      endExport: endExport,
      setExportPreferences: setExportPreferences,
      waitForExportReady: waitForExportReady
    };
  }

  window.createWorkspaceExport = createWorkspaceExport;
})();
