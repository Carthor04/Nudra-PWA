import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/services/pedido_service.dart';
import 'order_confirmation_screen.dart';
import 'recipe_selection_screen.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  final List<String> recetasNombres;
  final List<String> recetasImagenes;
  final String porciones;
  final int total;
  final Map<String, String> entrega;

  const PaymentScreen({
    super.key,
    required this.recetasNombres,
    required this.recetasImagenes,
    required this.porciones,
    required this.total,
    required this.entrega,
  });

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final _cardNumberController = TextEditingController();
  final _cardNameController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  String _cardNumber = '';
  String _cardName = '';
  String _expiry = '';
  String _cvv = '';
  String _cardType = 'Visa';

  bool _isProcessing = false;
  bool _usingSavedCard = false;
  Map<String, dynamic>? _savedCard;

  @override
  void initState() {
    super.initState();
    _loadSavedCard();
  }

  Future<void> _loadSavedCard() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('paymentMethods')
        .orderBy('addedAt', descending: true)
        .limit(1)
        .get();
    if (snapshot.docs.isNotEmpty && mounted) {
      setState(() {
        _savedCard = snapshot.docs.first.data();
        _usingSavedCard = true; // Usar tarjeta guardada por defecto
      });
    }
  }

  bool get _cardValid => _cardNumber.replaceAll(' ', '').length == 16;

  bool get _expiryValid {
    final parts = _expiry.split('/');
    if (parts.length != 2) return false;
    final month = int.tryParse(parts[0]) ?? 0;
    return month >= 1 && month <= 12 && parts[1].length == 2;
  }

  bool get _cvvValid => _cvv.length >= 3;

  bool get _nameValid => _cardName.trim().isNotEmpty;

  bool get _formValid => _usingSavedCard || (_cardValid && _expiryValid && _cvvValid && _nameValid);

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardNameController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  Future<void> _confirmOrder() async {
    if (!_formValid) return;
    setState(() => _isProcessing = true);

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) return;

      if (!_usingSavedCard) {
        // Guarda método de pago
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('paymentMethods')
            .add({
          'lastFour': _cardNumber.replaceAll(' ', '').substring(12),
          'type': _cardType,
          'name': _cardName,
          'addedAt': FieldValue.serverTimestamp(),
        });
      }

      // Crear pedido
      await PedidoService().crearPedido(
        userId: user.uid,
        recetas: widget.recetasNombres,
        recetasImagenes: widget.recetasImagenes,
        porciones: widget.porciones,
        total: widget.total,
        entrega: widget.entrega,
      );

      // Limpia _cachedRecipes y _initialized
      clearRecipeSelectionCache();

      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => OrderConfirmationScreen(
              recetas: widget.recetasNombres,
              total: widget.total,
              porciones: widget.porciones,
              entrega: widget.entrega,
            ),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al procesar: $e')),
        );
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryDark,
        elevation: 0,
        centerTitle: true,
        title: const Text('Pago Seguro', style: TextStyle(color: AppColors.mint, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Banners
            Container(
              color: Colors.red.shade100,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: Colors.red, size: 24),
                  SizedBox(width: 12),
                  Expanded(child: Text('⚠️ Versión de prueba — ingresa datos no reales', style: TextStyle(color: Colors.red, fontSize: 13, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            Container(
              color: AppColors.mint.withOpacity(0.3),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline, color: AppColors.primaryDark, size: 24),
                  SizedBox(width: 12),
                  Expanded(child: Text('🔒 No se realizará ningún cobro hasta la confirmación del pedido', style: TextStyle(color: AppColors.primaryDark, fontSize: 13, fontWeight: FontWeight.w600))),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Resumen
                  const Text('Resumen del pedido', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.borderInactive)),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...widget.recetasNombres.map((r) => Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• ', style: TextStyle(color: AppColors.primaryDark)),
                                Expanded(child: Text(r, style: const TextStyle(color: AppColors.primaryDark))),
                              ],
                            ),
                          )),
                          const Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total a pagar', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondaryText)),
                              Text('\$${widget.total}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primaryDark)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),
                  const Text('Método de pago', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark, fontSize: 18)),
                  const SizedBox(height: 16),
                  
                  // Tarjeta guardada
                  if (_savedCard != null) ...[
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: _usingSavedCard ? AppColors.primaryAccent : AppColors.borderInactive, width: _usingSavedCard ? 2 : 0.5),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(Icons.credit_card, color: AppColors.primaryAccent),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${_savedCard!['type']} •••• ${_savedCard!['lastFour']}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                                  Text(_savedCard!['name'] ?? '', style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                                ],
                              ),
                            ),
                            Switch(
                              value: _usingSavedCard,
                              activeColor: AppColors.primaryAccent,
                              onChanged: (val) => setState(() => _usingSavedCard = val),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _usingSavedCard ? 'Usando tarjeta guardada' : 'Ingresando nueva tarjeta',
                      style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (!_usingSavedCard) ...[
                    // Selector de tipo de tarjeta
                    Row(
                      children: [
                        _buildCardTypeChip('Visa'),
                        const SizedBox(width: 8),
                        _buildCardTypeChip('Mastercard'),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Campos
                    TextFormField(
                      controller: _cardNumberController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(16),
                        _CardNumberFormatter(),
                      ],
                      onChanged: (val) => setState(() => _cardNumber = val),
                      decoration: InputDecoration(
                        labelText: 'Número de tarjeta',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.credit_card),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _cardNameController,
                      onChanged: (val) => setState(() => _cardName = val),
                      decoration: InputDecoration(
                        labelText: 'Nombre en la tarjeta',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _expiryController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(4),
                              _ExpiryFormatter(),
                            ],
                            onChanged: (val) => setState(() => _expiry = val),
                            decoration: InputDecoration(
                              labelText: 'MM/AA',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              prefixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _cvvController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(3),
                            ],
                            onChanged: (val) => setState(() => _cvv = val),
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: 'CVV',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              prefixIcon: const Icon(Icons.lock_outline, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: _formValid && !_isProcessing ? _confirmOrder : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _formValid ? AppColors.cta : AppColors.borderInactive,
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isProcessing
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Confirmar pedido', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardTypeChip(String type) {
    final isSelected = _cardType == type;
    return ChoiceChip(
      label: Text(type),
      selected: isSelected,
      onSelected: (val) {
        if (val) setState(() {
          _cardType = type;
        });
      },
      selectedColor: AppColors.primaryAccent.withOpacity(0.2),
      backgroundColor: Colors.white,
      side: BorderSide(color: isSelected ? AppColors.primaryAccent : AppColors.borderInactive),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primaryDark : AppColors.secondaryText,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      showCheckmark: false,
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    if (newValue.selection.baseOffset == 0) return newValue;
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex % 4 == 0 && nonZeroIndex != text.length) buffer.write(' ');
    }
    var string = buffer.toString();
    return newValue.copyWith(text: string, selection: TextSelection.collapsed(offset: string.length));
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var text = newValue.text;
    if (newValue.selection.baseOffset == 0) return newValue;
    var buffer = StringBuffer();
    for (int i = 0; i < text.length; i++) {
      buffer.write(text[i]);
      var nonZeroIndex = i + 1;
      if (nonZeroIndex == 2 && nonZeroIndex != text.length) buffer.write('/');
    }
    var string = buffer.toString();
    return newValue.copyWith(text: string, selection: TextSelection.collapsed(offset: string.length));
  }
}
