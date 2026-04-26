import { SearchCommandState, SearchStatusState } from '../models/editor-models';

export function createSearchCommand(type: string, query?: string, replaceText?: string): SearchCommandState {
  const command = new SearchCommandState();
  command.type = type;
  if (query !== undefined) {
    command.query = query;
  }
  if (replaceText !== undefined) {
    command.replaceText = replaceText;
  }
  return command;
}

export function createClearedSearchStatus(): SearchStatusState {
  return new SearchStatusState();
}

export function parseSearchStatusPayload(payload: string): SearchStatusState {
  const parsed = JSON.parse(decodeURIComponent(payload)) as SearchStatusState;
  const status = new SearchStatusState();
  status.count = parsed.count || 0;
  status.index = parsed.index === undefined ? -1 : parsed.index;
  status.query = parsed.query || '';
  return status;
}
