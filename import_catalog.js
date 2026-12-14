
const fs = require("fs");
const path = require("path");

const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");

// Получаем путь к секретному ключу из команды запуска
const keyPath = process.argv[2];

if (!keyPath) {
  console.error("Укажи путь к ключу Firebase!");
  process.exit(1);
}

const resolvedKeyPath = path.resolve(keyPath);

if (!fs.existsSync(resolvedKeyPath)) {
  console.error("Файл ключа не найден:", resolvedKeyPath);
  process.exit(1);
}

const serviceAccount = require(resolvedKeyPath);

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();

async function importCatalog() {
  const filePath = path.join(__dirname, "catalog_120.json");

  if (!fs.existsSync(filePath)) {
    throw new Error("Файл catalog_120.json не найден!");
  }

  const rawData = JSON.parse(
    fs.readFileSync(filePath, "utf8")
  );

  const items = Array.isArray(rawData)
    ? rawData
    : rawData.items || rawData.catalog;

  if (!Array.isArray(items) || items.length === 0) {
    throw new Error("Не удалось найти массив произведений в JSON");
  }

  console.log(`Найдено произведений: ${items.length}`);

  const ids = new Set();

  for (const item of items) {
    if (!item.id) {
      throw new Error("У произведения отсутствует id");
    }

    if (ids.has(String(item.id))) {
      throw new Error(`Повторяющийся ID: ${item.id}`);
    }

    ids.add(String(item.id));
  }

  let imported = 0;

  for (let i = 0; i < items.length; i += 400) {
    const batch = db.batch();
    const chunk = items.slice(i, i + 400);

    for (const item of chunk) {
      const ref = db.collection("catalog").doc(String(item.id));
      batch.set(ref, item);
    }

    await batch.commit();

    imported += chunk.length;
    console.log(`Загружено: ${imported}/${items.length}`);
  }

  console.log("Каталог успешно загружен в Firestore!");
}

importCatalog().catch((error) => {
  console.error("Ошибка импорта:", error);
  process.exitCode = 1;
});
