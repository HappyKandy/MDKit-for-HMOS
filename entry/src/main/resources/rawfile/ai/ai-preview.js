(function () {
  const root = document.getElementById('ai-preview-content');
  const md = window.markdownit({
    html: true,
    linkify: true,
    typographer: true,
    highlight(str, lang) {
      if (lang && window.hljs && window.hljs.getLanguage(lang)) {
        try {
          return `<pre><code class="hljs language-${lang}">${window.hljs.highlight(str, { language: lang }).value}</code></pre>`;
        } catch (_err) {
        }
      }
      const escaped = window.markdownit().utils.escapeHtml(str);
      return `<pre><code class="hljs">${escaped}</code></pre>`;
    }
  });

  function renderEmpty() {
    root.innerHTML = '<div class="ai-preview-empty">No AI output yet.</div>';
  }

  window.setAiPreviewTheme = function (mode) {
    document.body.setAttribute('data-color-mode', mode === 'light' ? 'light' : 'dark');
  };

  window.setAiPreviewMarkdown = function (markdown) {
    const source = String(markdown || '').trim();
    if (!source) {
      renderEmpty();
      return;
    }
    root.innerHTML = md.render(source);
  };

  renderEmpty();
})();
