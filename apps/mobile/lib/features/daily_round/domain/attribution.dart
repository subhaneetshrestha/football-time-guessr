/// Credit the image licence requires next to the photo.
class Attribution {
  const Attribution({
    required this.artist,
    required this.license,
    required this.sourceUrl,
  });

  final String artist;
  final String license;

  /// The photo's source page, or null when the server sent anything but an
  /// http(s) URL.
  final Uri? sourceUrl;
}
