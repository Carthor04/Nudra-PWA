/**
 * seed_recetas.js
 * Sube el catálogo de recetas a Firestore.
 *
 * Requisitos:
 *   npm install firebase-admin
 *
 * Uso:
 *   1. Descarga serviceAccountKey.json desde:
 *      Firebase Console → Project Settings → Service Accounts → Generate new private key
 *   2. Coloca serviceAccountKey.json en esta misma carpeta /seed
 *   3. node seed_recetas.js
 *
 * Para limpiar la colección antes de subir, cambia CLEAR_BEFORE_SEED a true.
 */

const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

const CLEAR_BEFORE_SEED = true;

admin.initializeApp({ credential: admin.credential.cert(serviceAccount) });
const db = admin.firestore();

// ─────────────────────────────────────────────
// CATÁLOGO — 18 recetas (base: 2 porciones)
// ─────────────────────────────────────────────
const recetas = [
  // ──────────────── 1 ────────────────
  {
    titulo: 'Tacos al pastor con piña',
    descripcion: 'Tacos de cerdo ricamente especiados con un toque dulce y tropical de salsa de piña fresca.',
    porcionesBase: 2,
    ingredientes: [
      'mezcla de especias southwest', 'cebolla', 'lima', 'tortillas de harina',
      'cilantro', 'piña', 'crema agria', 'pimiento verde largo', 'carne molida de cerdo',
    ],
    ingredientesDetalle: [
      { nombre: 'Mezcla de especias southwest', cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Cebolla',                      cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Lima',                          cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Tortillas de harina',           cantidad: 6,    unidad: 'piezas' },
      { nombre: 'Cilantro',                      cantidad: 0.25, unidad: 'oz' },
      { nombre: 'Piña',                          cantidad: 4,    unidad: 'oz' },
      { nombre: 'Crema agria',                   cantidad: 1.5,  unidad: 'cucharada' },
      { nombre: 'Pimiento verde largo',           cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Carne molida de cerdo',         cantidad: 15,   unidad: 'oz' },
    ],
    pasos: [
      'Lavar y secar los productos frescos. Escurrir la piña reservando el jugo; picar la piña finamente. Cortar la cebolla en rodajas finas y picar un poco hasta obtener 1 cucharada. Picar el cilantro, cortar la lima en cuartos y el pimiento verde en tiras.',
      'En un tazón pequeño, combinar la piña, la cebolla picada, la mitad del cilantro y un chorrito de jugo de lima. Salpimentar al gusto.',
      'Calentar aceite en una sartén grande a fuego medio-alto. Cocinar la cebolla en rodajas y el pimiento hasta que se doren ligeramente (3-4 minutos). Salpimentar y reducir a fuego medio.',
      'Agregar el cerdo y la mezcla de especias a la sartén. Cocinar desmenuzando la carne hasta que se dore (4-6 minutos). Incorporar el jugo de piña; cocinar hasta que espese (1-2 minutos). Retirar del fuego e integrar el cilantro restante.',
      'Mientras se cocina el cerdo, envolver las tortillas en papel toalla húmedo y calentar en el microondas por 30 segundos hasta que estén flexibles.',
      'Dividir las tortillas en platos y rellenar con la mezcla de cerdo. Cubrir con la salsa de piña y una porción de crema agria. Servir con rodajas de lima adicionales.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 20, caloriasXPorcion: 910,
    dietType: 'alto-proteina',
    alergenos: ['gluten', 'soya', 'lacteos'],
    dificultad: 'facil',
    nutritionTags: ['alto-proteina', 'estilo-tex-mex', 'rico-en-fibra'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524968/receta01_taco_pastor_pina_p51run.jpg', active: true,
  },

  // ──────────────── 2 ────────────────
  {
    titulo: 'Panini italiano de mozzarella',
    descripcion: 'Un panini italiano clásico con calabacín dorado, queso derretido y una salsa cremosa de albahaca.',
    porcionesBase: 2,
    ingredientes: [
      'papas yukon gold', 'sazonador italiano', 'calabacín', 'pan ciabatta',
      'albahaca', 'tomates deshidratados', 'ajo en polvo', 'mayonesa', 'crema agria', 'queso mozzarella',
    ],
    ingredientesDetalle: [
      { nombre: 'Papas Yukon Gold',       cantidad: 12,   unidad: 'oz' },
      { nombre: 'Sazonador italiano',     cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Calabacín',             cantidad: 0.5,  unidad: 'pieza' },
      { nombre: 'Panes ciabatta',        cantidad: 2,    unidad: 'piezas' },
      { nombre: 'Albahaca',              cantidad: 0.25, unidad: 'oz' },
      { nombre: 'Tomates deshidratados', cantidad: 1.5,  unidad: 'oz' },
      { nombre: 'Ajo en polvo',          cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Mayonesa',              cantidad: 4,    unidad: 'cucharada' },
      { nombre: 'Crema agria',           cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Queso mozzarella',      cantidad: 0.5,  unidad: 'taza' },
      { nombre: 'Sal kosher',            cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',        cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Aceite vegetal',        cantidad: 4,    unidad: 'cucharadita' },
      { nombre: 'Aceite de oliva',       cantidad: 1,    unidad: 'cucharadita' },
    ],
    pasos: [
      'Precalentar el horno a 230°C. Cortar las papas en cuñas de 1 cm de grosor. Mezclar en una bandeja para hornear con aceite, la mitad del sazonador italiano, sal y pimienta. Hornear en la rejilla superior por 20-25 minutos.',
      'Mientras las papas se hornean, cortar el calabacín en rodajas de ½ cm. Picar finamente las hojas de albahaca y los tomates deshidratados. Cortar los panes ciabatta por la mitad.',
      'Mezclar el calabacín en un tazón con aceite de oliva, la mitad del ajo en polvo, el resto del sazonador italiano, sal y pimienta. Calentar aceite en una sartén grande a fuego medio-alto y cocinar el calabacín en una sola capa hasta que esté dorado y tierno (2-4 minutos por lado). Limpiar la sartén.',
      'En un tazón pequeño, preparar la salsa de albahaca combinando la mayonesa, la crema agria, la albahaca picada y el resto del ajo en polvo. Sazonar con sal y pimienta.',
      'Untar la salsa de albahaca en las caras internas de la ciabatta. Rellenar con mozzarella, tomates deshidratados y rodajas de calabacín.',
      'Calentar aceite en la sartén a fuego medio. Añadir los sándwiches y presionar con una espátula o sartén pesada. Cocinar hasta que el pan esté tostado y el queso se derrita (2-4 minutos por lado). Cortar en diagonal y servir con las papas.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 20, caloriasXPorcion: 850,
    dietType: 'vegetariano',
    alergenos: ['gluten', 'lacteos', 'huevo'],
    dificultad: 'media',
    nutritionTags: ['vegetariano', 'favorito-de-todos', 'rico-en-sabor'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524969/receta02_panini_italiano_mozzarella_qgadqx.jpg', active: true,
  },

  // ──────────────── 3 ────────────────
  {
    titulo: 'Hamburguesas frita cubana',
    descripcion: 'Una hamburguesa inspirada en Cuba con cebollas crujientes, salsa mayo-catsup y camotes cítricos.',
    porcionesBase: 2,
    ingredientes: [
      'panes de papa', 'lima', 'tomate', 'orégano seco', 'mezcla para ensalada de col',
      'ketchup', 'cebollines', 'comino', 'ajo en polvo', 'mayonesa',
      'sazonador para papas', 'camotes', 'carne molida de res', 'cebollas fritas crujientes',
    ],
    ingredientesDetalle: [
      { nombre: 'Panes de papa',              cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Lima',                        cantidad: 1,   unidad: 'pieza' },
      { nombre: 'Tomate',                      cantidad: 1,   unidad: 'pieza' },
      { nombre: 'Orégano seco',               cantidad: 1,   unidad: 'cucharadita' },
      { nombre: 'Mezcla para ensalada de col', cantidad: 4,   unidad: 'oz' },
      { nombre: 'Ketchup',                     cantidad: 1,   unidad: 'sobre' },
      { nombre: 'Cebollines',                  cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Comino',                      cantidad: 1,   unidad: 'cucharadita' },
      { nombre: 'Ajo en polvo',               cantidad: 1,   unidad: 'cucharadita' },
      { nombre: 'Mayonesa',                    cantidad: 4,   unidad: 'cucharada' },
      { nombre: 'Sazonador para papas',        cantidad: 1,   unidad: 'cucharada' },
      { nombre: 'Camotes',                     cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Carne molida de res',         cantidad: 10,  unidad: 'oz' },
      { nombre: 'Cebollas fritas crujientes',  cantidad: 1,   unidad: 'sobre' },
      { nombre: 'Sal kosher',                  cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Pimienta negra',              cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Azúcar',                      cantidad: 1,   unidad: 'pizca' },
    ],
    pasos: [
      'Precalentar el horno a 230°C. Cortar los camotes en cuñas de 1 cm. Mezclar en una bandeja para hornear con aceite, la mitad del sazonador para papas, sal y pimienta. Hornear por 20-22 minutos.',
      'Cortar los cebollines separando las partes blancas de las verdes. Rallar la cáscara de la lima y cortarla en cuartos. Cortar el tomate en rodajas.',
      'En un tazón pequeño, mezclar el ketchup con la mitad de la mayonesa para la salsa. En un tazón mediano, mezclar la col, los verdes de cebollín, el resto de la mayonesa, jugo de media lima, una pizca de azúcar, sal y pimienta.',
      'En un tazón grande, combinar la carne de res, las partes blancas de cebollín, el ajo en polvo, la mitad del comino, la mitad del orégano, el resto del sazonador para papas y jugo de un cuarto de lima. Formar dos hamburguesas y cocinarlas en una sartén con aceite a fuego medio-alto por 3-5 minutos por lado. Tostar los panes.',
      'Al retirar los camotes del horno, mezclarlos con la ralladura de lima y sal al gusto.',
      'Untar la base de los panes con la salsa mayo-catsup. Armar las hamburguesas con la carne, tomate y cebollas crujientes. Servir con la ensalada de col y los camotes.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 20, caloriasXPorcion: 1180,
    dietType: 'alto-proteina',
    alergenos: ['gluten', 'soya', 'huevo'],
    dificultad: 'facil',
    nutritionTags: ['alto-proteina', 'estilo-cubano', 'cena-rapida'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524962/receta03_hamburguesa_frita_cubana_elq8sn.jpg', active: true,
  },

  // ──────────────── 4 ────────────────
  {
    titulo: 'Chuletas de cerdo al romero balsámico',
    descripcion: 'Chuletas de cerdo jugosas bañadas en una reducción balsámica con romero, acompañadas de brócoli asado y pan de ajo.',
    porcionesBase: 2,
    ingredientes: [
      'floretes de brócoli', 'romero', 'demi-baguette', 'chuletas de cerdo',
      'concentrado de caldo de pollo', 'vinagre balsámico', 'mantequilla de ajo y hierbas',
      'aceite vegetal', 'azúcar', 'sal kosher', 'pimienta negra',
    ],
    ingredientesDetalle: [
      { nombre: 'Floretes de brócoli',            cantidad: 8,    unidad: 'oz' },
      { nombre: 'Romero',                          cantidad: 0.25, unidad: 'oz' },
      { nombre: 'Demi-baguette',                  cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Chuletas de cerdo',              cantidad: 10,   unidad: 'oz' },
      { nombre: 'Concentrado de caldo de pollo',  cantidad: 1,    unidad: 'sobre' },
      { nombre: 'Vinagre balsámico',              cantidad: 5,    unidad: 'cucharadita' },
      { nombre: 'Mantequilla de ajo y hierbas',   cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Aceite vegetal',                  cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Azúcar',                          cantidad: 2,    unidad: 'cucharadita' },
      { nombre: 'Sal kosher',                      cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',                  cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 220°C. Cortar el brócoli en trozos del tamaño de un bocado si es necesario. Mezclar en una bandeja para hornear con un chorrito de aceite, sal y pimienta. Hornear en la rejilla superior hasta que esté tierno y dorado, de 15 a 20 minutos.',
      'Separar las hojas de romero de los tallos y picarlas finamente hasta obtener 1 cucharadita. Secar el cerdo con toallas de papel y sazonar por ambos lados con sal y pimienta.',
      'Calentar un chorrito de aceite en una sartén grande a fuego medio-alto. Cocinar el cerdo hasta que esté dorado y bien cocido, de 4 a 6 minutos por lado. Transferir a una tabla de cortar y dejar reposar; limpiar la sartén.',
      'En la misma sartén, calentar un poco de aceite a fuego medio-alto. Añadir el romero picado y cocinar hasta que suelte su aroma (30 segundos). Incorporar el concentrado de caldo, el vinagre, ¼ de taza de agua y 2 cucharaditas de azúcar. Cocinar a fuego lento hasta que la salsa se reduzca ligeramente, de 3 a 4 minutos. Sazonar con abundante pimienta.',
      'Apagar el fuego e incorporar la mitad de la mantequilla de ajo y hierbas hasta que se derrita.',
      'Cortar la baguette por la mitad a lo largo y tostar. Untar las caras internas con el resto de la mantequilla de ajo y sazonar con sal y pimienta. Cortar el cerdo en rebanadas finas.',
      'Servir el cerdo junto con el pan de ajo y el brócoli. Bañar la carne con la salsa de reducción balsámica y romero.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 20, caloriasXPorcion: 560,
    dietType: 'balanceado',
    alergenos: ['soya', 'gluten', 'lacteos'],
    dificultad: 'facil',
    nutritionTags: ['rico-en-proteina', 'bajo-en-calorias', 'clasico'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524962/receta04_chuleta_cerdo_romero_atfli0.jpg', active: true,
  },

  // ──────────────── 5 ────────────────
  {
    titulo: 'Barramundi ahumado con mantequilla tostada',
    descripcion: 'Filetes de barramundi ahumados con pimentón, servidos con puré cremoso y brócoli asado con mantequilla tostada.',
    porcionesBase: 2,
    ingredientes: [
      'concentrado de caldo vegetal', 'crema agria', 'papas', 'limón',
      'barramundi', 'pimentón ahumado', 'cebollines', 'brócoli', 'mantequilla',
    ],
    ingredientesDetalle: [
      { nombre: 'Concentrado de caldo vegetal', cantidad: 1,    unidad: 'sobre' },
      { nombre: 'Crema agria',                  cantidad: 1.5,  unidad: 'cucharada' },
      { nombre: 'Papas',                         cantidad: 12,   unidad: 'oz' },
      { nombre: 'Limón',                         cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Barramundi',                    cantidad: 10,   unidad: 'oz' },
      { nombre: 'Pimentón ahumado',             cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Cebollines',                    cantidad: 2,    unidad: 'piezas' },
      { nombre: 'Brócoli',                       cantidad: 0.5,  unidad: 'pieza' },
      { nombre: 'Mantequilla',                   cantidad: 3,    unidad: 'cucharada' },
      { nombre: 'Aceite vegetal',                cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Sal kosher',                    cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',               cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 220°C. Lavar y secar los productos. Cortar las papas en trozos de 1 cm. Cortar los cebollines separando las partes blancas de las verdes. Rallar la cáscara del limón y cortarlo en cuartos.',
      'Cocinar las papas en una olla con el concentrado de caldo vegetal y agua con sal hasta que estén tiernas (15-20 min). Reservar ½ taza del agua de cocción, escurrir y machacar con crema agria y 1 cucharada de mantequilla.',
      'Mientras se cocinan las papas, cortar el brócoli en trozos pequeños. Mezclar en una bandeja para hornear con aceite, sal y pimienta. Rostizar en la rejilla superior hasta que esté dorado y crujiente (15-20 min).',
      'Secar el barramundi, frotar con aceite y sazonar con sal, pimienta y el pimentón ahumado por el lado de la carne. Calentar aceite en una sartén a fuego medio-alto; cocinar el pescado con la piel hacia abajo por 3 minutos. Transferir a otra bandeja y terminar la cocción en el horno (10-12 min).',
      'En la misma sartén, calentar 2 cucharadas de mantequilla y las partes blancas del cebollín a fuego medio. Mover constantemente hasta que la mantequilla esté espumosa y con motas color ámbar. Apagar el fuego, añadir jugo de limón, ralladura, sal y pimienta.',
      'Servir el puré de papas, el pescado y el brócoli. Bañar con la mantequilla tostada y decorar con los verdes del cebollín.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 25, caloriasXPorcion: 670,
    dietType: 'alto-proteina',
    alergenos: ['lacteos'],
    dificultad: 'media',
    nutritionTags: ['alto-proteina', 'bajo-en-sodio', 'rico-en-fibra'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524962/receta05_Barramundi_ahumado_yuega2.jpg', active: true,
  },

  // ──────────────── 6 ────────────────
  {
    titulo: 'Linguine al limón con coles de Bruselas',
    descripcion: 'Pasta cremosa con coles de Bruselas ralladas, terminada con panko tostado al ajo y un toque cítrico de limón.',
    porcionesBase: 2,
    ingredientes: [
      'queso crema', 'pasta linguine', 'queso parmesano', 'pan rallado panko',
      'hojuelas de chile', 'concentrado de roux de queso', 'coles de bruselas',
      'limón', 'mantequilla de ajo y hierbas', 'cebollines',
    ],
    ingredientesDetalle: [
      { nombre: 'Queso crema',                   cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Pasta linguine',                 cantidad: 6,    unidad: 'oz' },
      { nombre: 'Queso parmesano',               cantidad: 3,    unidad: 'cucharada' },
      { nombre: 'Pan rallado panko',             cantidad: 0.25, unidad: 'taza' },
      { nombre: 'Hojuelas de chile',             cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Concentrado de roux de queso',  cantidad: 1,    unidad: 'oz' },
      { nombre: 'Coles de Bruselas',             cantidad: 8,    unidad: 'oz' },
      { nombre: 'Limón',                          cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Mantequilla de ajo y hierbas',  cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Cebollines',                    cantidad: 2,    unidad: 'piezas' },
      { nombre: 'Mantequilla',                   cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Aceite de oliva',               cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Sal kosher',                    cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',               cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Hervir una olla grande con agua con sal. Lavar y secar los productos. Cortar los cebollines en rodajas finas, separando blancos de verdes. Rallar la cáscara del limón y cortarlo en cuartos. Cortar las coles de Bruselas por la mitad a lo largo y luego rebanar finamente en tiras.',
      'Cocinar el linguine en el agua hirviendo hasta que esté al dente (9-11 min). Reservar 1½ tazas del agua de cocción antes de escurrir.',
      'En una sartén grande, derretir 1 cucharada de mantequilla a fuego medio-alto. Agregar el panko y cocinar revolviendo hasta que esté dorado (2-3 min). Mezclar con los blancos del cebollín, sal y pimienta. Transferir a un tazón y limpiar la sartén.',
      'Calentar aceite de oliva en la misma sartén. Cocinar las coles de Bruselas con sal y pimienta hasta que estén suaves (4-6 min). Añadir una pizca de hojuelas de chile al final.',
      'En la olla vacía de la pasta, calentar a fuego medio el roux de queso con 1 taza del agua reservada. Batir hasta espesar (2-3 min). Reducir a fuego bajo e incorporar el queso crema hasta que se derrita.',
      'Agregar el linguine, las coles de Bruselas, la mantequilla de ajo, el parmesano, los verdes del cebollín, la mitad de la ralladura de limón y jugo de limón al gusto. Mezclar hasta que la pasta esté cremosa, añadiendo más agua de cocción si es necesario.',
      'Servir la pasta decorada con el panko tostado, el resto de la ralladura de limón y hojuelas de chile opcionales.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 25, caloriasXPorcion: 720,
    dietType: 'vegetariano',
    alergenos: ['gluten', 'lacteos'],
    dificultad: 'media',
    nutritionTags: ['vegetariano', 'rico-en-fibra', 'cena-con-pasta'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524964/receta06_linguini_limon_v7dkbj.jpg', active: true,
  },

  // ──────────────── 7 ────────────────
  {
    titulo: 'Panini de doble pimiento rojo',
    descripcion: 'Un sándwich tostado irresistible con pimientos carbonizados, mozzarella derretida y crema de pimiento rojo ahumado.',
    porcionesBase: 2,
    ingredientes: [
      'crema de pimiento rojo ahumado', 'queso mozzarella', 'sazonador italiano',
      'pan de masa madre', 'pimiento morrón', 'cebolla roja', 'papas', 'calabacín', 'mayonesa', 'ajo en polvo',
    ],
    ingredientesDetalle: [
      { nombre: 'Crema de pimiento rojo ahumado', cantidad: 4,    unidad: 'cucharada' },
      { nombre: 'Queso mozzarella',               cantidad: 0.5,  unidad: 'taza' },
      { nombre: 'Sazonador italiano',             cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Pan de masa madre',              cantidad: 4,    unidad: 'rebanadas' },
      { nombre: 'Pimiento morrón',                cantidad: 0.5,  unidad: 'pieza' },
      { nombre: 'Cebolla roja',                   cantidad: 0.5,  unidad: 'pieza' },
      { nombre: 'Papas',                           cantidad: 12,   unidad: 'oz' },
      { nombre: 'Calabacín',                      cantidad: 0.5,  unidad: 'pieza' },
      { nombre: 'Mayonesa',                        cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Ajo en polvo',                   cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Aceite de oliva',                cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Aceite vegetal',                 cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Sal kosher',                     cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',                 cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 230°C. Cortar las papas en cuñas de 1 cm. Mezclar en una mitad de una bandeja para hornear con aceite, la mitad del sazonador italiano, sal y pimienta. Hornear por 10 minutos.',
      'Cortar la cebolla en rodajas de 1 cm, el pimiento en tiras y el calabacín en rodajas de ½ cm. Mezclar la cebolla y el pimiento con aceite de oliva, sal y pimienta. Añadir a la bandeja con las papas y hornear de 10 a 15 minutos más.',
      'Sazonar el calabacín con aceite, sal y pimienta. Cocinar en una sartén con aceite a fuego medio-alto hasta que dore, de 2 a 4 minutos por lado. Retirar y limpiar la sartén.',
      'En un tazón pequeño, mezclar la mayonesa, la mitad del ajo en polvo, el resto del sazonador italiano y un chorrito de aceite de oliva. Sazonar con sal y pimienta para el ajoaceite.',
      'Untar la mitad de las rebanadas de pan con el ajoaceite y la otra mitad con la crema de pimiento rojo ahumado. Rellenar con capas uniformes de mozzarella, pimiento, cebolla y calabacín. Cerrar los sándwiches.',
      'Calentar aceite en la sartén a fuego medio. Tostar los sándwiches presionando con una espátula o sartén pesada hasta que el pan esté dorado y el queso se derrita, de 2 a 4 minutos por lado.',
      'Cortar el panini en diagonal y servir con las cuñas de papa y el ajoaceite restante para dipear.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 20, caloriasXPorcion: 770,
    dietType: 'vegetariano',
    alergenos: ['gluten', 'lacteos', 'huevo', 'soya'],
    dificultad: 'media',
    nutritionTags: ['vegetariano', 'rico-en-fibra', 'estilo-panini'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524964/receta07_panini_pimiento_rojo_aa2snc.jpg', active: true,
  },

  // ──────────────── 8 ────────────────
  {
    titulo: 'Tazones de burrito con pollo',
    descripcion: 'Un tazón vibrante con pollo jugoso, pimientos tatemados y arroz al cilantro con lima.',
    porcionesBase: 2,
    ingredientes: [
      'cebolla roja', 'crema de pimiento rojo ahumado', 'cilantro', 'pollo (carne oscura)',
      'pimiento verde largo', 'tomate', 'lima', 'arroz jazmín', 'pasta tex-mex', 'mantequilla',
    ],
    ingredientesDetalle: [
      { nombre: 'Arroz jazmín',                   cantidad: 0.5, unidad: 'taza' },
      { nombre: 'Pollo (carne oscura) en cubos',  cantidad: 10,  unidad: 'oz' },
      { nombre: 'Pimiento verde largo',            cantidad: 1,   unidad: 'pieza' },
      { nombre: 'Cebolla roja',                    cantidad: 0.5, unidad: 'pieza' },
      { nombre: 'Tomate',                          cantidad: 0.5, unidad: 'pieza' },
      { nombre: 'Cilantro',                        cantidad: 0.25,unidad: 'oz' },
      { nombre: 'Crema de pimiento rojo ahumado', cantidad: 2,   unidad: 'cucharada' },
      { nombre: 'Pasta tex-mex',                  cantidad: 0.5, unidad: 'sobre' },
      { nombre: 'Lima',                            cantidad: 0.5, unidad: 'pieza' },
      { nombre: 'Mantequilla',                     cantidad: 1,   unidad: 'cucharada' },
      { nombre: 'Aceite vegetal',                  cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Sal kosher',                      cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Pimienta negra',                 cantidad: 0,   unidad: 'al gusto' },
    ],
    pasos: [
      'En una olla pequeña, combinar el arroz, ¾ de taza de agua y una pizca de sal. Hervir, luego tapar y reducir a fuego bajo. Cocinar hasta que el arroz esté tierno, de 15 a 18 minutos. Mantener tapado fuera del fuego.',
      'Lavar y secar los productos. Picar finamente el tomate. Cortar la cebolla en trozos de 1 cm; picar una parte hasta obtener 1 cucharada. Rallar la cáscara de la lima y cortarla en cuartos. Despepitar y cortar el pimiento verde en trozos de 1 cm. Picar el cilantro.',
      'En un tazón pequeño, combinar el tomate, la cebolla picada y el jugo de media lima; sazonar con sal para crear la salsa. En otro tazón, mezclar la crema de pimiento rojo ahumado con agua (1 cucharadita a la vez) hasta que tenga consistencia para rociar.',
      'Calentar un chorrito grande de aceite en una sartén mediana a fuego medio-alto. Agregar el pimiento verde y los trozos de cebolla; sazonar con sal. Cocinar, revolviendo ocasionalmente, hasta que se ablanden y doren ligeramente, de 7 a 9 minutos. Transferir a un plato.',
      'En la misma sartén, calentar otro chorrito de aceite a fuego medio-alto. Agregar el pollo y una pizca grande de sal. Cocinar de 4 a 6 minutos hasta que dore. Incorporar la pasta tex-mex y ¼ de taza de agua. Cocinar a fuego lento hasta que espese y el pollo esté bien cocido, de 1 a 2 minutos más.',
      'Esponjar el arroz con un tenedor; incorporar 1 cucharada de mantequilla, la ralladura de lima y la mitad del cilantro. Sazonar con sal y pimienta.',
      'Dividir el arroz en tazones y cubrir con los vegetales, el pollo con su salsa, la salsa de tomate, la crema y el cilantro restante. Servir con rodajas de lima al lado.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 15, caloriasXPorcion: 570,
    dietType: 'alto-proteina',
    alergenos: ['lacteos'],
    dificultad: 'facil',
    nutritionTags: ['alto-proteina', 'estilo-tex-mex', 'bajo-en-calorias'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524964/receta08_tazon_burrito_pollo_oskftv.jpg', active: true,
  },

  // ──────────────── 9 ────────────────
  {
    titulo: 'Ravioles de langosta con camarones',
    descripcion: 'Elegantes almohadillas de pasta rellenas de langosta y ricotta, acompañadas de camarones en una salsa cremosa de tomate.',
    porcionesBase: 2,
    ingredientes: [
      'cebollines', 'limón', 'camarones', 'pan rallado panko', 'ravioles de langosta',
      'sazonador italiano', 'pasta de tomate', 'queso crema', 'crema agria', 'queso parmesano',
    ],
    ingredientesDetalle: [
      { nombre: 'Cebollines',           cantidad: 2,    unidad: 'piezas' },
      { nombre: 'Limón',                cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Camarones',            cantidad: 10,   unidad: 'oz' },
      { nombre: 'Pan rallado panko',    cantidad: 0.25, unidad: 'taza' },
      { nombre: 'Ravioles de langosta', cantidad: 9,    unidad: 'oz' },
      { nombre: 'Sazonador italiano',   cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Pasta de tomate',      cantidad: 1.5,  unidad: 'oz' },
      { nombre: 'Queso crema',          cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Crema agria',          cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Queso parmesano',      cantidad: 0.25, unidad: 'taza' },
      { nombre: 'Mantequilla',          cantidad: 3,    unidad: 'cucharada' },
      { nombre: 'Aceite de oliva',      cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Sal kosher',           cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',      cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Hervir una olla grande con agua con sal. Lavar y secar los productos. Cortar los cebollines en rodajas finas, separando blancos de verdes. Rallar la cáscara del limón y cortarlo en cuartos. Enjuagar los camarones y secarlos con papel toalla.',
      'Calentar aceite de oliva en una sartén grande a fuego medio-alto. Cocinar el panko revolviendo hasta que esté dorado (3-5 min). Transferir a un tazón pequeño y mezclar con ralladura de limón, sal y pimienta. Limpiar la sartén.',
      'Agregar los ravioles al agua hirviendo y reducir el fuego a bajo. Cocinar suavemente hasta que floten (3-5 min). Reservar ½ taza del agua de cocción y dejar los ravioles en la olla con el agua restante.',
      'Sazonar los camarones con sal, pimienta y la mitad del sazonador italiano. Calentar aceite en la sartén a fuego medio-alto y cocinar los camarones hasta que estén firmes (3-4 min). Reducir a fuego bajo.',
      'Añadir 1 cucharada de mantequilla y los blancos del cebollín a la sartén; cocinar 30-60 segundos. Integrar la pasta de tomate, luego el agua de cocción reservada, el queso crema, la crema agria, 2 cucharadas de mantequilla y jugo de limón al gusto. Mezclar hasta que esté cremoso.',
      'Transferir los ravioles a la sartén con la salsa usando una espumadera. Dividir en platos y decorar con el panko tostado, queso parmesano, verdes de cebollín y el resto de la ralladura de limón. Servir con rodajas de limón.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 20, caloriasXPorcion: 820,
    dietType: 'balanceado',
    alergenos: ['mariscos', 'lacteos', 'huevo', 'gluten'],
    dificultad: 'media',
    nutritionTags: ['alto-proteina', 'estilo-italiano', 'cena-elegante'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524965/receta09_ravioles_camarones_dgyxzq.jpg', active: true,
  },

  // ──────────────── 10 ────────────────
  {
    titulo: 'Ensalada otoñal de pollo y col rizada',
    descripcion: 'Una ensalada nutritiva con pollo sazonado, batata asada, uvas dulces y un aderezo balsámico de mostaza dijon.',
    porcionesBase: 2,
    ingredientes: [
      'vinagre balsámico', 'col rizada', 'batata', 'filetes de pollo', 'nueces de la india',
      'queso feta', 'sazonador para papas', 'uvas rojas', 'mostaza dijon', 'azúcar',
    ],
    ingredientesDetalle: [
      { nombre: 'Vinagre balsámico',   cantidad: 5,    unidad: 'cucharadita' },
      { nombre: 'Col rizada',          cantidad: 4,    unidad: 'oz' },
      { nombre: 'Batata',              cantidad: 0.5,  unidad: 'pieza' },
      { nombre: 'Filetes de pollo',    cantidad: 12,   unidad: 'oz' },
      { nombre: 'Nueces de la india',  cantidad: 0.5,  unidad: 'oz' },
      { nombre: 'Queso feta',          cantidad: 0.5,  unidad: 'taza' },
      { nombre: 'Sazonador para papas',cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Uvas rojas',          cantidad: 2,    unidad: 'oz' },
      { nombre: 'Mostaza dijon',       cantidad: 2,    unidad: 'cucharadita' },
      { nombre: 'Azúcar',              cantidad: 0.5,  unidad: 'cucharadita' },
      { nombre: 'Aceite de oliva',     cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Aceite vegetal',      cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Sal kosher',          cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',     cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 220°C. Lavar y secar los productos. Cortar la batata en trozos de 1 cm. Quitar los tallos de la col rizada y cortarla en trozos pequeños. Picar las nueces de la india y cortar las uvas por la mitad.',
      'Mezclar la batata en una bandeja para hornear con aceite vegetal, la mitad del sazonador para papas, sal y pimienta. Hornear hasta que esté dorada y tierna (20-25 min).',
      'Secar el pollo con toallas de papel y sazonar con el resto del sazonador para papas, sal y pimienta. Calentar aceite en una sartén grande a fuego medio-alto y cocinar el pollo hasta que esté bien cocido (5-7 min por lado). Transferir a una tabla de cortar.',
      'Colocar la col rizada en un tazón grande con un chorrito de aceite de oliva y una pizca de sal. Masajear con las manos durante 1-2 minutos hasta que esté tierna y de color verde oscuro.',
      'En otro tazón, preparar el aderezo mezclando el vinagre, la mostaza, 1 cucharada de aceite de oliva, el azúcar, sal y pimienta.',
      'Cortar el pollo en tiras. Agregar a la col rizada las nueces, uvas, batata asada, queso feta y el aderezo. Mezclar bien.',
      'Dividir la ensalada en platos y servir con las tiras de pollo encima.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 25, caloriasXPorcion: 600,
    dietType: 'alto-proteina',
    alergenos: ['nueces', 'lacteos'],
    dificultad: 'media',
    nutritionTags: ['alto-proteina', 'rico-en-fibra', 'bajo-carbohidrato'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524969/receta10_ensalada_pollo_col_fhkrvp.jpg', active: true,
  },

  // ──────────────── 11 ────────────────
  {
    titulo: 'Pollo con costra de nuez pecana',
    descripcion: 'Pechugas de pollo crujientes con costra de nueces pecanas, servidas con salsa de miel y mostaza y ensalada cítrica de manzana.',
    porcionesBase: 2,
    ingredientes: [
      'nueces pecanas', 'pan rallado panko', 'sazonador para papas', 'miel',
      'mostaza dijon', 'mayonesa', 'filetes de pollo', 'mezcla de lechugas', 'manzana', 'limón',
    ],
    ingredientesDetalle: [
      { nombre: 'Nueces pecanas',      cantidad: 0.5,  unidad: 'oz' },
      { nombre: 'Pan rallado panko',   cantidad: 0.25, unidad: 'taza' },
      { nombre: 'Sazonador para papas',cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Miel',                cantidad: 2,    unidad: 'cucharadita' },
      { nombre: 'Mostaza dijon',       cantidad: 2,    unidad: 'cucharadita' },
      { nombre: 'Mayonesa',            cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Filetes de pollo',    cantidad: 10,   unidad: 'oz' },
      { nombre: 'Mezcla de lechugas',  cantidad: 2,    unidad: 'oz' },
      { nombre: 'Manzana',             cantidad: 0.5,  unidad: 'pieza' },
      { nombre: 'Limón',               cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Mantequilla',         cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Aceite de oliva',     cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Aceite vegetal',      cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Sal kosher',          cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',     cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 230°C y ajustar la rejilla a la posición media. Lavar y secar los productos. Picar finamente las nueces pecanas.',
      'Derretir la mantequilla en un tazón mediano. Mezclar con las nueces picadas, el pan panko, la mitad del sazonador para papas, un chorrito de aceite de oliva, sal y pimienta para crear la costra.',
      'En un tazón pequeño, preparar la salsa combinando la miel, la mostaza y la mayonesa.',
      'Secar el pollo con toallas de papel y sazonar con el resto del sazonador para papas, sal y pimienta. Colocar en una bandeja para hornear ligeramente aceitada. Untar la parte superior del pollo con una capa fina de la salsa de miel y mostaza (reservar el resto). Cubrir con la mezcla de nueces, presionando firmemente.',
      'Hornear en la rejilla media hasta que la costra esté dorada y el pollo bien cocido (15-20 minutos).',
      'Mientras tanto, descorazonar y cortar la manzana en rodajas finas; cortar el limón en cuartos. En un tazón grande, mezclar las lechugas y la manzana con aceite de oliva, jugo de limón al gusto, sal y pimienta.',
      'Servir el pollo y la ensalada. Rociar el pollo con la salsa de miel y mostaza restante y acompañar con rodajas de limón.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 30, caloriasXPorcion: 610,
    dietType: 'alto-proteina',
    alergenos: ['nueces', 'gluten', 'huevo', 'lacteos'],
    dificultad: 'media',
    nutritionTags: ['alto-proteina', 'favorito-de-todos', 'rico-en-fibra'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524967/receta11_pollo_nuez_pecana_ya0z5g.jpg', active: true,
  },

  // ──────────────── 12 ────────────────
  {
    titulo: 'Quesadillas de bistec y pimiento verde',
    descripcion: 'Quesadillas crujientes rellenas de bistec sazonado, pimientos verdes suaves y una mezcla de quesos derretidos.',
    porcionesBase: 2,
    ingredientes: [
      'pimiento verde largo', 'bistec en cubos', 'mezcla de especias southwest',
      'tortillas de harina', 'queso pepper jack', 'mezcla de quesos mexicanos',
      'crema de pimiento rojo ahumado', 'salsa picante',
    ],
    ingredientesDetalle: [
      { nombre: 'Pimiento verde largo',            cantidad: 1,   unidad: 'pieza' },
      { nombre: 'Bistec en cubos',                 cantidad: 10,  unidad: 'oz' },
      { nombre: 'Mezcla de especias southwest',    cantidad: 1,   unidad: 'cucharada' },
      { nombre: 'Tortillas de harina',             cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Queso pepper jack',               cantidad: 0.5, unidad: 'taza' },
      { nombre: 'Mezcla de quesos mexicanos',      cantidad: 0.5, unidad: 'taza' },
      { nombre: 'Crema de pimiento rojo ahumado', cantidad: 4,   unidad: 'cucharada' },
      { nombre: 'Salsa picante',                   cantidad: 1,   unidad: 'cucharadita' },
      { nombre: 'Aceite vegetal',                  cantidad: 2,   unidad: 'cucharadita' },
      { nombre: 'Sal kosher',                      cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Pimienta negra',                 cantidad: 0,   unidad: 'al gusto' },
    ],
    pasos: [
      'Lavar y secar todos los productos frescos. Cortar el pimiento verde por la mitad, quitar las semillas y rebanar transversalmente en tiras finas. Secar la carne con toallas de papel.',
      'Calentar un chorrito de aceite en una sartén grande a fuego medio-alto. Agregar el pimiento y cocinar, revolviendo ocasionalmente, hasta que se ablande un poco, de 3 a 4 minutos.',
      'Añadir la carne a la sartén con el pimiento. Sazonar con la mezcla southwest, sal y pimienta. Cocinar de 2 a 3 minutos hasta que la carne esté dorada y el pimiento tierno. Retirar de la sartén y limpiarla.',
      'Colocar las tortillas sobre una superficie de trabajo limpia. Esparcir el queso pepper jack en una mitad de cada tortilla. Cubrir con la mezcla de carne y pimiento, y terminar espolvoreando el queso mexicano. Doblar las tortillas por la mitad.',
      'Calentar un chorrito de aceite en la misma sartén a fuego medio. Cocinar las quesadillas de 3 a 4 minutos por lado hasta que estén doradas y el queso se derrita.',
      'Cortar cada quesadilla en 3 cuñas. Servir acompañadas con la crema de pimiento rojo ahumado y salsa picante al gusto.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 20, caloriasXPorcion: 770,
    dietType: 'alto-proteina',
    alergenos: ['gluten', 'lacteos', 'soya'],
    dificultad: 'facil',
    nutritionTags: ['alto-proteina', 'estilo-tex-mex', 'una-sola-sarten'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524968/receta12_quesadilla_bistec_pimiento_k8asxx.jpg', active: true,
  },

  // ──────────────── 13 ────────────────
  {
    titulo: 'Quesadillas de pollo extra queso',
    descripcion: 'Quesadillas de pollo rápidas y deliciosas con una mezcla de quesos derretidos y crema de pimiento rojo ahumado.',
    porcionesBase: 2,
    ingredientes: [
      'cebollines', 'pechugas de pollo cocidas', 'mezcla de especias southwest',
      'tortillas de harina', 'queso pepper jack', 'queso monterey jack',
      'salsa picante', 'crema de pimiento rojo ahumado',
    ],
    ingredientesDetalle: [
      { nombre: 'Cebollines',                     cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Pechugas de pollo cocidas',      cantidad: 9,   unidad: 'oz' },
      { nombre: 'Mezcla de especias southwest',   cantidad: 1,   unidad: 'cucharada' },
      { nombre: 'Tortillas de harina',            cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Queso pepper jack',              cantidad: 0.5, unidad: 'taza' },
      { nombre: 'Queso monterey jack',            cantidad: 0.25,unidad: 'taza' },
      { nombre: 'Salsa picante',                  cantidad: 1,   unidad: 'cucharadita' },
      { nombre: 'Crema de pimiento rojo ahumado', cantidad: 4,   unidad: 'cucharada' },
      { nombre: 'Aceite de oliva',                cantidad: 1,   unidad: 'cucharadita' },
      { nombre: 'Aceite vegetal',                 cantidad: 2,   unidad: 'cucharadita' },
      { nombre: 'Sal kosher',                     cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Pimienta negra',                cantidad: 0,   unidad: 'al gusto' },
    ],
    pasos: [
      'Lavar y secar los productos frescos. Cortar los cebollines en rodajas finas, separando las partes blancas de las verdes.',
      'Secar el pollo con toallas de papel y cortarlo transversalmente en tiras finas.',
      'Calentar un chorrito de aceite de oliva en una sartén mediana a fuego medio-alto. Agregar el pollo, las partes blancas de los cebollines y la mezcla de especias southwest.',
      'Cocinar hasta que el pollo esté caliente y los cebollines se ablanden un poco (2-3 minutos). Sazonar con sal y pimienta. Retirar de la sartén y limpiar la sartén.',
      'Colocar las tortillas sobre una superficie de trabajo limpia. Esparcir uniformemente el queso pepper jack en una mitad de cada tortilla. Cubrir con el relleno de pollo y luego espolvorear con queso monterey jack. Doblar las tortillas por la mitad.',
      'Calentar un chorrito de aceite vegetal en la misma sartén a fuego medio. Cocinar las quesadillas hasta que las tortillas estén doradas y los quesos se hayan derretido (3-4 minutos).',
      'Cortar las quesadillas en cuñas. Espolvorear con las partes verdes de los cebollines y rociar con salsa picante si se desea. Servir con la crema de pimiento rojo ahumado a un lado.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 15, caloriasXPorcion: 670,
    dietType: 'alto-proteina',
    alergenos: ['gluten', 'lacteos', 'soya'],
    dificultad: 'facil',
    nutritionTags: ['alto-proteina', 'estilo-southwest', 'una-sola-sarten'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524964/receta13_quesadilla_pollo_queso_p17ovq.jpg', active: true,
  },

  // ──────────────── 14 ────────────────
  {
    titulo: 'Penne siciliano cremoso',
    descripcion: 'Pasta penne sedosa con calabacín, champiñones y tomates, enriquecida con crème fraîche y queso parmesano.',
    porcionesBase: 2,
    ingredientes: [
      'cebollines', 'concentrado de caldo de champiñones', 'calabacín', 'champiñones cremini',
      'crème fraîche', 'limón', 'pasta penne', 'sazonador italiano', 'queso parmesano', 'tomates cherry',
    ],
    ingredientesDetalle: [
      { nombre: 'Cebollines',                         cantidad: 0.25, unidad: 'oz' },
      { nombre: 'Concentrado de caldo de champiñones',cantidad: 1,    unidad: 'sobre' },
      { nombre: 'Calabacín',                          cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Champiñones cremini',                cantidad: 4,    unidad: 'oz' },
      { nombre: 'Crème fraîche',                      cantidad: 4,    unidad: 'cucharada' },
      { nombre: 'Limón',                               cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Pasta penne',                         cantidad: 6,    unidad: 'oz' },
      { nombre: 'Sazonador italiano',                 cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Queso parmesano',                    cantidad: 3,    unidad: 'cucharada' },
      { nombre: 'Tomates cherry',                     cantidad: 4,    unidad: 'oz' },
      { nombre: 'Mantequilla',                         cantidad: 1.5,  unidad: 'cucharada' },
      { nombre: 'Aceite de oliva',                    cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Sal kosher',                         cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',                    cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Hervir una olla grande con agua con sal. Lavar y secar los productos. Cortar el calabacín a lo largo en cuatro y luego en trozos de 1 cm. Rebanar los champiñones. Cortar los tomates por la mitad. Picar finamente los cebollines. Cortar el limón por la mitad.',
      'Calentar un chorrito de aceite de oliva en una sartén grande a fuego medio-alto. Cocinar el calabacín y los champiñones con sal y pimienta hasta que se doren (5-7 min). Transferir a un plato.',
      'Cocinar la pasta penne en el agua hirviendo hasta que esté al dente (9-11 min). Reservar 1 taza del agua de cocción antes de escurrir.',
      'En la misma sartén, calentar ½ cucharada de mantequilla y un chorrito de aceite. Agregar los tomates, 1 cucharadita de sazonador italiano, sal y pimienta. Cocinar hasta que se ablanden (2-4 min).',
      'Integrar la mitad de los cebollines y el jugo de medio limón. Reducir a fuego bajo e incorporar el concentrado de caldo y ¼ de taza del agua reservada.',
      'Añadir la crème fraîche, sal y pimienta al gusto. Incorporar el calabacín, los champiñones, la pasta escurrida y 1 cucharada de mantequilla hasta que se derrita y la pasta esté bien cubierta.',
      'Dividir en platos y decorar con el queso parmesano y los cebollines restantes. Servir con rodajas de limón adicionales.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 20, caloriasXPorcion: 640,
    dietType: 'vegetariano',
    alergenos: ['gluten', 'lacteos'],
    dificultad: 'facil',
    nutritionTags: ['vegetariano', 'rico-en-fibra', 'bajo-en-calorias'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524964/receta14_penne_cremoso_szc362.jpg', active: true,
  },

  // ──────────────── 15 ────────────────
  {
    titulo: 'Sándwiches BBQ de portobello',
    descripcion: 'Sándwiches de hongos portobello bañados en salsa BBQ con una ensalada de col cítrica y jengibre.',
    porcionesBase: 2,
    ingredientes: [
      'naranja de sangre', 'jengibre', 'concentrado de caldo vegetal', 'crema agria',
      'salsa bbq', 'papas', 'cebollas fritas crujientes', 'cebollines',
      'mezcla de col morada y zanahoria', 'panes brioche', 'hongos portobello',
    ],
    ingredientesDetalle: [
      { nombre: 'Naranja de sangre',               cantidad: 0.5, unidad: 'pieza' },
      { nombre: 'Jengibre',                         cantidad: 1,   unidad: 'pieza' },
      { nombre: 'Concentrado de caldo vegetal',    cantidad: 1,   unidad: 'sobre' },
      { nombre: 'Crema agria',                      cantidad: 3,   unidad: 'cucharada' },
      { nombre: 'Salsa BBQ',                        cantidad: 4,   unidad: 'cucharada' },
      { nombre: 'Papas',                             cantidad: 12,  unidad: 'oz' },
      { nombre: 'Cebollas fritas crujientes',       cantidad: 0.5, unidad: 'oz' },
      { nombre: 'Cebollines',                       cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Mezcla de col morada y zanahoria', cantidad: 4,   unidad: 'oz' },
      { nombre: 'Panes brioche',                    cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Hongos portobello',                cantidad: 2,   unidad: 'piezas' },
      { nombre: 'Aceite de oliva',                  cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Mantequilla',                      cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Sal kosher',                       cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Pimienta negra',                  cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Azúcar',                           cantidad: 0.5, unidad: 'cucharadita' },
    ],
    pasos: [
      'Precalentar el horno a 230°C. Cortar las papas en cuñas de 1 cm. Mezclar en una bandeja para hornear con aceite, sal y pimienta. Hornear hasta que estén doradas y tiernas (20-25 min).',
      'Lavar y secar los productos. Cortar los cebollines separando blancos de verdes. Pelar y rallar el jengibre. Exprimir el jugo de la naranja en un tazón mediano. Limpiar los hongos y rebanar en tiras de 1 cm.',
      'En una sartén grande, calentar aceite a fuego medio-alto. Cocinar los hongos con sal y pimienta hasta que se doren y ablanden (5-7 min). Agregar los blancos del cebollín y el concentrado de caldo vegetal; cocinar 1 minuto más. Integrar 3 cucharadas de la salsa BBQ (reservar el resto) y un chorrito de agua hasta obtener una consistencia espesa. Retirar del fuego.',
      'Para la ensalada: en el tazón con jugo de naranja, mezclar los verdes del cebollín, la mezcla de col y zanahoria, la mitad de la crema agria, el azúcar, sal, pimienta y jengibre al gusto.',
      'Para la crema BBQ: en un tazón pequeño, mezclar el resto de la salsa BBQ con la crema agria restante.',
      'Cortar los panes por la mitad y tostar con mantequilla. Untar los panes con la crema BBQ, rellenar con los hongos, un poco de ensalada de col (escurrida) y las cebollas crujientes.',
      'Servir los sándwiches acompañados de las papas y el resto de la ensalada de col.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 15, caloriasXPorcion: 750,
    dietType: 'vegetariano',
    alergenos: ['gluten', 'lacteos', 'huevo'],
    dificultad: 'facil',
    nutritionTags: ['vegetariano', 'rico-en-fibra', 'estilo-bbq'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524966/receta15_sandwich_bbq_jpk6nw.jpg', active: true,
  },

  // ──────────────── 16 ────────────────
  {
    titulo: 'Pollo bruschetta',
    descripcion: 'Pechugas de pollo con costra crujiente de mozzarella, servidas con puré de papa con tocino, espárragos y salsa fresca de tomate y albahaca.',
    porcionesBase: 2,
    ingredientes: [
      'papas yukon gold', 'espárragos', 'pan rallado panko', 'sazonador italiano',
      'tocino', 'tomate roma', 'queso mozzarella', 'pechugas de pollo', 'limón', 'albahaca',
    ],
    ingredientesDetalle: [
      { nombre: 'Papas Yukon Gold',    cantidad: 12,   unidad: 'oz' },
      { nombre: 'Espárragos',          cantidad: 12,   unidad: 'oz' },
      { nombre: 'Pan rallado panko',   cantidad: 0.25, unidad: 'taza' },
      { nombre: 'Sazonador italiano',  cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Tocino',              cantidad: 4,    unidad: 'oz' },
      { nombre: 'Tomate roma',         cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Queso mozzarella',    cantidad: 0.5,  unidad: 'taza' },
      { nombre: 'Pechugas de pollo',   cantidad: 12,   unidad: 'oz' },
      { nombre: 'Limón',               cantidad: 1,    unidad: 'pieza' },
      { nombre: 'Albahaca',            cantidad: 0.25, unidad: 'oz' },
      { nombre: 'Mantequilla',         cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Aceite vegetal',      cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Aceite de oliva',     cantidad: 2,    unidad: 'cucharadita' },
      { nombre: 'Sal kosher',          cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',     cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 220°C. Lavar y secar los productos. Pelar y cortar las papas en trozos de 2 cm. Recortar los extremos leñosos de los espárragos.',
      'Colocar las papas en una olla grande con suficiente agua con sal para cubrirlas. Hervir y cocinar hasta que estén tiernas (15-20 min). Reservar ½ taza del agua de cocción, escurrir y regresar a la olla.',
      'Mientras tanto, cocinar el tocino en una sartén grande a fuego medio-alto hasta que esté crujiente (6-10 min). Transferir a un plato con papel toalla y picar en trozos pequeños cuando se enfríe.',
      'En un tazón pequeño, mezclar el panko, el queso mozzarella, la mitad del sazonador italiano y un chorrito de aceite de oliva. Secar el pollo y sazonar con el resto del sazonador italiano, sal y pimienta. Colocar en una bandeja para hornear y cubrir con la mezcla de queso presionando firmemente.',
      'Colocar los espárragos en el otro lado de la bandeja con el pollo; rociar con aceite, sal y pimienta. Hornear hasta que el pollo esté cocido y los espárragos tiernos (12-15 min).',
      'Picar el tomate y la albahaca. Mezclar en un tazón con jugo de limón y aceite de oliva para la bruschetta. Machacar las papas con mantequilla, la mitad del tocino y un chorrito del agua de cocción. Servir el pollo con la bruschetta encima, acompañado del puré decorado con el resto del tocino y los espárragos.',
    ],
    tiempoPrepMin: 5, tiempoCoccionMin: 30, caloriasXPorcion: 770,
    dietType: 'alto-proteina',
    alergenos: ['gluten', 'lacteos'],
    dificultad: 'media',
    nutritionTags: ['alto-proteina', 'rico-en-fibra', 'bajo-carbohidrato'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524968/receta16_pollo_bruscheta_yry3uz.jpg', active: true,
  },

  // ──────────────── 17 ────────────────
  {
    titulo: 'Pollo crocante con cheddar',
    descripcion: 'Pechugas de pollo con costra crujiente de queso cheddar servidas con puré de papa cargado y brócoli rostizado.',
    porcionesBase: 2,
    ingredientes: [
      'papas yukon gold', 'floretes de brócoli', 'cebollines', 'pan rallado panko',
      'sazonador para papas', 'queso cheddar', 'filetes de pollo', 'mayonesa', 'tocino', 'crema agria',
    ],
    ingredientesDetalle: [
      { nombre: 'Papas Yukon Gold',     cantidad: 12,   unidad: 'oz' },
      { nombre: 'Floretes de brócoli',  cantidad: 8,    unidad: 'oz' },
      { nombre: 'Cebollines',           cantidad: 0.25, unidad: 'oz' },
      { nombre: 'Pan rallado panko',    cantidad: 0.25, unidad: 'taza' },
      { nombre: 'Sazonador para papas', cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Queso cheddar',        cantidad: 0.5,  unidad: 'taza' },
      { nombre: 'Filetes de pollo',     cantidad: 10,   unidad: 'oz' },
      { nombre: 'Mayonesa',             cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Tocino',               cantidad: 4,    unidad: 'oz' },
      { nombre: 'Crema agria',          cantidad: 2,    unidad: 'cucharada' },
      { nombre: 'Mantequilla',          cantidad: 1,    unidad: 'cucharada' },
      { nombre: 'Aceite de oliva',      cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Aceite vegetal',       cantidad: 1,    unidad: 'cucharadita' },
      { nombre: 'Sal kosher',           cantidad: 0,    unidad: 'al gusto' },
      { nombre: 'Pimienta negra',      cantidad: 0,    unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 220°C. Lavar y secar los productos. Pelar y cortar las papas en trozos de 1 cm. Picar finamente los cebollines.',
      'Cocinar las papas en una olla mediana con agua con sal hasta que estén tiernas (15-20 min). Reservar ½ taza del agua de cocción, escurrir y regresar a la olla.',
      'En un tazón pequeño, mezclar el panko, la mitad del queso cheddar, la mitad del sazonador para papas, un chorrito de aceite de oliva, sal y pimienta.',
      'Secar el pollo, sazonar con el resto del sazonador, sal y pimienta. Colocar en una bandeja para hornear. Untar la parte superior con mayonesa y cubrir con la mezcla de panko presionando firmemente.',
      'Mezclar el brócoli en el otro lado de la bandeja con aceite, sal y pimienta. Hornear hasta que el pollo esté cocido y el brócoli tierno (15-20 min).',
      'Mientras tanto, cocinar el tocino en una sartén a fuego medio hasta que esté crujiente (6-10 min). Picar finamente.',
      'Machacar las papas con crema agria, el resto del cheddar y mantequilla. Incorporar la mitad del tocino y la mitad de los cebollines. Sazonar al gusto.',
      'Servir el pollo con el puré de papas y el brócoli. Decorar el puré con el tocino y cebollines restantes.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 40, caloriasXPorcion: 1050,
    dietType: 'alto-proteina',
    alergenos: ['gluten', 'lacteos', 'huevo', 'soya'],
    dificultad: 'media',
    nutritionTags: ['alto-proteina', 'rico-en-sabor', 'plato-gourmet'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524969/receta17_pollo_crocante_l43zce.jpg', active: true,
  },

  // ──────────────── 18 ────────────────
  {
    titulo: 'Filete bavette en salsa de champiñones',
    descripcion: 'Filete tipo bavette bañado en una rica salsa de champiñones y mostaza, servido con puré de papas con cebolla caramelizada.',
    porcionesBase: 2,
    ingredientes: [
      'cebolla amarilla', 'ajo', 'zanahorias', 'champiñones', 'papas yukon gold',
      'crema agria', 'filete bavette', 'demi-glace de res', 'mostaza dijon',
    ],
    ingredientesDetalle: [
      { nombre: 'Cebolla amarilla',   cantidad: 1,   unidad: 'pieza' },
      { nombre: 'Ajo',               cantidad: 1,   unidad: 'diente' },
      { nombre: 'Zanahorias',        cantidad: 12,  unidad: 'oz' },
      { nombre: 'Champiñones',       cantidad: 4,   unidad: 'oz' },
      { nombre: 'Papas Yukon Gold',  cantidad: 16,  unidad: 'oz' },
      { nombre: 'Crema agria',       cantidad: 6,   unidad: 'cucharada' },
      { nombre: 'Filete bavette',    cantidad: 10,  unidad: 'oz' },
      { nombre: 'Demi-glace de res', cantidad: 1,   unidad: 'sobre' },
      { nombre: 'Mostaza dijon',     cantidad: 2,   unidad: 'cucharadita' },
      { nombre: 'Azúcar',            cantidad: 1,   unidad: 'cucharadita' },
      { nombre: 'Mantequilla',       cantidad: 1,   unidad: 'cucharada' },
      { nombre: 'Aceite vegetal',    cantidad: 2,   unidad: 'cucharada' },
      { nombre: 'Sal kosher',        cantidad: 0,   unidad: 'al gusto' },
      { nombre: 'Pimienta negra',   cantidad: 0,   unidad: 'al gusto' },
    ],
    pasos: [
      'Precalentar el horno a 220°C. Pelar y picar las papas en trozos de 2 cm. Pelar y cortar las zanahorias en rodajas de 1 cm. Pelar y picar la cebolla. Picar o rallar el ajo. Rebanar los champiñones.',
      'Colocar las zanahorias en una bandeja para hornear con aceite, sal y pimienta. Hornear hasta que estén tiernas (20-25 min). Cocinar las papas en una olla con agua con sal hasta que estén suaves (15-20 min). Reservar ½ taza del agua de cocción antes de escurrir.',
      'Calentar aceite en una sartén grande a fuego medio. Cocinar la cebolla hasta que se dore (8-10 min). Añadir azúcar y un chorrito de agua para caramelizar (2-3 min más). Retirar de la sartén.',
      'Secar el filete con papel toalla y sazonar con sal y pimienta. En la misma sartén a fuego medio-alto, cocinar el filete de 5 a 7 minutos por lado. Dejar reposar en una tabla.',
      'En la misma sartén, derretir mantequilla y cocinar los champiñones hasta que se ablanden (3-5 min). Añadir el ajo (30 seg). Incorporar la demi-glace y ¼ de taza de agua; hervir y luego reducir a fuego lento. Mezclar con la mostaza hasta espesar.',
      'Machacar las papas con la crema agria, las cebollas caramelizadas y un chorrito del agua de cocción reservada hasta que esté cremoso. Sazonar con sal y pimienta.',
      'Cortar el filete contra la fibra. Servir el puré y las zanahorias; cubrir la carne con la salsa de champiñones.',
    ],
    tiempoPrepMin: 10, tiempoCoccionMin: 50, caloriasXPorcion: 970,
    dietType: 'alto-proteina',
    alergenos: ['lacteos'],
    dificultad: 'media',
    nutritionTags: ['alto-proteina', 'gourmet', 'rico-en-fibra'],
    imagenUrl: 'https://res.cloudinary.com/dwibt3r44/image/upload/q_auto/f_auto/v1778524969/receta18_filete_balbete_lmjucg.jpg', active: true,
  },
];

// ─────────────────────────────────────────────
// SEED
// ─────────────────────────────────────────────
async function seed() {
  console.log('\n🍳 Nudra — Seed de recetas');
  console.log(`   ${recetas.length} recetas encontradas\n`);

  if (CLEAR_BEFORE_SEED) {
    console.log('🗑️  Limpiando colección recetas...');
    const existing = await db.collection('recetas').get();
    const delBatch = db.batch();
    existing.docs.forEach(doc => delBatch.delete(doc.ref));
    await delBatch.commit();
    console.log(`   ${existing.size} recetas eliminadas\n`);
  }

  console.log('⬆️  Subiendo recetas...');
  const batch = db.batch();
  for (const receta of recetas) {
    const ref = db.collection('recetas').doc();
    batch.set(ref, receta);
  }
  await batch.commit();

  console.log(`\n✅ ${recetas.length} recetas subidas exitosamente\n`);
  process.exit(0);
}

seed().catch(err => {
  console.error('\n❌ Error al hacer seed:', err);
  process.exit(1);
});
