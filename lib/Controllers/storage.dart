// import 'dart:io';
// import 'package:mime/mime.dart';
// import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:uuid/uuid.dart';

// class StorageService {
//   final SupabaseClient supabase = Supabase.instance.client;
//   final uuid = Uuid();

//   String uniqueImageName(String prefix) {
//     return '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${uuid.v4()}';
//   }

//   Future<String> uploadIdsImage({
//     required File file,
//     required String uid,
//     required String type,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath = '$uid/${uniqueImageName(type)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';

//       await supabase.storage
//           .from('users')
//           .upload(
//             filePath,
//             file,
//             fileOptions: FileOptions(contentType: mimeType, upsert: true),
//           );

//       final publicUrl = supabase.storage.from('users').getPublicUrl(filePath);

//       return publicUrl;
//     } catch (e) {
//       debugPrint('Upload failed: $e');
//       throw Exception('Upload failed: $e');
//     }
//   }

//   Future<String> uploadMarketImage({
//     required File file,
//     required String marketId,
//     required String type,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath = '$marketId/${uniqueImageName(type)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';

//       await supabase.storage
//           .from('markets')
//           .upload(
//             filePath,
//             file,
//             fileOptions: FileOptions(contentType: mimeType, upsert: true),
//           );

//       final publicUrl = supabase.storage.from('markets').getPublicUrl(filePath);

//       return publicUrl;
//     } catch (e) {
//       throw Exception('Upload failed: $e');
//     }
//   }

//   Future<String> uploadAnnounceImage({
//     required File file,
//     required String marketId,
//     required String announceId,
//     required String name,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath =
//           '$marketId/announces/$announceId/${uniqueImageName(name)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';

//       await supabase.storage
//           .from('markets')
//           .upload(
//             filePath,
//             file,
//             fileOptions: FileOptions(contentType: mimeType, upsert: true),
//           );

//       final publicUrl = supabase.storage.from('markets').getPublicUrl(filePath);

//       return publicUrl;
//     } catch (e) {
//       throw Exception('Upload failed: $e');
//     }
//   }

//   Future<void> deleteImageFromUsers(String publicUrl) async {
//     try {
//       final bucketUrl = supabase.storage
//           .from('users')
//           .getPublicUrl('')
//           .replaceAll(RegExp(r'/$'), '');

//       if (!publicUrl.startsWith(bucketUrl)) {
//         throw Exception('URL invalide ou ne correspond pas au bucket.');
//       }

//       final relativePath = publicUrl.replaceFirst('$bucketUrl/', '');
//       final response = await supabase.storage.from('users').remove([
//         relativePath,
//       ]);

//       if (response.isEmpty) {
//         throw Exception('Aucun fichier supprimé.');
//       }
//     } catch (e) {
//       throw Exception('Échec de la suppression : $e');
//     }
//   }

//   Future<void> deleteImageFromMarkets(String publicUrl) async {
//     try {
//       final bucketUrl = supabase.storage
//           .from('markets')
//           .getPublicUrl('')
//           .replaceAll(RegExp(r'/$'), '');

//       if (!publicUrl.startsWith(bucketUrl)) {
//         throw Exception('URL invalide ou ne correspond pas au bucket.');
//       }

//       final relativePath = publicUrl.replaceFirst('$bucketUrl/', '');
//       final response = await supabase.storage.from('markets').remove([
//         relativePath,
//       ]);

//       if (response.isEmpty) {
//         throw Exception('Aucun fichier supprimé.');
//       }
//     } catch (e) {
//       throw Exception('Échec de la suppression : $e');
//     }
//   }

//   Future<String> uploadBannerImage({
//     required File file,
//     required String name,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath = '${uniqueImageName(name)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';

//       await supabase.storage
//           .from('banners')
//           .upload(
//             filePath,
//             file,
//             fileOptions: FileOptions(contentType: mimeType, upsert: true),
//           );

//       final publicUrl = supabase.storage.from('banners').getPublicUrl(filePath);

//       return publicUrl;
//     } catch (e) {
//       throw Exception('Upload failed: $e');
//     }
//   }

//   Future<void> deleteImageFromBanners(String publicUrl) async {
//     try {
//       final bucketUrl = supabase.storage
//           .from('banners')
//           .getPublicUrl('')
//           .replaceAll(RegExp(r'/$'), '');

//       if (!publicUrl.startsWith(bucketUrl)) {
//         throw Exception('URL invalide ou ne correspond pas au bucket.');
//       }

//       final relativePath = publicUrl.replaceFirst('$bucketUrl/', '');
//       final response = await supabase.storage.from('banners').remove([
//         relativePath,
//       ]);

//       if (response.isEmpty) {
//         throw Exception('Aucun fichier supprimé.');
//       }
//     } catch (e) {
//       throw Exception('Échec de la suppression : $e');
//     }
//   }
// }

// import 'dart:io';
// import 'package:firebase_storage/firebase_storage.dart';
// import 'package:flutter/foundation.dart';
// import 'package:mime/mime.dart';
// import 'package:uuid/uuid.dart';

// class StorageService {
//   final FirebaseStorage storage = FirebaseStorage.instance;
//   final uuid = Uuid();

//   String uniqueImageName(String prefix) {
//     return '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${uuid.v4()}';
//   }

//   /// Upload image for user
//   Future<String> uploadIdsImage({
//     required File file,
//     required String uid,
//     required String type,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath = '$uid/${uniqueImageName(type)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
//       final ref = storage.ref().child('users/$filePath');

//       await ref.putFile(file, SettableMetadata(contentType: mimeType));
//       final publicUrl = await ref.getDownloadURL();

//       return publicUrl;
//     } catch (e) {
//       debugPrint('Upload failed: $e');
//       throw Exception('Upload failed: $e');
//     }
//   }

//   /// Upload image for market
//   Future<String> uploadMarketImage({
//     required File file,
//     required String marketId,
//     required String type,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath = '$marketId/${uniqueImageName(type)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
//       final ref = storage.ref().child('markets/$filePath');

//       await ref.putFile(file, SettableMetadata(contentType: mimeType));
//       final publicUrl = await ref.getDownloadURL();

//       return publicUrl;
//     } catch (e) {
//       throw Exception('Upload failed: $e');
//     }
//   }

//   /// Upload image for announce
//   Future<String> uploadAnnounceImage({
//     required File file,
//     required String marketId,
//     required String announceId,
//     required String name,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath =
//           '$marketId/announces/$announceId/${uniqueImageName(name)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
//       final ref = storage.ref().child('markets/$filePath');

//       await ref.putFile(file, SettableMetadata(contentType: mimeType));
//       final publicUrl = await ref.getDownloadURL();

//       return publicUrl;
//     } catch (e) {
//       throw Exception('Upload failed: $e');
//     }
//   }

//   /// Delete image from users bucket
//   Future<void> deleteImageFromUsers(String publicUrl) async {
//     try {
//       final ref = storage.refFromURL(publicUrl);
//       await ref.delete();
//     } catch (e) {
//       throw Exception('Échec de la suppression : $e');
//     }
//   }

//   /// Delete image from markets bucket
//   Future<void> deleteImageFromMarkets(String publicUrl) async {
//     try {
//       final ref = storage.refFromURL(publicUrl);
//       await ref.delete();
//     } catch (e) {
//       throw Exception('Échec de la suppression : $e');
//     }
//   }

//   /// Upload banner image
//   Future<String> uploadBannerImage({
//     required File file,
//     required String name,
//   }) async {
//     try {
//       final extension = file.path.split('.').last;
//       final filePath = '${uniqueImageName(name)}.$extension';

//       final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
//       final ref = storage.ref().child('banners/$filePath');

//       await ref.putFile(file, SettableMetadata(contentType: mimeType));
//       final publicUrl = await ref.getDownloadURL();

//       return publicUrl;
//     } catch (e) {
//       throw Exception('Upload failed: $e');
//     }
//   }

//   /// Delete image from banners bucket
//   Future<void> deleteImageFromBanners(String publicUrl) async {
//     try {
//       final ref = storage.refFromURL(publicUrl);
//       await ref.delete();
//     } catch (e) {
//       throw Exception('Échec de la suppression : $e');
//     }
//   }
// }

import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:mime/mime.dart';
import 'package:uuid/uuid.dart';

class StorageService {
  final FirebaseStorage storage = FirebaseStorage.instance;
  final uuid = Uuid();

  String uniqueImageName(String prefix) {
    return '${prefix}_${DateTime.now().millisecondsSinceEpoch}_${uuid.v4()}';
  }

  String _getExtension(String path) {
    if (path.contains('.')) {
      return path.split('.').last;
    }
    return 'jpg';
  }

  String _getMimeType(String path) {
    return lookupMimeType(path) ?? 'application/octet-stream';
  }

  Future<String> _uploadFile({
    required Reference ref,
    required dynamic file,
    required String filePath,
  }) async {
    try {
      final mimeType = _getMimeType(filePath);

      if (kIsWeb) {
        Uint8List bytes;
        if (file is Uint8List) {
          bytes = file;
        } else if (file is File) {
          bytes = await file.readAsBytes();
        } else {
          throw Exception('Unsupported file type for web');
        }

        await ref.putData(bytes, SettableMetadata(contentType: mimeType));
      } else {
        if (file is! File) {
          throw Exception('Expected File for mobile platform');
        }
        await ref.putFile(file, SettableMetadata(contentType: mimeType));
      }

      final publicUrl = await ref.getDownloadURL();
      return publicUrl;
    } catch (e) {
      debugPrint('Upload failed: $e');
      throw Exception('Upload failed: $e');
    }
  }

  Future<String> uploadIdsImage({
    required dynamic file,
    required String uid,
    required String type,
  }) async {
    try {
      String filePath;
      if (file is File) {
        filePath = file.path;
      } else {
        filePath = 'upload.$type.jpg';
      }

      final extension = _getExtension(filePath);
      final storagePath = '$uid/${uniqueImageName(type)}.$extension';
      final ref = storage.ref().child('users/$storagePath');

      return await _uploadFile(ref: ref, file: file, filePath: filePath);
    } catch (e) {
      debugPrint('Upload IDs image failed: $e');
      throw Exception('Upload failed: $e');
    }
  }

  Future<String> uploadMarketImage({
    required dynamic file,
    required String marketId,
    required String type,
  }) async {
    try {
      String filePath;
      if (file is File) {
        filePath = file.path;
      } else {
        filePath = 'upload.$type.jpg';
      }

      final extension = _getExtension(filePath);
      final storagePath = '$marketId/${uniqueImageName(type)}.$extension';
      final ref = storage.ref().child('markets/$storagePath');

      return await _uploadFile(ref: ref, file: file, filePath: filePath);
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  Future<String> uploadAnnounceImage({
    required dynamic file,
    required String marketId,
    required String announceId,
    required String name,
  }) async {
    try {
      String filePath;
      if (file is File) {
        filePath = file.path;
      } else {
        filePath = 'upload.$name.jpg';
      }

      final extension = _getExtension(filePath);
      final storagePath =
          '$marketId/announces/$announceId/${uniqueImageName(name)}.$extension';
      final ref = storage.ref().child('markets/$storagePath');

      return await _uploadFile(ref: ref, file: file, filePath: filePath);
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  Future<void> deleteImageFromUsers(String publicUrl) async {
    try {
      final ref = storage.refFromURL(publicUrl);
      await ref.delete();
    } catch (e) {
      throw Exception('Échec de la suppression : $e');
    }
  }

  Future<void> deleteImageFromMarkets(String publicUrl) async {
    try {
      final ref = storage.refFromURL(publicUrl);
      await ref.delete();
    } catch (e) {
      throw Exception('Échec de la suppression : $e');
    }
  }

  Future<String> uploadBannerImage({
    required dynamic file,
    required String name,
  }) async {
    try {
      String filePath;
      if (file is File) {
        filePath = file.path;
      } else {
        filePath = 'upload.$name.jpg';
      }

      final extension = _getExtension(filePath);
      final storagePath = '${uniqueImageName(name)}.$extension';
      final ref = storage.ref().child('banners/$storagePath');

      return await _uploadFile(ref: ref, file: file, filePath: filePath);
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
  }

  Future<void> deleteImageFromBanners(String publicUrl) async {
    try {
      final ref = storage.refFromURL(publicUrl);
      await ref.delete();
    } catch (e) {
      throw Exception('Échec de la suppression : $e');
    }
  }
}
