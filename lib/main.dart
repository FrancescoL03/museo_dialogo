import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';
import 'museo_api.dart';
import 'login_screen.dart';
import 'opera_screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MuseoDialogo',

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF163D39)),

        scaffoldBackgroundColor: const Color(0xFFF8F7F2),

        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF163D39),
          foregroundColor: Colors.white,
        ),

        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Opera>> opere;

  bool curatore = false;
  bool accessoInCorso = true;

  @override
  void initState() {
    super.initState();

    opere = MuseoApi.elencoOpere();
    ripristinaSessione();
  }

  // Controlla se esiste già una sessione curatore
  Future<void> ripristinaSessione() async {
    try {
      final autorizzato = await MuseoApi.isCuratore();

      if (!mounted) return;

      setState(() {
        curatore = autorizzato;
      });
    } catch (e) {
      if (!mounted) return;
      mostraMessaggio('Errore durante il controllo sessione');
    } finally {
      if (mounted) {
        setState(() {
          accessoInCorso = false;
        });
      }
    }
  }

  void mostraMessaggio(String testo) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(testo)));
  }

  // Aggiorna il catalogo
  void aggiornaOpere() {
    setState(() {
      opere = MuseoApi.elencoOpere();
    });
  }

  // Apre il login
  Future<void> accedi() async {
    final risultato = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );

    if (!mounted) return;

    if (risultato == true) {
      setState(() {
        curatore = true;
      });

      mostraMessaggio('Accesso effettuato');
    }
  }

  // Torna alla modalità visitatore
  Future<void> esci() async {
    setState(() {
      accessoInCorso = true;
    });

    try {
      await MuseoApi.logout();

      if (!mounted) return;

      setState(() {
        curatore = false;
      });

      mostraMessaggio('Logout effettuato');
    } catch (e) {
      if (!mounted) return;
      mostraMessaggio('Errore durante il logout: $e');
    } finally {
      if (mounted) {
        setState(() {
          accessoInCorso = false;
        });
      }
    }
  }

  // Apre il form di inserimento o modifica
  Future<void> apriEditor([Opera? opera]) async {
    final salvata = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ModificaOperaScreen(opera: opera)),
    );

    if (!mounted) return;

    if (salvata == true) {
      aggiornaOpere();
      mostraMessaggio('Opera salvata correttamente');
    }
  }

  // Apre il dettaglio dell'opera
  void apriDettaglio(Opera opera) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => DettaglioOperaScreen(opera: opera)),
    );
  }

  // Elimina un'opera dopo la conferma
  Future<void> elimina(Opera opera) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Elimina opera'),
        content: Text(
          'Vuoi eliminare "${opera['titolo']}"? '
          'Verranno eliminate anche le domande associate.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),

          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Elimina', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (!mounted || conferma != true) return;

    try {
      await MuseoApi.eliminaOpera(opera['id'] as int);

      if (!mounted) return;

      aggiornaOpere();
      mostraMessaggio('Opera eliminata');
    } catch (e) {
      if (!mounted) return;
      mostraMessaggio('Errore: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(curatore ? 'Area curatore' : 'MuseoDialogo'),

        actions: [
          IconButton(
            onPressed: aggiornaOpere,
            tooltip: 'Aggiorna catalogo',
            icon: const Icon(Icons.refresh),
          ),

          IconButton(
            onPressed: accessoInCorso ? null : (curatore ? esci : accedi),

            tooltip: curatore ? 'Logout' : 'Accesso curatore',

            icon: Icon(curatore ? Icons.logout : Icons.person_outline),
          ),
        ],
      ),

      floatingActionButton: curatore && !accessoInCorso
          ? FloatingActionButton.extended(
              onPressed: () => apriEditor(),
              icon: const Icon(Icons.add),
              label: const Text('Nuova opera'),
            )
          : null,

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              curatore ? 'Gestisci il catalogo' : 'Esplora le opere',

              style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Opera>>(
              future: opere,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Errore nel caricamento:\n'
                        '${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final lista = snapshot.data ?? [];

                if (lista.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.account_balance_outlined, size: 70),

                        SizedBox(height: 16),

                        Text('Nessuna opera disponibile'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: lista.length,
                  itemBuilder: (context, index) {
                    final opera = lista[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),

                      clipBehavior: Clip.antiAlias,

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ImmagineOpera(
                            url: opera['immagine_url'] as String,
                            altezza: 180,
                          ),

                          ListTile(
                            title: Text(
                              opera['titolo'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            subtitle: Text(
                              '${opera['autore']}\n'
                              '${opera['anno']}',
                            ),

                            isThreeLine: true,

                            onTap: () => apriDettaglio(opera),

                            trailing: const Icon(Icons.chevron_right),
                          ),

                          if (curatore)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: 12,
                                bottom: 8,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,

                                children: [
                                  IconButton(
                                    onPressed: accessoInCorso
                                        ? null
                                        : () => apriEditor(opera),
                                    tooltip: 'Modifica',
                                    icon: const Icon(Icons.edit_outlined),
                                  ),

                                  IconButton(
                                    onPressed: accessoInCorso
                                        ? null
                                        : () => elimina(opera),
                                    tooltip: 'Elimina',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
