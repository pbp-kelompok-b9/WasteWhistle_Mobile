import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/comment.dart';
import '../services/auth_state.dart';
import '../services/comment_api_client.dart';
import 'auth_guard.dart';

class CommentSection extends StatefulWidget {
  final String username;
  final bool isStaff;
  final CommentApiClient? apiClient;

  const CommentSection({
    super.key,
    required this.username,
    this.isStaff = false,
    this.apiClient,
  });

  @override
  State<CommentSection> createState() => CommentSectionState();
}

class CommentSectionState extends State<CommentSection> {
  late final CommentApiClient _client;
  Future<List<Comment>>? _commentsFuture;
  String? _lastToken;

  final TextEditingController _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _client = widget.apiClient ?? CommentApiClient();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthState>().token;
    if (_commentsFuture == null || _lastToken != token) {
      _lastToken = token;
      _commentsFuture = _client.getComments(token: token);
    }
  }

  Future<void> refreshComments() async {
    final token = context.read<AuthState>().token;
    final future = _client.getComments(token: token);
    if (mounted) {
      setState(() {
        _lastToken = token;
        _commentsFuture = future;
      });
    }
    await future;
  }

  Future<void> _addComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    final ok = await ensureLoggedIn(context);
    if (!ok || !mounted) return;
    final token = context.read<AuthState>().token!;

    setState(() => _isSubmitting = true);
    FocusScope.of(context).unfocus();

    try {
      await _client.createComment(text, token: token);
      if (!mounted) return;
      _commentController.clear();
      await refreshComments();
    } on ApiException catch (e) {
      _showSnack('Gagal mengirim komentar (${e.statusCode}).');
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _editComment(Comment comment) async {
    final ok = await ensureLoggedIn(context);
    if (!ok || !mounted) return;
    final token = context.read<AuthState>().token!;

    final editController = TextEditingController(text: comment.content);
    final updatedText = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Edit Komentar',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: editController,
          maxLines: 3,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Tulis perubahan komentar…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, editController.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF006C49),
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    editController.dispose();

    if (updatedText == null ||
        updatedText.isEmpty ||
        updatedText == comment.content) {
      return;
    }

    try {
      await _client.updateComment(
        comment.id,
        updatedText,
        token: token,
      );
      if (!mounted) return;
      _showSnack('Komentar diperbarui.');
      await refreshComments();
    } on ApiException catch (e) {
      _showSnack('Gagal mengedit komentar (${e.statusCode}).');
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    }
  }

  Future<void> _deleteComment(Comment comment) async {
    final ok = await ensureLoggedIn(context);
    if (!ok || !mounted) return;
    final token = context.read<AuthState>().token!;

    try {
      await _client.deleteComment(comment.id, token: token);
      if (!mounted) return;
      _showSnack('Komentar dihapus.');
      await refreshComments();
    } on ApiException catch (e) {
      _showSnack('Gagal menghapus komentar (${e.statusCode}).');
    } catch (_) {
      _showSnack('Gagal terhubung ke server.');
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.plusJakartaSans(fontSize: 12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatRelativeTime(DateTime dt) {
    final local = dt.toLocal();
    final diff = DateTime.now().difference(local);
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 30) return '${diff.inDays} hari lalu';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();
    final activeUsername = authState.username ?? widget.username;
    final isStaff = authState.isStaff || widget.isStaff;

    return FutureBuilder<List<Comment>>(
      future: _commentsFuture,
      builder: (context, snapshot) {
        final comments = snapshot.data ?? const <Comment>[];

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0x0A002115),
              width: 0.8,
            ),
            color: Colors.white,
            boxShadow: const [
              BoxShadow(
                color: Color(0x12002115),
                blurRadius: 12,
                spreadRadius: 1,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCF3E4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 18,
                      color: Color(0xFF0C4A35),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Diskusi Komunitas',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            letterSpacing: -0.3,
                            color: const Color(0xFF101F19),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Suarakan pendapat, saran, atau informasi seputar kebersihan lingkungan.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            height: 1.4,
                            color: const Color(0xFF64766D),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCF3E4),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${comments.length} Komentar',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: const Color(0xFF0C4A35),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Comment Input Box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FBF9),
                  border: Border.all(color: const Color(0xFFE2EDE6)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tulis Komentar Baru',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: const Color(0xFF101F19),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2EDE6)),
                      ),
                      child: TextField(
                        controller: _commentController,
                        minLines: 2,
                        maxLines: 3,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          color: const Color(0xFF101F19),
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText:
                              'Tulis tanggapan atau catatan lokasi kamu di sini…',
                          hintStyle: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            color: const Color(0xFF8CA096),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Material(
                        color: const Color(0xFF006C49),
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          onTap: _isSubmitting ? null : _addComment,
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.send_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _isSubmitting
                                      ? 'Mengirim…'
                                      : 'Kirim Komentar',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Comments List States
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: CircularProgressIndicator(color: Color(0xFF006C49)),
                  ),
                )
              else if (snapshot.hasError)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDE8E8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Gagal memuat komentar.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: refreshComments,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              else if (comments.isEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FBF9),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFC4E8D3),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Belum ada komentar. Jadi yang pertama berdiskusi!',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: const Color(0xFF8CA096),
                      ),
                    ),
                  ),
                )
              else
                ...comments.map((comment) {
                  final initial = comment.username.isNotEmpty
                      ? comment.username[0].toUpperCase()
                      : 'U';
                  final isOwner = comment.username.toLowerCase() ==
                      activeUsername.toLowerCase();
                  final canManage = isOwner || isStaff;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FBF9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2EDE6)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF34C486), Color(0xFF0E7A52)],
                              ),
                            ),
                            child: Text(
                              initial,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 2,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      comment.username,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                        color: const Color(0xFF101F19),
                                      ),
                                    ),
                                    if (comment.isStaff)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE7F0FE),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          'STAFF',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.5,
                                            color: const Color(0xFF1D4ED8),
                                          ),
                                        ),
                                      ),
                                    Text(
                                      '· ${_formatRelativeTime(comment.createdAt)}',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF8CA096),
                                      ),
                                    ),
                                    if (comment.isEdited)
                                      Text(
                                        '(diedit)',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          fontStyle: FontStyle.italic,
                                          color: const Color(0xFF8CA096),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  comment.content,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    color: const Color(0xFF2A3B33),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (canManage)
                            PopupMenuButton<String>(
                              icon: const Icon(
                                Icons.more_vert_rounded,
                                size: 18,
                                color: Color(0xFF8CA096),
                              ),
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _editComment(comment);
                                } else if (value == 'delete') {
                                  _deleteComment(comment);
                                }
                              },
                              itemBuilder: (_) => [
                                if (isOwner)
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit Komentar'),
                                  ),
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Text(
                                    'Hapus Komentar',
                                    style: TextStyle(color: Color(0xFFE5484D)),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
