import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/spot_report_repository.dart';

final spotReportRepositoryProvider = Provider<SpotReportRepository>(
  (ref) => SpotReportRepository(
    FirebaseFirestore.instance,
    FirebaseAuth.instance,
  ),
);
