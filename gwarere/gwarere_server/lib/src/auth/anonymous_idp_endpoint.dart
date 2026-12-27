import 'package:serverpod_auth_idp_server/providers/anonymous.dart';

/// Exposes anonymous sign-in. The app creates an anonymous account on first
/// launch and keeps the session token on the phone.
class AnonymousIdpEndpoint extends AnonymousIdpBaseEndpoint {}
