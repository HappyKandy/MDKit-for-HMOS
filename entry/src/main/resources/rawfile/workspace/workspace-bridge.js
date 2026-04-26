(function() {
  function createWorkspaceBridge(options) {
    var readySent = false;

    function emit(message) {
      console.log('MDKIT_WORKSPACE:' + message);
    }

    function notifyReady() {
      if (readySent) {
        return;
      }
      readySent = true;
      emit('ready');
    }

    function registerHostMethods(methods) {
      window.setContent = methods.setContent;
      window.setTheme = methods.setTheme;
      window.setLayout = methods.setLayout;
      window.setTabs = methods.setTabs;
      window.setZoom = methods.setZoom;
      window.setEditorPreferences = methods.setEditorPreferences;
      window.setExplorer = methods.setExplorer;
      window.runSearchCommand = methods.runSearchCommand;
    }

    return {
      emit: emit,
      notifyReady: notifyReady,
      registerHostMethods: registerHostMethods
    };
  }

  window.createWorkspaceBridge = createWorkspaceBridge;
})();
