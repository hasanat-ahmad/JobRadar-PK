/// Sites the app may open. These work offline and before the first sync; the
/// project adds the hosts of any source that has since been approved.
final _approvedHosts = {'himalayas.app', 'remoteok.com', 'www.arbeitnow.com'};

final _hostName = RegExp(r'^(?:[a-z0-9][a-z0-9-]{0,62}\.)+[a-z]{2,63}$');

void approveHosts(Iterable<String> hosts) =>
    _approvedHosts.addAll(hosts.where(_hostName.hasMatch));

Uri? safeLink(String url) {
  final u = Uri.tryParse(url);
  if (u == null ||
      u.scheme != 'https' ||
      u.userInfo.isNotEmpty ||
      u.hasPort ||
      !_approvedHosts.contains(u.host) ||
      !url.startsWith('https://${u.host}/') ||
      url.contains('\\') ||
      u.hasFragment) {
    return null;
  }
  return u;
}

String? jobPath(Object? id) =>
    id is String &&
        RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$').hasMatch(id)
    ? '/job/$id'
    : null;
