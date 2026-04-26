(function() {
  var BADGE_BY_EXTENSION = {
    md: 'MD',
    markdown: 'MD',
    txt: 'TX',
    log: 'LG',
    js: 'JS',
    jsx: 'JS',
    ts: 'TS',
    tsx: 'TS',
    json: '{}',
    css: 'CS',
    scss: 'SC',
    sass: 'SA',
    less: 'LE',
    html: 'HT',
    htm: 'HT',
    xml: 'XM',
    svg: 'SV',
    yml: 'YM',
    yaml: 'YM',
    toml: 'TO',
    ini: 'IN',
    conf: 'CF',
    properties: 'PR',
    c: 'C',
    h: 'H',
    cpp: 'C+',
    cxx: 'C+',
    cc: 'C+',
    hpp: 'H+',
    hh: 'H+',
    java: 'JV',
    kt: 'KT',
    kts: 'KT',
    cs: 'C#',
    go: 'GO',
    rs: 'RS',
    py: 'PY',
    sh: 'SH',
    bash: 'SH',
    zsh: 'SH',
    ps1: 'PS',
    psm1: 'PS',
    psd1: 'PS',
    php: 'PH',
    rb: 'RB',
    sql: 'SQ',
    lua: 'LU',
    dart: 'DA',
    swift: 'SW',
    vue: 'VU',
    proto: 'PB',
    diff: 'DF',
    patch: 'PT'
  };

  var COLOR_BY_EXTENSION = {
    md: '#42a5f5',
    markdown: '#42a5f5',
    txt: '#26a69a',
    log: '#8d6e63',
    js: '#f7df1e',
    jsx: '#61dafb',
    ts: '#3178c6',
    tsx: '#3178c6',
    json: '#f39c12',
    css: '#2965f1',
    scss: '#cf649a',
    sass: '#cf649a',
    less: '#1d365d',
    html: '#e34f26',
    htm: '#e34f26',
    xml: '#ff7043',
    svg: '#ffb300',
    yml: '#7e57c2',
    yaml: '#7e57c2',
    toml: '#6d4c41',
    ini: '#78909c',
    conf: '#78909c',
    properties: '#78909c',
    c: '#5c6bc0',
    h: '#8e99f3',
    cpp: '#00599c',
    cxx: '#00599c',
    cc: '#00599c',
    hpp: '#3f51b5',
    hh: '#3f51b5',
    java: '#f89820',
    kt: '#7f52ff',
    kts: '#7f52ff',
    cs: '#68217a',
    go: '#00add8',
    rs: '#dea584',
    py: '#3776ab',
    sh: '#4caf50',
    bash: '#4caf50',
    zsh: '#4caf50',
    ps1: '#2f74c0',
    psm1: '#2f74c0',
    psd1: '#2f74c0',
    php: '#777bb4',
    rb: '#cc342d',
    sql: '#90a4ae',
    lua: '#2c2d72',
    dart: '#0175c2',
    swift: '#fa7343',
    vue: '#42b883',
    proto: '#009688',
    diff: '#ef5350',
    patch: '#ef5350'
  };

  function getExtension(name) {
    var lower = String(name || '').toLowerCase();
    var dotIndex = lower.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex === lower.length - 1) {
      return '';
    }
    return lower.slice(dotIndex + 1);
  }

  function getFileBadge(name) {
    var lower = String(name || '').toLowerCase();
    if (lower === 'dockerfile') return 'DK';
    if (lower === '.gitignore') return 'GI';
    var extension = getExtension(lower);
    if (extension && BADGE_BY_EXTENSION[extension]) return BADGE_BY_EXTENSION[extension];
    return 'F';
  }

  function getFileBadgeColor(name) {
    var lower = String(name || '').toLowerCase();
    if (lower === 'dockerfile') return '#0db7ed';
    if (lower === '.gitignore') return '#f4511e';
    var extension = getExtension(lower);
    if (extension && COLOR_BY_EXTENSION[extension]) return COLOR_BY_EXTENSION[extension];
    return '#78909c';
  }

  window.workspaceUtils = {
    getFileBadge: getFileBadge,
    getFileBadgeColor: getFileBadgeColor
  };
})();
