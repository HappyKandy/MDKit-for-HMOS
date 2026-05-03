import { NewFileTemplateOption } from '../models/new-file-models';

function createTemplate(id: string, label: string, fileName: string, description: string): NewFileTemplateOption {
  const option = new NewFileTemplateOption();
  option.id = id;
  option.label = label;
  option.fileName = fileName;
  option.description = description;
  return option;
}

const TEMPLATES: NewFileTemplateOption[] = [
  createTemplate('markdown', 'Markdown', 'untitled.md', '.md'),
  createTemplate('text', 'Text', 'untitled.txt', '.txt'),
  createTemplate('html', 'HTML', 'index.html', '.html'),
  createTemplate('css', 'CSS', 'styles.css', '.css'),
  createTemplate('javascript', 'JavaScript', 'script.js', '.js'),
  createTemplate('typescript', 'TypeScript', 'main.ts', '.ts'),
  createTemplate('jsx', 'JSX', 'component.jsx', '.jsx'),
  createTemplate('tsx', 'TSX', 'component.tsx', '.tsx'),
  createTemplate('json', 'JSON', 'data.json', '.json'),
  createTemplate('yaml', 'YAML', 'config.yaml', '.yaml'),
  createTemplate('xml', 'XML', 'document.xml', '.xml'),
  createTemplate('cpp', 'C++', 'main.cpp', '.cpp'),
  createTemplate('header', 'Header', 'header.h', '.h'),
  createTemplate('python', 'Python', 'script.py', '.py'),
  createTemplate('java', 'Java', 'Main.java', '.java'),
  createTemplate('go', 'Go', 'main.go', '.go'),
  createTemplate('rust', 'Rust', 'main.rs', '.rs'),
  createTemplate('shell', 'Shell', 'script.sh', '.sh'),
  createTemplate('powershell', 'PowerShell', 'script.ps1', '.ps1'),
  createTemplate('sql', 'SQL', 'query.sql', '.sql'),
  createTemplate('toml', 'TOML', 'config.toml', '.toml'),
  createTemplate('ini', 'INI', 'config.ini', '.ini'),
  createTemplate('dockerfile', 'Dockerfile', 'Dockerfile', 'no extension'),
  createTemplate('gitignore', 'Git Ignore', '.gitignore', 'no extension')
];

function localizeDescription(appLanguage: string, description: string): string {
  if (appLanguage !== 'zh') {
    return description;
  }
  if (description === 'no extension') {
    return '无扩展名';
  }
  return description;
}

export function getNewFileTemplateOptions(appLanguage: string): NewFileTemplateOption[] {
  return TEMPLATES.map((option: NewFileTemplateOption) =>
    createTemplate(option.id, option.label, option.fileName, localizeDescription(appLanguage, option.description))
  );
}
