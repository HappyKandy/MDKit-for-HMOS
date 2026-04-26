(function() {
  function createWorkspaceShortcuts(options) {
    var emit = options.emit || function() {};

    function hasPrimaryModifier(event) {
      return !!(event.ctrlKey || event.metaKey);
    }

    function getCommand(event) {
      var key = String(event.key || '').toLowerCase();

      if (!event.altKey && !event.shiftKey && key === 'escape') {
        return 'escape';
      }

      if (!hasPrimaryModifier(event)) {
        return '';
      }

      if (event.altKey && !event.shiftKey && key === 's') {
        return 'saveToOriginal';
      }

      if (event.altKey) {
        return '';
      }

      if (key === 's') {
        return event.shiftKey ? 'saveAs' : 'save';
      }
      if (!event.shiftKey && key === 'o') {
        return 'openFile';
      }
      if (!event.shiftKey && key === 'f') {
        return 'find';
      }
      if (!event.shiftKey && key === 'h') {
        return 'replace';
      }
      if (!event.shiftKey && key === 'w') {
        return 'closeTab';
      }
      if (!event.shiftKey && key === 'b') {
        return 'toggleExplorer';
      }
      if (event.shiftKey && key === 'v') {
        return 'togglePreview';
      }
      return '';
    }

    document.addEventListener('keydown', function(event) {
      if (event.defaultPrevented || event.isComposing) {
        return;
      }
      var command = getCommand(event);
      if (!command) {
        return;
      }
      event.preventDefault();
      event.stopPropagation();
      emit('shortcut:' + command);
    }, true);

    return {};
  }

  window.createWorkspaceShortcuts = createWorkspaceShortcuts;
})();
