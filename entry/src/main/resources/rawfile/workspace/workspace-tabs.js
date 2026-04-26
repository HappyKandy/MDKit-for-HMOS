(function() {
  function createWorkspaceTabs(options) {
    var tabsStripEl = options.tabsStripEl;
    var escapeHtml = options.escapeHtml;
    var emit = options.emit || function() {};
    var onActiveFileStateChange = options.onActiveFileStateChange || function() {};
    var onActiveFileNameChange = options.onActiveFileNameChange || function() {};

    var currentTabs = [];
    var activeTabIndex = -1;

    function renderTabs() {
      if (!tabsStripEl) {
        return;
      }
      var html = '';
      for (var i = 0; i < currentTabs.length; i++) {
        var tab = currentTabs[i];
        var activeClass = i === activeTabIndex ? ' active' : '';
        html += '<div class="workspace-tab' + activeClass + '" data-index="' + i + '">' +
          '<span class="tab-title">' + escapeHtml(tab.name || '') + '</span>' +
          (tab.originBadge ? '<span class="tab-origin-badge tab-origin-badge-' + escapeHtml(String(tab.originBadge || '').toLowerCase()) + '">' + escapeHtml(tab.originBadge) + '</span>' : '') +
          (tab.syncMarker === 'stale' ? '<span class="tab-sync-marker" aria-label="Original not updated"></span>' : '') +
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
      onActiveFileStateChange(activeTabIndex >= 0 && activeTabIndex < currentTabs.length);
      onActiveFileNameChange(activeTabIndex >= 0 && activeTabIndex < currentTabs.length ?
        (currentTabs[activeTabIndex].name || '') :
        '');
      renderTabs();
    }

    function bindEvents() {
      tabsStripEl.addEventListener('click', function(event) {
        var closeTarget = event.target.closest('[data-close-index]');
        if (closeTarget) {
          var closeIndex = parseInt(closeTarget.getAttribute('data-close-index'), 10);
          if (!isNaN(closeIndex)) {
            emit('tab-close:' + closeIndex);
          }
          event.stopPropagation();
          return;
        }
        var tabTarget = event.target.closest('[data-index]');
        if (tabTarget) {
          var tabIndex = parseInt(tabTarget.getAttribute('data-index'), 10);
          if (!isNaN(tabIndex) && tabIndex !== activeTabIndex) {
            emit('tab-switch:' + tabIndex);
          }
        }
      });
    }

    bindEvents();

    return {
      setTabs: setTabs
    };
  }

  window.createWorkspaceTabs = createWorkspaceTabs;
})();
