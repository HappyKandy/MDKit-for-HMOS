(function() {
  var workspaceEl = document.getElementById('workspace');
  var tabsStripEl = document.getElementById('tabs-strip');
  var undoButtonEl = document.getElementById('undo-button');
  var redoButtonEl = document.getElementById('redo-button');
  var previewToggleEl = document.getElementById('preview-toggle');
  var previewToggleIconEl = document.getElementById('preview-toggle-icon');
  var explorerPaneEl = document.getElementById('explorer-pane');
  var explorerTitleEl = document.getElementById('explorer-title');
  var explorerToggleEl = document.getElementById('explorer-toggle');
  var explorerTreeEl = document.getElementById('explorer-tree');
  var explorerSectionsEl = document.getElementById('explorer-sections');
  var explorerLinkedTreeEl = document.getElementById('explorer-linked-tree');
  var explorerImportedTreeEl = document.getElementById('explorer-imported-tree');
  var explorerSectionDividerEl = document.getElementById('explorer-section-divider');
  var explorerDividerEl = document.getElementById('explorer-divider');
  var editorPaneEl = document.getElementById('editor-pane');
  var previewPaneEl = document.getElementById('preview-pane');
  var dividerEl = document.getElementById('divider');
  var previewScrollEl = document.getElementById('preview-scroll');
  var previewContentEl = document.getElementById('preview-content');
  var syncAnchorRatio = 0.372;

  var bridge;
  var md;
  var editorModule;
  var editor;
  var ai;
  var preview;
  var pdfExport;
  var layout;
  var theme;
  var explorer;
  var tabs;
  var search;
  var shortcuts;
  var utils = window.workspaceUtils;

  CodeMirror.defineMIME('js', 'javascript');
  CodeMirror.defineMIME('jsx', 'javascript');
  CodeMirror.defineMIME('json', 'application/json');
  CodeMirror.defineMIME('ts', 'text/typescript');
  CodeMirror.defineMIME('tsx', 'text/typescript-jsx');
  CodeMirror.defineMIME('kotlin', 'text/x-kotlin');
  CodeMirror.defineMIME('kt', 'text/x-kotlin');
  CodeMirror.defineMIME('kts', 'text/x-kotlin');
  CodeMirror.defineMIME('dart', 'application/dart');
  CodeMirror.defineMIME('swift', 'text/x-swift');
  CodeMirror.defineMIME('vue', 'text/x-vue');
  CodeMirror.defineMIME('html', 'text/html');
  CodeMirror.defineMIME('xml', 'application/xml');
  CodeMirror.defineMIME('svg', 'application/xml');
  CodeMirror.defineMIME('css', 'css');
  CodeMirror.defineMIME('scss', 'text/x-scss');
  CodeMirror.defineMIME('sass', 'text/x-sass');
  CodeMirror.defineMIME('less', 'text/x-less');
  CodeMirror.defineMIME('py', 'python');
  CodeMirror.defineMIME('python', 'python');
  CodeMirror.defineMIME('sh', 'shell');
  CodeMirror.defineMIME('bash', 'shell');
  CodeMirror.defineMIME('shell', 'shell');
  CodeMirror.defineMIME('zsh', 'shell');
  CodeMirror.defineMIME('yml', 'yaml');
  CodeMirror.defineMIME('yaml', 'yaml');
  CodeMirror.defineMIME('go', 'text/x-go');
  CodeMirror.defineMIME('rs', 'text/x-rustsrc');
  CodeMirror.defineMIME('rust', 'text/x-rustsrc');
  CodeMirror.defineMIME('sql', 'text/x-sql');
  CodeMirror.defineMIME('toml', 'text/x-toml');
  CodeMirror.defineMIME('diff', 'text/x-diff');
  CodeMirror.defineMIME('patch', 'text/x-diff');
  CodeMirror.defineMIME('lua', 'text/x-lua');
  CodeMirror.defineMIME('ps1', 'application/x-powershell');
  CodeMirror.defineMIME('powershell', 'application/x-powershell');
  CodeMirror.defineMIME('psm1', 'application/x-powershell');
  CodeMirror.defineMIME('psd1', 'application/x-powershell');
  CodeMirror.defineMIME('php', 'application/x-httpd-php');
  CodeMirror.defineMIME('rb', 'text/x-ruby');
  CodeMirror.defineMIME('ruby', 'text/x-ruby');
  CodeMirror.defineMIME('dockerfile', 'text/x-dockerfile');
  CodeMirror.defineMIME('nginx', 'text/x-nginx-conf');
  CodeMirror.defineMIME('conf', 'text/x-properties');
  CodeMirror.defineMIME('ini', 'text/x-properties');
  CodeMirror.defineMIME('properties', 'text/x-properties');
  CodeMirror.defineMIME('proto', 'text/x-protobuf');
  CodeMirror.defineMIME('protobuf', 'text/x-protobuf');
  CodeMirror.defineMIME('java', 'text/x-java');
  CodeMirror.defineMIME('c', 'text/x-csrc');
  CodeMirror.defineMIME('h', 'text/x-csrc');
  CodeMirror.defineMIME('cpp', 'text/x-c++src');
  CodeMirror.defineMIME('cxx', 'text/x-c++src');
  CodeMirror.defineMIME('cc', 'text/x-c++src');
  CodeMirror.defineMIME('c++', 'text/x-c++src');
  CodeMirror.defineMIME('hpp', 'text/x-c++src');
  CodeMirror.defineMIME('hh', 'text/x-c++src');
  CodeMirror.defineMIME('cs', 'text/x-csharp');

  function refreshPreviewLayout() {
    editorModule.refresh();
    preview.invalidateScrollMap();
    requestAnimationFrame(function() {
      preview.syncAfterLayoutChange();
    });
  }

  function applyActiveFileState(hasActiveFile) {
    editorModule.applyActiveFileState(hasActiveFile);
    if (hasActiveFile) {
      return;
    }
    preview.renderPreview('');
    preview.resetToTop();
  }

  function setContent(content) {
    editorModule.setContent(content);
    preview.renderPreview(content);
    preview.resetToTop();
  }

  if (undoButtonEl) {
    undoButtonEl.addEventListener('click', function() {
      editorModule.undo();
    });
  }

  if (redoButtonEl) {
    redoButtonEl.addEventListener('click', function() {
      editorModule.redo();
    });
  }

  previewToggleEl.addEventListener('click', function() {
    bridge.emit('preview-toggle:' + (workspaceEl.classList.contains('preview-collapsed') ? 'show' : 'hide'));
  });

  bridge = window.createWorkspaceBridge();
  md = window.createWorkspaceMarkdown();
  pdfExport = window.createWorkspaceExport({
    md: md
  });

  editorModule = window.createWorkspaceEditor({
    workspaceEl: workspaceEl,
    textAreaEl: document.getElementById('editor'),
    onContentChange: function(value) {
      preview.renderPreview(value);
      bridge.emit('change:' + encodeURIComponent(value));
    },
    onEditorScroll: function() {
      preview.handleEditorScroll();
    },
    onReady: function() {
      bridge.notifyReady();
    }
  });
  editor = editorModule.editor;

  preview = window.createWorkspacePreview({
    workspaceEl: workspaceEl,
    previewScrollEl: previewScrollEl,
    previewContentEl: previewContentEl,
    md: md,
    editor: editor,
    syncAnchorRatio: syncAnchorRatio,
    setEditorScrollLockUntil: function(value) {
      editorModule.setScrollLockUntil(value);
    }
  });

  ai = window.createWorkspaceAi({
    editorModule: editorModule
  });

  layout = window.createWorkspaceLayout({
    workspaceEl: workspaceEl,
    editorPaneEl: editorPaneEl,
    previewPaneEl: previewPaneEl,
    previewToggleEl: previewToggleEl,
    previewToggleIconEl: previewToggleIconEl,
    dividerEl: dividerEl,
    emit: bridge.emit,
    isExplorerVisible: function() {
      return explorer ? explorer.isVisible() : true;
    },
    refresh: refreshPreviewLayout
  });

  theme = window.createWorkspaceTheme({
    onThemeChange: function() {
      preview.invalidateScrollMap();
    },
    onZoomChange: function() {
      layout.refreshLayout();
    }
  });

  explorer = window.createWorkspaceExplorer({
    workspaceEl: workspaceEl,
    explorerPaneEl: explorerPaneEl,
    explorerTitleEl: explorerTitleEl,
    explorerToggleEl: explorerToggleEl,
    explorerTreeEl: explorerTreeEl,
    explorerSectionsEl: explorerSectionsEl,
    explorerLinkedTreeEl: explorerLinkedTreeEl,
    explorerImportedTreeEl: explorerImportedTreeEl,
    explorerSectionDividerEl: explorerSectionDividerEl,
    explorerDividerEl: explorerDividerEl,
    escapeHtml: md.utils.escapeHtml,
    getFileBadge: utils.getFileBadge,
    getFileBadgeColor: utils.getFileBadgeColor,
    emit: bridge.emit,
    onLayoutChange: function() {
      layout.refreshLayout();
    }
  });

  tabs = window.createWorkspaceTabs({
    tabsStripEl: tabsStripEl,
    escapeHtml: md.utils.escapeHtml,
    emit: bridge.emit,
    onActiveFileNameChange: editorModule.setFileName,
    onActiveFileStateChange: applyActiveFileState
  });

  search = window.createWorkspaceSearch({
    editor: editor,
    emit: bridge.emit
  });

  shortcuts = window.createWorkspaceShortcuts({
    emit: bridge.emit
  });

  bridge.registerHostMethods({
    setContent: setContent,
    setTheme: theme.setTheme,
    setLayout: layout.setLayout,
    setTabs: tabs.setTabs,
    setZoom: theme.setZoom,
    setEditorPreferences: theme.setEditorPreferences,
    setExplorer: explorer.setExplorer,
    runSearchCommand: search.runCommand
  });

  window.refreshWorkspaceViewport = function() {
    layout.refreshLayout();
  };
  window.getWorkspaceAiDocumentContext = ai.getDocumentContext;
  window.getWorkspaceAiSelectionContext = ai.getSelectionContext;
  window.getWorkspaceAiEditorContext = ai.getEditorContext;
  window.insertWorkspaceAiTextAtCursor = ai.insertAtCursor;
  window.replaceWorkspaceAiSelection = ai.replaceSelection;
  window.appendWorkspaceAiTextToDocument = ai.appendToDocument;

  theme.setTheme(document.body.dataset.colorMode || 'dark');
  layout.setLayout(50, false);
  tabs.setTabs('[]', -1);
  theme.setZoom(84);
  theme.setEditorPreferences(14, 22);
  explorer.setExplorer('{"folderName":"EXPLORER","treeVisible":true,"treeWidth":160,"treeNodes":[]}');
  editor.setValue('');
  preview.renderPreview('');
  preview.resetToTop();
})();
