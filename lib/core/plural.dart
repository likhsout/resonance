/// "1 track", "2 tracks". English-only, like the rest of the UI.
String countLabel(int count, String singular, [String? plural]) =>
    '$count ${count == 1 ? singular : (plural ?? '${singular}s')}';
