/// Mapeo de combinaciones de kit → Stripe Payment Link (TEST mode).
/// ⚠️ MODO PRUEBA — usar tarjeta 4242 4242 4242 4242
/// Para regresar a live, restaurar los links sin el prefijo test_.
/// Formato de clave: '{porciones}_{recetas}'
class StripeService {
  static const _links = {
    '2_3': 'https://buy.stripe.com/test_bJefZa2j09dv5fJ1Kv53O00',
    '2_4': 'https://buy.stripe.com/test_28EbIU5vc1L35fJfBl53O01',
    '2_5': 'https://buy.stripe.com/test_28EcMY7DkdtL23xcp953O02',
    '3_3': 'https://buy.stripe.com/test_7sY8wI0aSexPfUngFp53O03',
    '3_4': 'https://buy.stripe.com/test_9B6fZa4r8blDfUn88T53O04',
    '3_5': 'https://buy.stripe.com/test_fZucMY2j01L30Ztcp953O05',
    '4_3': 'https://buy.stripe.com/test_eVq9AM4r8blDgYr0Gr53O06',
    '4_4': 'https://buy.stripe.com/test_aFa14gaPw61jaA3exh53O07',
    '4_5': 'https://buy.stripe.com/test_fZucMYaPw4XfbE788T53O08',
    '5_3': 'https://buy.stripe.com/test_00w8wI6zg9dveQjgFp53O09',
    '5_4': 'https://buy.stripe.com/test_7sYbIU6zg4Xf6jN60L53O0a',
    '5_5': 'https://buy.stripe.com/test_7sY5kw7DkblDaA33SD53O0b',
  };

  /// Devuelve el Payment Link de Stripe para la combinación dada.
  /// [porciones] y [recetas] deben coincidir con las claves de la tabla.
  static String? getLink(String porciones, int recetas) {
    final key = '${porciones}_$recetas';
    return _links[key];
  }
}
