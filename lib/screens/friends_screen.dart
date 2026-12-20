import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class FriendsScreen extends StatefulWidget {
  final FirestoreService svc;
  const FriendsScreen({super.key, required this.svc});
  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> {
  final _search = TextEditingController();
  bool _searching = false;
  UserModel? _found;
  String? _message;
  List<UserModel> _friends = [];
  List<UserModel> _pending = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final me = await widget.svc.getUser();
    if (me == null) return;
    final friends = await widget.svc.getUsersByIds(me.friends);
    final pending = await widget.svc.getUsersByIds(me.friendRequests);
    if (!mounted) return;
    setState(() { _friends = friends; _pending = pending; });
  }

  Future<void> _searchUser() async {
    final q = _search.text.trim();
    if (q.isEmpty) return;
    setState(() { _searching = true; _found = null; _message = null; });
    try {
      final u = await widget.svc.findUserByUsername(q);
      if (!mounted) return;
      if (u == null || u.uid == widget.svc.uid) {
        setState(() { _message = u == null ? 'User not found' : "That's you!"; });
      } else {
        setState(() => _found = u);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _message = 'Search failed: $e');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _send() async {
    if (_found == null) return;
    await widget.svc.sendFriendRequest(_found!.uid);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Friend request sent')));
    setState(() { _found = null; _search.clear(); });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Friends')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _search,
            decoration: InputDecoration(
              labelText: 'Search by username',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(icon: const Icon(Icons.send), onPressed: _searchUser),
            ),
            onSubmitted: (_) => _searchUser(),
          ),
          if (_searching) const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator())),
          if (_message != null) Padding(padding: const EdgeInsets.all(12), child: Text(_message!, style: const TextStyle(color: AppColors.danger))),
          if (_found != null) Card(child: ListTile(
            leading: CircleAvatar(child: Text(_found!.name.isNotEmpty ? _found!.name[0].toUpperCase() : '?')),
            title: Text(_found!.name),
            subtitle: Text('@${_found!.username}  •  ${_found!.rank}'),
            trailing: ElevatedButton(onPressed: _send, child: const Text('Add')),
          )),
          const SizedBox(height: 20),
          const Text('Pending requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_pending.isEmpty) const Text('No pending requests', style: TextStyle(color: AppColors.textSecondary)),
          ..._pending.map((u) => Card(child: ListTile(
            leading: CircleAvatar(child: Text(u.name.isNotEmpty ? u.name[0].toUpperCase() : '?')),
            title: Text(u.name),
            subtitle: Text('@${u.username}'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(icon: const Icon(Icons.check, color: AppColors.accentGreen), onPressed: () async { await widget.svc.acceptFriendRequest(u.uid); _load(); }),
              IconButton(icon: const Icon(Icons.close, color: AppColors.danger), onPressed: () async { await widget.svc.declineFriendRequest(u.uid); _load(); }),
            ]),
          ))),
          const SizedBox(height: 20),
          const Text('Your friends', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_friends.isEmpty) const Text('No friends yet. Search by username to add someone.', style: TextStyle(color: AppColors.textSecondary)),
          ..._friends.map((u) => Card(child: ListTile(
            leading: Text(UserModel.rankBadge(u.rank), style: const TextStyle(fontSize: 24)),
            title: Text(u.name),
            subtitle: Text('@${u.username}  •  ${u.rank}'),
            trailing: Text('${u.totalProteinEarned}g', style: const TextStyle(color: AppColors.accentGreen)),
          ))),
        ],
      ),
    );
  }
}
