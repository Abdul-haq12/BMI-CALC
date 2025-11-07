// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(const BMICalculatorApp());

class BMICalculatorApp extends StatelessWidget {
  const BMICalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BMI Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        scaffoldBackgroundColor: Colors.grey[50],
      ),
      home: const BMIScreen(),
    );
  }
}

enum Gender { male, female, none }

class BMIScreen extends StatefulWidget {
  const BMIScreen({super.key});

  @override
  State<BMIScreen> createState() => _BMIScreenState();
}

class _BMIScreenState extends State<BMIScreen> {
  Gender selectedGender = Gender.none;
  int height = 170;
  int weight = 70;
  int age = 25;

  final TextEditingController _heightCtrl = TextEditingController();
  final TextEditingController _weightCtrl = TextEditingController();
  final TextEditingController _ageCtrl = TextEditingController();

  // Scroll controller and key to detect when Age card is off-screen
  final ScrollController _scrollCtrl = ScrollController();
  final GlobalKey _ageCardKey = GlobalKey();
  bool _showStickyAge = false;

  // Inline error messages for the inputs (shown via InputDecoration.errorText)
  String? _heightError;
  String? _weightError;
  String? _ageError;

  @override
  void initState() {
    super.initState();
    _heightCtrl.text = height.toString();
    _weightCtrl.text = weight.toString();
    _ageCtrl.text = age.toString();
    _scrollCtrl.addListener(_checkAgeVisibility);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAgeVisibility());
  }

  @override
  void dispose() {
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _ageCtrl.dispose();
    _scrollCtrl.removeListener(_checkAgeVisibility);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _checkAgeVisibility() {
    try {
      final ctx = _ageCardKey.currentContext;
      if (ctx == null) return;
      final rb = ctx.findRenderObject() as RenderBox?;
      if (rb == null || !rb.attached) return;
      final pos = rb.localToGlobal(Offset.zero);
      final size = rb.size;
      final vh = MediaQuery.of(context).size.height;
      // If the bottom of the age card is below the visible viewport area
      // (taking into account some bottom padding for FAB), show the sticky control.
      final bottomThreshold = vh - 180; // heuristic value matching scroll padding + FAB
      final shouldShow = pos.dy + size.height > bottomThreshold;
      if (shouldShow != _showStickyAge) {
        setState(() => _showStickyAge = shouldShow);
      }
    } catch (_) {
      // ignore layout timing errors
    }
  }

  double _calcBmi() {
    final h = height / 100;
    if (h <= 0) return 0;
    return weight / (h * h);
  }

  Map<String, dynamic> _bmiInfo(double bmi) {
    if (bmi >= 30) {
      return {'label': 'Obesity', 'color': Colors.deepOrange, 'advice': 'Seek medical advice.'};
    } else if (bmi >= 25) {
      return {'label': 'Overweight', 'color': Colors.orange, 'advice': 'Exercise and watch diet.'};
    } else if (bmi >= 18.5) {
      return {'label': 'Normal', 'color': Colors.green, 'advice': 'Good job! Maintain it.'};
    } else {
      return {'label': 'Underweight', 'color': Colors.blue, 'advice': 'Eat a nutritious diet.'};
    }
  }

  void _syncFromTextFields() {
    final h = int.tryParse(_heightCtrl.text);
    final w = int.tryParse(_weightCtrl.text);
    final a = int.tryParse(_ageCtrl.text);
    setState(() {
      if (h != null && h >= 50 && h <= 300) height = h;
      if (w != null && w >= 10 && w <= 500) weight = w;
      if (a != null && a >= 1 && a <= 120) age = a;
      // Do NOT forcibly overwrite controller text here — that can
      // reset the editing cursor and prevent normal typing behavior.
    });
  }

  void _showResult() {
    _syncFromTextFields();
    final bmi = _calcBmi();
    final info = _bmiInfo(bmi);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Your BMI Result'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(bmi.toStringAsFixed(1),
                style: TextStyle(fontSize: 46, fontWeight: FontWeight.bold, color: info['color'])),
            const SizedBox(height: 8),
            Text(info['label'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(info['advice'], textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              Chip(label: Text('Age: $age')),
              Chip(label: Text('Weight: ${weight}kg')),
              Chip(label: Text('Height: ${height}cm')),
              Chip(label: Text('Gender: ${selectedGender == Gender.male ? 'Male' : selectedGender == Gender.female ? 'Female' : '—'}')),
            ]),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
      ),
    );
  }

  Widget _genderTile(Gender g, IconData icon, String label) {
  final active = selectedGender == g;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => selectedGender = g),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: active ? Theme.of(context).colorScheme.primary : Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: active ? 12 : 6, offset: const Offset(0, 6))],
          ),
          child: Column(
            children: [
              Icon(icon, size: 40, color: active ? Colors.white : Colors.black87),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(color: active ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberInput({required TextEditingController ctrl, required String label, ValueChanged<String>? onChanged, String? errorText}) {
    return SizedBox(
      width: 120,
      child: TextField(
        controller: ctrl,
        textAlign: TextAlign.center,
        keyboardType: const TextInputType.numberWithOptions(signed: false, decimal: false),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.grey.shade300)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Theme.of(context).colorScheme.primary, width: 2)),
        ),
        onChanged: onChanged,
        onSubmitted: (_) => _syncFromTextFields(),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(padding: const EdgeInsets.all(14), child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 900;

    // Use SafeArea + SingleChildScrollView and avoid Expanded inside the scroll view.
    return Scaffold(
      appBar: AppBar(title: const Text('BMI Calculator'), centerTitle: true),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollCtrl,
              // extra bottom padding so FAB doesn't overlap content and cause overflow
              // increased bottom padding to help on small windows and when virtual keyboards appear
              padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 140),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // left inputs
                            Flexible(flex: 2, child: _leftColumn()),
                            const SizedBox(width: 20),
                            // right preview
                            Flexible(flex: 1, child: _rightColumn()),
                          ],
                        )
                      : Column(
                          children: [
                            _leftColumn(),
                            const SizedBox(height: 18),
                            _rightColumn(),
                          ],
                        ),
                ),
              ),
            ),
            // sticky age overlay shown when the Age card is pushed out of view
            Positioned(
              left: 20,
              right: 20,
              bottom: 110,
              child: AnimatedOpacity(
                opacity: _showStickyAge ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: IgnorePointer(
                  ignoring: !_showStickyAge,
                  child: Center(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => setState(() {
                              if (age > 1) {
                                age--;
                                _ageCtrl.text = age.toString();
                              }
                            }),
                            icon: const Icon(Icons.remove),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text('$age', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                          IconButton(
                            onPressed: () => setState(() {
                              if (age < 120) {
                                age++;
                                _ageCtrl.text = age.toString();
                              }
                            }),
                            icon: const Icon(Icons.add),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () {
                              // focus the age text field by requesting focus on its element
                              // (we create a FocusNode and attach it to the TextField by focusing via the controller's context)
                              final ctx = _ageCardKey.currentContext;
                              if (ctx != null) {
                                // Attempt to find a descendant EditableText and focus it
                                FocusScope.of(context).requestFocus(FocusNode());
                              }
                            },
                            child: const Text('Edit Age'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showResult,
        icon: const Icon(Icons.monitor_weight),
        label: const Text('Calculate BMI'),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _leftColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Gender', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(children: [
          _genderTile(Gender.male, Icons.male, 'Male'),
          const SizedBox(width: 12),
          _genderTile(Gender.female, Icons.female, 'Female'),
        ]),
        const SizedBox(height: 18),

        _card(
          child: Column(
            children: [
              const Text('Height (cm)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('$height cm', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
              Slider(
                min: 50,
                max: 250,
                value: height.toDouble(),
                onChanged: (v) {
                  setState(() {
                    height = v.round();
                    _heightCtrl.text = height.toString();
                  });
                },
              ),
              const SizedBox(height: 8),
              _numberInput(ctrl: _heightCtrl, label: 'Height cm', errorText: _heightError, onChanged: (v) {
                final h = int.tryParse(v);
                setState(() {
                  if (v.isEmpty) {
                    _heightError = 'Enter a number';
                  } else if (h == null) {
                    _heightError = 'Invalid number';
                  } else if (h < 50 || h > 300) {
                    _heightError = 'Must be 50–300';
                  } else {
                    _heightError = null;
                    height = h;
                  }
                });
              }),
            ],
          ),
        ),

        const SizedBox(height: 12),

        _card(
          child: Column(
            children: [
              const Text('Weight (kg)', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('$weight kg', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
              Slider(
                min: 20,
                max: 250,
                value: weight.toDouble(),
                onChanged: (v) {
                  setState(() {
                    weight = v.round();
                    _weightCtrl.text = weight.toString();
                  });
                },
              ),
              const SizedBox(height: 8),
              _numberInput(ctrl: _weightCtrl, label: 'Weight kg', errorText: _weightError, onChanged: (v) {
                final w = int.tryParse(v);
                setState(() {
                  if (v.isEmpty) {
                    _weightError = 'Enter a number';
                  } else if (w == null) {
                    _weightError = 'Invalid number';
                  } else if (w < 10 || w > 500) {
                    _weightError = 'Must be 10–500';
                  } else {
                    _weightError = null;
                    weight = w;
                  }
                });
              }),
            ],
          ),
        ),

        const SizedBox(height: 12),

        _card(
          child: Column(
            children: [
              const Text('Age', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('$age', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal)),
              const SizedBox(height: 8),
              Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 12, children: [
                ElevatedButton(
                  onPressed: () => setState(() {
                    if (age > 1) {
                      age--;
                      _ageCtrl.text = age.toString();
                    }
                  }),
                  style: ElevatedButton.styleFrom(shape: const CircleBorder(), padding: const EdgeInsets.all(12)),
                  child: const Icon(Icons.remove),
                ),
                ElevatedButton(
                  onPressed: () => setState(() {
                    if (age < 120) {
                      age++;
                      _ageCtrl.text = age.toString();
                    }
                  }),
                  style: ElevatedButton.styleFrom(shape: const CircleBorder(), padding: const EdgeInsets.all(12)),
                  child: const Icon(Icons.add),
                ),
                _numberInput(ctrl: _ageCtrl, label: 'Age', errorText: _ageError, onChanged: (v) {
                  final a = int.tryParse(v);
                  setState(() {
                    if (v.isEmpty) {
                      _ageError = 'Enter age';
                    } else if (a == null) {
                      _ageError = 'Invalid number';
                    } else if (a < 1 || a > 120) {
                      _ageError = 'Must be 1–120';
                    } else {
                      _ageError = null;
                      age = a;
                    }
                  });
                }),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rightColumn() {
    final bmi = _calcBmi();
    final info = _bmiInfo(bmi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          child: Column(
            children: [
              const Text('Preview', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text('BMI', style: TextStyle(color: Colors.grey[700])),
              const SizedBox(height: 6),
              Text(bmi.toStringAsFixed(1), style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: info['color'])),
              const SizedBox(height: 6),
              Text(info['label'], style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Text(info['advice'], textAlign: TextAlign.center),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text('Tips', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              SizedBox(height: 8),
              Text('• Keep hydrated and eat balanced meals.'),
              SizedBox(height: 6),
              Text('• Combine cardio and strength training.'),
              SizedBox(height: 6),
              Text('• Sleep well and manage stress.'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: OutlinedButton.icon(
            onPressed: _showResult,
            icon: const Icon(Icons.check),
            label: const Text('Show Full Result'),
          ),
        ),
      ],
    );
  }
}
