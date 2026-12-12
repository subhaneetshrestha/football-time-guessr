/// Credit the image licence requires next to the photo.
class Attribution {
  const Attribution({
    required this.artist,
    required this.license,
    required this.sourceUrl,
  });

  final String artist;
  final String license;
  final String sourceUrl;
}
