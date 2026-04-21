(function() {
  function isBracketChar(ch) {
    return ch === '(' || ch === '[' || ch === '{';
  }

  function isQuoteChar(ch) {
    return ch === '"' || ch === "'";
  }

  function matchingCloseChar(ch) {
    return {
      '(': ')',
      '[': ']',
      '{': '}',
      '"': '"',
      "'": "'"
    }[ch] || '';
  }

  function shouldAutoCloseChar(context, ch) {
    if (!context) {
      return false;
    }
    if (context.allowBracketPairs && isBracketChar(ch)) {
      return true;
    }
    if (context.allowQuotePairs && isQuoteChar(ch)) {
      return true;
    }
    return false;
  }

  function shouldWrapSelection(context, ch) {
    return shouldAutoCloseChar(context, ch);
  }

  function shouldSkipClosingChar(context, ch, lineText, cursorCh) {
    void context;
    void ch;
    void lineText;
    void cursorCh;
    return false;
  }

  function shouldDeletePair(context, prevChar, nextChar) {
    if (!context || !context.allowPairDelete) {
      return false;
    }
    if (matchingCloseChar(prevChar) !== nextChar) {
      return false;
    }
    if (isQuoteChar(prevChar)) {
      return !!context.allowQuotePairs;
    }
    return true;
  }

  function shouldExpandEnter() {
    if (arguments.length < 3) {
      return false;
    }
    var context = arguments[0];
    var prevChar = arguments[1];
    var nextChar = arguments[2];
    return !!context &&
      context.zone === 'fenced_code' &&
      context.allowEnterExpand &&
      ((prevChar === '{' && nextChar === '}') ||
        (prevChar === '[' && nextChar === ']') ||
        (prevChar === '(' && nextChar === ')'));
  }

  window.workspaceAutoPairRules = {
    matchingCloseChar: matchingCloseChar,
    shouldAutoCloseChar: shouldAutoCloseChar,
    shouldDeletePair: shouldDeletePair,
    shouldExpandEnter: shouldExpandEnter,
    shouldSkipClosingChar: shouldSkipClosingChar,
    shouldWrapSelection: shouldWrapSelection
  };
})();
