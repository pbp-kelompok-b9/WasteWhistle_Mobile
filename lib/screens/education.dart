import 'package:material_ui/material_ui.dart';
import 'package:flip_card/flip_card.dart';


const _green = Color(0xff05664e);
const _background = Color(0xfff8f8fd);
const _ink = Color(0xff18232c);
const _muted = Color(0xff6d8076);
const _border = Color(0xffe2ede6);

class EducationPage extends StatefulWidget {
  const EducationPage({super.key});

  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  int _questionIndex = 0;
  int _score = 0;
  bool _answered = false;
  bool _quizComplete = false;
  String? _feedback;
  String _search = '';

  void _answer(String category) {
    if (_answered) return;
    final correct = category == _questions[_questionIndex].category;
    setState(() {
      _answered = true;
      if (correct) _score++;
      _feedback = correct
          ? 'Benar! Sampah ini termasuk ${_categoryName(category)}.'
          : 'Belum tepat. Sampah ini masuk ke ${_categoryName(_questions[_questionIndex].category)}.';
    });
  }

  void _nextQuestion() {
    setState(() {
      if (_questionIndex == _questions.length - 1) {
        _quizComplete = true;
      } else {
        _questionIndex++;
        _answered = false;
        _feedback = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final guides = _guides.where((guide) {
      return guide.name.toLowerCase().contains(_search.toLowerCase());
    }).toList();

    return SafeArea(
      top: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _EducationHeader(),
                  const SizedBox(height: 16),
                  _buildQuiz(),
                  const SizedBox(height: 16),
                  _buildDecomposition(),
                  const SizedBox(height: 16),
                  _buildGuide(guides),
                  const SizedBox(height: 16),
                  _buildMyths(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuiz() {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('Quiz: Tempat Sampah yang Mana?'),
          const SizedBox(height: 14),
          if (_quizComplete) ...[
            const Icon(Icons.stars_rounded, size: 42, color: Color(0xff10b981)),
            const SizedBox(height: 8),
            Text('Skor: $_score/${_questions.length}', textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 4),
            const Text('Kembali besok untuk kuis selanjutnya.', textAlign: TextAlign.center,
                style: TextStyle(color: _muted, fontSize: 13)),
          ] else ...[
            Text('Soal ${_questionIndex + 1} dari ${_questions.length}',
                style: const TextStyle(color: _muted, fontSize: 13)),
            const SizedBox(height: 6),
            Text(_questions[_questionIndex].item,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: _categories.map((category) {
                final color = _categoryColor(category.key);
                return _BinChoice(
                  label: category.value,
                  color: color,
                  textColor: category.key == 'b3' || category.key == 'kertas' || category.key == 'residu'
                      ? Colors.white : _ink,
                  enabled: !_answered,
                  onTap: () => _answer(category.key),
                );
              }).toList(),
            ),
            if (_feedback != null) ...[
              const SizedBox(height: 12),
              Text(_feedback!, style: const TextStyle(color: _green, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  onPressed: _nextQuestion,
                  child: Text(_questionIndex == _questions.length - 1 ? 'Lihat hasil' : 'Soal berikutnya'),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildDecomposition() {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('Lama Penguraian'),
          const SizedBox(height: 12),
          ..._decomposition.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(width: 93, child: Text(item.name, style: const TextStyle(fontSize: 12, color: _ink))),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          minHeight: 12,
                          value: item.progress,
                          backgroundColor: const Color(0xffe2ede6),
                          valueColor: AlwaysStoppedAnimation(item.color),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(width: 65, child: Text(item.duration,
                        textAlign: TextAlign.end,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _ink))),
                  ],
                ),
              )),
          const SizedBox(height: 4),
          const Text('Perkiraan dapat berbeda tergantung kondisi lingkungan.',
              style: TextStyle(fontSize: 11, color: _muted)),
        ],
      ),
    );
  }

  Widget _buildGuide(List<_WasteGuide> guides) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SectionTitle('Penanganan Sampah'),
          const SizedBox(height: 12),
          TextField(
            onChanged: (value) => setState(() => _search = value.trim()),
            decoration: InputDecoration(
              hintText: 'Cari berdasarkan nama sampah...',
              prefixIcon: const Icon(Icons.search, size: 20),
              filled: true,
              fillColor: _background,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _border)),
            ),
          ),
          const SizedBox(height: 8),
          if (guides.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('Sampah tidak ditemukan.', style: TextStyle(color: _muted, fontSize: 13)),
            )
          else
            ...guides.map((guide) => _GuideTile(guide: guide)),
        ],
      ),
    );
  }

  Widget _buildMyths() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: _SectionTitle('Flip Card: Mitos atau Fakta?'),
        ),
        ...List.generate(_myths.length, (index) {
          final item = _myths[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FlipCard(
              key: ValueKey('myth-card-$index'),
              direction: FlipDirection.HORIZONTAL,
              speed: 500,
              front: Container(
                height: 150,
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _border),
                  boxShadow: const [
                    BoxShadow(color: Color(0x0b10251d), blurRadius: 12, offset: Offset(0, 4)),
                  ],
                ),
                child: Stack(
                  children: [
                    const Positioned(
                      top: 0,
                      right: 0,
                      child: Icon(Icons.flip, size: 19, color: _muted),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.statement,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w700, height: 1.3),
                            ),
                            const SizedBox(height: 10),
                            const Text('Ketuk kartu untuk melihat jawaban', style: TextStyle(color: _muted, fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              back: Container(
                height: 150,
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xff0b3b2e),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _border),
                  boxShadow: const [
                    BoxShadow(color: Color(0x0b10251d), blurRadius: 12, offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.isMyth ? 'Mitos' : 'Fakta',
                      style: const TextStyle(color: Color(0xffb9f2cd), fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Text(item.explanation, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.45)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text('Ketuk untuk membalik kartu', style: TextStyle(color: Color(0xffb9f2cd), fontSize: 11)),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _EducationHeader extends StatelessWidget {
  const _EducationHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xff0a3025), Color(0xff10704f)]),
      ),
      child: Stack(children: [
        const Positioned(right: -22, bottom: -24,
            child: Icon(Icons.search, size: 144, color: Color(0x224de3a4))),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('PANDUAN & EDUKASI SAMPAH', style: TextStyle(color: Color(0xffa4efd2), letterSpacing: 1, fontSize: 11, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            const Text('Edukasi Sampah', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Belajar tentang sampah, pemilahan, dan cara penanganannya', style: TextStyle(color: Color(0xffd5f2e7), fontSize: 13)),
          ]),
        ),
      ]),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
        child: child,
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Text(title,
      style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.3, color: Color(0xff16241f)));
}

class _BinChoice extends StatelessWidget {
  const _BinChoice({required this.label, required this.color, required this.textColor, required this.enabled, required this.onTap});
  final String label;
  final Color color, textColor;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 92,
        height: 62,
        child: Material(
          color: enabled ? color : color.withValues(alpha: .55),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: enabled ? onTap : null,
            borderRadius: BorderRadius.circular(12),
            child: Center(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(label, textAlign: TextAlign.center,
                  style: TextStyle(color: textColor, fontSize: 12, fontWeight: FontWeight.w700)),
            )),
          ),
        ),
      );
}

class _GuideTile extends StatelessWidget {
  const _GuideTile({required this.guide});
  final _WasteGuide guide;

  @override
  Widget build(BuildContext context) {
    final color = _categoryColor(guide.category);
    final badgeText = guide.category == 'b3' || guide.category == 'kertas' || guide.category == 'residu' ? Colors.white : _ink;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(border: Border.all(color: _border), borderRadius: BorderRadius.circular(14)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        title: Row(children: [
          Expanded(child: Text(guide.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
            child: Text(_categoryName(guide.category), style: TextStyle(color: badgeText, fontSize: 9, fontWeight: FontWeight.w700))),
        ]),
        children: [
          Align(alignment: Alignment.centerLeft, child: Text(guide.description, style: const TextStyle(color: _muted, fontSize: 12, height: 1.4))),
          const SizedBox(height: 8),
          Align(alignment: Alignment.centerLeft, child: Text.rich(TextSpan(children: [
            const TextSpan(text: 'Cara Penanganan: ', style: TextStyle(color: _ink, fontWeight: FontWeight.w700)),
            TextSpan(text: guide.instruction, style: const TextStyle(color: _muted)),
          ]), style: const TextStyle(fontSize: 12, height: 1.4))),
        ],
      ),
    );
  }
}

class _QuizQuestion {
  const _QuizQuestion(this.item, this.category);
  final String item, category;
}

class _Decomposition {
  const _Decomposition(this.name, this.duration, this.progress, this.color);
  final String name, duration;
  final double progress;
  final Color color;
}

class _WasteGuide {
  const _WasteGuide(this.name, this.category, this.description, this.instruction);
  final String name, category, description, instruction;
}

class _Myth {
  const _Myth(this.statement, this.isMyth, this.explanation);
  final String statement, explanation;
  final bool isMyth;
}

String _categoryName(String category) => switch (category) {
      'organik' => 'Organik', 'anorganik' => 'Anorganik', 'kertas' => 'Sampah Kertas',
      'b3' => 'B3', _ => 'Residu',
    };

Color _categoryColor(String category) => switch (category) {
      'organik' => const Color(0xff34d399), 'anorganik' => const Color(0xfffacc15),
      'kertas' => const Color(0xff1d4ed8), 'b3' => const Color(0xffb91c1c),
      _ => const Color(0xff64748b),
    };

const _categories = <MapEntry<String, String>>[
  MapEntry('organik', 'Organik'), MapEntry('anorganik', 'Anorganik'),
  MapEntry('b3', 'B3'), MapEntry('kertas', 'Sampah Kertas'), MapEntry('residu', 'Residu'),
];

const _questions = <_QuizQuestion>[
  _QuizQuestion('Sisa kulit pisang', 'organik'),
  _QuizQuestion('Botol plastik minuman', 'anorganik'),
  _QuizQuestion('Baterai bekas', 'b3'),
];

const _decomposition = <_Decomposition>[
  _Decomposition('Sisa makanan', '1–2 minggu', .12, Color(0xff10b981)),
  _Decomposition('Kertas', '2–6 bulan', .28, Color(0xff10b981)),
  _Decomposition('Kaleng', '50 tahun', .62, Color(0xfff59e0b)),
  _Decomposition('Botol plastik', '450 tahun', .82, Color(0xffef4444)),
  _Decomposition('Kaca', '>1000 tahun', .96, Color(0xffef4444)),
];

const _guides = <_WasteGuide>[
  _WasteGuide('Sisa makanan', 'organik', 'Sisa makanan dan bahan dapur yang mudah membusuk.', 'Pisahkan dari kemasan. Olah menjadi kompos atau setorkan ke pengolah sampah organik.'),
  _WasteGuide('Daun dan ranting', 'organik', 'Sampah kebun yang dapat terurai secara alami.', 'Cacah lalu komposkan. Hindari membakar sampah kebun.'),
  _WasteGuide('Botol plastik', 'anorganik', 'Kemasan plastik yang dapat digunakan kembali atau didaur ulang.', 'Kosongkan, bilas, keringkan, lalu pilah berdasarkan jenis plastik.'),
  _WasteGuide('Kaleng minuman', 'anorganik', 'Kemasan logam yang dapat didaur ulang.', 'Bilas dan pipihkan dengan aman sebelum disetor ke bank sampah.'),
  _WasteGuide('Kardus dan kertas', 'kertas', 'Bahan kertas bersih yang masih dapat didaur ulang.', 'Jaga tetap kering, lepaskan bagian plastik atau selotip, lalu ikat rapi.'),
  _WasteGuide('Baterai bekas', 'b3', 'Baterai mengandung bahan yang berbahaya bagi lingkungan.', 'Jangan dibongkar atau dibuang ke sampah biasa. Kumpulkan terpisah dan serahkan ke titik pengumpulan B3.'),
  _WasteGuide('Popok sekali pakai', 'residu', 'Sampah campuran yang umumnya belum dapat didaur ulang.', 'Bungkus rapat dan buang ke tempat residu. Jangan dicampur dengan sampah organik.'),
];

const _myths = <_Myth>[
  _Myth('Semua sampah plastik bisa didaur ulang.', true, 'Tidak semua jenis plastik diterima oleh fasilitas daur ulang. Periksa kode resin dan aturan bank sampah setempat, lalu pastikan kemasan bersih.'),
  _Myth('Memilah sampah membantu proses daur ulang.', false, 'Pemisahan dari sumber menjaga bahan daur ulang tetap bersih dan memudahkan pengolahan. Sampah yang tercampur sering kehilangan nilai daur ulang.'),
  _Myth('Sampah organik dapat diolah menjadi kompos.', false, 'Sisa makanan dan bahan kebun tertentu bisa dikomposkan dengan pengelolaan yang tepat, seperti menjaga keseimbangan bahan basah dan kering.'),
];
