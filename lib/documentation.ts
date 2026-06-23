type DocumentationSource = {
  notes?: string | null;
  url?: string | null;
  accounts?: string | null;
  brief?: string | null;
  asset_bundle?: string | null;
};

function normalizeBlock(value?: string | null) {
  const text = String(value || '').trim();
  return text.length > 0 ? text : '';
}

export function composeAssetBundle(source: DocumentationSource): string {
  const sections = [
    { label: 'Notes', value: normalizeBlock(source.notes) },
    { label: 'URLs', value: normalizeBlock(source.url) },
    { label: 'Accounts', value: normalizeBlock(source.accounts) },
    { label: 'Brief', value: normalizeBlock(source.brief) },
  ].filter((section) => section.value);

  if (sections.length === 0) {
    return normalizeBlock(source.asset_bundle);
  }

  return sections
    .map((section) => `${section.label}\n${section.value}`)
    .join('\n\n');
}
