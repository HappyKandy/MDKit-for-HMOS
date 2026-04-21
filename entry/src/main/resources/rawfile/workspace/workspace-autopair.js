(function() {
  function positionsEqual(a, b) {
    return !!a && !!b && a.line === b.line && a.ch === b.ch;
  }

  function advancePosition(position, text) {
    var parts = String(text).split('\n');
    if (parts.length === 1) {
      return { line: position.line, ch: position.ch + parts[0].length };
    }
    return {
      line: position.line + parts.length - 1,
      ch: parts[parts.length - 1].length
    };
  }

  function getPrimarySelection(editor) {
    var selections = editor.listSelections();
    if (!selections || selections.length !== 1) {
      return null;
    }
    return selections[0];
  }

  function getIndentUnit(editor) {
    var unitSize = Number(editor.getOption('indentUnit')) || 2;
    var indent = '';
    for (var i = 0; i < unitSize; i++) {
      indent += ' ';
    }
    return indent;
  }

  function installBeforeChange(editor, options, state) {
    editor.on('beforeChange', function(cm, change) {
      if (state.suspend) {
        return;
      }

      var selection = getPrimarySelection(editor);
      if (!selection) {
        return;
      }

      var cursor = selection.head;
      var context = window.workspaceAutoPairContext.getAutoPairContext(editor, cursor, options);
      var lineText = editor.getLine(cursor.line) || '';

      if (change.origin === '+delete') {
        if (!positionsEqual(selection.anchor, selection.head)) {
          state.lastDeleteKey = null;
          return;
        }
        var isWhitespaceOnlyLine = /^\s*$/.test(lineText);
        if (isWhitespaceOnlyLine) {
          if (state.lastDeleteKey === 'Backspace' &&
            cursor.line > 0 &&
            cursor.ch === lineText.length) {
            change.update(
              { line: cursor.line - 1, ch: editor.getLine(cursor.line - 1).length },
              { line: cursor.line, ch: lineText.length },
              ['']
            );
            state.lastDeleteKey = null;
            return;
          }
          if (state.lastDeleteKey === 'Delete' &&
            cursor.line < editor.lastLine() &&
            cursor.ch === 0) {
            change.update(
              { line: cursor.line, ch: 0 },
              { line: cursor.line + 1, ch: 0 },
              ['']
            );
            state.lastDeleteKey = null;
            return;
          }
        }
        var prevChar = lineText.charAt(cursor.ch - 1);
        var nextChar = lineText.charAt(cursor.ch);
        if (window.workspaceAutoPairRules.shouldDeletePair(context, prevChar, nextChar)) {
          change.update(
            { line: cursor.line, ch: cursor.ch - 1 },
            { line: cursor.line, ch: cursor.ch + 1 },
            ['']
          );
        }
        state.lastDeleteKey = null;
        return;
      }

      state.lastDeleteKey = null;

      if (change.origin !== '+input') {
        return;
      }

      if (!positionsEqual(selection.anchor, change.from) || !positionsEqual(selection.head, change.to)) {
        return;
      }

      var insertedText = change.text.join('\n');
      if (insertedText.length !== 1) {
        return;
      }

      var selectedText = editor.getSelection('\n');

      if (window.workspaceAutoPairRules.shouldAutoCloseChar(context, insertedText)) {
        var closeChar = window.workspaceAutoPairRules.matchingCloseChar(insertedText);
        if (selectedText && window.workspaceAutoPairRules.shouldWrapSelection(context, insertedText)) {
          var wrappedText = insertedText + selectedText + closeChar;
          change.update(change.from, change.to, wrappedText.split('\n'));
          state.pendingSelection = {
            anchor: advancePosition(change.from, insertedText),
            head: advancePosition(change.from, insertedText + selectedText)
          };
          return;
        }

        change.update(change.from, change.to, [insertedText + closeChar]);
        state.pendingSelection = {
          anchor: advancePosition(change.from, insertedText),
          head: advancePosition(change.from, insertedText)
        };
        return;
      }

      if (window.workspaceAutoPairRules.shouldSkipClosingChar(context, insertedText, lineText, change.from.ch)) {
        change.cancel();
        var nextSelection = {
          anchor: { line: change.from.line, ch: change.from.ch + 1 },
          head: { line: change.from.line, ch: change.from.ch + 1 }
        };
        state.suspend = true;
        editor.setSelection(nextSelection.anchor, nextSelection.head);
        state.suspend = false;
      }
    });
  }

  function installKeydown(editor, options, state) {
    editor.on('keydown', function(cm, event) {
      if (state.suspend || event.ctrlKey || event.metaKey || event.altKey) {
        return;
      }

      if (event.key === 'Backspace' || event.key === 'Delete') {
        state.lastDeleteKey = event.key;
      } else {
        state.lastDeleteKey = null;
      }

      var selection = getPrimarySelection(editor);
      if (!selection || !positionsEqual(selection.anchor, selection.head)) {
        return;
      }

      var cursor = selection.head;
      var context = window.workspaceAutoPairContext.getAutoPairContext(editor, cursor, options);
      var lineText = editor.getLine(cursor.line) || '';
      var prevChar = lineText.charAt(cursor.ch - 1);
      var nextChar = lineText.charAt(cursor.ch);
      if (event.key === 'Enter' && window.workspaceAutoPairRules.shouldExpandEnter(context, prevChar, nextChar)) {
        event.preventDefault();
        editor.operation(function() {
          var lineText = editor.getLine(cursor.line) || '';
          var baseIndentMatch = lineText.match(/^\s*/);
          var baseIndent = baseIndentMatch ? baseIndentMatch[0] : '';
          var innerIndent = baseIndent + getIndentUnit(editor);
          var insertText = '\n' + innerIndent + '\n' + baseIndent;
          editor.replaceRange(insertText, cursor, cursor, '+input');
          editor.setCursor({
            line: cursor.line + 1,
            ch: innerIndent.length
          });
        });
        return;
      }

      if (event.key === 'Enter' && context && context.zone === 'fenced_code') {
        event.preventDefault();
        editor.operation(function() {
          var currentLineText = editor.getLine(cursor.line) || '';
          var indentMatch = currentLineText.match(/^\s*/);
          var currentIndent = indentMatch ? indentMatch[0] : '';
          editor.replaceRange('\n' + currentIndent, cursor, cursor, '+input');
          editor.setCursor({
            line: cursor.line + 1,
            ch: currentIndent.length
          });
        });
      }
    });
  }

  function installSelectionSync(editor, state) {
    editor.on('changes', function() {
      if (!state.pendingSelection) {
        return;
      }
      state.suspend = true;
      editor.setSelection(state.pendingSelection.anchor, state.pendingSelection.head);
      state.suspend = false;
      state.pendingSelection = null;
    });
  }

  function installWorkspaceAutoPair(editor, options) {
    if (!editor || !window.workspaceAutoPairContext || !window.workspaceAutoPairRules) {
      return;
    }

    var state = {
      lastDeleteKey: null,
      pendingSelection: null,
      suspend: false
    };

    installBeforeChange(editor, options || {}, state);
    installKeydown(editor, options || {}, state);
    installSelectionSync(editor, state);
  }

  window.installWorkspaceAutoPair = installWorkspaceAutoPair;
})();
