const SUPPORTED_FILE_EXTENSIONS: string[] = [
  '.md', '.markdown', '.txt', '.log',
  '.js', '.jsx', '.ts', '.tsx',
  '.json', '.css', '.scss', '.sass', '.less',
  '.html', '.htm', '.xml', '.svg',
  '.yml', '.yaml', '.toml', '.ini', '.conf', '.properties',
  '.c', '.h', '.cpp', '.cxx', '.cc', '.hpp', '.hh',
  '.java', '.kt', '.kts', '.cs', '.go', '.rs',
  '.py', '.sh', '.bash', '.zsh',
  '.ps1', '.psm1', '.psd1',
  '.php', '.rb', '.sql', '.lua',
  '.dart', '.swift', '.vue',
  '.proto', '.diff', '.patch'
];

const SUPPORTED_FILE_NAMES: string[] = [
  'dockerfile',
  '.gitignore',
  '.gitattributes',
  'cmakelists.txt',
  'makefile',
  '.editorconfig'
];

export function getSupportedDocumentSuffixFilters(): string[] {
  return [`Supported Text Files|${SUPPORTED_FILE_EXTENSIONS.join(',')}`];
}

export function isSupportedTextFile(name: string): boolean {
  const lower = String(name || '').toLowerCase();
  if (!lower) {
    return false;
  }
  if (SUPPORTED_FILE_NAMES.includes(lower)) {
    return true;
  }
  return SUPPORTED_FILE_EXTENSIONS.some((extension: string) => lower.endsWith(extension));
}
