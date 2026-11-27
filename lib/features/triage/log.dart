import 'package:aves/features/logging/log.dart';

/// Log channel owned by the sorting mode (never a shared catch-all).
const String triageLogKey = 'log.triage';

/// Channels this feature owns, opened in debug builds by `Log.init`.
const List<String> triageDebugLogKeys = [triageLogKey];

const AreaKeyLog triageLog = AreaKeyLog(triageLogKey);
