(function() {
  function isWhitespace(code) {
    return code === 0x09 || code === 0x0a || code === 0x0d || code === 0x20;
  }

  function isDigit(code) {
    return code >= 0x30 && code <= 0x39;
  }

  function isEscaped(state, pos) {
    var slashCount = 0;
    var index = pos - 1;
    while (index >= 0 && state.src.charCodeAt(index) === 0x5c) {
      slashCount++;
      index--;
    }
    return slashCount % 2 === 1;
  }

  function createMathToken(state, silent, start, end, content, displayMode) {
    if (silent) {
      return true;
    }
    var token = state.push(displayMode ? 'math_block' : 'math_inline', displayMode ? 'div' : 'span', 0);
    token.markup = displayMode ? '$$' : '$';
    token.content = content;
    if (displayMode) {
      token.block = true;
      token.map = [start, end];
    }
    return true;
  }

  function canOpenInlineMath(state, start) {
    var prevChar = start > 0 ? state.src.charCodeAt(start - 1) : -1;
    var nextChar = start + 1 < state.posMax ? state.src.charCodeAt(start + 1) : -1;
    if (nextChar < 0 || nextChar === 0x24 || isWhitespace(nextChar)) {
      return false;
    }
    if (isDigit(prevChar) && isDigit(nextChar)) {
      return false;
    }
    return true;
  }

  function isValidInlineClose(state, match) {
    var prevChar = match > 0 ? state.src.charCodeAt(match - 1) : -1;
    var nextChar = match + 1 < state.posMax ? state.src.charCodeAt(match + 1) : -1;
    if (prevChar < 0 || isWhitespace(prevChar)) {
      return false;
    }
    if (isDigit(prevChar) && isDigit(nextChar)) {
      return false;
    }
    return true;
  }

  function inlineMathRule(state, silent) {
    var start = state.pos;
    if (state.src.charCodeAt(start) !== 0x24 || isEscaped(state, start)) {
      return false;
    }
    if (start + 1 >= state.posMax || !canOpenInlineMath(state, start)) {
      return false;
    }
    var match = start + 1;
    while (match < state.posMax) {
      if (state.src.charCodeAt(match) === 0x24 &&
        !isEscaped(state, match) &&
        isValidInlineClose(state, match)) {
        break;
      }
      match++;
    }
    if (match >= state.posMax) {
      return false;
    }
    if (match === start + 1) {
      return false;
    }
    var content = state.src.slice(start + 1, match);
    if (!content || /^\s+$/.test(content)) {
      return false;
    }
    state.pos = match + 1;
    return createMathToken(state, silent, 0, 0, content, false);
  }

  function blockMathRule(state, startLine, endLine, silent) {
    var start = state.bMarks[startLine] + state.tShift[startLine];
    var max = state.eMarks[startLine];
    if (start + 2 > max) {
      return false;
    }
    if (state.src.slice(start, start + 2) !== '$$') {
      return false;
    }

    var firstLine = state.src.slice(start + 2, max);
    var nextLine = startLine;
    var lastLine = '';
    var found = false;

    if (firstLine.trim() === '$$') {
      return false;
    }

    if (firstLine.trim().slice(-2) === '$$') {
      firstLine = firstLine.trim().slice(0, -2);
      found = true;
    }

    while (!found) {
      nextLine++;
      if (nextLine >= endLine) {
        return false;
      }
      start = state.bMarks[nextLine] + state.tShift[nextLine];
      max = state.eMarks[nextLine];
      lastLine = state.src.slice(start, max);
      if (lastLine.trim().slice(-2) === '$$') {
        lastLine = lastLine.trim().slice(0, -2);
        found = true;
      }
    }

    var content = firstLine;
    if (nextLine > startLine) {
      content += '\n' + state.getLines(startLine + 1, nextLine, state.tShift[startLine], false);
      content += lastLine;
    }

    if (!content || !content.trim()) {
      return false;
    }

    state.line = nextLine + 1;
    return createMathToken(state, silent, startLine, nextLine + 1, content.trim(), true);
  }

  function escapeHtml(value) {
    return String(value)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function renderMathError(content, displayMode, reason) {
    var tagName = displayMode ? 'div' : 'span';
    var title = reason ? ' title="' + escapeHtml(reason) + '"' : '';
    return '<' + tagName + ' class="math-error"' + title + '>' +
      '<span class="math-error-label">LaTeX error</span>' +
      '<code class="math-error-source">' + escapeHtml((displayMode ? '$$' : '$') + content + (displayMode ? '$$' : '$')) + '</code>' +
      '</' + tagName + '>';
  }

  function renderMath(content, displayMode) {
    if (!window.katex || typeof window.katex.renderToString !== 'function') {
      return renderMathError(content, displayMode, 'KaTeX runtime unavailable');
    }
    try {
      return window.katex.renderToString(content, {
        displayMode: displayMode,
        throwOnError: true,
        output: 'htmlAndMathml',
        strict: 'warn',
        trust: false,
        maxSize: 1000,
        maxExpand: 1000
      });
    } catch (err) {
      return renderMathError(content, displayMode, err && err.message ? err.message : 'Unknown KaTeX error');
    }
  }

  function createWorkspaceMath() {
    function applyToMarkdownIt(md) {
      md.inline.ruler.before('escape', 'math_inline', inlineMathRule);
      md.block.ruler.before('fence', 'math_block', blockMathRule, {
        alt: ['paragraph', 'reference', 'blockquote', 'list']
      });

      md.renderer.rules.math_inline = function(tokens, idx) {
        return renderMath(tokens[idx].content, false);
      };

      md.renderer.rules.math_block = function(tokens, idx) {
        var token = tokens[idx];
        var attrs = '';
        if (token.map && token.map.length) {
          attrs = ' data-source-line="' + (token.map[0] + 1) + '"';
        }
        return '<div class="math-block"' + attrs + '>' + renderMath(token.content, true) + '</div>\n';
      };
    }

    return {
      applyToMarkdownIt: applyToMarkdownIt
    };
  }

  window.createWorkspaceMath = createWorkspaceMath;
})();
