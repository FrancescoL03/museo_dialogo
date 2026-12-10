import 'package:flutter/material.dart';

import 'museo_api.dart';

class VisitatoreAI extends StatefulWidget {
  final int operaId;

  const VisitatoreAI({super.key, required this.operaId});

  @override
  State<VisitatoreAI> createState() => _VisitatoreAIState();
}

class _VisitatoreAIState extends State<VisitatoreAI> {
  String lingua = 'Italiano';
  String livello = 'Semplice';

  String descrizionePersonalizzata = '';
  String rispostaAI = '';

  final domandaController = TextEditingController();

  bool caricamento = false;
  bool caricamentoDomanda = false;

  bool get occupato => caricamento || caricamentoDomanda;

  @override
  void dispose() {
    domandaController.dispose();
    super.dispose();
  }

  // =============================================
  // PERSONALIZZAZIONE DELLA DESCRIZIONE
  // =============================================

  Future<void> personalizza() async {
    if (occupato) return;

    setState(() {
      caricamento = true;
      descrizionePersonalizzata = '';
    });

    try {
      final risultato = await MuseoApi.personalizzaDescrizione(
        operaId: widget.operaId,
        lingua: lingua,
        livello: livello,
      );

      if (!mounted) return;

      setState(() {
        descrizionePersonalizzata = risultato;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Errore: $e')));
    } finally {
      if (mounted) {
        setState(() {
          caricamento = false;
        });
      }
    }
  }

  // =============================================
  // DOMANDE E RISPOSTE
  // =============================================

  Future<void> inviaDomanda() async {
    if (occupato) return;

    final domanda = domandaController.text.trim();

    if (domanda.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Inserisci una domanda')));
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      caricamentoDomanda = true;
      rispostaAI = '';
    });

    try {
      final risultato = await MuseoApi.chiediAI(
        operaId: widget.operaId,
        domanda: domanda,
        lingua: lingua,
        livello: livello,
      );

      if (!mounted) return;

      setState(() {
        rispostaAI = risultato;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Errore: $e')));
    } finally {
      if (mounted) {
        setState(() {
          caricamentoDomanda = false;
        });
      }
    }
  }

  // =============================================
  // CARD RIUTILIZZABILE PER I RISULTATI AI
  // =============================================

  Widget cardRisultato(String titolo, String contenuto) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titolo,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            Text(contenuto, style: const TextStyle(fontSize: 16, height: 1.5)),

            const SizedBox(height: 12),

            const Text(
              'Contenuto generato dall’intelligenza artificiale.',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ),
      ),
    );
  }

  // =============================================
  // INTERFACCIA GRAFICA
  // =============================================

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),

        const SizedBox(height: 16),

        // PERSONALIZZAZIONE
        const Text(
          'Personalizza la descrizione',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 16),

        const Text('Lingua'),

        DropdownButton<String>(
          value: lingua,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'Italiano', child: Text('Italiano')),
            DropdownMenuItem(value: 'English', child: Text('English')),
          ],
          onChanged: occupato
              ? null
              : (valore) {
                  setState(() {
                    lingua = valore!;
                    descrizionePersonalizzata = '';
                    rispostaAI = '';
                  });
                },
        ),

        const SizedBox(height: 16),

        const Text('Livello di approfondimento'),

        DropdownButton<String>(
          value: livello,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'Semplice', child: Text('Semplice')),
            DropdownMenuItem(
              value: 'Approfondita',
              child: Text('Approfondita'),
            ),
          ],
          onChanged: occupato
              ? null
              : (valore) {
                  setState(() {
                    livello = valore!;
                    descrizionePersonalizzata = '';
                    rispostaAI = '';
                  });
                },
        ),

        const SizedBox(height: 16),

        FilledButton.icon(
          onPressed: occupato ? null : personalizza,
          icon: const Icon(Icons.auto_awesome),
          label: Text(
            caricamento ? 'Elaborazione in corso...' : 'Personalizza con AI',
          ),
        ),

        if (caricamento) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator()),
        ],

        if (descrizionePersonalizzata.isNotEmpty) ...[
          const SizedBox(height: 20),

          cardRisultato(
            'Descrizione personalizzata',
            descrizionePersonalizzata,
          ),
        ],

        const SizedBox(height: 24),

        const Divider(),

        const SizedBox(height: 16),

        // DOMANDE E RISPOSTE
        const Text(
          'Chiedi all\'AI',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),

        const SizedBox(height: 8),

        const Text('Hai qualche curiosità su quest\'opera?'),

        const SizedBox(height: 16),

        TextField(
          controller: domandaController,
          enabled: !occupato,
          maxLines: 3,
          maxLength: 500,
          onChanged: (_) {
            if (rispostaAI.isNotEmpty) {
              setState(() {
                rispostaAI = '';
              });
            }
          },
          decoration: const InputDecoration(
            labelText: 'La tua domanda',
            hintText: 'Scrivi qui la tua curiosità...',
          ),
        ),

        const Text(
          'Le domande e le risposte vengono salvate '
          'e sono consultabili dal curatore. '
          'Non inserire dati personali.',
          style: TextStyle(fontSize: 12),
        ),

        const SizedBox(height: 12),

        FilledButton.icon(
          onPressed: occupato ? null : inviaDomanda,
          icon: const Icon(Icons.send),
          label: Text(
            caricamentoDomanda ? 'Elaborazione in corso...' : 'Invia domanda',
          ),
        ),

        if (caricamentoDomanda) ...[
          const SizedBox(height: 16),
          const Center(child: CircularProgressIndicator()),
        ],

        if (rispostaAI.isNotEmpty) ...[
          const SizedBox(height: 20),

          cardRisultato('Risposta dell\'AI', rispostaAI),
        ],
      ],
    );
  }
}
