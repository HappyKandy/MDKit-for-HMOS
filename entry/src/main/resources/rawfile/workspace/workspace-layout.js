(function() {
  function createWorkspaceLayout(options) {
    var workspaceEl = options.workspaceEl;
    var editorPaneEl = options.editorPaneEl;
    var previewPaneEl = options.previewPaneEl;
    var previewToggleEl = options.previewToggleEl;
    var previewToggleIconEl = options.previewToggleIconEl;
    var dividerEl = options.dividerEl;
    var emit = options.emit || function() {};
    var isExplorerVisible = options.isExplorerVisible || function() { return true; };
    var refresh = options.refresh || function() {};

    var currentWeight = 50;
    var splitDragging = false;
    var splitStartX = 0;
    var splitStartWeight = 50;
    var lastSplitEmit = 50;

    function clearSplitDividerState() {
      dividerEl.classList.remove('is-dragging');
      dividerEl.classList.remove('is-hot');
    }

    function refreshLayout() {
      requestAnimationFrame(function() {
        refresh();
      });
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
      if (!isExplorerVisible()) {
        workspaceEl.classList.add('explorer-collapsed');
      }
      refreshLayout();
    }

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

    function finishSplitDrag() {
      if (!splitDragging) {
        clearSplitDividerState();
        return;
      }
      splitDragging = false;
      clearSplitDividerState();
      if (Math.abs(currentWeight - lastSplitEmit) >= 0.1) {
        lastSplitEmit = currentWeight;
        emit('split:' + currentWeight.toFixed(2));
      }
    }

    function bindEvents() {
      dividerEl.addEventListener('pointerdown', function(event) {
        if (workspaceEl.classList.contains('preview-collapsed')) {
          return;
        }
        splitDragging = true;
        dividerEl.classList.add('is-dragging');
        splitStartX = event.clientX;
        splitStartWeight = currentWeight;
        dividerEl.setPointerCapture(event.pointerId);
        event.preventDefault();
      });

      dividerEl.addEventListener('pointermove', function(event) {
        handleSplitMove(event.clientX);
      });

      dividerEl.addEventListener('pointerup', finishSplitDrag);
      dividerEl.addEventListener('pointercancel', finishSplitDrag);
      dividerEl.addEventListener('lostpointercapture', finishSplitDrag);
      dividerEl.addEventListener('pointerup', function() {
        requestAnimationFrame(clearSplitDividerState);
      });
      dividerEl.addEventListener('pointercancel', function() {
        requestAnimationFrame(clearSplitDividerState);
      });
      dividerEl.addEventListener('lostpointercapture', function() {
        requestAnimationFrame(clearSplitDividerState);
      });
      dividerEl.addEventListener('pointerenter', function() {
        dividerEl.classList.add('is-hot');
      });
      dividerEl.addEventListener('pointerleave', function() {
        if (!splitDragging) {
          dividerEl.classList.remove('is-hot');
        }
      });

      window.addEventListener('resize', refresh);
      window.addEventListener('pointerup', clearSplitDividerState);
    }

    bindEvents();

    return {
      refreshLayout: refreshLayout,
      setLayout: setLayout
    };
  }

  window.createWorkspaceLayout = createWorkspaceLayout;
})();
