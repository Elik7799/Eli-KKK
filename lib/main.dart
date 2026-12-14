import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const EliKKKApp());
}

const bg = Color(0xFF121218);
const panel = Color(0xFF20202B);
const accent = Color(0xFF8055E8);

class EliKKKApp extends StatelessWidget {
  const EliKKKApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Eli-KKK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: accent)),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        if (user != null) return HomeScreen(user: user);
        return const LoginScreen();
      },
    );
  }
}

String firebaseErrorMessage(Object error) {
  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'email-already-in-use': return 'Аккаунт с такой почтой уже существует.';
      case 'invalid-email': return 'Некорректный адрес электронной почты.';
      case 'weak-password': return 'Слишком простой пароль. Используй не менее 6 символов.';
      case 'user-not-found': return 'Аккаунт не найден. Сначала зарегистрируйся.';
      case 'wrong-password':
      case 'invalid-credential': return 'Неверная почта или пароль.';
      case 'network-request-failed': return 'Не удалось подключиться. Проверь интернет-соединение.';
      case 'too-many-requests': return 'Слишком много попыток. Попробуй немного позже.';
      default: return error.message ?? 'Не удалось выполнить действие. Попробуй ещё раз.';
    }
  }
  return 'Произошла ошибка. Попробуй ещё раз.';
}

class AuthShell extends StatelessWidget {
  final Widget child;
  const AuthShell({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: child,
        ),
      ),
    ),
  );
}

class AuthBrand extends StatelessWidget {
  const AuthBrand({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
    Container(
      width: 76, height: 76,
      decoration: BoxDecoration(color: accent.withValues(alpha: .18), borderRadius: BorderRadius.circular(23)),
      child: const Icon(Icons.movie_filter_outlined, size: 42, color: Color(0xFFB69AFF)),
    ),
    const SizedBox(height: 13),
    const Text('Eli-KKK', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
    const Text('Твоя медиабиблиотека', style: TextStyle(color: Colors.white54)),
  ]);
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool hidePassword = true;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  bool busy = false;

  Future<void> login() async {
    if (!form.currentState!.validate() || busy) return;
    setState(() => busy = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(), password: password.text,
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firebaseErrorMessage(e))),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthShell(
    child: Form(
      key: form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const AuthBrand(),
        const SizedBox(height: 34),
        const Text('С возвращением!', textAlign: TextAlign.center, style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Войди, чтобы продолжить вести свою медиабиблиотеку', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 28),
        TextFormField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Электронная почта', prefixIcon: Icon(Icons.email_outlined)),
          validator: (v) {
            final s = v?.trim() ?? '';
            if (s.isEmpty) return 'Введи электронную почту';
            if (!s.contains('@') || !s.contains('.')) return 'Проверь правильность почты';
            return null;
          },
        ),
        const SizedBox(height: 15),
        TextFormField(
          controller: password,
          obscureText: hidePassword,
          decoration: InputDecoration(
            labelText: 'Пароль',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(
              onPressed: () => setState(() => hidePassword = !hidePassword),
              icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
            ),
          ),
          validator: (v) => (v == null || v.isEmpty) ? 'Введи пароль' : null,
          onFieldSubmitted: (_) => login(),
        ),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: busy ? null : login,
          style: FilledButton.styleFrom(backgroundColor: accent, padding: const EdgeInsets.symmetric(vertical: 16)),
          child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Войти'),
        ),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('Нет аккаунта? ', style: TextStyle(color: Colors.white60)),
          TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => const RegisterScreen(),
            )),
            child: const Text('Зарегистрироваться'),
          ),
        ]),
      ]),
    ),
  );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirm = TextEditingController();
  bool hidePassword = true;
  bool hideConfirm = true;
  bool busy = false;

  @override
  void dispose() {
    name.dispose(); email.dispose(); password.dispose(); confirm.dispose();
    super.dispose();
  }

  Future<void> register() async {
    if (!form.currentState!.validate() || busy) return;
    setState(() => busy = true);
    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(), password: password.text,
      );
      await credential.user?.updateDisplayName(name.text.trim());
      final user = credential.user;
      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'name': name.text.trim(),
          'email': email.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      if (mounted) Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(firebaseErrorMessage(e))),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthShell(
    child: Form(
      key: form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const AuthBrand(),
        const SizedBox(height: 25),
        const Text('Создать аккаунт', textAlign: TextAlign.center, style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold)),
        const SizedBox(height: 7),
        const Text('Зарегистрируйся в Eli-KKK', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 24),
        TextFormField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Имя', prefixIcon: Icon(Icons.person_outline)),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Введи имя' : null,
        ),
        const SizedBox(height: 13),
        TextFormField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Электронная почта', prefixIcon: Icon(Icons.email_outlined)),
          validator: (v) {
            final s = v?.trim() ?? '';
            if (s.isEmpty) return 'Введи электронную почту';
            if (!s.contains('@') || !s.contains('.')) return 'Проверь правильность почты';
            return null;
          },
        ),
        const SizedBox(height: 13),
        TextFormField(
          controller: password,
          obscureText: hidePassword,
          decoration: InputDecoration(
            labelText: 'Пароль (минимум 6 символов)',
            prefixIcon: const Icon(Icons.lock_outline),
            suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword), icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)),
          ),
          validator: (v) => (v == null || v.length < 6) ? 'Минимум 6 символов' : null,
        ),
        const SizedBox(height: 13),
        TextFormField(
          controller: confirm,
          obscureText: hideConfirm,
          decoration: InputDecoration(
            labelText: 'Повтори пароль',
            prefixIcon: const Icon(Icons.lock_reset),
            suffixIcon: IconButton(onPressed: () => setState(() => hideConfirm = !hideConfirm), icon: Icon(hideConfirm ? Icons.visibility : Icons.visibility_off)),
          ),
          validator: (v) => v != password.text ? 'Пароли не совпадают' : null,
        ),
        const SizedBox(height: 21),
        FilledButton(
          onPressed: busy ? null : register,
          style: FilledButton.styleFrom(backgroundColor: accent, padding: const EdgeInsets.symmetric(vertical: 16)),
          child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Зарегистрироваться'),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Уже есть аккаунт? Войти')),
      ]),
    ),
  );
}

const Map<String, List<String>> statuses = {
  'Фильм': ['Не смотрел', 'Буду смотреть', 'Посмотрел'],
  'Сериал': ['Не смотрел', 'Буду смотреть', 'Смотрю', 'Посмотрел'],
  'Книга': ['Не читал', 'Буду читать', 'Прочитал'],
  'Игра': ['Не играл', 'Буду играть', 'Играл'],
};

class MediaItem {
  final String id, title, category, year, genre, description, imageUrl;
  String status;
  MediaItem({
    required this.id, required this.title, required this.category,
    required this.year, required this.genre, required this.description,
    required this.imageUrl, required this.status,
  });
  String get defaultStatus => statuses[category]!.first;
  bool get inLibrary => status != defaultStatus;
  MediaItem copyWith({String? status}) => MediaItem(
    id: id, title: title, category: category, year: year, genre: genre,
    description: description, imageUrl: imageUrl, status: status ?? this.status,
  );
}

class HomeScreen extends StatefulWidget {
  final User user;
  const HomeScreen({super.key, required this.user});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;
  bool loadingStatuses = true;
  final Map<String, String> userStatuses = {};
  List<MediaItem> mediaItems = [];

  @override
  void initState() {
    super.initState();
    _loadStatuses();
  }

  Future<void> _loadStatuses() async {
    try {
      final catalogSnapshot =
          await FirebaseFirestore.instance.collection('catalog').get();

      final loadedItems = <MediaItem>[];
      for (final doc in catalogSnapshot.docs) {
        final data = doc.data();
        final category = data['category'] as String? ?? '';
        if (!statuses.containsKey(category)) continue;

        loadedItems.add(MediaItem(
          id: (data['id'] as String?) ?? doc.id,
          title: (data['title'] as String?) ?? 'Без названия',
          category: category,
          year: data['year']?.toString() ?? '',
          genre: (data['genre'] as String?) ?? '',
          description: (data['description'] as String?) ?? '',
          imageUrl: (data['imageUrl'] as String?) ?? '',
          status: statuses[category]!.first,
        ));
      }

      final librarySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .collection('library')
          .get();

      for (final doc in librarySnapshot.docs) {
        final value = doc.data()['status'];
        if (value is String) userStatuses[doc.id] = value;
      }

      loadedItems.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
      mediaItems = loadedItems;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Не удалось загрузить данные: ${firebaseErrorMessage(e)}')),
        );
      }
    } finally {
      if (mounted) setState(() => loadingStatuses = false);
    }
  }

  String statusFor(MediaItem item) => userStatuses[item.id] ?? item.defaultStatus;

  Future<void> saveStatus(MediaItem item, String status) async {
    final defaultStatus = item.defaultStatus;
    setState(() {
      if (status == defaultStatus) {
        userStatuses.remove(item.id);
      } else {
        userStatuses[item.id] = status;
      }
    });
    final ref = FirebaseFirestore.instance.collection('users')
        .doc(widget.user.uid).collection('library').doc(item.id);
    try {
      if (status == defaultStatus) {
        await ref.delete();
      } else {
        await ref.set({
          'mediaId': item.id, 'title': item.title, 'category': item.category,
          'status': status, 'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (status == defaultStatus) {
          userStatuses[item.id] = item.defaultStatus;
        } else {
          userStatuses.remove(item.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить статус: ${firebaseErrorMessage(e)}')),
      );
    }
  }
  int category = 0;
  int catalogPage = 0;
  static const int catalogPageSize = 12;
  String query = '';
  String libraryStatus = 'Все';
  final categoryNames = ['Все', 'Фильмы', 'Сериалы', 'Книги', 'Игры'];
  String? get selectedType => const {1:'Фильм', 2:'Сериал', 3:'Книга', 4:'Игра'}[category];

  List<MediaItem> get catalog => mediaItems.where((m) {
    final categoryOk = category == 0 || m.category == selectedType;
    final q = query.trim().toLowerCase();
    final searchOk = q.isEmpty || m.title.toLowerCase().contains(q) || m.genre.toLowerCase().contains(q);
    return categoryOk && searchOk;
  }).map((m) => m.copyWith(status: statusFor(m))).toList();

  List<MediaItem> get library => mediaItems
    .where((m) => statusFor(m) != m.defaultStatus)
    .map((m) => m.copyWith(status: statusFor(m)))
    .where((m) => libraryStatus == 'Все' || m.status == libraryStatus).toList();

  void openDetails(MediaItem item) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => MediaDetailsScreen(
      item: item,
      onChanged: (value) => saveStatus(item, value),
    ))).then((_) { if (mounted) setState(() {}); });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Eli-KKK', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
      actions: [
        IconButton(tooltip:'Профиль', icon: const Icon(Icons.person_outline), onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(
            user: widget.user,
          )));
        }),
        const SizedBox(width: 8),
      ],
    ),
    body: loadingStatuses
      ? const Center(child: CircularProgressIndicator())
      : IndexedStack(index: tab, children: [buildCatalog(), buildLibrary()]),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (v) => setState(() => tab = v),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'Каталог'),
        NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Библиотека'),
      ],
    ),
  );

  Widget buildCatalog() {
    final items = catalog;
    final totalPages = (items.length / catalogPageSize).ceil();
    final safePage = totalPages == 0
        ? 0
        : catalogPage.clamp(0, totalPages - 1);
    final startIndex = safePage * catalogPageSize;
    final endIndex = (startIndex + catalogPageSize).clamp(0, items.length);
    final pageItems = items.sublist(startIndex, endIndex);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Твоя медиабиблиотека', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        const Text('Все любимые истории в одном месте', style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 18),
        TextField(
          onChanged: (v) => setState(() {
            query = v;
            catalogPage = 0;
          }),
          decoration: const InputDecoration(hintText:'Поиск фильмов, сериалов, книг и игр...', prefixIcon: Icon(Icons.search)),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: List.generate(categoryNames.length, (i) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(categoryNames[i]),
              selected: category == i,
              onSelected: (_) => setState(() {
                category = i;
                catalogPage = 0;
              }),
            ),
          ))),
        ),
        const SizedBox(height: 16),
        Text('Каталог · ${items.length}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Expanded(child: items.isEmpty
          ? const EmptyState(icon: Icons.search_off, title:'Ничего не найдено', subtitle:'Измени поисковый запрос или категорию.')
          : Column(children: [
              Expanded(
                child: GridView.builder(
                  itemCount: pageItems.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 210,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: .67,
                  ),
                  itemBuilder: (_, i) => MediaCard(
                    item: pageItems[i],
                    onTap: () => openDetails(pageItems[i]),
                  ),
                ),
              ),
              if (totalPages > 1) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Предыдущая страница',
                      onPressed: safePage > 0
                          ? () => setState(() => catalogPage = safePage - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      'Страница ${safePage + 1} из $totalPages',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    IconButton(
                      tooltip: 'Следующая страница',
                      onPressed: safePage + 1 < totalPages
                          ? () => setState(() => catalogPage = safePage + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ],
            ]),
        ),
      ]),
    );
  }

  Widget buildLibrary() {
    final available = mediaItems.where((m) => statusFor(m) != m.defaultStatus).map((m) => statusFor(m)).toSet();
    final filters = ['Все', ...available];
    final items = library;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Моя библиотека', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 5),
        const Text('Произведения, которым ты назначил статус', style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: filters.map((s) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(label: Text(s), selected: libraryStatus == s, onSelected: (_) => setState(() => libraryStatus = s)),
          )).toList()),
        ),
        const SizedBox(height: 16),
        Text('В библиотеке · ${items.length}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Expanded(child: items.isEmpty
          ? const EmptyState(icon: Icons.bookmark_border, title:'Библиотека пока пуста', subtitle:'Открой произведение в каталоге и выбери любой статус, кроме статуса по умолчанию.')
          : GridView.builder(
              itemCount: items.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 210, mainAxisSpacing: 14, crossAxisSpacing: 14, childAspectRatio: .67,
              ),
              itemBuilder: (_, i) => MediaCard(item: items[i], onTap: () => openDetails(items[i])),
            )),
      ]),
    );
  }
}

class MediaCard extends StatelessWidget {
  final MediaItem item;
  final VoidCallback onTap;
  const MediaCard({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: panel,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Container(
          width: double.infinity, color: const Color(0xFF252535), padding: const EdgeInsets.all(7),
          child: item.imageUrl.isEmpty
              ? const Center(child: Icon(Icons.image_not_supported_outlined, size: 38, color: Colors.white54))
              : Image.network(item.imageUrl, fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.image_not_supported_outlined, size: 38, color: Colors.white54))),
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(11, 9, 11, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 4),
            Text('${item.genre} · ${item.year}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 11)),
            if (item.inLibrary) ...[
              const SizedBox(height: 6),
              Text(item.status, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFB69AFF), fontSize: 11, fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
      ]),
    ),
  );
}

class MediaDetailsScreen extends StatefulWidget {
  final MediaItem item;
  final ValueChanged<String> onChanged;
  const MediaDetailsScreen({super.key, required this.item, required this.onChanged});

  @override
  State<MediaDetailsScreen> createState() => _MediaDetailsScreenState();
}

class _MediaDetailsScreenState extends State<MediaDetailsScreen> {
  late String selectedStatus;

  @override
  void initState() {
    super.initState();
    selectedStatus = widget.item.status;
  }

  void updateStatus(String status) {
    setState(() {
      selectedStatus = status;
      widget.item.status = status;
    });
    widget.onChanged(status);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final inLibrary = selectedStatus != item.defaultStatus;

    return Scaffold(
      appBar: AppBar(title: const Text('Информация о произведении')),
      body: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 360, width: 245, color: const Color(0xFF252535), padding: const EdgeInsets.all(5),
                child: item.imageUrl.isEmpty
                    ? const Icon(Icons.image_not_supported, size: 60)
                    : Image.network(item.imageUrl, fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 60)),
              ),
            )),
            const SizedBox(height: 23),
            Text(item.title, style: const TextStyle(fontSize: 29, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(label: Text(item.category)), Chip(label: Text(item.genre)), Chip(label: Text(item.year)),
            ]),
            const SizedBox(height: 20),
            const Text('Описание', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(item.description, style: const TextStyle(fontSize: 16, color: Colors.white70, height: 1.6)),
            const SizedBox(height: 27),
            const Text('Мой статус', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Выбери статус. Если он отличается от значения по умолчанию, произведение появится в библиотеке.',
              style: TextStyle(color: Colors.white60)),
            const SizedBox(height: 13),
            Wrap(spacing: 9, runSpacing: 9, children: statuses[item.category]!.map((status) => ChoiceChip(
              label: Text(status),
              selected: selectedStatus == status,
              onSelected: (_) => updateStatus(status),
            )).toList()),
            const SizedBox(height: 17),
            Container(
              width: double.infinity, padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Icon(inLibrary ? Icons.bookmark : Icons.info_outline,
                  color: inLibrary ? const Color(0xFFB69AFF) : Colors.white54),
                const SizedBox(width: 10),
                Expanded(child: Text(
                  inLibrary ? 'В твоей библиотеке · $selectedStatus' : 'Статус по умолчанию. Произведение не отображается в библиотеке.',
                  style: const TextStyle(color: Colors.white70),
                )),
              ]),
            ),
          ]),
        ),
      )),
    );
  }
}

class ProfileScreen extends StatelessWidget {
  final User user;
  const ProfileScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final name = (user.displayName ?? '').trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Профиль')),
      body: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 20),
            CircleAvatar(radius: 42, backgroundColor: accent.withValues(alpha: .2),
              child: const Icon(Icons.person, size: 46, color: Color(0xFFB69AFF))),
            const SizedBox(height: 15),
            Text(name.isEmpty ? 'Пользователь Eli-KKK' : name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Text(user.email ?? '', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: () async {
                await FirebaseAuth.instance.signOut();
                if (context.mounted) Navigator.popUntil(context, (route) => route.isFirst);
              },
              icon: const Icon(Icons.logout), label: const Text('Выйти из аккаунта'),
              style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent, padding: const EdgeInsets.symmetric(vertical: 15)),
            ),
          ]),
        ),
      )),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => Center(child: Padding(
    padding: const EdgeInsets.all(28),
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, size: 52, color: Colors.white38),
      const SizedBox(height: 14),
      Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 7),
      Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60, height: 1.4)),
    ]),
  ));
}
