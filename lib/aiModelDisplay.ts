export function getAIModelModeLabel(model?: string | null) {
  const normalized = String(model || '').trim().toLowerCase();

  if (!normalized || normalized === 'openai/gpt-oss-20b' || normalized.includes('gpt-oss-20b')) {
    return 'Standar';
  }

  if (normalized.includes('thinking') || normalized.includes('reasoning')) {
    return 'Thinking';
  }

  if (normalized.includes('pro')) {
    return 'Pro';
  }

  return 'Standar';
}
