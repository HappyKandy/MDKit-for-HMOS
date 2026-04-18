export function getFileBadge(name: string): string {
  if (name.endsWith('.md') || name.endsWith('.markdown')) return 'M';
  if (name.endsWith('.txt')) return 'T';
  return '#';
}

export function getFileBadgeColor(name: string): string {
  if (name.endsWith('.md') || name.endsWith('.markdown')) return '#519ABA';
  if (name.endsWith('.txt')) return '#7A8389';
  return '#888888';
}
