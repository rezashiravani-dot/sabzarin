import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const SabzarinApp());
}

class SabzarinApp extends StatelessWidget {
  const SabzarinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'سبزآرین',
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xff2e7d32),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: StorePage(),
      ),
    );
  }
}

class Product {
  final int id;
  final String name;
  final String price;
  final String image;
  final String description;

  Product({
    required this.id,
    required this.name,
    required this.price,
    required this.image,
    required this.description,
  });

  factory Product.fromJson(Map<String, dynamic> j) {
    return Product(
      id: (j['id'] as num?)?.toInt() ?? 0,
      name: _strip(j['name'] ?? 'بدون نام'),
      price: (j['price'] ?? '').toString(),
      image: (j['images'] is List && (j['images'] as List).isNotEmpty)
          ? (j['images'][0]['src'] ?? '').toString()
          : '',
      description: _strip(j['short_description'] ?? ''),
    );
  }

  static String _strip(dynamic s) {
    return s.toString().replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', ' ').trim();
  }
}

class StoreApi {
  final String base = 'https://sabzarin.ir/wp-json/wc/v3/products';

  Future<List<Product>> products() async {
    final key = const String.fromEnvironment('WC_CONSUMER_KEY');
    final secret = const String.fromEnvironment('WC_CONSUMER_SECRET');
    final params = <String, String>{
      'per_page': '40',
      'status': 'publish',
      'orderby': 'date',
      'order': 'desc',
    };
    if (key.isNotEmpty && secret.isNotEmpty) {
      params['consumer_key'] = key;
      params['consumer_secret'] = secret;
    }
    final response = await http.get(
      Uri.parse(base).replace(queryParameters: params),
      headers: {
        'Accept': 'application/json',
        'Accept-Charset': 'utf-8',
        'User-Agent': 'Sabzarin-Flutter/1.0',
      },
    ).timeout(const Duration(seconds: 20));

    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'خطا در دریافت اطلاعات (${response.statusCode})';
      try {
        final dynamic data = jsonDecode(body);
        message = data['message']?.toString() ?? message;
      } catch (_) {}
      throw Exception(message);
    }
    final List list = jsonDecode(body) as List;
    return list.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
  }
}

class StorePage extends StatefulWidget {
  const StorePage({super.key});

  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final StoreApi api = StoreApi();
  late Future<List<Product>> _future;
  final List<Product> cart = [];

  @override
  void initState() {
    super.initState();
    _future = api.products();
  }

  void _reload() {
    setState(() {
      _future = api.products();
    });
  }

  void _showCart(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: SizedBox(
          height: 350,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  'سبد خرید (${cart.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Divider(),
                Expanded(
                  child: cart.isEmpty
                      ? const Center(child: Text('سبد خرید خالی است'))
                      : ListView.builder(
                          itemCount: cart.length,
                          itemBuilder: (_, i) => ListTile(
                            title: Text(cart[i].name),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                setState(() => cart.removeAt(i));
                                Navigator.pop(context);
                                _showCart(context);
                              },
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('فروشگاه سبزآرین'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reload,
          ),
          IconButton(
            icon: Badge(
              label: Text('${cart.length}'),
              isLabelVisible: cart.isNotEmpty,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
            onPressed: () => _showCart(context),
          ),
        ],
      ),
      body: FutureBuilder<List<Product>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      'خطا: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              ),
            );
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(child: Text('محصولی یافت نشد'));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) {
              final p = items[i];
              return Card(
                elevation: 2,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: p.image.isNotEmpty
                          ? Image.network(
                              p.image,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(Icons.image_not_supported, color: Colors.grey),
                              ),
                            )
                          : const Center(
                              child: Icon(Icons.image, color: Colors.grey),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(
