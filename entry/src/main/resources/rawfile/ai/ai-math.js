(function () {
  const root = document.getElementById('ai-math-content');

  function renderEmpty() {
    root.innerHTML = '<div class="ai-math-empty">No formula</div>';
  }

  function renderError(formula, message) {
    root.innerHTML = '<div class="ai-math-error">' + String(message || 'Formula render failed') + '</div>';
  }

  window.setAiMathTheme = function (mode) {
    document.body.setAttribute('data-color-mode', mode === 'light' ? 'light' : 'dark');
  };

  window.setAiMathFormula = function (formula, fontSize, displayMode) {
    const source = String(formula || '').trim();
    const isDisplayMode = displayMode !== false;
    document.body.setAttribute('data-display-mode', isDisplayMode ? 'block' : 'inline');
    if (!source) {
      renderEmpty();
      return;
    }
    if (!window.katex || typeof window.katex.renderToString !== 'function') {
      renderError(source, 'KaTeX unavailable');
      return;
    }
    try {
      const html = window.katex.renderToString(source, {
        displayMode: isDisplayMode,
        throwOnError: true,
        output: 'htmlAndMathml',
        strict: 'warn',
        trust: false,
        maxSize: 1000,
        maxExpand: 1000
      });
      root.innerHTML = '<div class="ai-math-display" style="font-size:' + Number(fontSize || 18) + 'px">' + html + '</div>';
    } catch (err) {
      renderError(source, err && err.message ? err.message : 'Formula render failed');
    }
  };

  window.measureAiMath = function () {
    const display = root.querySelector('.ai-math-display');
    const katex = root.querySelector('.katex');
    const katexHtml = root.querySelector('.katex-html');
    const targets = [root, display, katex, katexHtml].filter(Boolean);
    let width = 0;
    let height = 0;
    targets.forEach((target) => {
      const rect = target.getBoundingClientRect();
      width = Math.max(width, rect.width, target.scrollWidth || 0, target.clientWidth || 0);
      height = Math.max(height, rect.height, target.scrollHeight || 0, target.clientHeight || 0);
    });
    return encodeURIComponent(JSON.stringify({
      width: Math.ceil(width + 4),
      height: Math.ceil(height + 2)
    }));
  };

  renderEmpty();
})();
