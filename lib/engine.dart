import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'engine.dart';

void main() => runApp(const SmartCalcApp());

ThemeData _theme(Brightness b) => ThemeData(
      useMaterial3: true,
      brightness: b,
      colorSchemeSeed: const Color(0xFFFF6B35),
      scaffoldBackgroundColor:
          b == Brightness.dark ? const Color(0xFF0E0F13) : const Color(0xFFF5F3F0),
    );

class SmartCalcApp extends StatelessWidget {
  const SmartCalcApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Smart Calc',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: const CalcPage(),
      );
}

class CalcPage extends StatefulWidget {
  const CalcPage({super.key});
  @override
  State<CalcPage> createState() => _CalcPageState();
}

class _CalcPageState extends State<CalcPage> {
  static const ops = {'+', '−', '×', '÷', '^'};
  static const funcs = ['sin', 'cos', 'tan', 'ln', 'log', '√'];
  static const basic = [
    ['C', '(', ')', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['⌫', '0', '.', '='],
  ];
  static const sci = [
    ['sin', 'cos', 'tan', 'DEG'],
    ['ln', 'log', '√', '^'],
    ['π', 'e', '!', '%'],
    ['(', ')', 'x²', '⌫'],
    ['C', '1/x', 'Ans', '='],
  ];

  String expr = '';
  String preview = '';
  String ans = '0';
  bool deg = true;
  bool fresh = false;
  bool err = false;
  int page = 0;
  List<String> history = [];
  final pc = PageController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() => history = prefs.getStringList('history') ?? []);
    } catch (_) {}
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList('history', history);
    } catch (_) {}
  }

  void _press(String k) {
    HapticFeedback.selectionClick();
    setState(() {
      err = false;
      _apply(k);
      _updatePreview();
    });
  }

  void _apply(String k) {
    switch (k) {
      case 'C':
        expr = '';
        fresh = false;
        return;
      case '⌫':
        fresh = false;
        final m = RegExp(r'(sin|cos|tan|ln|log|√)\($').firstMatch(expr);
        if (m != null) {
          expr = expr.substring(0, m.start);
        } else if (expr.isNotEmpty) {
          expr = expr.substring(0, expr.length - 1);
        }
        return;
      case '=':
        _equals();
        return;
      case 'DEG':
        deg = !deg;
        return;
    }
    var t = k;
    if (k == 'x²') t = '^2';
    if (k == '1/x') t = '^(−1)';
    if (k == 'Ans') t = ans;
    if (funcs.contains(k)) t = '$k(';
    final continues = ops.contains(k) || k == '%' || k == '!' || k == 'x²' || k == '1/x';
    if (fresh && !continues) expr = '';
    fresh = false;
    if (ops.contains(k) && expr.isEmpty) {
      if (k == '−') expr = '−';
      return;
    }
    if (ops.contains(k) && expr.isNotEmpty && ops.contains(expr[expr.length - 1])) {
      expr = expr.substring(0, expr.length - 1) + t;
      return;
    }
    expr += t;
  }

  void _equals() {
    if (expr.isEmpty) return;
    try {
      final r = Engine.fmt(Engine.eval(expr, deg: deg));
      history.insert(0, '$expr=$r');
      if (history.length > 100) history.removeLast();
      _save();
      ans = r;
      expr = r;
      fresh = true;
    } catch (_) {
      err = true;
    }
  }

  void _updatePreview() {
    if (fresh || expr.isEmpty) {
      preview = '';
      return;
    }
    try {
      preview = Engine.fmt(Engine.eval(expr, deg: deg));
    } catch (_) {
      preview = '';
    }
  }

  void _showHistory() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.6,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              const Text('History', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton(
                onPressed: () {
                  setState(() => history = []);
                  _save();
                  Navigator.pop(ctx);
                },
                child: const Text('Clear'),
              ),
            ]),
          ),
          Expanded(
            child: history.isEmpty
                ? const Center(child: Text('No history yet'))
                : ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (_, i) {
                      final e = history[i];
                      final at = e.lastIndexOf('=');
                      final ex = e.substring(0, at);
                      final res = e.substring(at + 1);
                      return ListTile(
                        title: Text(ex, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16)),
                        subtitle: Text('= $res',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                fontSize: 22,
                                color: Theme.of(ctx).colorScheme.primary)),
                        onTap: () {
                          setState(() {
                            expr = ex;
                            fresh = false;
                            _updatePreview();
                          });
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _key(String k) {
    final cs = Theme.of(context).colorScheme;
    Color bg = cs.surfaceContainerHigh;
    Color fg = cs.onSurface;
    if (k == '=') {
      bg = cs.primary;
      fg = cs.onPrimary;
    } else if (ops.contains(k)) {
      bg = cs.primaryContainer;
      fg = cs.onPrimaryContainer;
    } else if (!RegExp(r'^[0-9.]$').hasMatch(k)) {
      bg = cs.secondaryContainer;
      fg = cs.onSecondaryContainer;
    }
    final label = k == 'DEG' ? (deg ? 'DEG' : 'RAD') : k;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () => _press(k),
        onLongPress: k == '⌫' ? () => _press('C') : null,
        child: Center(
          child: k == '⌫'
              ? Icon(Icons.backspace_outlined, color: fg)
              : Text(label,
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w500, color: fg)),
        ),
      ),
    );
  }

  Widget _grid(List<List<String>> rows) => Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: rows
              .map((r) => Expanded(
                    child: Row(
                      children: r
                          .map((k) => Expanded(
                                child: Padding(padding: const EdgeInsets.all(5), child: _key(k)),
                              ))
                          .toList(),
                    ),
                  ))
              .toList(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            flex: 3,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) > 300) _showHistory();
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Row(children: [
                    IconButton(onPressed: _showHistory, icon: const Icon(Icons.history)),
                    const Spacer(),
                    Text(deg ? 'DEG' : 'RAD', style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
                  ]),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: SingleChildScrollView(
                        reverse: true,
                        child: Text(
                          expr.isEmpty ? '0' : expr,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: expr.length > 14 ? 34 : 48,
                            fontWeight: FontWeight.w300,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    err ? 'Invalid expression' : preview,
                    style: TextStyle(fontSize: 28, color: err ? cs.error : cs.primary),
                  ),
                  const SizedBox(height: 4),
                  Text('swipe down for history', style: TextStyle(fontSize: 11, color: cs.outline)),
                ]),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Column(children: [
              Expanded(
                child: PageView(
                  controller: pc,
                  onPageChanged: (i) => setState(() => page = i),
                  children: [_grid(basic), _grid(sci)],
                ),
              ),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 2; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(bottom: 8, left: 3, right: 3),
                    width: page == i ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: page == i ? cs.primary : cs.outlineVariant,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
