export function decodeDisplayName(value: string): string {
  try {
    return decodeURIComponent(value);
  } catch (_) {
    return value;
  }
}

export function getFileName(uri: string): string {
  const i = uri.lastIndexOf('/');
  const fileName = i >= 0 ? uri.substring(i + 1) : uri;
  return decodeDisplayName(fileName);
}

export function dirFromUri(uri: string): string {
  const i = uri.lastIndexOf('/');
  return i > 0 ? uri.substring(0, i) : uri;
}
