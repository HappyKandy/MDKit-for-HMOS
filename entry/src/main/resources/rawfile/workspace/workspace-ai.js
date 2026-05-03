(function() {
  function createWorkspaceAi(options) {
    var editorModule = options.editorModule;

    function encodeResult(value) {
      return encodeURIComponent(JSON.stringify(value));
    }

    function buildDocumentContext() {
      return {
        hasActiveFile: editorModule.hasActiveFile(),
        fileName: editorModule.getFileName(),
        language: editorModule.getLanguageId(),
        documentKind: editorModule.getDocumentKind(),
        content: editorModule.getContent()
      };
    }

    function buildSelectionContext() {
      var selection = editorModule.getSelectionContext();
      return {
        hasActiveFile: editorModule.hasActiveFile(),
        fileName: editorModule.getFileName(),
        language: editorModule.getLanguageId(),
        documentKind: editorModule.getDocumentKind(),
        selectionText: selection.selectionText,
        hasSelection: selection.hasSelection,
        range: selection.range,
        cursor: selection.cursor
      };
    }

    function getDocumentContext() {
      return encodeResult(buildDocumentContext());
    }

    function getSelectionContext() {
      return encodeResult(buildSelectionContext());
    }

    function getEditorContext() {
      var documentContext = buildDocumentContext();
      var selectionContext = buildSelectionContext();
      return encodeResult({
        hasActiveFile: documentContext.hasActiveFile,
        fileName: documentContext.fileName,
        language: documentContext.language,
        documentKind: documentContext.documentKind,
        content: documentContext.content,
        selectionText: selectionContext.selectionText,
        hasSelection: selectionContext.hasSelection,
        range: selectionContext.range,
        cursor: selectionContext.cursor
      });
    }

    function insertAtCursor(text) {
      return editorModule.insertAtCursor(String(text || '')) ? 'true' : 'false';
    }

    function replaceSelection(text) {
      return editorModule.replaceSelection(String(text || '')) ? 'true' : 'false';
    }

    function appendToDocument(text) {
      return editorModule.appendToDocument(String(text || '')) ? 'true' : 'false';
    }

    return {
      appendToDocument: appendToDocument,
      getDocumentContext: getDocumentContext,
      getEditorContext: getEditorContext,
      getSelectionContext: getSelectionContext,
      insertAtCursor: insertAtCursor,
      replaceSelection: replaceSelection
    };
  }

  window.createWorkspaceAi = createWorkspaceAi;
})();
