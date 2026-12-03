import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../widgets/labeled_field.dart';
import 'dart:typed_data';

class CatatRasaScreen extends StatefulWidget {
  const CatatRasaScreen({super.key});

  @override
  State<CatatRasaScreen> createState() => _CatatRasaScreenState();
}

class _CatatRasaScreenState extends State<CatatRasaScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameC = TextEditingController();
  final _placeC = TextEditingController();
  final _dateC = TextEditingController();
  final _reviewC = TextEditingController();

  final _picker = ImagePicker();
  XFile? _photo;
  Uint8List? _photoBytes;

  DateTime _date = DateTime.now();
  int _rating = 5;
  bool _isPublic = true;
  bool _saving = false;
  String _province = 'Jawa Timur'; // TODO: ambil dari pilihan/lokasi

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];
  static const _ratingLabels = {
    1: 'Kurang',
    2: 'Biasa Saja',
    3: 'Cukup Enak',
    4: 'Enak',
    5: 'Sangat Memuaskan',
  };

  @override
  void initState() {
    super.initState();
    _dateC.text = _formatDate(_date);
  }

  @override
  void dispose() {
    _nameC.dispose();
    _placeC.dispose();
    _dateC.dispose();
    _reviewC.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  Future<void> _pickPhoto() async {
    final file =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _photo = file;
      _photoBytes = bytes;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _dateC.text = _formatDate(picked);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    // TODO: hubungkan ke backend (FeedProvider / ApiClient).
    // Data yang sudah siap dikirim:
    //   nama       : _nameC.text.trim()
    //   tempat     : _placeC.text.trim()
    //   tanggal    : _date
    //   rating     : _rating
    //   ulasan     : _reviewC.text.trim()
    //   publik     : _isPublic
    //   provinsi   : _province
    //   foto       : _photo (XFile?)
    await Future.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Catatan rasa tersimpan (contoh)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Catat',
            style: TextStyle(fontWeight: FontWeight.w700)),
        centerTitle: true,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('EKSPLORASI',
                        style: TextStyle(
                            fontSize: 11,
                            letterSpacing: 1,
                            color: AppColors.muted)),
                    const SizedBox(height: 2),
                    const Text('Catatan Pengalaman Rasa',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    _buildPhoto(),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LabeledField(
                            label: 'Nama Makanan',
                            child: TextFormField(
                              controller: _nameC,
                              textCapitalization: TextCapitalization.words,
                              decoration: InputDecoration(
                                hintText: 'Contoh: Soto Lamongan',
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: _nameC.clear,
                                ),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Nama makanan wajib diisi'
                                      : null,
                            ),
                          ),
                          const SizedBox(height: 16),
                          LabeledField(
                            label: 'Tempat Makan',
                            child: TextFormField(
                              controller: _placeC,
                              decoration: const InputDecoration(
                                hintText: 'Nama warung / restoran, kota',
                                prefixIcon:
                                    Icon(Icons.storefront_outlined, size: 20),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Tempat makan wajib diisi'
                                      : null,
                            ),
                          ),
                          const SizedBox(height: 16),
                          LabeledField(
                            label: 'Tanggal',
                            child: TextFormField(
                              controller: _dateC,
                              readOnly: true,
                              onTap: _pickDate,
                              decoration: const InputDecoration(
                                suffixIcon: Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildRating(),
                          const SizedBox(height: 16),
                          _buildReview(),
                          const SizedBox(height: 16),
                          _buildVisibility(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _submit,
                      icon: _saving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.bookmark_border, size: 18),
                      label: const Text('Simpan Catatan Rasa'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoto() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 190,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _photoBytes != null
                ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                : Container(
                    color: AppColors.field,
                    child: const Icon(Icons.restaurant,
                        size: 48, color: AppColors.muted),
                  ),
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _pickPhoto,
                  child: const Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.photo_camera_outlined,
                            size: 14, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text('Ganti Foto',
                            style: TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: 10,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.location_on,
                        size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(_province, style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRating() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Rating',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted)),
            Text('$_rating.0',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFE0A100))),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.field,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              for (var i = 1; i <= 5; i++)
                GestureDetector(
                  onTap: () => setState(() => _rating = i),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(
                      i <= _rating ? Icons.star : Icons.star_border,
                      color: const Color(0xFFF2A900),
                      size: 24,
                    ),
                  ),
                ),
              const Spacer(),
              Text(_ratingLabels[_rating]!,
                  style: const TextStyle(
                      fontSize: 11, color: AppColors.muted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Ulasan',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted)),
            Text('${_reviewC.text.length} Karakter',
                style:
                    const TextStyle(fontSize: 11, color: AppColors.muted)),
          ],
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _reviewC,
          maxLines: 4,
          maxLength: 500,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Ceritakan rasa, suasana, dan kesanmu...',
            counterText: '',
          ),
        ),
      ],
    );
  }

  Widget _buildVisibility() {
    Widget segment(String label, IconData icon, bool value) {
      final selected = _isPublic == value;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _isPublic = value),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 16,
                    color: selected ? Colors.white : AppColors.muted),
                const SizedBox(width: 6),
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : AppColors.muted)),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Visibilitas',
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.muted)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.field,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              segment('Publik', Icons.public, true),
              segment('Privat', Icons.lock_outline, false),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _isPublic
              ? 'Catatan rasa dapat dibaca oleh sesama penjelajah kuliner.'
              : 'Catatan rasa hanya dapat dilihat olehmu.',
          style: const TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}