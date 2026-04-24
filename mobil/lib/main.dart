import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/network/dio_client.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/document_provider.dart';
import 'providers/theme_provider.dart';
import 'router/app_router.dart';
import 'services/auth_service.dart';
import 'services/document_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  // Required so DateFormat('d MMMM y', 'tr_TR') has loaded month names.
  await initializeDateFormatting('tr_TR');
  runApp(const DocuMindApp());
}

class DocuMindApp extends StatefulWidget {
  const DocuMindApp({super.key});

  @override
  State<DocuMindApp> createState() => _DocuMindAppState();
}

class _DocuMindAppState extends State<DocuMindApp> {
  late final AuthProvider _authProvider;
  late final DocumentProvider _documentProvider;
  late final ThemeProvider _themeProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();

    // Build the shared Dio first; the interceptor needs a callback that
    // forwards 401 responses to AuthProvider so the router can redirect.
    AuthProvider? authRef;
    final dioClient = DioClient(
      onUnauthorized: () async {
        await authRef?.handleUnauthorized();
      },
    );

    final authService = AuthService(dioClient.dio);
    final documentService = DocumentService(dioClient.dio);

    _authProvider = AuthProvider(authService);
    authRef = _authProvider;
    _documentProvider = DocumentProvider(documentService);
    _themeProvider = ThemeProvider();
    _router = AppRouter.build(_authProvider);

    _authProvider.bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _documentProvider),
        ChangeNotifierProvider.value(value: _themeProvider),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.mode,
            routerConfig: _router,
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('tr'), Locale('en')],
            locale: const Locale('tr'),
          );
        },
      ),
    );
  }
}
