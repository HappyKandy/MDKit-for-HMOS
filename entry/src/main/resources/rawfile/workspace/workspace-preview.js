(function() {
  function createWorkspacePreview(options) {
    var workspaceEl = options.workspaceEl;
    var previewScrollEl = options.previewScrollEl;
    var previewContentEl = options.previewContentEl;
    var md = options.md;
    var editor = options.editor;
    var syncAnchorRatio = options.syncAnchorRatio || 0.372;
    var setEditorScrollLockUntil = options.setEditorScrollLockUntil || function() {};

    var scrollMap = null;
    var totalLineCount = 0;
    var lastEditorSyncLine = -1;
    var lastPreviewSyncLine = -1;
    var previewScrollLockUntil = 0;
    var previewScrollRafPending = false;
    var pendingPreviewScrollTop = -1;
    var previewScrollAnimationRaf = 0;
    var renderVersion = 0;

    function clampPreviewScrollTop(value) {
      var maxScrollTop = Math.max(previewScrollEl.scrollHeight - previewScrollEl.clientHeight, 0);
      return Math.max(0, Math.min(value, maxScrollTop));
    }

    function cancelPendingPreviewAnimation() {
      pendingPreviewScrollTop = -1;
      if (!previewScrollAnimationRaf) {
        return;
      }
      cancelAnimationFrame(previewScrollAnimationRaf);
      previewScrollAnimationRaf = 0;
    }

    function schedulePostRenderSync(version) {
      requestAnimationFrame(function() {
        if (version !== renderVersion) {
          return;
        }
        invalidateScrollMap();
        if (previewScrollEl.scrollTop > 6 || editor.getScrollInfo().top > 6) {
          syncAfterLayoutChange();
        }
      });

      if (document.fonts && typeof document.fonts.ready === 'object' && typeof document.fonts.ready.then === 'function') {
        document.fonts.ready.then(function() {
          if (version !== renderVersion) {
            return;
          }
          invalidateScrollMap();
          if (previewScrollEl.scrollTop > 6 || editor.getScrollInfo().top > 6) {
            syncAfterLayoutChange();
          }
        });
      }
    }

    function renderPreview(text) {
      renderVersion++;
      totalLineCount = text.split('\n').length;
      cancelPendingPreviewAnimation();
      invalidateScrollMap();
      previewContentEl.innerHTML = md.render(text);
      schedulePostRenderSync(renderVersion);
    }

    function resetToTop() {
      cancelPendingPreviewAnimation();
      previewScrollEl.scrollTop = 0;
      lastEditorSyncLine = 1;
      lastPreviewSyncLine = 1;
    }

    function invalidateScrollMap() {
      scrollMap = null;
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
        previewScrollLockUntil = Date.now() + 120;
        resetToTop();
        return;
      }
      var offset = getScrollOffsetAtLine(line);
      var target = clampPreviewScrollTop(offset - previewScrollEl.clientHeight * syncAnchorRatio);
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
        if (Math.abs(delta) > Math.max(previewScrollEl.clientHeight * 0.72, 220)) {
          previewScrollEl.scrollTop = pendingPreviewScrollTop;
          pendingPreviewScrollTop = -1;
          return;
        }
        previewScrollEl.scrollTop = clampPreviewScrollTop(current + delta * 0.65);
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
        setEditorScrollLockUntil(Date.now() + 120);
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
      setEditorScrollLockUntil(Date.now() + 220);
      editor.scrollTo(null, scrollTarget);
    }

    function syncAfterLayoutChange() {
      if (workspaceEl.classList.contains('preview-collapsed')) {
        return;
      }
      var editorInfo = editor.getScrollInfo();
      if (editorInfo.top <= 4 || previewScrollEl.scrollTop <= 4) {
        setEditorScrollLockUntil(Date.now() + 120);
        previewScrollLockUntil = Date.now() + 120;
        resetToTop();
        editor.scrollTo(null, 0);
        return;
      }
      var anchorLine = getEditorAnchorLine();
      lastEditorSyncLine = anchorLine;
      scrollPreviewToLine(anchorLine);
    }

    function handleEditorScroll() {
      if (workspaceEl.classList.contains('preview-collapsed')) {
        return;
      }
      var editorInfo = editor.getScrollInfo();
      if (editorInfo.top <= 6) {
        previewScrollLockUntil = Date.now() + 140;
        resetToTop();
        return;
      }
      var line = getEditorAnchorLine();
      if (Math.abs(line - lastEditorSyncLine) < 0.08) {
        return;
      }
      lastEditorSyncLine = line;
      scrollPreviewToLine(line);
    }

    previewScrollEl.addEventListener('scroll', function() {
      if (Date.now() < previewScrollLockUntil || workspaceEl.classList.contains('preview-collapsed')) {
        return;
      }
      cancelPendingPreviewAnimation();
      if (previewScrollEl.scrollTop <= 6) {
        setEditorScrollLockUntil(Date.now() + 140);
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

    return {
      handleEditorScroll: handleEditorScroll,
      invalidateScrollMap: invalidateScrollMap,
      renderPreview: renderPreview,
      resetToTop: resetToTop,
      syncAfterLayoutChange: syncAfterLayoutChange
    };
  }

  window.createWorkspacePreview = createWorkspacePreview;
})();
