(function() {
  function clampExplorerWidth(width) {
    return Math.max(0, Math.min(560, Number(width) || 160));
  }

  function createWorkspaceExplorer(options) {
    var workspaceEl = options.workspaceEl;
    var explorerPaneEl = options.explorerPaneEl;
    var explorerTitleEl = options.explorerTitleEl;
    var explorerToggleEl = options.explorerToggleEl;
    var explorerTreeEl = options.explorerTreeEl;
    var explorerDividerEl = options.explorerDividerEl;
    var escapeHtml = options.escapeHtml;
    var getFileBadge = options.getFileBadge;
    var getFileBadgeColor = options.getFileBadgeColor;
    var emit = options.emit || function() {};
    var onLayoutChange = options.onLayoutChange || function() {};

    var explorerVisible = true;
    var explorerWidth = 160;
    var explorerStoredWidth = 160;
    var explorerNodes = [];
    var explorerFolderName = 'EXPLORER';
    var explorerDragging = false;
    var explorerStartX = 0;
    var explorerStartWidth = 160;
    var explorerLastEmitWidth = 160;
    var treeLongPressTimer = 0;
    var suppressTreeClickUntil = 0;

    function renderExplorer() {
      if (!explorerTreeEl) {
        return;
      }
      explorerTitleEl.textContent = explorerFolderName || 'EXPLORER';
      explorerToggleEl.innerHTML = explorerVisible ? '&times;' : '&#9776;';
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
          '<span class="tree-label">' + escapeHtml(node.name || '') + '</span>' +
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
      explorerWidth = clampExplorerWidth(state.treeWidth);
      if (explorerWidth >= 120) {
        explorerStoredWidth = explorerWidth;
      }
      explorerNodes = Array.isArray(state.treeNodes) ? state.treeNodes : [];
      explorerFolderName = state.folderName || 'EXPLORER';
      renderExplorer();
    }

    function clearTreeLongPress() {
      if (treeLongPressTimer) {
        clearTimeout(treeLongPressTimer);
        treeLongPressTimer = 0;
      }
    }

    function emitTreeContext(index, clientX, clientY) {
      var rect = workspaceEl.getBoundingClientRect();
      emit('tree-context:' + index + ',' +
        Math.max(0, clientX - rect.left) + ',' +
        Math.max(0, clientY - rect.top));
    }

    function finishExplorerDrag() {
      if (!explorerDragging) {
        return;
      }
      explorerDragging = false;
      if (!explorerVisible) {
        emit('tree-visibility:hide');
      } else {
        emit('tree-visibility:show');
        if (Math.abs(explorerWidth - explorerLastEmitWidth) >= 1) {
          explorerLastEmitWidth = explorerWidth;
          emit('tree-width:' + explorerWidth.toFixed(0));
        }
      }
      onLayoutChange();
    }

    function bindEvents() {
      explorerToggleEl.addEventListener('click', function() {
        explorerVisible = !explorerVisible;
        if (explorerVisible) {
          explorerWidth = Math.max(160, Math.min(560, explorerStoredWidth || 160));
        }
        renderExplorer();
        emit('tree-visibility:' + (explorerVisible ? 'show' : 'hide'));
        if (explorerVisible) {
          emit('tree-width:' + explorerWidth.toFixed(0));
        }
        onLayoutChange();
      });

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
          emit((node && node.isDir ? 'tree-toggle:' : 'tree-open:') + index);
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
          emitTreeContext(index, event.clientX, event.clientY);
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
          emitTreeContext(index, event.clientX, event.clientY);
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
        var width = clampExplorerWidth(explorerStartWidth + (event.clientX - explorerStartX));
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

      explorerDividerEl.addEventListener('pointerup', finishExplorerDrag);
      explorerDividerEl.addEventListener('pointercancel', finishExplorerDrag);
    }

    bindEvents();

    return {
      isVisible: function() {
        return explorerVisible;
      },
      setExplorer: setExplorer
    };
  }

  window.createWorkspaceExplorer = createWorkspaceExplorer;
})();
