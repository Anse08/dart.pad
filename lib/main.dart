import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MasroufiApp());
}

class MasroufiApp extends StatelessWidget {
  const MasroufiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مصروفي',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0E1210),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF2ECC71),
          surface: Color(0xFF171E1A),
        ),
        useMaterial3: true,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomeScreen(),
      ),
    );
  }
}

enum EntryType { expense, debt }

class TransactionItem {
  final String id;
  final EntryType type;
  final double amount;
  final String category;
  final DateTime date;
  final String note;

  TransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.category,
    required this.date,
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'amount': amount,
      'category': category,
      'date': date.toIso8601String(),
      'note': note,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id'] as String,
      type: (map['type'] as String) == 'debt'
          ? EntryType.debt
          : EntryType.expense,
      amount: (map['amount'] as num).toDouble(),
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
      note: (map['note'] as String?) ?? '',
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _storageKey = 'masroufi_items_v1';

  EntryType selectedType = EntryType.expense;
  DateTime currentMonth = DateTime(2026, 11, 1);
  List<TransactionItem> items = [];
  bool isLoading = true;

  final List> categories = [
    {'name': 'مواصلات', 'icon': Icons.directions_bus},
    {'name': 'أكل', 'icon': Icons.restaurant},
    {'name': 'قهوة', 'icon': Icons.coffee},
    {'name': 'صحة', 'icon': Icons.medical_services},
    {'name': 'فواتير', 'icon': Icons.receipt_long},
    {'name': 'تسوق', 'icon': Icons.shopping_bag},
    {'name': 'هاتف', 'icon': Icons.smartphone},
    {'name': 'ترفيه', 'icon': Icons.sports_esports},
    {'name': 'المزيد', 'icon': Icons.more_horiz},
  ];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) {
      items = [
        TransactionItem(
          id: 'init-1',
          type: EntryType.expense,
          amount: 30,
          category: 'قهوة',
          date: DateTime(2026, 11, 12),
        ),
        TransactionItem(
          id: 'init-2',
          type: EntryType.expense,
          amount: 30,
          category: 'أكل',
          date: DateTime(2026, 11, 12),
        ),
      ];
      await _saveItems();
    } else {
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      items = decoded
          .map((e) => TransactionItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    if (mounted) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  List<TransactionItem> get filteredItems {
    return items.where((item) {
      return item.type == selectedType &&
          item.date.year == currentMonth.year &&
          item.date.month == currentMonth.month;
    }).toList();
  }

  double get monthlyTotal {
    return filteredItems.fold(0, (sum, item) => sum + item.amount);
  }

  double get todayTotal {
    final now = DateTime.now();
    return filteredItems.where((item) {
      return item.date.year == now.year &&
          item.date.month == now.month &&
          item.date.day == now.day;
    }).fold(0, (sum, item) => sum + item.amount);
  }

  double get highestAmount {
    if (filteredItems.isEmpty) return 0;
    return filteredItems
        .map((e) => e.amount)
        .reduce((a, b) => a > b ? a : b);
  }

  double get dailyAverage {
    if (filteredItems.isEmpty) return 0;
    final daysInMonth =
        DateUtils.getDaysInMonth(currentMonth.year, currentMonth.month);
    return monthlyTotal / daysInMonth;
  }

  String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(1);
  }

  String _monthLabel(DateTime date) {
    const months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  void _addQuickEntry(String category) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF171E1A),
          title: Text('إضافة $category'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'المبلغ بالدينار الجزائري (دج)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteController,
                decoration: const InputDecoration(
                  hintText: 'ملاحظة اختيارية',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final normalized =
                    amountController.text.trim().replaceAll(',', '.');
                final value = double.tryParse(normalized);
                if (value != null && value > 0) {
                  final newItem = TransactionItem(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    type: selectedType,
                    amount: value,
                    category: category,
                    date: DateTime.now(),
                    note: noteController.text.trim(),
                  );
                  setState(() => items.add(newItem));
                  await _saveItems();
                }
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('مصروفي', style: TextStyle(fontWeight: FontWeight.bold)),
            Text(
              'دفتر المصاريف والديون بالدينار الجزائري',
              style: TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF171E1A),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabButton(
                      title: 'المصاريف',
                      active: selectedType == EntryType.expense,
                      onTap: () =>
                          setState(() => selectedType = EntryType.expense),
                    ),
                  ),
                  Expanded(
                    child: _TabButton(
                      title: 'الديون',
                      active: selectedType == EntryType.debt,
                      onTap: () => setState(() => selectedType = EntryType.debt),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _CircleNavButton(
                  icon: Icons.chevron_right,
                  onTap: () => setState(() {
                    currentMonth =
                        DateTime(currentMonth.year, currentMonth.month + 1, 1);
                  }),
                ),
                const SizedBox(width: 8),
                _CircleNavButton(
                  icon: Icons.chevron_left,
                  onTap: () => setState(() {
                    currentMonth =
                        DateTime(currentMonth.year, currentMonth.month - 1, 1);
                  }),
                ),
                const Spacer(),
                Text(
                  selectedType == EntryType.expense
                      ? 'أنفقتُ في ${_monthLabel(currentMonth)}'
                      : 'ديون ${_monthLabel(currentMonth)}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${_formatNumber(monthlyTotal)} دج',
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'اليوم: ${_formatNumber(todayTotal)} دج',
                    style: const TextStyle(color: Colors.white60),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatItem(
                  label: 'المتوسط اليومي',
                  value: '${_formatNumber(dailyAverage)} دج',
                ),
                _StatItem(
                  label: 'أعلى مصروف',
                  value: '${_formatNumber(highestAmount)} دج',
                ),
                _StatItem(
                  label: 'العمليات',
                  value: '${filteredItems.length}',
                ),
              ],
            ),
            const Divider(height: 28, color: Colors.white12),
            const Text(
              'ماذا صرفت؟',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isHighlighted = cat['name'] == 'أكل';
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _addQuickEntry(cat['name'] as String),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF171E1A),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isHighlighted
                            ? const Color(0xFF2ECC71)
                            : Colors.white10,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(cat['icon'] as IconData, size: 26),
                        const SizedBox(height: 8),
                        Text(cat['name'] as String),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String title;
  final bool active;
  final VoidCallback onTap;

  const _TabButton({
    required this.title,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF233229) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontWeight: active ? FontWeight.bold : FontWeight.normal,
              color: active ? Colors.white : Colors.white60,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleNavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleNavButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFF171E1A),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, size: 20),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.white60)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}

