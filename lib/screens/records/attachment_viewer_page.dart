import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'package:prewev/localization/app_strings.dart';
import 'package:prewev/models/prescription.dart';
import 'package:prewev/state/prescription_store.dart';
import 'package:prewev/theme/app_colors.dart';
import 'package:prewev/utilities/attachment_picker.dart';
import 'package:prewev/utilities/pdf_tools.dart';
import 'package:prewev/widgets/app_toast.dart';
import 'package:prewev/widgets/bin_icon.dart';
import 'package:prewev/widgets/confirm_dialog.dart';

/// Shows one prescription photo or PDF on the whole screen (ধাপ E-b).
/// Pinch to zoom; a PDF's pages are swiped left and right.
///
/// Open with: Navigator.pushNamed(context, AttachmentViewerPage.id, arguments: file)
/// A PendingAttachment (chosen, not saved yet) can be shown too; it has no
/// delete button.
class AttachmentViewerPage extends StatefulWidget {
  static const String id = 'attachment_viewer_page';

  const AttachmentViewerPage({super.key});

  @override
  State<AttachmentViewerPage> createState() => _AttachmentViewerPageState();
}

class _AttachmentViewerPageState extends State<AttachmentViewerPage> {
  /// The saved file, or null when showing a PendingAttachment.
  PrescriptionFile? _file;
  bool _isPdf = false;
  int _pageCount = 1;
  Future<Uint8List?>? _bytes;
  int _page = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bytes != null) return;
    final argument = ModalRoute.of(context)!.settings.arguments;
    if (argument is PendingAttachment) {
      _isPdf = argument.kind == PrescriptionFileKind.pdf;
      _pageCount = argument.pageCount;
      _bytes = Future.value(argument.bytes);
    } else {
      final file = argument as PrescriptionFile;
      _file = file;
      _isPdf = file.isPdf;
      _pageCount = file.pageCount;
      _bytes = PrescriptionScope.of(context).repository.fileBytes(file.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final colors = AppColors.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isPdf ? s.pageOf(_page, _pageCount) : s.photoWord),
        actions: [
          if (_file != null)
            IconButton(
              tooltip: s.delete,
              icon: BinIcon(size: 22, color: colors.danger),
              onPressed: _delete,
            ),
        ],
      ),
      body: FutureBuilder<Uint8List?>(
        future: _bytes,
        builder: (context, snapshot) {
          final bytes = snapshot.data;
          if (bytes == null) {
            return snapshot.connectionState == ConnectionState.done
                ? const SizedBox.shrink()
                : const Center(child: CircularProgressIndicator());
          }
          if (!_isPdf) return _zoomable(Image.memory(bytes, fit: BoxFit.contain));
          return PageView.builder(
            itemCount: _pageCount,
            onPageChanged: (index) => setState(() => _page = index + 1),
            itemBuilder: (context, index) => _PdfPageView(bytes: bytes, pageNumber: index + 1),
          );
        },
      ),
    );
  }

  Widget _zoomable(Widget child) {
    return InteractiveViewer(minScale: 1, maxScale: 5, child: Center(child: child));
  }

  Future<void> _delete() async {
    final s = AppStrings.of(context);
    final store = PrescriptionScope.of(context);
    final navigator = Navigator.of(context);
    final yes = await showConfirmDialog(context, title: s.deleteFileTitle, body: s.deleteFileBody, confirmLabel: s.deleteConfirm);
    if (!yes || !mounted) return;
    try {
      await store.deleteFile(_file!.id);
      if (!mounted) return;
      showAppToast(context, s.fileDeleted);
      navigator.pop();
    } catch (_) {
      if (mounted) showAppToast(context, s.errDelete, error: true);
    }
  }
}

/// One PDF page, drawn sharp enough to zoom into.
class _PdfPageView extends StatefulWidget {
  final Uint8List bytes;
  final int pageNumber;

  const _PdfPageView({required this.bytes, required this.pageNumber});

  @override
  State<_PdfPageView> createState() => _PdfPageViewState();
}

class _PdfPageViewState extends State<_PdfPageView> {
  late final Future<Uint8List?> _image = PdfTools.renderPage(widget.bytes, widget.pageNumber, width: 1600);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return FutureBuilder<Uint8List?>(
      future: _image,
      builder: (context, snapshot) {
        final image = snapshot.data;
        if (image == null) {
          return snapshot.connectionState == ConnectionState.done
              ? Center(child: Icon(Icons.picture_as_pdf_outlined, size: 48, color: colors.danger))
              : const Center(child: CircularProgressIndicator());
        }
        return InteractiveViewer(minScale: 1, maxScale: 5, child: Center(child: Image.memory(image, fit: BoxFit.contain)));
      },
    );
  }
}
