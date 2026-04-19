(function() {
  function createWorkspaceEditor(options) {
    var workspaceEl = options.workspaceEl;
    var textAreaEl = options.textAreaEl;
    var onContentChange = options.onContentChange || function() {};
    var onEditorScroll = options.onEditorScroll || function() {};
    var onReady = options.onReady || function() {};

    var suppressChange = false;
    var changeTimer = 0;
    var currentHasActiveFile = false;
    var editorScrollLockUntil = 0;

    var editor = CodeMirror.fromTextArea(textAreaEl, {
      mode: {
        name: 'markdown',
        highlightFormatting: true,
        fencedCodeBlocks: true,
        taskLists: true,
        strikethrough: true
      },
      lineNumbers: true,
      lineWrapping: true,
      indentUnit: 2,
      tabSize: 2,
      scrollbarStyle: 'native',
      viewportMargin: 20
    });

    function emitContentChange() {
      if (suppressChange || !currentHasActiveFile) {
        return;
      }
      onContentChange(editor.getValue());
    }

    function applyActiveFileState(hasActiveFile) {
      currentHasActiveFile = !!hasActiveFile;
      workspaceEl.classList.toggle('no-active-file', !currentHasActiveFile);
      editor.setOption('readOnly', currentHasActiveFile ? false : 'nocursor');
      if (currentHasActiveFile) {
        return;
      }
      suppressChange = true;
      if (changeTimer) {
        clearTimeout(changeTimer);
        changeTimer = 0;
      }
      editor.setValue('');
      editor.scrollTo(null, 0);
      suppressChange = false;
    }

    function setContent(content) {
      suppressChange = true;
      editor.setValue(content);
      editor.scrollTo(null, 0);
      setTimeout(function() {
        suppressChange = false;
        onReady();
      }, 0);
    }

    editor.on('changes', function() {
      if (suppressChange) {
        return;
      }
      if (changeTimer) {
        clearTimeout(changeTimer);
      }
      changeTimer = setTimeout(emitContentChange, 50);
    });

    editor.on('scroll', function() {
      if (Date.now() < editorScrollLockUntil) {
        return;
      }
      onEditorScroll();
    });

    return {
      applyActiveFileState: applyActiveFileState,
      editor: editor,
      getScrollLockUntil: function() {
        return editorScrollLockUntil;
      },
      refresh: function() {
        editor.refresh();
      },
      setContent: setContent,
      setScrollLockUntil: function(value) {
        editorScrollLockUntil = value;
      }
    };
  }

  window.createWorkspaceEditor = createWorkspaceEditor;
})();
