(function() {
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

  window.workspaceUtils = {
    getFileBadge: getFileBadge,
    getFileBadgeColor: getFileBadgeColor
  };
})();
