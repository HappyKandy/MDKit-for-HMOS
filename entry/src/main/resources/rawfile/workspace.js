(function() {
  var syncAnchorRatio = 0.372;
  var workspaceEl = document.getElementById('workspace');
  var tabsStripEl = document.getElementById('tabs-strip');
  var previewToggleEl = document.getElementById('preview-toggle');
  var previewToggleIconEl = document.getElementById('preview-toggle-icon');
  var explorerPaneEl = document.getElementById('explorer-pane');
  var explorerTitleEl = document.getElementById('explorer-title');
  var explorerToggleEl = document.getElementById('explorer-toggle');
  var explorerTreeEl = document.getElementById('explorer-tree');
  var explorerDividerEl = document.getElementById('explorer-divider');
  var editorPaneEl = document.getElementById('editor-pane');
  var previewPaneEl = document.getElementById('preview-pane');
  var dividerEl = document.getElementById('divider');
  var previewScrollEl = document.getElementById('preview-scroll');
  var previewContentEl = document.getElementById('preview-content');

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

  var editor = CodeMirror.fromTextArea(document.getElementById('editor'), {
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

  var md = window.createWorkspaceMarkdown();

  var suppressChange = false;
  var changeTimer = 0;
  var readySent = false;
  var currentWeight = 50;
  var currentColorMode = 'dark';
  var scrollMap = null;
  var totalLineCount = 0;
  var editorScrollLockUntil = 0;
  var previewScrollLockUntil = 0;
  var lastEditorSyncLine = -1;
  var lastPreviewSyncLine = -1;
  var splitDragging = false;
  var splitStartX = 0;
  var splitStartWeight = 50;
  var lastSplitEmit = 50;
  var previewScrollRafPending = false;
  var pendingPreviewScrollTop = -1;
  var previewScrollAnimationRaf = 0;
  var currentTabs = [];
  var activeTabIndex = -1;
  var currentHasActiveFile = false;
  var explorerVisible = true;
  var explorerWidth = 160;
  var explorerStoredWidth = 160;
  var explorerNodes = [];
  var explorerFolderName = 'EXPLORER';
  var clipboardReady = false;
  var explorerDragging = false;
  var explorerStartX = 0;
  var explorerStartWidth = 160;
  var explorerLastEmitWidth = 160;
  var treeLongPressTimer = 0;
  var suppressTreeClickUntil = 0;

  function notifyReady() {
    if (readySent) {
      return;
    }
    readySent = true;
    console.log('MDKIT_WORKSPACE:ready');
  }

  function emitContentChange() {
    if (suppressChange || !currentHasActiveFile) {
      return;
    }
    var value = editor.getValue();
    renderPreview(value);
    console.log('MDKIT_WORKSPACE:change:' + encodeURIComponent(value));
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
    renderPreview('');
    previewScrollEl.scrollTop = 0;
    lastEditorSyncLine = 1;
    lastPreviewSyncLine = 1;
    suppressChange = false;
  }

  function setTheme(colorMode) {
    currentColorMode = colorMode === 'light' ? 'light' : 'dark';
    document.body.dataset.colorMode = currentColorMode;
    scrollMap = null;
  }

  function setZoom(zoomPercent) {
    var nextZoom = Math.max(80, Math.min(125, Number(zoomPercent) || 84));
    document.body.style.setProperty('--workspace-scale', String(nextZoom / 100));
    requestAnimationFrame(function() {
      editor.refresh();
      scrollMap = null;
      requestAnimationFrame(syncAfterLayoutChange);
    });
  }

  function getFileBadge(name) {
    var lower = String(name || '').toLowerCase();
    if (lower.endsWith('.md') || lower.endsWith('.markdown')) return 'MD';
    if (lower.endsWith('.txt')) return 'TX';
    return 'F';
  }

  function getFileBadgeColor(name) {
    var lower = String(name || '').toLowerCase();
    if (lower.endsWith('.md') || lower.endsWith('.markdown')) return '#42a5f5';
    if (lower.endsWith('.txt')) return '#26a69a';
    return '#78909c';
  }

  function renderExplorer() {
    if (!explorerTreeEl) {
      return;
    }
    explorerTitleEl.textContent = explorerFolderName || 'EXPLORER';
    explorerToggleEl.textContent = explorerVisible ? '×' : '≡';
    explorerToggleEl.setAttribute('aria-label', explorerVisible ? 'Hide explorer' : 'Show explorer');
    if (!explorerVisible) {
      workspaceEl.classList.add('explorer-collapsed');
      explorerTreeEl.innerHTML = '';
      return;
    }
    workspaceEl.classList.remove('explorer-collapsed');
    explorerPaneEl.style.flexBasis = explorerWidth + 'px';
    var html = '';
    for (var i = 0; i < explorerNodes.length; i++) {
      var node = explorerNodes[i];
      var indent = Math.max(0, Number(node.depth || 0)) * 16 + 12;
      var itemClass = 'tree-item' + (node.isDir ? ' tree-item-dir' : '');
      var chevron = node.isDir ? (node.expanded ? '&#9662;' : '&#9656;') : '';
      var badgeText = node.isDir ? 'D' : getFileBadge(node.name);
      var badgeColor = node.isDir ? '#c792ea' : getFileBadgeColor(node.name);
      html += '<div class="' + itemClass + '" data-index="' + i + '" style="padding-left:' + indent + 'px;">' +
        '<span class="tree-chevron">' + chevron + '</span>' +
        '<span class="tree-badge" style="background:' + badgeColor + ';">' + badgeText + '</span>' +
        '<span class="tree-label">' + md.utils.escapeHtml(node.name || '') + '</span>' +
        '</div>';
    }
    explorerTreeEl.innerHTML = html;
  }

  function setExplorer(explorerJson) {
    var state = null;
    try {
      state = JSON.parse(explorerJson);
    } catch (err) {
      state = null;
    }
    if (!state) {
      return;
    }
    explorerVisible = state.treeVisible !== false;
    explorerWidth = Math.max(0, Math.min(560, Number(state.treeWidth) || 160));
    if (explorerWidth >= 120) {
      explorerStoredWidth = explorerWidth;
    }
    explorerNodes = Array.isArray(state.treeNodes) ? state.treeNodes : [];
    explorerFolderName = state.folderName || 'EXPLORER';
    clipboardReady = !!state.clipboardReady;
    renderExplorer();
  }

  function syncAfterLayoutChange() {
    if (workspaceEl.classList.contains('preview-collapsed')) {
      return;
    }
    var editorInfo = editor.getScrollInfo();
    if (editorInfo.top <= 4 || previewScrollEl.scrollTop <= 4) {
      previewScrollLockUntil = Date.now() + 120;
      editorScrollLockUntil = Date.now() + 120;
      pendingPreviewScrollTop = -1;
      previewScrollEl.scrollTop = 0;
      editor.scrollTo(null, 0);
      lastEditorSyncLine = 1;
      lastPreviewSyncLine = 1;
      return;
    }
    var anchorLine = getEditorAnchorLine();
    lastEditorSyncLine = anchorLine;
    scrollPreviewToLine(anchorLine);
  }

  function setLayout(editorWeight, previewCollapsed) {
    currentWeight = Math.max(15, Math.min(85, Number(editorWeight) || 50));
    if (previewCollapsed) {
      workspaceEl.classList.add('preview-collapsed');
      editorPaneEl.style.flexBasis = '100%';
      previewPaneEl.style.flexBasis = '0%';
      previewToggleIconEl.textContent = '>';
      previewToggleEl.setAttribute('aria-label', 'Show preview');
    } else {
      workspaceEl.classList.remove('preview-collapsed');
      editorPaneEl.style.flexBasis = currentWeight + '%';
      previewPaneEl.style.flexBasis = (100 - currentWeight) + '%';
      previewToggleIconEl.textContent = '<';
      previewToggleEl.setAttribute('aria-label', 'Hide preview');
    }
    if (!explorerVisible) {
      workspaceEl.classList.add('explorer-collapsed');
    }
    requestAnimationFrame(function() {
      editor.refresh();
      scrollMap = null;
      requestAnimationFrame(syncAfterLayoutChange);
    });
  }

  function renderTabs() {
    if (!tabsStripEl) {
      return;
    }
    var html = '';
    for (var i = 0; i < currentTabs.length; i++) {
      var tab = currentTabs[i];
      var activeClass = i === activeTabIndex ? ' active' : '';
      html += '<div class="workspace-tab' + activeClass + '" data-index="' + i + '">' +
        '<span class="tab-title">' + md.utils.escapeHtml(tab.name || '') + '</span>' +
        (tab.isModified ? '<span class="tab-dirty"></span>' : '') +
        '<button class="tab-close" type="button" data-close-index="' + i + '" aria-label="Close tab">x</button>' +
        '</div>';
    }
    tabsStripEl.innerHTML = html;
    var activeTabEl = tabsStripEl.querySelector('.workspace-tab.active');
    if (activeTabEl && activeTabEl.scrollIntoView) {
      activeTabEl.scrollIntoView({ inline: 'nearest', block: 'nearest' });
    }
  }

  function setTabs(tabsJson, nextActiveTabIndex) {
    try {
      currentTabs = JSON.parse(tabsJson) || [];
    } catch (err) {
      currentTabs = [];
    }
    activeTabIndex = Number(nextActiveTabIndex);
    applyActiveFileState(activeTabIndex >= 0 && activeTabIndex < currentTabs.length);
    renderTabs();
  }

  function renderPreview(text) {
    totalLineCount = text.split('\n').length;
    scrollMap = null;
    previewContentEl.innerHTML = md.render(text);
  }

  function setContent(content) {
    suppressChange = true;
    editor.setValue(content);
    editor.scrollTo(null, 0);
    renderPreview(content);
    previewScrollEl.scrollTop = 0;
    setTimeout(function() {
      suppressChange = false;
      notifyReady();
    }, 0);
  }

  function getScrollOffsetAtLine(line) {
    var map = buildScrollMap();
    if (!map || !map.length) {
      return 0;
    }
    var maxLine = Math.max(totalLineCount - 1, 0);
    var clamped = Math.max(0, Math.min(line, maxLine));
    var baseLine = Math.floor(clamped);
    var nextLine = Math.min(baseLine + 1, totalLineCount);
    var progress = Math.max(0, Math.min(clamped - baseLine, 0.999));
    var baseOffset = map[baseLine] || 0;
    var nextOffset = map[nextLine] || baseOffset;
    return baseOffset + (nextOffset - baseOffset) * progress;
  }

  function isBlockElement(tagName) {
    return { P:1, H1:1, H2:1, H3:1, H4:1, H5:1, H6:1,
      OL:1, UL:1, PRE:1, BLOCKQUOTE:1, HR:1,
      TABLE:1, FIGURE:1, DIV:1 }[tagName] === 1;
  }

  function buildScrollMap() {
    if (scrollMap) {
      return scrollMap;
    }

    if (workspaceEl.classList.contains('preview-collapsed') || totalLineCount <= 0) {
      return null;
    }

    var newMap = [];
    for (var i = 0; i <= totalLineCount; i++) {
      newMap[i] = -1;
    }

    var nonEmptyList = [];
    var addedLines = {};
    nonEmptyList.push(0);
    newMap[0] = 0;
    addedLines[0] = true;

    var elements = previewContentEl.querySelectorAll('[data-source-line]');
    for (var j = 0; j < elements.length; j++) {
      var el = elements[j];
      var line = parseInt(el.getAttribute('data-source-line'), 10) - 1;
      if (isNaN(line) || line < 0 || addedLines[line]) {
        continue;
      }
      if (!isBlockElement(el.tagName)) {
        continue;
      }
      addedLines[line] = true;
      var offsetTop = el.offsetTop;
      if (offsetTop >= 0 && line >= nonEmptyList[nonEmptyList.length - 1]) {
        nonEmptyList.push(line);
        newMap[line] = Math.round(offsetTop);
      }
    }

    nonEmptyList.push(totalLineCount);
    newMap[totalLineCount] = previewContentEl.scrollHeight;

    var pos = 0;
    for (var k = 0; k < totalLineCount; k++) {
      if (newMap[k] !== -1) {
        pos++;
        continue;
      }
      var a = nonEmptyList[pos - 1];
      var b = nonEmptyList[pos];
      if (a !== undefined && b !== undefined && newMap[a] >= 0 && newMap[b] >= 0) {
        newMap[k] = Math.round((newMap[b] * (k - a) + newMap[a] * (b - k)) / (b - a));
      } else {
        newMap[k] = 0;
      }
    }

    scrollMap = newMap;
    return newMap;
  }

  function getEditorAnchorLine() {
    var info = editor.getScrollInfo();
    var anchorY = info.top + info.clientHeight * syncAnchorRatio;
    var anchorLineIndex = editor.lineAtHeight(anchorY, 'local');
    var lineCount = editor.lineCount();
    var lineTop = editor.heightAtLine(anchorLineIndex, 'local');
    var nextLineTop = anchorLineIndex + 1 < lineCount
      ? editor.heightAtLine(anchorLineIndex + 1, 'local')
      : lineTop + editor.defaultTextHeight();
    var span = Math.max(nextLineTop - lineTop, 1);
    var progress = Math.max(0, Math.min((anchorY - lineTop) / span, 0.999));
    return anchorLineIndex + progress + 1;
  }

  function scrollPreviewToLine(line1) {
    var map = buildScrollMap();
    if (!map || workspaceEl.classList.contains('preview-collapsed')) {
      return;
    }
    var line = line1 - 1;
    if (line < 0) {
      return;
    }
    if (line1 <= 1.35) {
      pendingPreviewScrollTop = -1;
      previewScrollLockUntil = Date.now() + 120;
      previewScrollEl.scrollTop = 0;
      lastEditorSyncLine = 1;
      lastPreviewSyncLine = 1;
      return;
    }
    var offset = getScrollOffsetAtLine(line);
    var target = Math.max(offset - previewScrollEl.clientHeight * syncAnchorRatio, 0);
    if (Math.abs(target - previewScrollEl.scrollTop) < 1.5) {
      return;
    }
    pendingPreviewScrollTop = target;
    previewScrollLockUntil = Date.now() + 180;
    if (previewScrollAnimationRaf) {
      return;
    }
    previewScrollAnimationRaf = requestAnimationFrame(function applyPreviewScroll() {
      previewScrollAnimationRaf = 0;
      if (pendingPreviewScrollTop < 0) {
        return;
      }
      var current = previewScrollEl.scrollTop;
      var delta = pendingPreviewScrollTop - current;
      if (Math.abs(delta) < 1.2) {
        previewScrollEl.scrollTop = pendingPreviewScrollTop;
        pendingPreviewScrollTop = -1;
        return;
      }
      previewScrollEl.scrollTop = current + delta * 0.65;
      previewScrollAnimationRaf = requestAnimationFrame(applyPreviewScroll);
    });
  }

  function getPreviewAnchorLine() {
    var map = buildScrollMap();
    if (!map || map.length < 2) {
      return 1;
    }
    var anchorTop = previewScrollEl.scrollTop + previewScrollEl.clientHeight * syncAnchorRatio;
    if (anchorTop <= map[0]) {
      return 1;
    }
    var low = 0;
    var high = map.length - 1;
    while (high - low > 1) {
      var mid = Math.floor((low + high) / 2);
      if (map[mid] <= anchorTop) {
        low = mid;
      } else {
        high = mid;
      }
    }
    var lowOffset = map[low] || 0;
    var highOffset = map[high] || lowOffset;
    if (highOffset <= lowOffset) {
      return low + 1;
    }
    var progress = (anchorTop - lowOffset) / (highOffset - lowOffset);
    return low + Math.max(0, Math.min(progress, 0.999)) + 1;
  }

  function scrollEditorToLine(line1) {
    if (line1 <= 1.35) {
      editorScrollLockUntil = Date.now() + 120;
      editor.scrollTo(null, 0);
      lastEditorSyncLine = 1;
      lastPreviewSyncLine = 1;
      return;
    }
    var line = Math.max(0, line1 - 1);
    var lineCount = editor.lineCount();
    var baseLine = Math.floor(line);
    var nextLine = Math.min(baseLine + 1, Math.max(lineCount - 1, 0));
    var progress = Math.max(0, Math.min(line - baseLine, 0.999));
    var baseTop = editor.heightAtLine(baseLine, 'local');
    var nextTop = nextLine > baseLine
      ? editor.heightAtLine(nextLine, 'local')
      : baseTop + editor.defaultTextHeight();
    var targetTop = baseTop + (nextTop - baseTop) * progress;
    var scrollInfo = editor.getScrollInfo();
    var scrollTarget = Math.max(targetTop - scrollInfo.clientHeight * syncAnchorRatio, 0);
    if (Math.abs(scrollTarget - scrollInfo.top) < 2) {
      return;
    }
    editorScrollLockUntil = Date.now() + 220;
    editor.scrollTo(null, scrollTarget);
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
    if (Date.now() < editorScrollLockUntil || workspaceEl.classList.contains('preview-collapsed')) {
      return;
    }
    var editorInfo = editor.getScrollInfo();
    if (editorInfo.top <= 6) {
      pendingPreviewScrollTop = -1;
      previewScrollLockUntil = Date.now() + 140;
      previewScrollEl.scrollTop = 0;
      lastEditorSyncLine = 1;
      lastPreviewSyncLine = 1;
      return;
    }
    var line = getEditorAnchorLine();
    if (Math.abs(line - lastEditorSyncLine) < 0.08) {
      return;
    }
    lastEditorSyncLine = line;
    scrollPreviewToLine(line);
  });

  previewScrollEl.addEventListener('scroll', function() {
    if (Date.now() < previewScrollLockUntil || workspaceEl.classList.contains('preview-collapsed')) {
      return;
    }
    if (previewScrollEl.scrollTop <= 6) {
      editorScrollLockUntil = Date.now() + 140;
      editor.scrollTo(null, 0);
      lastEditorSyncLine = 1;
      lastPreviewSyncLine = 1;
      return;
    }
    if (previewScrollRafPending) {
      return;
    }
    previewScrollRafPending = true;
    requestAnimationFrame(function() {
      previewScrollRafPending = false;
      if (Date.now() < previewScrollLockUntil || workspaceEl.classList.contains('preview-collapsed')) {
        return;
      }
      var line = getPreviewAnchorLine();
      if (Math.abs(line - lastPreviewSyncLine) < 0.08) {
        return;
      }
      lastPreviewSyncLine = line;
      scrollEditorToLine(line);
    });
  });

  function handleSplitMove(clientX) {
    if (!splitDragging || workspaceEl.classList.contains('preview-collapsed')) {
      return;
    }
    var rect = workspaceEl.getBoundingClientRect();
    var contentWidth = rect.width - dividerEl.offsetWidth;
    if (contentWidth <= 0) {
      return;
    }
    var delta = (clientX - splitStartX) / contentWidth * 100;
    var weight = Math.max(15, Math.min(85, splitStartWeight + delta));
    setLayout(weight, false);
  }

  dividerEl.addEventListener('pointerdown', function(event) {
    if (workspaceEl.classList.contains('preview-collapsed')) {
      return;
    }
    splitDragging = true;
    splitStartX = event.clientX;
    splitStartWeight = currentWeight;
    dividerEl.setPointerCapture(event.pointerId);
    event.preventDefault();
  });

  dividerEl.addEventListener('pointermove', function(event) {
    handleSplitMove(event.clientX);
  });

  function finishSplitDrag() {
    if (!splitDragging) {
      return;
    }
    splitDragging = false;
    if (Math.abs(currentWeight - lastSplitEmit) >= 0.1) {
      lastSplitEmit = currentWeight;
      console.log('MDKIT_WORKSPACE:split:' + currentWeight.toFixed(2));
    }
  }

  dividerEl.addEventListener('pointerup', finishSplitDrag);
  dividerEl.addEventListener('pointercancel', finishSplitDrag);

  tabsStripEl.addEventListener('click', function(event) {
    var closeTarget = event.target.closest('[data-close-index]');
    if (closeTarget) {
      var closeIndex = parseInt(closeTarget.getAttribute('data-close-index'), 10);
      if (!isNaN(closeIndex)) {
        console.log('MDKIT_WORKSPACE:tab-close:' + closeIndex);
      }
      event.stopPropagation();
      return;
    }
    var tabTarget = event.target.closest('[data-index]');
    if (tabTarget) {
      var tabIndex = parseInt(tabTarget.getAttribute('data-index'), 10);
      if (!isNaN(tabIndex) && tabIndex !== activeTabIndex) {
        console.log('MDKIT_WORKSPACE:tab-switch:' + tabIndex);
      }
    }
  });

  previewToggleEl.addEventListener('click', function() {
    console.log('MDKIT_WORKSPACE:preview-toggle:' + (workspaceEl.classList.contains('preview-collapsed') ? 'show' : 'hide'));
  });

  explorerToggleEl.addEventListener('click', function() {
    explorerVisible = !explorerVisible;
    if (explorerVisible) {
      explorerWidth = Math.max(160, Math.min(560, explorerStoredWidth || 160));
    }
    renderExplorer();
    console.log('MDKIT_WORKSPACE:tree-visibility:' + (explorerVisible ? 'show' : 'hide'));
    if (explorerVisible) {
      console.log('MDKIT_WORKSPACE:tree-width:' + explorerWidth.toFixed(0));
    }
    requestAnimationFrame(function() {
      editor.refresh();
      scrollMap = null;
      requestAnimationFrame(syncAfterLayoutChange);
    });
  });

  function clearTreeLongPress() {
    if (treeLongPressTimer) {
      clearTimeout(treeLongPressTimer);
      treeLongPressTimer = 0;
    }
  }

  explorerTreeEl.addEventListener('click', function(event) {
    if (Date.now() < suppressTreeClickUntil) {
      return;
    }
    var item = event.target.closest('[data-index]');
    if (!item) {
      return;
    }
    var index = parseInt(item.getAttribute('data-index'), 10);
    if (!isNaN(index)) {
      var node = explorerNodes[index];
      console.log('MDKIT_WORKSPACE:' + (node && node.isDir ? 'tree-toggle:' : 'tree-open:') + index);
    }
  });

  explorerTreeEl.addEventListener('contextmenu', function(event) {
    var item = event.target.closest('[data-index]');
    if (!item) {
      return;
    }
    var index = parseInt(item.getAttribute('data-index'), 10);
    if (!isNaN(index)) {
      event.preventDefault();
      var rect = workspaceEl.getBoundingClientRect();
      console.log('MDKIT_WORKSPACE:tree-context:' + index + ',' +
        Math.max(0, event.clientX - rect.left) + ',' +
        Math.max(0, event.clientY - rect.top));
    }
  });

  explorerTreeEl.addEventListener('pointerdown', function(event) {
    var item = event.target.closest('[data-index]');
    if (!item) {
      return;
    }
    var index = parseInt(item.getAttribute('data-index'), 10);
    if (isNaN(index)) {
      return;
    }
    clearTreeLongPress();
    treeLongPressTimer = setTimeout(function() {
      treeLongPressTimer = 0;
      suppressTreeClickUntil = Date.now() + 400;
      var rect = workspaceEl.getBoundingClientRect();
      console.log('MDKIT_WORKSPACE:tree-context:' + index + ',' +
        Math.max(0, event.clientX - rect.left) + ',' +
        Math.max(0, event.clientY - rect.top));
    }, 500);
  });
  explorerTreeEl.addEventListener('pointerup', clearTreeLongPress);
  explorerTreeEl.addEventListener('pointercancel', clearTreeLongPress);
  explorerTreeEl.addEventListener('pointermove', clearTreeLongPress);

  explorerDividerEl.addEventListener('pointerdown', function(event) {
    if (!explorerVisible) {
      return;
    }
    explorerDragging = true;
    explorerStartX = event.clientX;
    explorerStartWidth = explorerWidth;
    explorerDividerEl.setPointerCapture(event.pointerId);
    event.preventDefault();
  });

  explorerDividerEl.addEventListener('pointermove', function(event) {
    if (!explorerDragging || !explorerVisible) {
      return;
    }
    var width = Math.max(0, Math.min(560, explorerStartWidth + (event.clientX - explorerStartX)));
    if (width < 72) {
      explorerVisible = false;
      renderExplorer();
      return;
    }
    explorerVisible = true;
    explorerWidth = width;
    explorerStoredWidth = width;
    renderExplorer();
  });

  function finishExplorerDrag() {
    if (!explorerDragging) {
      return;
    }
    explorerDragging = false;
    if (!explorerVisible) {
      console.log('MDKIT_WORKSPACE:tree-visibility:hide');
    } else {
      console.log('MDKIT_WORKSPACE:tree-visibility:show');
      if (Math.abs(explorerWidth - explorerLastEmitWidth) >= 1) {
        explorerLastEmitWidth = explorerWidth;
        console.log('MDKIT_WORKSPACE:tree-width:' + explorerWidth.toFixed(0));
      }
    }
    requestAnimationFrame(function() {
      editor.refresh();
      scrollMap = null;
      requestAnimationFrame(syncAfterLayoutChange);
    });
  }

  explorerDividerEl.addEventListener('pointerup', finishExplorerDrag);
  explorerDividerEl.addEventListener('pointercancel', finishExplorerDrag);

  window.addEventListener('resize', function() {
    scrollMap = null;
    editor.refresh();
  });

  window.setContent = setContent;
  window.setTheme = setTheme;
  window.setLayout = setLayout;
  window.setTabs = setTabs;
  window.setZoom = setZoom;
  window.setExplorer = setExplorer;

  setTheme('dark');
  setLayout(50, false);
  setTabs('[]', -1);
  setZoom(84);
  setExplorer('{"folderName":"EXPLORER","treeVisible":true,"treeWidth":160,"clipboardReady":false,"treeNodes":[]}');
  suppressChange = true;
  editor.setValue('');
  renderPreview('');
  previewScrollEl.scrollTop = 0;
  suppressChange = false;
})();
