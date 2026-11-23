import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class CurrencyConverterScreen extends StatefulWidget {
  const CurrencyConverterScreen({super.key});

  @override
  State<CurrencyConverterScreen> createState() => _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends State<CurrencyConverterScreen> {
  final _amountController = TextEditingController(text: '100');
  String _from = 'USD';
  String _to = 'EUR';
  List<String> _codes = ['USD', 'EUR'];
  bool _loadingCodes = true;
  bool _converting = false;
  String? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCodes();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadCodes() async {
    try {
      final rates = await ApiService.instance.exchangeRates();
      final codes = rates.keys.toList()..sort();
      setState(() {
        _codes = codes.isEmpty ? ['USD', 'EUR'] : codes;
        if (!_codes.contains(_from)) _from = _codes.first;
        if (!_codes.contains(_to)) _to = _codes.length > 1 ? _codes[1] : _codes.first;
      });
    } catch (_) {
      // keep the USD/EUR fallback silently — converter still works via /api/convert_currency
    } finally {
      if (mounted) setState(() => _loadingCodes = false);
    }
  }

  Future<void> _convert() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null) {
      setState(() => _error = 'Enter a valid amount');
      return;
    }
    setState(() {
      _converting = true;
      _error = null;
      _result = null;
    });
    try {
      final res = await ApiService.instance.convertCurrency(amount: amount, from: _from, to: _to);
      setState(() => _result = '${res['converted_amount']} $_to');
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _converting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Currency Converter', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 20),
              TextField(
                controller: _amountController,
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _currencyDropdown(value: _from, onChanged: (v) => setState(() => _from = v!), label: 'From')),
                  IconButton(
                    icon: const Icon(Icons.swap_horiz),
                    onPressed: () => setState(() {
                      final tmp = _from;
                      _from = _to;
                      _to = tmp;
                    }),
                  ),
                  Expanded(child: _currencyDropdown(value: _to, onChanged: (v) => setState(() => _to = v!), label: 'To')),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _converting ? null : _convert,
                child: _converting
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Convert'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              if (_result != null) ...[
                const SizedBox(height: 24),
                Center(
                  child: Text(
                    _result!,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _currencyDropdown({required String value, required ValueChanged<String?> onChanged, required String label}) {
    return DropdownButtonFormField<String>(
      initialValue: _codes.contains(value) ? value : null,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      items: _codes.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
      onChanged: _loadingCodes ? null : onChanged,
    );
  }
}
