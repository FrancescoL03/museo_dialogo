import 'package:supabase_flutter/supabase_flutter.dart';

typedef Opera = Map<String, dynamic>;

class MuseoApi {
  static SupabaseClient get client => Supabase.instance.client;

  // Verifica che l'utente sia il curatore autorizzato
  static Future<bool> isCuratore() async {
    if (client.auth.currentUser == null) {
      return false;
    }

    final risultato = await client.rpc('is_curatore');

    return risultato == true;
  }

  // Login curatore
  static Future<void> login(String email, String password) async {
    await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    try {
      if (!await isCuratore()) {
        throw Exception('Utente non autorizzato');
      }
    } catch (_) {
      await client.auth.signOut();
      rethrow;
    }
  }

  // Logout curatore
  static Future<void> logout() async {
    await client.auth.signOut();
  }

  // Recupera tutte le opere
  static Future<List<Opera>> elencoOpere() async {
    final dati = await client.from('opere').select().order('titolo');

    return List<Opera>.from(dati);
  }

  // Aggiunge una nuova opera
  static Future<void> aggiungiOpera(Opera opera) async {
    await client.from('opere').insert(opera);
  }

  // Modifica un'opera esistente
  static Future<void> modificaOpera(int id, Opera opera) async {
    await client.from('opere').update(opera).eq('id', id).select('id').single();
  }

  // Elimina un'opera
  static Future<void> eliminaOpera(int id) async {
    await client.from('opere').delete().eq('id', id).select('id').single();
  }

  // Comunicazione con la Edge Function
  static Future<String> richiestaAI(Map<String, dynamic> dati) async {
    // Accesso anonimo per i visitatori
    if (client.auth.currentSession == null) {
      await client.auth.signInAnonymously();
    }

    var sessione = client.auth.currentSession;

    // Aggiorna la sessione se scaduta
    if (sessione != null && sessione.isExpired) {
      await client.auth.refreshSession();
      sessione = client.auth.currentSession;
    }

    if (sessione == null) {
      throw Exception('Sessione non disponibile');
    }

    try {
      final risultato = await client.functions.invoke(
        'museo-ai',
        headers: {'Authorization': 'Bearer ${sessione.accessToken}'},
        body: dati,
      );

      final risposta = risultato.data;

      if (risposta is Map && risposta['risposta'] is String) {
        return risposta['risposta'] as String;
      }

      throw Exception('Risposta AI non valida');
    } on FunctionException catch (e) {
      final dettagli = e.details;

      if (dettagli is Map && dettagli['errore'] is String) {
        throw Exception(dettagli['errore']);
      }

      throw Exception('Errore AI (${e.status}): $dettagli');
    }
  }

  // Generazione descrizione per il curatore
  static Future<String> generaDescrizione({
    required String titolo,
    required String autore,
    required String anno,
    required String informazioni,
  }) async {
    return richiestaAI({
      'modalita': 'genera',
      'titolo': titolo,
      'autore': autore,
      'anno': anno,
      'informazioni': informazioni,
    });
  }

  // Personalizzazione descrizione
  static Future<String> personalizzaDescrizione({
    required int operaId,
    required String lingua,
    required String livello,
  }) async {
    return richiestaAI({
      'modalita': 'personalizza',
      'opera_id': operaId,
      'lingua': lingua,
      'livello': livello,
    });
  }

  // Domanda del visitatore
  static Future<String> chiediAI({
    required int operaId,
    required String domanda,
    required String lingua,
    required String livello,
  }) async {
    return richiestaAI({
      'modalita': 'domanda',
      'opera_id': operaId,
      'domanda': domanda,
      'lingua': lingua,
      'livello': livello,
    });
  }
}
