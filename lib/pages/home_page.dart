import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Post>> _futurePosts;
  bool _loadedFromCache = false;
  DateTime? _lastRefresh;

  @override
  void initState() {
    super.initState();
    _futurePosts = _loadInitialData();
  }

  Future<List<Post>> _loadInitialData() async {
    final cached = await LocalStorageService.loadCachedPosts();
    final last = await LocalStorageService.loadLastRefresh();

    if (cached != null && cached.isNotEmpty) {
      setState(() {
        _loadedFromCache = true;
        _lastRefresh = last;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Loaded from Cache")));
      });

      return cached;
    } else {
      final posts = await ApiService.fetchPosts();
      await LocalStorageService.savePosts(posts);
      await LocalStorageService.saveLastRefresh(DateTime.now());

      setState(() {
        _loadedFromCache = false;
        _lastRefresh = DateTime.now();
      });

      return posts;
    }
  }

  Future<List<Post>> _refreshFromApi() async {
    final posts = await ApiService.fetchPosts();
    await LocalStorageService.savePosts(posts);

    final now = DateTime.now();
    await LocalStorageService.saveLastRefresh(now);

    setState(() {
      _loadedFromCache = false;
      _lastRefresh = now;
      _futurePosts = Future.value(posts);
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Refreshed from API")));

    return posts;
  }

  Future<void> _clearCache() async {
    await LocalStorageService.clearCache();

    setState(() {
      _futurePosts = Future.value([]);
      _lastRefresh = null;
      _loadedFromCache = false;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Cache Cleared")));
  }

  String _formatDate(DateTime dt) {
    return DateFormat("yyyy-MM-dd HH:mm:ss").format(dt);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Week 11 - Posts"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _futurePosts = _refreshFromApi();
              });
            },
          ),
          IconButton(icon: const Icon(Icons.delete), onPressed: _clearCache),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            if (_loadedFromCache) ...[
              Row(
                children: const [
                  Icon(Icons.info, color: Colors.orange),
                  SizedBox(width: 8),
                  Text(
                    "Data loaded from cache",
                    style: TextStyle(color: Colors.orange),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _lastRefresh == null
                      ? "Last refresh: -"
                      : "Last refresh: ${_formatDate(_lastRefresh!)}",
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _futurePosts = _refreshFromApi();
                    });
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text("Refresh"),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<List<Post>>(
                future: _futurePosts,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text("Error: ${snapshot.error}"));
                  } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const Center(child: Text("No posts available"));
                  }

                  final posts = snapshot.data!;

                  return RefreshIndicator(
                    onRefresh: _refreshFromApi,
                    child: ListView.separated(
                      itemCount: posts.length,
                      separatorBuilder: (_, __) => const Divider(),
                      itemBuilder: (context, index) {
                        final p = posts[index];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(p.userId.toString()),
                          ),
                          title: Text(
                            p.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            p.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => _showDetail(p),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetail(Post post) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(post.title),
        content: Text(post.body),
        actions: [
          TextButton(
            child: const Text("Close"),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
