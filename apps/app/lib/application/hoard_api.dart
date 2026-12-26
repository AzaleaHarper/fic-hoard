import 'package:fic_hoard/domain/account/account_repository.dart';
import 'package:fic_hoard/domain/account/people_repository.dart';
import 'package:fic_hoard/domain/discover/catalogue_repository.dart';
import 'package:fic_hoard/domain/discover/saved_search_repository.dart';
import 'package:fic_hoard/domain/discover/steering_repository.dart';
import 'package:fic_hoard/domain/hoard/hoard_repository.dart';
import 'package:fic_hoard/domain/hoard/reading_log.dart';
import 'package:fic_hoard/domain/reader/site_names_repository.dart';

/// One Fic Hoard server, as someone signed in to it (or about to be):
/// everything the app can ask of it (`docs/API.md`), by what it is about.
abstract interface class HoardApi
    implements
        AccountRepository,
        PeopleRepository,
        HoardRepository,
        ReadingLogRepository,
        SteeringRepository,
        SavedSearchRepository,
        SiteNamesRepository,
        CatalogueRepository {
  /// The address of the server, as the reader gave it.
  Uri get server;

  /// The sign-in (or device) token sent with every request that needs one.
  String? get token;
  set token(String? value);

  /// Lets go of what is held underneath. The client is not used after.
  void close();
}
