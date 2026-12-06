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
}
