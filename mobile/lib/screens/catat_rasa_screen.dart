import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../core/api_client.dart';
import '../core/theme.dart';
import '../models/food_log.dart';
import '../widgets/auth_network_image.dart';
import '../widgets/labeled_field.dart';
import 'photo_editor_screen.dart';
import 'dart:typed_data';

class CatatRasaScreen extends StatefulWidget {
  const CatatRasaScreen({super.key, this.existingLog});

  final FoodLog? existingLog;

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
  bool _isPreparingPhoto = false;

  DateTime _date = DateTime.now();
  int _rating = 5;
  bool _isPublic = true;
  bool _saving = false;
  String _province = 'Tulis Lokasi';
  final Set<String> _selectedHashtags = {};

  static const _featuredHashtags = [
    'StreetFood',
    'KulinerIndonesia',
    'DessertLovers',
  ];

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

  bool get _isEdit => widget.existingLog != null;

  @override
  void initState() {
    super.initState();
    final log = widget.existingLog;
    if (log != null) {
      _nameC.text = log.foodName;
      _placeC.text = log.placeName ?? '';
      if (log.placeName != null && log.placeName!.trim().isNotEmpty) {
        _province = log.placeName!.trim();
      }
      _reviewC.text = log.review ?? '';
      _rating = log.rating.round().clamp(1, 5);
      _isPublic = log.visibility == 'public';
      _selectedHashtags.addAll(log.hashtags);
      final parsed = DateTime.tryParse(log.eatenAt ?? '');
      if (parsed != null) _date = parsed;
    }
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

  Future<void> _editCurrentPhoto() async {
    if (_isPreparingPhoto) return;

    Uint8List? sourceBytes = _photoBytes;
    if (sourceBytes == null) {
      final existingUrl = widget.existingLog?.photoUrl;
      if (existingUrl == null || existingUrl.isEmpty) return;

      setState(() => _isPreparingPhoto = true);
      try {
        sourceBytes = await context.read<ApiClient>().fetchImageBytes(existingUrl);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal memuat foto untuk diedit: $e')),
          );
        }
        return;
      } finally {
        if (mounted) setState(() => _isPreparingPhoto = false);
      }
    }

    if (!mounted) return;
    final editedBytes = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        builder: (_) => PhotoEditorScreen(initialBytes: sourceBytes!),
      ),
    );
    if (editedBytes == null || !mounted) return;

    setState(() {
      _photoBytes = editedBytes;
      _photo = XFile.fromData(
        editedBytes,
        name: 'food_edited_${DateTime.now().millisecondsSinceEpoch}.png',
        mimeType: 'image/png',
      );
    });
  }

  Future<void> _editLocation() async {
    final ctrl = TextEditingController(
      text: _province == 'Tulis Lokasi' ? _placeC.text.trim() : _province,
    );
    const quickCities = [
      'Jakarta',
      'Surabaya',
      'Bandung',
      'Yogyakarta',
      'Bali',
      'Medan',
    ];

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tulis Lokasi Kuliner'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Contoh: Surabaya, Jawa Timur',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: quickCities
                  .map(
                    (city) => ActionChip(
                      label: Text(city, style: const TextStyle(fontSize: 12)),
                      onPressed: () => ctrl.text = city,
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      setState(() {
        _province = result;
        _placeC.text = result;
      });
    }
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

    try {
      final api = context.read<ApiClient>();
      if (_isEdit) {
        await api.updateFoodLogMultipart(
          id: widget.existingLog!.id,
          foodName: _nameC.text.trim(),
          place: _placeC.text.trim(),
          review: _reviewC.text.trim(),
          rating: _rating,
          isPublic: _isPublic,
          date: _date.toIso8601String(),
          photo: _photo,
          hashtags: _selectedHashtags.toList(),
        );
      } else {
        await api.createFoodLogMultipart(
          foodName: _nameC.text.trim(),
          place: _placeC.text.trim(),
          review: _reviewC.text.trim(),
          rating: _rating,
          isPublic: _isPublic,
          date: _date.toIso8601String(),
          photo: _photo,
          hashtags: _selectedHashtags.toList(),
        );
      }

      if (!mounted) return;
      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Catatan rasa berhasil diperbarui!'
                : 'Catatan rasa berhasil disimpan!',
          ),
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(_isEdit ? 'Edit Catatan' : 'Catat',
            style: const TextStyle(fontWeight: FontWeight.w700)),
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
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.border),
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
                          _buildHashtags(),
                          const SizedBox(height: 16),
                          _buildVisibility(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                      ),
                      icon: _saving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.bookmark_border, size: 18),
                      label: Text(
                        _isEdit ? 'Simpan Perubahan' : 'Simpan Catatan Rasa',
                      ),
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
      borderRadius: BorderRadius.circular(20),
      child: Material(
        color: AppColors.field,
        child: InkWell(
          onTap: _pickPhoto,
          child: SizedBox(
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _photoBytes != null
                    ? Image.memory(_photoBytes!, fit: BoxFit.cover)
                    : (widget.existingLog?.photoUrl != null &&
                            widget.existingLog!.photoUrl!.isNotEmpty)
                        ? AuthNetworkImage(
                            url: widget.existingLog!.photoUrl!,
                            token: context.read<ApiClient>().token,
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          )
                        : Container(
                        decoration: BoxDecoration(
                          color: AppColors.field,
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_a_photo_outlined,
                              size: 40,
                              color: AppColors.primary,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Ketuk untuk tambah foto makanan',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_photoBytes != null ||
                          (widget.existingLog?.photoUrl != null &&
                              widget.existingLog!.photoUrl!.isNotEmpty)) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _isPreparingPhoto ? null : _editCurrentPhoto,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.12),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isPreparingPhoto)
                                  const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 1.8,
                                      color: Colors.white,
                                    ),
                                  )
                                else
                                  const Icon(Icons.tune_rounded,
                                      size: 14, color: Colors.white),
                                const SizedBox(width: 4),
                                const Text(
                                  'Edit Foto',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.photo_camera_outlined,
                                size: 14, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Text(
                              (_photoBytes != null ||
                                      (widget.existingLog?.photoUrl != null &&
                                          widget.existingLog!.photoUrl!
                                              .isNotEmpty))
                                  ? 'Ganti Foto'
                                  : 'Pilih Foto',
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: _editLocation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on,
                              size: 14, color: AppColors.accent),
                          const SizedBox(width: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 180),
                            child: Text(
                              _province,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.edit_rounded,
                              size: 12, color: AppColors.muted),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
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
            hintText: 'Ceritakan rasa, suasana, dan kesanmu... (bisa tambah #hashtag)',
            counterText: '',
          ),
        ),
      ],
    );
  }

  Widget _buildHashtags() {
    final allTags = <String>{
      ..._featuredHashtags,
      ..._selectedHashtags,
    }.toList();

    return LabeledField(
      label: 'Hashtag Kuliner',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: allTags.map((tag) {
          final selected = _selectedHashtags.contains(tag);
          return FilterChip(
            label: Text('#$tag'),
            selected: selected,
            selectedColor: AppColors.accentSoft,
            checkmarkColor: AppColors.accent,
            labelStyle: TextStyle(
              color: selected ? AppColors.accent : AppColors.text,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12.5,
            ),
            side: BorderSide(
              color: selected ? AppColors.accent : AppColors.border,
            ),
            onSelected: (value) {
              setState(() {
                if (value) {
                  _selectedHashtags.add(tag);
                } else {
                  _selectedHashtags.remove(tag);
                }
              });
            },
          );
        }).toList(),
      ),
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