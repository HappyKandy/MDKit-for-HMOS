export function getFileName(uri: string): string {
  const i = uri.lastIndexOf('/');
  return i >= 0 ? uri.substring(i + 1) : uri;
}

export function dirFromUri(uri: string): string {
  const i = uri.lastIndexOf('/');
  return i > 0 ? uri.substring(0, i) : uri;
}
