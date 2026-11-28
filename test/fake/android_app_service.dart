import 'package:aves/model/app_inventory.dart';
import 'package:aves/services/app_service.dart';
import 'package:flutter/foundation.dart';
import 'package:test/fake.dart';

class FakeAppService extends Fake implements AppService {
  String? lastCopiedText;
  bool copyResult = true;

  void reset() {
    lastCopiedText = null;
    copyResult = true;
  }

  @override
  Future<Set<Package>> getPackages() => SynchronousFuture({});

  @override
  Future<bool> copyToClipboard({String? label, String? text, List<String>? uris}) async {
    lastCopiedText = text;
    return copyResult;
  }
}
