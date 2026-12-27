import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_state.dart';

Future<void> pickAndUploadProfilePhoto(
  BuildContext context,
  AppState state,
) async {
  try {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
    );
    if (file == null) return;
    final fileSize = await file.length();
    if (fileSize != null && fileSize > 2 * 1024 * 1024) {
      throw ApiException(message: 'Profile photos must be 2 MB or smaller.');
    }

    await state.uploadAvatar(
      filename: file.name,
      filePath: file.path,
      bytes: file.path == null ? await file.readAsBytes() : null,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr('Profile photo updated.'))));
  } on ApiException catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.friendlyMessage)));
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('Could not update profile photo: $error'))),
    );
  }
}
