(function() {
  function getLineText(editor, lineNumber) {
    return editor.getLine(lineNumber) || '';
  }

  function getFenceInfo(lineText) {
    var match = lineText.match(/^\s*(```+|~~~+)/);
    if (!match) {
      return null;
    }
    return {
      markerChar: match[1].charAt(0),
      markerLength: match[1].length
    };
  }

  function findOpeningFence(editor, lineNumber) {
    for (var line = lineNumber; line >= 0; line--) {
      var fenceInfo = getFenceInfo(getLineText(editor, line));
      if (fenceInfo) {
        return {
          line: line,
          markerChar: fenceInfo.markerChar,
          markerLength: fenceInfo.markerLength
        };
      }
    }
    return null;
  }

  function findClosingFence(editor, openingFence, fromLine) {
    var lastLine = editor.lastLine();
    for (var line = fromLine; line <= lastLine; line++) {
      var fenceInfo = getFenceInfo(getLineText(editor, line));
      if (!fenceInfo) {
        continue;
      }
      if (fenceInfo.markerChar === openingFence.markerChar &&
        fenceInfo.markerLength >= openingFence.markerLength) {
        return line;
      }
    }
    return -1;
  }

  function getOpenFenceBeforeLine(editor, lineNumber) {
    var openFence = null;
    for (var line = 0; line < lineNumber; line++) {
      var fenceInfo = getFenceInfo(getLineText(editor, line));
      if (!fenceInfo) {
        continue;
      }

      if (!openFence) {
        openFence = {
          line: line,
          markerChar: fenceInfo.markerChar,
          markerLength: fenceInfo.markerLength
        };
        continue;
      }

      if (fenceInfo.markerChar === openFence.markerChar &&
        fenceInfo.markerLength >= openFence.markerLength) {
        openFence = null;
      }
    }
    return openFence;
  }

  function getAutoPairContext(editor, position, options) {
    var hasActiveFile = options && typeof options.hasActiveFile === 'function'
      ? !!options.hasActiveFile()
      : true;

    if (!editor || !position || !hasActiveFile) {
      return {
        zone: 'disabled',
        allowBracketPairs: false,
        allowQuotePairs: false,
        allowBackticks: false,
        allowEnterExpand: false,
        allowPairDelete: false
      };
    }

    var lineText = getLineText(editor, position.line);
    if (getFenceInfo(lineText)) {
      return {
        zone: 'fence_line',
        allowBracketPairs: false,
        allowQuotePairs: false,
        allowBackticks: false,
        allowEnterExpand: false,
        allowPairDelete: false
      };
    }

    var openingFence = getOpenFenceBeforeLine(editor, position.line);
    if (openingFence) {
      return {
        zone: 'fenced_code',
        allowBracketPairs: true,
        allowQuotePairs: true,
        allowBackticks: false,
        allowEnterExpand: true,
        allowPairDelete: true
      };
    }

    return {
      zone: 'markdown',
      allowBracketPairs: true,
      allowQuotePairs: false,
      allowBackticks: false,
      allowEnterExpand: false,
      allowPairDelete: true
    };
  }

  window.workspaceAutoPairContext = {
    findClosingFence: findClosingFence,
    findOpeningFence: findOpeningFence,
    getOpenFenceBeforeLine: getOpenFenceBeforeLine,
    getAutoPairContext: getAutoPairContext
  };
})();
