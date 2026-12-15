import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/business.dart';

class BusinessService {
  final SupabaseClient _client;

  BusinessService(this._client);

  Future<List<Business>> fetchBusinesses() async {
    final rows = await _client
        .from('businesses')
        .select()
        .eq('is_active', true)
        .order('created_at', ascending: false);
    return rows.map(Business.fromSupabase).toList();
  }

  Future<bool> isCurrentUserAdmin() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;

    final row = await _client
        .from('user_roles')
        .select('is_admin')
        .eq('user_id', userId)
        .maybeSingle();
    return row?['is_admin'] == true;
  }

  Future<Business> createBusiness(Business business) async {
    final data = business.toSupabase();
    data['created_by'] = _client.auth.currentUser!.id;
    final row = await _client.from('businesses').insert(data).select().single();
    return Business.fromSupabase(row);
  }

  Future<Business> updateBusiness(Business business) async {
    final row = await _client
        .from('businesses')
        .update(business.toSupabase())
        .eq('id', business.id)
        .select()
        .single();
    return Business.fromSupabase(row);
  }

  Future<Business> renameBusiness(String id, String name) async {
    final row = await _client
        .from('businesses')
        .update({'name': name.trim()})
        .eq('id', id)
        .select()
        .single();
    return Business.fromSupabase(row);
  }

  Future<void> deleteBusiness(String id) async {
    await _client.from('businesses').delete().eq('id', id);
  }

  Future<void> deleteBusinessImage(String imageUrl) async {
    final uri = Uri.tryParse(imageUrl);
    if (uri == null) return;

    final storageUrl = Uri.parse(_client.storage.url);
    const expectedPrefix = ['storage', 'v1', 'object', 'public'];
    final segments = uri.pathSegments;
    if (uri.host != storageUrl.host ||
        segments.length <= expectedPrefix.length + 1 ||
        segments.take(expectedPrefix.length).join('/') !=
            expectedPrefix.join('/') ||
        segments[expectedPrefix.length] != 'business-images') {
      return;
    }

    final path = segments.skip(expectedPrefix.length + 1).join('/');
    if (path.isNotEmpty) {
      await _client.storage.from('business-images').remove([path]);
    }
  }
}
