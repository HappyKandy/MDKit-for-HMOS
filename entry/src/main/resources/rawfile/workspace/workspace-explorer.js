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
    var explorerSectionsEl = options.explorerSectionsEl;
    var explorerLinkedTreeEl = options.explorerLinkedTreeEl;
    var explorerImportedTreeEl = options.explorerImportedTreeEl;
    var explorerSectionDividerEl = options.explorerSectionDividerEl;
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
    var explorerSectionedLayout = false;
    var explorerActiveFileUri = '';
    var explorerDragging = false;
    var explorerStartX = 0;
    var explorerStartWidth = 160;
    var explorerLastEmitWidth = 160;
    var explorerSectionRatio = 0.5;
    var explorerSectionDragging = false;
    var treeLongPressTimer = 0;
    var suppressTreeClickUntil = 0;

    function clampSectionRatio(ratio) {
      return Math.max(0.28, Math.min(0.72, Number(ratio) || 0.5));
    }

    function renderTreeItems(nodes, sectionName, options) {
      var html = '';
      for (var i = 0; i < nodes.length; i++) {
        var node = nodes[i];
        if (sectionName && node.explorerSection !== sectionName) {
          continue;
        }
        if (sectionName === 'imported' && node.depth === 0 && node.name === 'Imported') {
          continue;
        }
        var depth = Math.max(0, Number(node.depth || 0));
        if (sectionName === 'imported') {
          depth = Math.max(0, depth - 1);
        }
        var indent = depth * 16 + 12;
        var itemClass = 'tree-item' + (node.isDir ? ' tree-item-dir' : '');
        if (explorerActiveFileUri && node.uri === explorerActiveFileUri) {
          itemClass += ' tree-item-active';
        }
        var chevron = node.isDir ? (node.expanded ? '&#9662;' : '&#9656;') : '';
        var badgeText = node.isDir ? 'D' : getFileBadge(node.name);
        var badgeColor = node.isDir ? '#c792ea' : getFileBadgeColor(node.name);
        html += '<div class="' + itemClass + '" data-index="' + options.index + '" style="padding-left:' + indent + 'px;">' +
          '<span class="tree-chevron">' + chevron + '</span>' +
          '<span class="tree-badge" style="background:' + badgeColor + ';">' + badgeText + '</span>' +
          '<span class="tree-label">' + escapeHtml(node.name || '') + '</span>' +
          '</div>';
      }
      return html;
    }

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
        if (explorerLinkedTreeEl) {
          explorerLinkedTreeEl.innerHTML = '';
        }
        if (explorerImportedTreeEl) {
          explorerImportedTreeEl.innerHTML = '';
        }
        return;
      }
      workspaceEl.classList.remove('explorer-collapsed');
      workspaceEl.classList.toggle('explorer-sectioned', explorerSectionedLayout);
      explorerPaneEl.style.flexBasis = explorerWidth + 'px';
      if (!explorerSectionedLayout) {
        var html = '';
        for (var i = 0; i < explorerNodes.length; i++) {
          html += renderTreeItems([explorerNodes[i]], '', { index: i });
        }
        explorerTreeEl.innerHTML = html;
        if (explorerSectionsEl) {
          explorerSectionsEl.style.display = 'none';
        }
        return;
      }
      explorerTreeEl.innerHTML = '';
      if (explorerSectionsEl) {
        explorerSectionsEl.style.display = 'flex';
      }
      var linkedPercent = (clampSectionRatio(explorerSectionRatio) * 100).toFixed(2) + '%';
      var importedPercent = ((1 - clampSectionRatio(explorerSectionRatio)) * 100).toFixed(2) + '%';
      var linkedSectionEl = explorerSectionsEl.querySelector('.explorer-section-linked');
      var importedSectionEl = explorerSectionsEl.querySelector('.explorer-section-imported');
      if (linkedSectionEl) {
        linkedSectionEl.style.flex = '0 0 ' + linkedPercent;
      }
      if (importedSectionEl) {
        importedSectionEl.style.flex = '0 0 ' + importedPercent;
      }
      var linkedHtml = '';
      var importedHtml = '';
      for (var index = 0; index < explorerNodes.length; index++) {
        var node = explorerNodes[index];
        if (node.explorerSection === 'imported') {
          importedHtml += renderTreeItems([node], 'imported', { index: index });
        } else {
          linkedHtml += renderTreeItems([node], 'linked', { index: index });
        }
      }
      explorerLinkedTreeEl.innerHTML = linkedHtml || '<div class="explorer-empty">No linked files</div>';
      explorerImportedTreeEl.innerHTML = importedHtml || '<div class="explorer-empty">No imported files</div>';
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
      explorerSectionedLayout = state.sectionedLayout === true;
      explorerActiveFileUri = state.activeFileUri || '';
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
      explorerDividerEl.classList.remove('is-dragging');
      explorerDividerEl.classList.remove('is-hot');
      if (!explorerVisible) {
        emit('tree-visibility:hide');
        onLayoutChange();
        return;
      }
      if (Math.abs(explorerWidth - explorerLastEmitWidth) >= 1) {
        explorerLastEmitWidth = explorerWidth;
        emit('tree-width:' + explorerWidth.toFixed(0));
      }
      onLayoutChange();
    }

    function finishExplorerSectionDrag() {
      if (explorerSectionDividerEl) {
        explorerSectionDividerEl.classList.remove('is-dragging');
        explorerSectionDividerEl.classList.remove('is-hot');
      }
      explorerSectionDragging = false;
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

      function handleTreeActivate(event) {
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
      }

      function handleTreeContext(event) {
        var item = event.target.closest('[data-index]');
        if (!item) {
          return;
        }
        var index = parseInt(item.getAttribute('data-index'), 10);
        if (!isNaN(index)) {
          event.preventDefault();
          emitTreeContext(index, event.clientX, event.clientY);
        }
      }

      function handleTreePointerDown(event) {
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
      }

      function bindTreeEvents(treeEl) {
        if (!treeEl) {
          return;
        }
        treeEl.addEventListener('click', handleTreeActivate);
        treeEl.addEventListener('contextmenu', handleTreeContext);
        treeEl.addEventListener('pointerdown', handleTreePointerDown);
        treeEl.addEventListener('pointerup', clearTreeLongPress);
        treeEl.addEventListener('pointercancel', clearTreeLongPress);
        treeEl.addEventListener('pointermove', clearTreeLongPress);
      }

      bindTreeEvents(explorerTreeEl);
      bindTreeEvents(explorerLinkedTreeEl);
      bindTreeEvents(explorerImportedTreeEl);

      if (explorerSectionDividerEl) {
        explorerSectionDividerEl.addEventListener('pointerdown', function(event) {
          if (!explorerVisible || !explorerSectionedLayout || !explorerSectionsEl) {
            return;
          }
          explorerSectionDragging = true;
          explorerSectionDividerEl.classList.add('is-dragging');
          explorerSectionDividerEl.setPointerCapture(event.pointerId);
          event.preventDefault();
        });

        explorerSectionDividerEl.addEventListener('pointermove', function(event) {
          if (!explorerSectionDragging || !explorerSectionedLayout || !explorerSectionsEl) {
            return;
          }
          var rect = explorerSectionsEl.getBoundingClientRect();
          if (!rect || rect.height <= 0) {
            return;
          }
          explorerSectionRatio = clampSectionRatio((event.clientY - rect.top) / rect.height);
          renderExplorer();
        });

        explorerSectionDividerEl.addEventListener('pointerup', finishExplorerSectionDrag);
        explorerSectionDividerEl.addEventListener('pointercancel', finishExplorerSectionDrag);
        explorerSectionDividerEl.addEventListener('lostpointercapture', finishExplorerSectionDrag);
        explorerSectionDividerEl.addEventListener('pointerenter', function() {
          explorerSectionDividerEl.classList.add('is-hot');
        });
        explorerSectionDividerEl.addEventListener('pointerleave', function() {
          if (!explorerSectionDragging) {
            explorerSectionDividerEl.classList.remove('is-hot');
          }
        });
      }

      explorerDividerEl.addEventListener('pointerdown', function(event) {
        if (!explorerVisible) {
          return;
        }
        explorerDragging = true;
        explorerDividerEl.classList.add('is-dragging');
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
      explorerDividerEl.addEventListener('lostpointercapture', finishExplorerDrag);
      explorerDividerEl.addEventListener('pointerenter', function() {
        explorerDividerEl.classList.add('is-hot');
      });
      explorerDividerEl.addEventListener('pointerleave', function() {
        if (!explorerDragging) {
          explorerDividerEl.classList.remove('is-hot');
        }
      });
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
