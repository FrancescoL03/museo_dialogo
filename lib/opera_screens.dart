import 'package:flutter/material.dart';

import 'visitatore_ai.dart';
import 'museo_api.dart';

// Widget riutilizzabile per le immagini delle opere
class ImmagineOpera extends StatelessWidget {
  final String url;
  final double altezza;

  const ImmagineOpera({super.key, required this.url, this.altezza = 200});

  Widget segnaposto() {
    return Container(
      height: altezza,
      width: double.infinity,
      color: const Color(0xFFE6EBE8),
      child: const Icon(
        Icons.image_outlined,
        size: 48,
        color: Color(0xFF163D39),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) {
      return segnaposto();
    }

    return Image.network(
      url,
      height: altezza,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return segnaposto();
      },
    );
  }
}

// --------------------------------------------------
// DETTAGLIO OPERA - VISITATORE
// --------------------------------------------------

class DettaglioOperaScreen extends StatelessWidget {
  final Opera opera;

  const DettaglioOperaScreen({super.key, required this.opera});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dettaglio opera')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: ImmagineOpera(
              url: opera['immagine_url'] as String,
              altezza: 260,
            ),
          ),

          const SizedBox(height: 24),

          Text(
            opera['titolo'] as String,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 8),

          Text(opera['autore'] as String, style: const TextStyle(fontSize: 19)),

          Text(opera['anno'] as String, style: const TextStyle(fontSize: 16)),

          const SizedBox(height: 24),

          const Divider(),

          const SizedBox(height: 16),

          const Text(
            'Descrizione',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 12),

          Text(
            opera['descrizione'] as String,
            style: const TextStyle(fontSize: 17, height: 1.5),
          ),
          const SizedBox(height: 24),

          VisitatoreAI(operaId: opera['id'] as int),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// AGGIUNTA E MODIFICA OPERA - CURATORE
// --------------------------------------------------

class ModificaOperaScreen extends StatefulWidget {
  final Opera? opera;

  const ModificaOperaScreen({super.key, this.opera});

  @override
  State<ModificaOperaScreen> createState() => _ModificaOperaScreenState();
}

class _ModificaOperaScreenState extends State<ModificaOperaScreen> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController titolo;
  late final TextEditingController autore;
  late final TextEditingController anno;
  late final TextEditingController immagine;
  late final TextEditingController informazioni;
  late final TextEditingController descrizione;

  bool caricamento = false;
  bool generazione = false;

  @override
  void initState() {
    super.initState();

    titolo = TextEditingController(
      text: widget.opera?['titolo'] as String? ?? '',
    );

    autore = TextEditingController(
      text: widget.opera?['autore'] as String? ?? '',
    );

    anno = TextEditingController(text: widget.opera?['anno'] as String? ?? '');

    immagine = TextEditingController(
      text: widget.opera?['immagine_url'] as String? ?? '',
    );

    informazioni = TextEditingController(
      text: widget.opera?['informazioni'] as String? ?? '',
    );

    descrizione = TextEditingController(
      text: widget.opera?['descrizione'] as String? ?? '',
    );
  }

  @override
  void dispose() {
    titolo.dispose();
    autore.dispose();
    anno.dispose();
    immagine.dispose();
    informazioni.dispose();
    descrizione.dispose();
    super.dispose();
  }

  Future<void> generaAI() async {
    if (generazione || caricamento) return;

    if (titolo.text.trim().isEmpty ||
        autore.text.trim().isEmpty ||
        informazioni.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Inserisci titolo, autore e informazioni sull’opera'),
        ),
      );
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      generazione = true;
    });

    try {
      final risultato = await MuseoApi.generaDescrizione(
        titolo: titolo.text.trim(),
        autore: autore.text.trim(),
        anno: anno.text.trim(),
        informazioni: informazioni.text.trim(),
      );

      if (!mounted) return;

      descrizione.text = risultato;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Descrizione generata. Controllala prima di salvare.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Errore: $e')));
    } finally {
      if (mounted) {
        setState(() {
          generazione = false;
        });
      }
    }
  }

  // Salva una nuova opera oppure modifica quella esistente
  Future<void> salva() async {
    if (!formKey.currentState!.validate()) return;

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      caricamento = true;
    });

    final Opera dati = {
      'titolo': titolo.text.trim(),
      'autore': autore.text.trim(),
      'anno': anno.text.trim(),
      'immagine_url': immagine.text.trim(),
      'informazioni': informazioni.text.trim(),
      'descrizione': descrizione.text.trim(),
    };

    try {
      if (widget.opera == null) {
        await MuseoApi.aggiungiOpera(dati);
      } else {
        await MuseoApi.modificaOpera(widget.opera!['id'] as int, dati);
      }

      if (!mounted) return;

      Navigator.pop(context, true);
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

  // Campo di testo riutilizzabile
  Widget campo(
    TextEditingController controller,
    String label, {
    int righe = 1,
    bool obbligatorio = true,
    bool url = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !caricamento && !generazione,
        maxLines: righe,
        keyboardType: url ? TextInputType.url : TextInputType.text,
        decoration: InputDecoration(labelText: label, alignLabelWithHint: true),
        validator: (valore) {
          final testo = valore?.trim() ?? '';

          if (obbligatorio && testo.isEmpty) {
            return 'Campo obbligatorio';
          }

          if (url && testo.isNotEmpty) {
            final uri = Uri.tryParse(testo);

            if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
              return 'Inserisci un URL HTTPS valido';
            }
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final modifica = widget.opera != null;

    return Scaffold(
      appBar: AppBar(title: Text(modifica ? 'Modifica opera' : 'Nuova opera')),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            campo(titolo, 'Titolo'),
            campo(autore, 'Autore'),

            campo(anno, 'Anno o periodo storico', obbligatorio: false),

            campo(immagine, 'URL immagine', obbligatorio: false, url: true),

            campo(informazioni, 'Informazioni sull\'opera', righe: 5),

            OutlinedButton.icon(
              onPressed: generazione || caricamento ? null : generaAI,

              icon: generazione
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome),

              label: Text(
                generazione
                    ? 'Generazione in corso...'
                    : 'Genera descrizione con AI',
              ),
            ),

            const SizedBox(height: 16),

            campo(descrizione, 'Descrizione per i visitatori', righe: 6),

            const SizedBox(height: 8),

            FilledButton.icon(
              onPressed: caricamento || generazione ? null : salva,
              icon: const Icon(Icons.save_outlined),
              label: Text(caricamento ? 'Salvataggio...' : 'Salva opera'),
            ),
          ],
        ),
      ),
    );
  }
}
