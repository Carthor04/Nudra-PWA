const admin = require('firebase-admin');

// INSTRUCCIONES:
// 1. Descarga el archivo de clave de cuenta de servicio (serviceAccountKey.json) desde la consola de Firebase 
//    (Configuración del proyecto -> Cuentas de servicio -> Generar nueva clave privada).
// 2. Coloca el archivo json en la misma carpeta que este script o actualiza la ruta aquí:
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function fixRecetas() {
  console.log('Iniciando migración de recetas...');
  try {
    const recetasSnapshot = await db.collection('recetas').get();
    let count = 0;

    for (const doc of recetasSnapshot.docs) {
      const data = doc.data();
      let needsUpdate = false;
      const updateData = {};

      // Parsear ingredientes
      if (Array.isArray(data.ingredientes)) {
        const newIngredientes = data.ingredientes.map(ing => {
          if (typeof ing === 'string') {
            const parts = ing.split(', cantidad: ');
            if (parts.length === 2) {
              return {
                nombre: parts[0].trim(),
                cantidad: parts[1].trim()
              };
            }
          }
          return ing; // Retorna sin cambios si ya es un objeto o no coincide
        });
        
        if (JSON.stringify(data.ingredientes) !== JSON.stringify(newIngredientes)) {
          updateData.ingredientes = newIngredientes;
          needsUpdate = true;
        }
      }

      // Parsear pasos
      if (Array.isArray(data.pasos)) {
        const regex = /orden: (\d+), descripcion: "(.*)"$/;
        const newPasos = data.pasos.map(paso => {
          if (typeof paso === 'string') {
            const match = paso.match(regex);
            if (match) {
              return {
                orden: parseInt(match[1], 10),
                descripcion: match[2]
              };
            }
          }
          return paso; // Retorna sin cambios si ya es un objeto o no coincide
        });

        if (JSON.stringify(data.pasos) !== JSON.stringify(newPasos)) {
          updateData.pasos = newPasos;
          needsUpdate = true;
        }
      }

      // Actualizar el documento en Firestore si hubo cambios
      if (needsUpdate) {
        await db.collection('recetas').doc(doc.id).update(updateData);
        console.log(`Receta actualizada exitosamente: ${doc.id}`);
        count++;
      }
    }

    console.log(`¡Migración completada! Se actualizaron ${count} recetas en total.`);
  } catch (error) {
    console.error('Error durante la migración de recetas:', error);
  }
}

fixRecetas();
