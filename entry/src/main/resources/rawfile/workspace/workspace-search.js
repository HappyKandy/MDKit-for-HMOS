(function() {
  function createWorkspaceSearch(options) {
    var editor = options.editor;
    var emit = options.emit || function() {};
    var marks = [];
    var matches = [];
    var activeIndex = -1;
    var query = '';
    var replaceText = '';

    function samePos(a, b) {
      return a && b && a.line === b.line && a.ch === b.ch;
    }

    function clearMarks() {
      for (var i = 0; i < marks.length; i++) {
        marks[i].clear();
      }
      marks = [];
    }

    function emitStatus() {
      emit('search-status:' + encodeURIComponent(JSON.stringify({
        count: matches.length,
        index: activeIndex,
        query: query
      })));
    }

    function findMatches() {
      matches = [];
      activeIndex = -1;
      if (!query) {
        return;
      }
      var text = editor.getValue();
      var haystack = text.toLowerCase();
      var needle = query.toLowerCase();
      var index = 0;
      while (needle && index <= haystack.length) {
        var found = haystack.indexOf(needle, index);
        if (found < 0) {
          break;
        }
        var from = editor.posFromIndex(found);
        var to = editor.posFromIndex(found + query.length);
        if (!samePos(from, to)) {
          matches.push({ from: from, to: to });
        }
        index = found + Math.max(query.length, 1);
      }
    }

    function markMatches() {
      clearMarks();
      for (var i = 0; i < matches.length; i++) {
        marks.push(editor.markText(matches[i].from, matches[i].to, {
          className: i === activeIndex ? 'cm-mdkit-search-active' : 'cm-mdkit-search-match'
        }));
      }
    }

    function selectActive() {
      if (activeIndex < 0 || activeIndex >= matches.length) {
        emitStatus();
        return;
      }
      var match = matches[activeIndex];
      editor.setSelection(match.from, match.to);
      editor.scrollIntoView({ from: match.from, to: match.to }, 80);
      markMatches();
      emitStatus();
    }

    function setQuery(nextQuery) {
      query = String(nextQuery || '');
      findMatches();
      activeIndex = matches.length > 0 ? 0 : -1;
      markMatches();
      selectActive();
    }

    function setReplace(nextReplaceText) {
      replaceText = String(nextReplaceText || '');
    }

    function move(delta) {
      if (matches.length === 0) {
        emitStatus();
        return;
      }
      activeIndex = (activeIndex + delta + matches.length) % matches.length;
      selectActive();
    }

    function replaceCurrent() {
      if (activeIndex < 0 || activeIndex >= matches.length) {
        emitStatus();
        return;
      }
      var match = matches[activeIndex];
      editor.replaceRange(replaceText, match.from, match.to, '+input');
      var nextStart = match.from;
      findMatches();
      activeIndex = 0;
      for (var i = 0; i < matches.length; i++) {
        if (CodeMirror.cmpPos(matches[i].from, nextStart) >= 0) {
          activeIndex = i;
          break;
        }
      }
      if (matches.length === 0) {
        activeIndex = -1;
      }
      markMatches();
      selectActive();
    }

    function replaceAll() {
      if (!query || matches.length === 0) {
        emitStatus();
        return;
      }
      editor.operation(function() {
        for (var i = matches.length - 1; i >= 0; i--) {
          editor.replaceRange(replaceText, matches[i].from, matches[i].to, '+input');
        }
      });
      findMatches();
      activeIndex = matches.length > 0 ? 0 : -1;
      markMatches();
      selectActive();
    }

    function clear() {
      query = '';
      replaceText = '';
      matches = [];
      activeIndex = -1;
      clearMarks();
      emitStatus();
    }

    function runCommand(commandJson) {
      var command;
      try {
        command = JSON.parse(commandJson || '{}');
      } catch (err) {
        return;
      }
      if (command.type === 'query') {
        setQuery(command.query || '');
      } else if (command.type === 'replaceText') {
        setReplace(command.replaceText || '');
      } else if (command.type === 'next') {
        move(1);
      } else if (command.type === 'previous') {
        move(-1);
      } else if (command.type === 'replace') {
        replaceCurrent();
      } else if (command.type === 'replaceAll') {
        replaceAll();
      } else if (command.type === 'clear') {
        clear();
      }
    }

    editor.on('changes', function() {
      if (!query) {
        return;
      }
      findMatches();
      if (matches.length > 0) {
        activeIndex = Math.min(Math.max(activeIndex, 0), matches.length - 1);
      } else {
        activeIndex = -1;
      }
      markMatches();
      emitStatus();
    });

    return {
      runCommand: runCommand
    };
  }

  window.createWorkspaceSearch = createWorkspaceSearch;
})();
