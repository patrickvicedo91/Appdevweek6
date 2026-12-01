import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

FirebaseOptions get campusFirebaseOptions => kIsWeb
    ? const FirebaseOptions(
        apiKey: 'AIzaSyA8wnmma_hR_AyxrvSW2O-61XtA5qqzYqg',
        appId: '1:761049313613:web:9e9d56a4a88253e7b80704',
        messagingSenderId: '761049313613',
        projectId: 'lpu-campus-vicedo-20261201',
        authDomain: 'lpu-campus-vicedo-20261201.firebaseapp.com',
      )
    : const FirebaseOptions(
        apiKey: 'AIzaSyAbcboJ30T3OWMBv8wcb0_9RS73veGTQBI',
        appId: '1:761049313613:android:4b488ff3351f9c33b80704',
        messagingSenderId: '761049313613',
        projectId: 'lpu-campus-vicedo-20261201',
      );
