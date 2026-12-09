import 'package:flip_card/flip_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/link.dart';

import '../../models/education/daily_quiz.dart';
import '../../models/education/decomposition_info.dart';
import '../../models/education/myth_or_fact.dart';
import '../../models/education/waste_guide.dart';
import '../../services/api_client.dart';
import '../../services/auth_state.dart';
import '../../widgets/auth_guard.dart';
import '../../widgets/page_hero.dart';
import 'decomposition_form.dart';
import 'myth_or_fact_form.dart';
import 'waste_guide_form.dart';

const _green = Color(0xff05664e);
const _ink = Color(0xff18232c);
const _muted = Color(0xff6d8076);
const _border = Color(0xffe2ede6);

class EducationPage extends StatefulWidget {
  const EducationPage({super.key});
  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  late Future<void> _loading;
  List<WasteGuide> _guides = [];
  List<DecompositionInfo> _decomposition = [];
  List<MythOrFact> _myths = [];
  String _search = '';
  DailyQuiz? _quiz;
  int _quizIndex = 0;
  bool _answering = false;
  bool _submittingQuiz = false;
  String? _quizFeedback;
  String? _lastAuthToken;

  @override
  void initState() {
    super.initState();
    _loading = _loadContent();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthState>().token;
    if (token != _lastAuthToken) {
      _lastAuthToken = token;
      _quiz = null;
      _quizIndex = 0;
      _quizFeedback = null;
    }
  }

  Future<void> _loadContent() async {
    final api = context.read<ApiClient>();
    final values = await Future.wait([
      api.getWasteGuides(),
      api.getDecompositionInfos(),
      api.getMythsFacts(),
    ]);
    if (!mounted) return;
    setState(() {
      _guides = values[0] as List<WasteGuide>;
      _decomposition = values[1] as List<DecompositionInfo>;
      _myths = values[2] as List<MythOrFact>;
    });
  }

  Future<void> _refresh() {
    setState(() {
      _loading = _loadContent();
    });
    return _loading;
  }

  Future<void> _openForm(Widget page) async {
    if (!await ensureStaff(context) || !mounted) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
    if (result == true && mounted) await _refresh();
  }

  Future<void> _delete(String endpoint, String? id, String label) async {
    if (id == null) return;
    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();
    if (!await ensureStaff(context) || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus konten?'),
        content: Text('Konten "$label" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final token = auth.token;
    if (token == null) return;
    try {
      await api.deleteEducationItem(endpoint, id, token: token);
      await _refresh();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.statusCode == 403
                  ? 'Akses khusus admin diperlukan.'
                  : 'Gagal menghapus konten (${error.statusCode}).',
            ),
          ),
        );
        if (error.statusCode == 401) await auth.logout();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat terhubung ke server.')),
        );
      }
    }
  }

  Future<void> _startQuiz() async {
    final api = context.read<ApiClient>();
    final auth = context.read<AuthState>();
    if (!await ensureLoggedIn(context) || !mounted) return;
    final token = auth.token;
    if (token == null) return;
    setState(() {
      _quiz = null;
      _quizFeedback = null;
      _quizIndex = 0;
    });
    try {
      var quiz = await api.getTodayQuiz(token: token);
      if (quiz.status == 'not_started') {
        quiz = await api.startTodayQuiz(token: token);
      }
      int nextIndex = 0;
      String? initialFeedback;
      if (quiz.questions.isNotEmpty) {
        final idx = quiz.questions.indexWhere(
          (q) => !quiz.answeredIds.contains(q.id),
        );
        if (idx == -1) {
          nextIndex = quiz.questions.length - 1;
          final lastAnswer = quiz.answers[quiz.questions[nextIndex].id];
          if (lastAnswer != null) {
            initialFeedback = _formatQuizFeedback(
              lastAnswer.correct,
              lastAnswer.correctBin,
            );
          }
        } else {
          nextIndex = idx;
        }
      }
      if (mounted) {
        setState(() {
          _quiz = quiz;
          _quizIndex = nextIndex;
          _quizFeedback = initialFeedback;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.statusCode == 503
                  ? 'Kuis hari ini belum tersedia.'
                  : 'Kuis gagal dimuat (${error.statusCode}).',
            ),
          ),
        );
        if (error.statusCode == 401) await auth.logout();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat terhubung ke server.')),
        );
      }
    }
  }

  String _formatQuizFeedback(bool correct, String correctBin) {
    final correctLabel = WasteGuide.categories[correctBin] ?? correctBin;
    return correct ? 'Benar!' : 'Belum tepat. Jawaban: $correctLabel.';
  }

  Future<void> _answer(String category) async {
    final quiz = _quiz;
    final api = context.read<ApiClient>();
    final auth = context.read<AuthState>();
    if (!await ensureLoggedIn(context) || !mounted) return;
    final token = auth.token;
    if (quiz == null || token == null || _answering) return;
    setState(() => _answering = true);
    try {
      final question = quiz.questions[_quizIndex];
      final result = await api.answerQuizQuestion(
        question.id,
        category,
        token: token,
      );
      final correct = result['correct'] == true;
      final correctBin = result['correct_bin']?.toString() ?? '';
      if (!mounted) return;
      setState(() => _quizFeedback = _formatQuizFeedback(correct, correctBin));
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Jawaban gagal dikirim (${error.statusCode}).'),
          ),
        );
        if (error.statusCode == 401) await auth.logout();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat terhubung ke server.')),
        );
      }
    } finally {
      if (mounted) setState(() => _answering = false);
    }
  }

  Future<void> _nextQuizQuestion() async {
    final quiz = _quiz;
    final api = context.read<ApiClient>();
    final auth = context.read<AuthState>();
    if (!await ensureLoggedIn(context) || !mounted) return;
    final token = auth.token;
    if (quiz == null || token == null || _submittingQuiz) return;
    if (_quizIndex + 1 < quiz.questions.length) {
      setState(() {
        _quizIndex++;
        _quizFeedback = null;
      });
      return;
    }
    setState(() => _submittingQuiz = true);
    try {
      await api.submitTodayQuiz(token: token);
      final completed = await api.getTodayQuiz(token: token);
      if (mounted) setState(() => _quiz = completed);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hasil kuis gagal disimpan (${error.statusCode}).'),
          ),
        );
        if (error.statusCode == 401) await auth.logout();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat terhubung ke server.')),
        );
      }
    } finally {
      if (mounted) setState(() => _submittingQuiz = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<AuthState>().isStaff;
    final filteredGuides = _guides
        .where(
          (item) => item.name.toLowerCase().contains(_search.toLowerCase()),
        )
        .toList();
    return SafeArea(
      top: false,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<void>(
          future: _loading,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: constraints.maxHeight,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Konten edukasi tidak dapat dimuat.'),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _refresh,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 1000;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(25, 25, 25, 70),
                  children: [
                    const PageHero(
                      caption: 'Panduan & Edukasi Sampah',
                      title: 'Edukasi Sampah',
                      subtitle: 'Belajar tentang sampah, pemilahan, dan cara penanganannya',
                      icon: Icons.cast_for_education,
                    ),
                    const SizedBox(height: 16),
                    _quizSection(),
                    const SizedBox(height: 16),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _decompositionSection(canManage)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _guideSection(filteredGuides, canManage),
                          ),
                        ],
                      )
                    else ...[
                      _decompositionSection(canManage),
                      const SizedBox(height: 16),
                      _guideSection(filteredGuides, canManage),
                    ],
                    const SizedBox(height: 16),
                    _mythSection(canManage),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _quizSection() {
    final quiz = _quiz;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Heading('Quiz: Tempat Sampah yang Mana?'),
          const SizedBox(height: 12),
          if (quiz == null) ...[
            const Text(
              'Jawab kuis harian untuk menguji pemahaman pemilahan sampah.',
              style: TextStyle(color: _muted, fontSize: 13),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: _startQuiz,
                child: const Text('Mulai kuis'),
              ),
            ),
          ] else if (quiz.status == 'completed') ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                quiz.total,
                (index) => Icon(
                  index < (quiz.score ?? 0) ? Icons.star : Icons.star_border,
                  size: 34,
                  color: index < (quiz.score ?? 0)
                      ? const Color(0xff10b981)
                      : _muted,
                ),
              ),
            ),
            Text(
              'Skor: ${quiz.score ?? 0}/${quiz.total}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const Text(
              'Kembali besok untuk kuis selanjutnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 13),
            ),
          ] else if (quiz.questions.isNotEmpty) ...[
            Text(
              'Soal ${_quizIndex + 1} dari ${quiz.total}',
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
            const SizedBox(height: 5),
            Text(
              quiz.questions[_quizIndex].itemName,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 360
                    ? 2
                    : constraints.maxWidth < 600
                    ? 3
                    : constraints.maxWidth < 900
                    ? 4
                    : 5;
                const spacing = 12.0;
                final binWidth =
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
                final binHeight = (binWidth * .42).clamp(76.0, 96.0);
                final categories = WasteGuide.categories.entries.toList();

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categories.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    childAspectRatio: binWidth / binHeight,
                  ),
                  itemBuilder: (context, index) {
                    final item = categories[index];
                    return _CategoryButton(
                      label: item.value,
                      category: item.key,
                      width: binWidth,
                      height: binHeight,
                      enabled: _quizFeedback == null && !_answering,
                      onTap: () => _answer(item.key),
                    );
                  },
                );
              },
            ),
            if (_quizFeedback != null) ...[
              const SizedBox(height: 10),
              Text(
                _quizFeedback!,
                style: const TextStyle(
                  color: _green,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _submittingQuiz ? null : _nextQuizQuestion,
                  child: Text(
                    _quizIndex == quiz.questions.length - 1
                        ? 'Lihat hasil'
                        : 'Soal berikutnya',
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _decompositionSection(bool canManage) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          title: 'Lama Penguraian',
          onAdd: canManage
              ? () => _openForm(const DecompositionFormPage())
              : null,
        ),
        const SizedBox(height: 16),
        if (_decomposition.isEmpty)
          const _EmptyText()
        else
          ..._decomposition.map((item) => _decompositionTile(item, canManage)),
      ],
    ),
  );

  Widget _decompositionTile(DecompositionInfo item, bool canManage) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          final progress = ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              minHeight: 12,
              value: item.barPercent.clamp(0, 100) / 100,
              backgroundColor: const Color(0xffe2ede6),
              valueColor: AlwaysStoppedAnimation(_barColor(item.barLevel)),
            ),
          );
          final duration = Text(
            item.formattedDuration,
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          );
          final actions = canManage
              ? _itemActions(
                  onEdit: () => _openForm(DecompositionFormPage(info: item)),
                  onDelete: () => _delete(
                    'decomposition-infos',
                    item.id,
                    item.materialName,
                  ),
                )
              : const SizedBox.shrink();

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: compact
                ? Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.materialName,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 8),
                          duration,
                          if (canManage) actions,
                        ],
                      ),
                      const SizedBox(height: 8),
                      progress,
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          item.materialName,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Expanded(flex: 4, child: progress),
                      const SizedBox(width: 8),
                      Expanded(flex: 2, child: duration),
                      if (canManage) actions,
                    ],
                  ),
          );
        },
      );

  Widget _guideSection(List<WasteGuide> guides, bool canManage) => _Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeader(
          title: 'Penanganan Sampah',
          onAdd: canManage ? () => _openForm(const WasteGuideFormPage()) : null,
        ),
        const SizedBox(height: 16),
        Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D002115),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                Icons.search_rounded,
                size: 17,
                color: Color(0xFF42534D),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  onChanged: (value) => setState(() => _search = value.trim()),
                  style: GoogleFonts.inter(fontSize: 14, color: _ink),
                  decoration: InputDecoration(
                    hintText: 'Cari berdasarkan nama sampah...',
                    hintStyle: TextStyle(fontSize: 13, color: _muted),
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (guides.isEmpty)
          const _EmptyText()
        else
          ...guides.map(
            (item) => _GuideTile(
              guide: item,
              actions: canManage
                  ? _itemActions(
                      onEdit: () => _openForm(WasteGuideFormPage(guide: item)),
                      onDelete: () =>
                          _delete('waste-guides', item.id, item.name),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
      ],
    ),
  );

  Widget _mythSection(bool canManage) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SectionHeader(
        title: 'Flip Card: Mitos atau Fakta?',
        onAdd: canManage ? () => _openForm(const MythOrFactFormPage()) : null,
      ),
      const SizedBox(height: 16),
      if (_myths.isEmpty)
        const _EmptyText()
      else
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 600
                ? 2
                : 1;
            const spacing = 12.0;
            final itemWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            final itemHeight = 154.0 + (canManage ? 34 : 0);

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _myths.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                childAspectRatio: itemWidth / itemHeight,
              ),
              itemBuilder: (context, index) {
                final item = _myths[index];
                return Column(
                  children: [
                    if (canManage)
                      SizedBox(
                        height: 34,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _itemActions(
                            onEdit: () =>
                                _openForm(MythOrFactFormPage(item: item)),
                            onDelete: () =>
                                _delete('myths-facts', item.id, item.statement),
                            transparentBackground: true,
                          ),
                        ),
                      ),
                    FlipCard(
                      direction: FlipDirection.HORIZONTAL,
                      speed: 500,
                      front: _FlipFace(
                        showFlipIcon: true,
                        color: Colors.white,
                        child: Text(
                          item.statement,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      back: _FlipFace(
                        color: const Color(0xff0b3b2e),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.isMyth ? 'Mitos' : 'Fakta',
                              style: const TextStyle(
                                color: Color(0xffb9f2cd),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Text(
                                  item.explanation,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                            if (item.sourceUrl.isNotEmpty)
                              Link(
                                uri: Uri.tryParse(item.sourceUrl),
                                target: LinkTarget.blank,
                                builder: (context, followLink) =>
                                    TextButton.icon(
                                      onPressed: followLink,
                                      style: TextButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xffb9f2cd,
                                        ),
                                        padding: EdgeInsets.zero,
                                        alignment: Alignment.centerLeft,
                                      ),
                                      icon: const Icon(
                                        Icons.open_in_new,
                                        size: 15,
                                      ),
                                      label: const Text('Lihat Detail →'),
                                    ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
    ],
  );

  Widget _itemActions({
    required VoidCallback onEdit,
    required VoidCallback onDelete,
    bool transparentBackground = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: transparentBackground ? Colors.transparent : Colors.white,
        shape: const CircleBorder(),
        child: PopupMenuButton<String>(
          tooltip: 'Kelola konten',
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.more_horiz, size: 19, color: _green),
          onSelected: (value) {
            if (value == 'edit') {
              onEdit();
            } else if (value == 'delete') {
              onDelete();
            }
          },
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 18),
                  SizedBox(width: 8),
                  Text('Edit'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                  SizedBox(width: 8),
                  Text('Hapus', style: TextStyle(color: Colors.redAccent)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0x0A002115), width: 0.8),
      boxShadow: const [
        BoxShadow(
          color: Color(0x12002115),
          blurRadius: 12,
          spreadRadius: 1,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: child,
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: Color(0xff16241f),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onAdd});
  final String title;
  final VoidCallback? onAdd;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: _Heading(title)),
      if (onAdd != null)
        IconButton(
          tooltip: 'Tambah',
          onPressed: onAdd,
          icon: const Icon(Icons.add_circle_outline, color: _green),
        ),
    ],
  );
}

class _EmptyText extends StatelessWidget {
  const _EmptyText();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 12),
    child: Text(
      'Belum ada informasi yang tersedia.',
      style: TextStyle(color: _muted, fontSize: 13),
    ),
  );
}

class _FlipFace extends StatelessWidget {
  const _FlipFace({
    required this.color,
    required this.child,
    this.showFlipIcon = false,
  });
  final Color color;
  final Widget child;
  final bool showFlipIcon;
  @override
  Widget build(BuildContext context) => Container(
    height: 154,
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _border),
    ),
    child: Stack(
      children: [
        Align(child: child),
        if (showFlipIcon)
          const Positioned(
            top: 0,
            right: 0,
            child: Icon(Icons.flip, size: 19, color: _muted),
          ),
      ],
    ),
  );
}

class _CategoryButton extends StatelessWidget {
  const _CategoryButton({
    required this.label,
    required this.category,
    required this.width,
    required this.height,
    required this.enabled,
    required this.onTap,
  });
  final String label, category;
  final double width, height;
  final bool enabled;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(category);
    final lidColor = Color.lerp(color, Colors.black, .18)!;
    final foreground = {'b3', 'kertas', 'residu'}.contains(category)
        ? Colors.white
        : _ink;
    return Tooltip(
      message: label,
      child: Opacity(
        opacity: enabled ? 1 : .48,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                children: [
                  Positioned(
                    left: width * .06,
                    right: width * .06,
                    top: height * .22,
                    bottom: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: foreground,
                          fontSize: width < 120
                              ? 12
                              : width < 160
                              ? 14
                              : 16,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: width * .01,
                    right: width * .01,
                    top: height * .12,
                    height: height * .18,
                    child: Container(
                      decoration: BoxDecoration(
                        color: lidColor,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideTile extends StatelessWidget {
  const _GuideTile({required this.guide, required this.actions});
  final WasteGuide guide;
  final Widget actions;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    decoration: BoxDecoration(
      border: Border.all(color: _border),
      borderRadius: BorderRadius.circular(14),
    ),
    child: ExpansionTile(
      title: Row(
        children: [
          Expanded(
            child: Text(
              guide.name,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          _categoryBadge(guide.category),
          actions,
        ],
      ),
      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Deskripsi: ',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: guide.description,
                  style: const TextStyle(color: _muted),
                ),
              ],
            ),
            textAlign: TextAlign.start,
            style: const TextStyle(fontSize: 12, height: 1.4),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Text.rich(
            TextSpan(
              children: [
                const TextSpan(
                  text: 'Cara Penanganan: ',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: guide.handlingInstruction,
                  style: const TextStyle(color: _muted),
                ),
              ],
            ),
            textAlign: TextAlign.start,
            style: const TextStyle(fontSize: 12, height: 1.4),
          ),
        ),
      ],
    ),
  );
}

Widget _categoryBadge(String key) {
  final colors = _categoryColor(key);
  final foreground = {'b3', 'kertas', 'residu'}.contains(key)
      ? Colors.white
      : _ink;
  return Container(
    margin: const EdgeInsets.only(right: 4),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: colors,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      key.isEmpty ? key : '${key[0].toUpperCase()}${key.substring(1)}',
      style: TextStyle(
        color: foreground,
        fontSize: 9,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

Color _categoryColor(String key) => switch (key) {
  'organik' => const Color(0xff34d399),
  'anorganik' => const Color(0xfffacc15),
  'kertas' => const Color(0xff1d4ed8),
  'b3' => const Color(0xffb91c1c),
  _ => const Color(0xff64748b),
};
Color _barColor(String level) => switch (level) {
  'short' => const Color(0xff10b981),
  'medium' => const Color(0xfff59e0b),
  _ => const Color(0xffef4444),
};
