(function() {
  function normalizeFenceLanguage(lang) {
    var name = (lang || '').trim().toLowerCase();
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
      cxx: 'cpp',
      cc: 'cpp',
      'c++': 'cpp',
      hpp: 'cpp',
      hh: 'cpp',
      ps1: 'powershell',
      psm1: 'powershell',
      psd1: 'powershell'
    };
    return aliasMap[name] || name;
  }

  function createWorkspaceMarkdown() {
    var math = window.createWorkspaceMath ? window.createWorkspaceMath() : null;
    var md = window.markdownit({
      html: true,
      linkify: true,
      typographer: true,
      highlight: function(str, lang) {
        var normalized = normalizeFenceLanguage(lang);
        if (normalized && window.hljs && hljs.getLanguage(normalized)) {
          try {
            return '<pre class="hljs"><code>' +
              hljs.highlight(str, { language: normalized, ignoreIllegals: true }).value +
              '</code></pre>';
          } catch (err) {}
        }
        return '<pre class="hljs"><code>' + md.utils.escapeHtml(str) + '</code></pre>';
      }
    });

    if (math && typeof math.applyToMarkdownIt === 'function') {
      math.applyToMarkdownIt(md);
    }

    var blockRules = ['paragraph_open', 'heading_open', 'blockquote_open',
      'bullet_list_open', 'ordered_list_open', 'table_open'];
    blockRules.forEach(function(rule) {
      var defaultRenderer = md.renderer.rules[rule];
      md.renderer.rules[rule] = function(tokens, idx, options, env, self) {
        var token = tokens[idx];
        if (token.map && token.map.length) {
          token.attrSet('data-source-line', String(token.map[0] + 1));
        }
        if (defaultRenderer) {
          return defaultRenderer(tokens, idx, options, env, self);
        }
        return self.renderToken(tokens, idx, options);
      };
    });

    var defaultFence = md.renderer.rules.fence;
    md.renderer.rules.fence = function(tokens, idx, options, env, self) {
      var token = tokens[idx];
      var result = defaultFence(tokens, idx, options, env, self);
      if (token.map && token.map.length) {
        result = result.replace('<pre', '<pre data-source-line="' + (token.map[0] + 1) + '"');
      }
      return result;
    };

    return md;
  }

  window.createWorkspaceMarkdown = createWorkspaceMarkdown;
})();
