import 'package:checkutil/Admin/home_admin.dart';
import 'package:checkutil/Componentes/theme.dart';
import 'package:checkutil/Mobile/Qrcodes/home_qr.dart';
import 'package:checkutil/Login/login.dart';
import 'package:checkutil/Mobile/User%20Inspect/auditor_local.dart';
import 'package:checkutil/Mobile/User_Adm/home_adm_mob.dart';

import 'package:checkutil/New/screens/splash_screen.dart';

import 'package:checkutil/Services/agendamentos_provider.dart';
import 'package:checkutil/Services/checklist_finalizado_provider.dart';
import 'package:checkutil/Services/checklist_global_provider.dart';
import 'package:checkutil/Services/empresa_provider.dart';
import 'package:checkutil/Services/equipamento_finalizado.dart';
import 'package:checkutil/Services/equipamentos.dart';
import 'package:checkutil/Services/journey_provider.dart';
import 'package:checkutil/Services/local_provider.dart';
import 'package:checkutil/Services/naoconforme_locais.dart';
import 'package:checkutil/Services/naoconforme_veiculos.dart';
import 'package:checkutil/Services/ocorrencia_estado.dart';
import 'package:checkutil/Services/relatorios_veiculos_provider.dart';
import 'package:checkutil/Services/routes.dart';
import 'package:checkutil/Services/unidades_provider.dart';
import 'package:checkutil/Services/veiculo_finalizado_provider.dart';
import 'package:checkutil/Services/veiculos_global_provider.dart';
import 'package:checkutil/Services/veiculos_provider.dart';
import 'package:checkutil/Services/venda_estado.dart';
import 'package:checkutil/Web/Veiculos/auditor_veiculos.dart';
import 'package:checkutil/Web/Veiculos/checklist_veiculos.dart';
import 'package:checkutil/Web/auditor_page.dart';
import 'package:checkutil/firebase_options.dart';
import 'package:checkutil/home_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializando o Firebase com as opções corretas para Web/Android/iOS
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => VendaState()),
      ChangeNotifierProvider(create: (_) => UnidadeProvider()),

      ChangeNotifierProxyProvider<UnidadeProvider, AgendamentosProvider>(
        create: (_) => AgendamentosProvider(),
        update: (_, unidadeProvider, agProvider) {
          agProvider ??= AgendamentosProvider();

          final empresaId = unidadeProvider.empresaId;
          final unidade = unidadeProvider.unidadeSelecionada;

          if (empresaId != null && unidade != null) {
            agProvider.syncComUnidade(
              empresaId: empresaId,
              unidade: unidade,
            );
          }

          return agProvider;
        },
      ),

      ChangeNotifierProvider(create: (_) => OcorrenciaEstado()),
      ChangeNotifierProvider(create: (_) => LocalProvider()),
      ChangeNotifierProvider(create: (_) => VeiculoProvider()),
      ChangeNotifierProvider(create: (_) => RelatoriosVeiculosProvider()),
      ChangeNotifierProvider(create: (_) => VeiculoFinalizadoProvider()..carregarVeiculos()),
      ChangeNotifierProvider(create: (_) => ItensNaoConformesVeiculos()),
      ChangeNotifierProvider(create: (_) => ItensNaoConformesLocais()),
      ChangeNotifierProvider(create: (_) => ChecklistGlobalProvider()),
      ChangeNotifierProvider(create: (_) => VeiculosGlobalProvider()),
      ChangeNotifierProvider(create: (_) => JourneyProvider()),
      ChangeNotifierProvider(create: (_) => ChecklistFinalizadoProvider()),
      ChangeNotifierProvider(create: (_) => EquipamentoFinalizado()),

      // ✅ EMPRESA PROVIDER CORRETO (via UnidadeProvider)
      ChangeNotifierProxyProvider<UnidadeProvider, EmpresaProvider>(
        create: (_) => EmpresaProvider(empresaId: ''),
        update: (_, unidadeProvider, empresaProvider) {
          final empresaId = unidadeProvider.empresaId ?? '';

          empresaProvider ??= EmpresaProvider(empresaId: '');

          if (empresaId.isNotEmpty) {
            empresaProvider.atualizarEmpresa(empresaId);
          }

          return empresaProvider;
        },
      ),
      // ✅ UNIDADE LISTA PROVIDER CORRETO (via UnidadeProvider)
      ChangeNotifierProxyProvider<UnidadeProvider, UnidadeListaProvider>(
        create: (_) => UnidadeListaProvider(empresaId: ''),
        update: (_, unidadeProvider, unidadeListaProvider) {
          final empresaId = unidadeProvider.empresaId ?? '';

          unidadeListaProvider ??= UnidadeListaProvider(empresaId: '');

          if (empresaId.isNotEmpty) {
            unidadeListaProvider.atualizarEmpresa(empresaId);
          }

          return unidadeListaProvider;
        },
      ),
    ],
    child: const MyApp(),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 820), // Tamanho base para dimensionamento
      minTextAdapt: true, // Ajusta automaticamente os textos
      builder: (context, child) {
        final bool isSmallScreen = MediaQuery.of(context).size.width < 600;
        return MaterialApp(
          title: 'CheckUtil',
          theme: lightTheme,
          darkTheme: darkTheme,
          themeMode: ThemeMode.system, // Usa o tema do sistema
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('pt', 'BR'), // Português do Brasil
            Locale('en', 'US'), // Inglês (opcional)
            // Adicione outros idiomas se necessário
          ],
          home: kIsWeb ? const HomePage() : const SplashScreen(),

          onGenerateRoute: (RouteSettings settings) {
            return Routes.fadeThrough(settings, (context) {
              final uri = Uri.parse(settings.name ?? ''); // Parse da URL para capturar parâmetros

              switch (uri.path) {
                case Routes.login:
                  return const LoginPage(
                    placa: '',
                    unidade: '',
                    tipoVeiculo: '',
                    tag: '',
                    agendamentoId: '',
                  );
                case Routes.cadastroAdmin:
                  return const AdminPage();
                case Routes.empresaMobile:
                  return const HomeAdmMob();
                case Routes.splashscreen:
                  return SplashScreen();
                case Routes.auditorPage:
                  return AuditorPage();
                case Routes.auditorLocal:
                  return LocalAuditorPage();
                case Routes.auditorVeiculos:
                  return AuditorVeiculosPage();
                case Routes.checklistVeiculos:
                  return const ChecklistPlacaScreen(placa: '', unidade: '', tipoVeiculo: '');

                case Routes.homeQr:
                  return const HomeQRScreen();

                default:
                  return const SizedBox.shrink();
              }
            });
          },
          debugShowCheckedModeBanner: false, // Removendo a faixa de debug
        );
      },
    );
  }
}
