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
    var cursorComfortRaf = 0;
    var endSpacerRaf = 0;
    var endSpacerWidget = null;
    var endSpacerHeight = 0;
    var endSpacerLine = -1;
    var currentFileName = '';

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
      viewportMargin: 20,
      cursorScrollMargin: 96
    });

    if (typeof window.installWorkspaceAutoPair === 'function') {
      window.installWorkspaceAutoPair(editor, {
        hasActiveFile: function() {
          return currentHasActiveFile;
        }
      });
    }

    function resolveEditorMode(fileName) {
      var lower = String(fileName || '').toLowerCase();
      if (!lower) {
        return 'markdown';
      }
      if (lower === 'dockerfile') {
        return 'text/x-dockerfile';
      }
      if (lower === '.gitignore' || lower === '.gitattributes' || lower === '.editorconfig' || lower === 'makefile') {
        return 'text/plain';
      }
      if (lower === 'cmakelists.txt') {
        return 'text/plain';
      }

      var dotIndex = lower.lastIndexOf('.');
      var extension = dotIndex >= 0 ? lower.slice(dotIndex + 1) : '';
      switch (extension) {
        case 'md':
        case 'markdown':
          return 'markdown';
        case 'txt':
        case 'log':
          return 'text/plain';
        case 'js':
        case 'jsx':
          return 'javascript';
        case 'json':
          return 'application/json';
        case 'ts':
          return 'text/typescript';
        case 'tsx':
          return 'text/typescript-jsx';
        case 'css':
          return 'css';
        case 'scss':
          return 'text/x-scss';
        case 'sass':
          return 'text/x-sass';
        case 'less':
          return 'text/x-less';
        case 'html':
        case 'htm':
          return 'text/html';
        case 'xml':
        case 'svg':
          return 'application/xml';
        case 'yml':
        case 'yaml':
          return 'yaml';
        case 'toml':
          return 'text/x-toml';
        case 'ini':
        case 'conf':
        case 'properties':
          return 'text/x-properties';
        case 'c':
        case 'h':
          return 'text/x-csrc';
        case 'cpp':
        case 'cxx':
        case 'cc':
        case 'hpp':
        case 'hh':
          return 'text/x-c++src';
        case 'java':
          return 'text/x-java';
        case 'kt':
        case 'kts':
          return 'text/x-kotlin';
        case 'cs':
          return 'text/x-csharp';
        case 'go':
          return 'text/x-go';
        case 'rs':
          return 'text/x-rustsrc';
        case 'py':
          return 'python';
        case 'sh':
        case 'bash':
        case 'zsh':
          return 'shell';
        case 'ps1':
        case 'psm1':
        case 'psd1':
          return 'application/x-powershell';
        case 'php':
          return 'application/x-httpd-php';
        case 'rb':
          return 'text/x-ruby';
        case 'sql':
          return 'text/x-sql';
        case 'lua':
          return 'text/x-lua';
        case 'dart':
          return 'application/dart';
        case 'swift':
          return 'text/x-swift';
        case 'vue':
          return 'text/x-vue';
        case 'proto':
          return 'text/x-protobuf';
        case 'diff':
        case 'patch':
          return 'text/x-diff';
        default:
          return 'text/plain';
      }
    }

    function setFileName(fileName) {
      currentFileName = String(fileName || '');
      editor.setOption('mode', resolveEditorMode(currentFileName));
    }

    function emitContentChange() {
      if (suppressChange || !currentHasActiveFile) {
        return;
      }
      onContentChange(editor.getValue());
    }

    function clearEndSpacer() {
      if (!endSpacerWidget) {
        return;
      }
      endSpacerWidget.clear();
      endSpacerWidget = null;
      endSpacerHeight = 0;
      endSpacerLine = -1;
    }

    function updateEndSpacer() {
      endSpacerRaf = 0;
      if (!currentHasActiveFile) {
        clearEndSpacer();
        return;
      }
      var info = editor.getScrollInfo();
      var lineHeight = Math.max(editor.defaultTextHeight(), 1);
      var nextHeight = Math.max(Math.round(info.clientHeight - lineHeight * 1.6), lineHeight * 6);
      var lineIndex = Math.max(editor.lineCount() - 1, 0);
      if (Math.abs(nextHeight - endSpacerHeight) < 2 && endSpacerWidget && lineIndex === endSpacerLine) {
        return;
      }
      clearEndSpacer();
      var spacer = document.createElement('div');
      spacer.className = 'editor-scroll-spacer';
      spacer.style.height = nextHeight + 'px';
      spacer.setAttribute('aria-hidden', 'true');
      endSpacerWidget = editor.addLineWidget(
        lineIndex,
        spacer,
        {
          above: false,
          coverGutter: false,
          noHScroll: true
        }
      );
      endSpacerHeight = nextHeight;
      endSpacerLine = lineIndex;
    }

    function scheduleEndSpacerUpdate() {
      if (endSpacerRaf) {
        return;
      }
      endSpacerRaf = requestAnimationFrame(updateEndSpacer);
    }

    function getViewportBottom() {
      if (window.visualViewport) {
        return window.visualViewport.offsetTop + window.visualViewport.height;
      }
      return window.innerHeight || document.documentElement.clientHeight || 0;
    }

    function getViewportTop() {
      if (window.visualViewport) {
        return window.visualViewport.offsetTop;
      }
      return 0;
    }

    function ensureCursorComfortable() {
      cursorComfortRaf = 0;
      if (!currentHasActiveFile || !editor.hasFocus()) {
        return;
      }
      var scroller = editor.getScrollerElement();
      if (!scroller) {
        return;
      }
      var rect = scroller.getBoundingClientRect();
      var coords = editor.cursorCoords(null, 'window');
      var info = editor.getScrollInfo();
      var lineHeight = Math.max(editor.defaultTextHeight(), 1);
      var visibleTop = Math.max(rect.top, getViewportTop());
      var visibleBottom = Math.min(rect.bottom, getViewportBottom());
      var bottomReserve = lineHeight * 5;
      var topReserve = lineHeight * 2;

      if (visibleBottom <= visibleTop + lineHeight * 2) {
        return;
      }
      if (coords.bottom + bottomReserve > visibleBottom) {
        editor.scrollTo(null, info.top + coords.bottom + bottomReserve - visibleBottom);
        return;
      }
      if (coords.top - topReserve < visibleTop) {
        editor.scrollTo(null, Math.max(info.top - (visibleTop + topReserve - coords.top), 0));
      }
    }

    function scheduleCursorComfort() {
      if (cursorComfortRaf) {
        return;
      }
      cursorComfortRaf = requestAnimationFrame(ensureCursorComfortable);
    }

    function applyActiveFileState(hasActiveFile) {
      currentHasActiveFile = !!hasActiveFile;
      workspaceEl.classList.toggle('no-active-file', !currentHasActiveFile);
      editor.setOption('readOnly', currentHasActiveFile ? false : 'nocursor');
      if (currentHasActiveFile) {
        scheduleEndSpacerUpdate();
        scheduleCursorComfort();
        return;
      }
      suppressChange = true;
      if (changeTimer) {
        clearTimeout(changeTimer);
        changeTimer = 0;
      }
      editor.setValue('');
      editor.scrollTo(null, 0);
      clearEndSpacer();
      suppressChange = false;
    }

    function setContent(content) {
      suppressChange = true;
      editor.setValue(content);
      editor.scrollTo(null, 0);
      scheduleEndSpacerUpdate();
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
      scheduleEndSpacerUpdate();
      scheduleCursorComfort();
      changeTimer = setTimeout(emitContentChange, 50);
    });

    editor.on('cursorActivity', scheduleCursorComfort);
    editor.on('focus', scheduleCursorComfort);

    editor.on('scroll', function() {
      if (Date.now() < editorScrollLockUntil) {
        return;
      }
      onEditorScroll();
    });

    window.addEventListener('resize', function() {
      scheduleEndSpacerUpdate();
      scheduleCursorComfort();
    });

    if (window.visualViewport) {
      window.visualViewport.addEventListener('resize', function() {
        scheduleEndSpacerUpdate();
        scheduleCursorComfort();
      });
      window.visualViewport.addEventListener('scroll', scheduleCursorComfort);
    }

    return {
      applyActiveFileState: applyActiveFileState,
      editor: editor,
      getScrollLockUntil: function() {
        return editorScrollLockUntil;
      },
      focus: function() {
        if (!currentHasActiveFile) {
          return;
        }
        editor.focus();
        scheduleCursorComfort();
      },
      refresh: function() {
        editor.refresh();
        scheduleEndSpacerUpdate();
        scheduleCursorComfort();
      },
      setFileName: setFileName,
      setContent: setContent,
      setScrollLockUntil: function(value) {
        editorScrollLockUntil = value;
      }
    };
  }

  window.createWorkspaceEditor = createWorkspaceEditor;
})();
