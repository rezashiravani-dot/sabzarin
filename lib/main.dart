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
        fontFamily: 'sans-serif',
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

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] ?? 0,
      name: _stripHtml(json['name'] ?? 'بدون نام'),
      price: (json['price'] ?? '').toString(),
      image: (json['images'] is List && (json['images'] as List).isNotEmpty)
          ? json['images'][0]['src'].toString()
          : '',
      description: _stripHtml(json['short_description'] ?? ''),
    );
  }

  static String _stripHtml(String html) {
    return html.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', ' ').trim();
  }
}

class StorePage extends StatefulWidget {
  const StorePage({super.key});

  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final String baseUrl = 'https://sabzarin.ir/wp-json/wc/v3/products';
  List<Product> products = [];
  List<Product> cart = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    setState(() { isLoading = true; errorMessage = ''; });
    try {
      final key = const String.fromEnvironment('WC_CONSUMER_KEY');
      final secret = const String.fromEnvironment('WC_CONSUMER_SECRET');
      
      final url = Uri.parse(baseUrl).replace(queryParameters: {
        'per_page': '30',
        'consumer_key': key,
        'consumer_secret': secret,
      });

      final response = await http.get(url, headers: {
        'Accept': 'application/json',
        'User-Agent': 'Sabzarin-App/1.0',
      }).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List data = json.decode(utf8.decode(response.bodyBytes));
        setState(() {
          products = data.map((e) => Product.fromJson(e)).toList();
          isLoading = false;
        });
      } else {
        throw 'خطای سرور: ${response.statusCode}';
      }
    } catch (e) {
      setState(() {
        errorMessage = 'خطا در اتصال. لطفاً اینترنت را چک کنید.';
        isLoading = false;
      });
    }
  }

  void showCart() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text('سبد خرید', style: Theme.of(context).textTheme.headlineSmall),
              const Divider(),
              Expanded(
                child: cart.isEmpty 
                  ? const Center(child: Text('سبد خرید شما خالی است'))
                  : ListView.builder(
                      itemCount: cart.length,
                      itemBuilder: (context, i) => ListTile(
                        title: Text(cart[i].name),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => setState(() { cart.removeAt(i); Navigator.pop(context); showCart(); }),
                        ),
                      ),
                    ),
              ),
            ],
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
        centerTitle: true,
        actions: [
          IconButton(
            icon: Badge(label: Text(cart.length.toString()), child: const Icon(Icons.shopping_cart)),
            onPressed: showCart,
          )
        ],
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : errorMessage.isNotEmpty
          ? Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(errorMessage),
                ElevatedButton(onPressed: fetchProducts, child: const Text('تلاش دوباره'))
              ],
            ))
          : GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, childAspectRatio: 0.75, crossAxisSpacing: 10, mainAxisSpacing: 10
              ),
              itemCount: products.length,
              itemBuilder: (context, i) {
                final p = products[i];
                return Card(
                  child: Column(
                    children: [
                      Expanded(child: p.image.isNotEmpty ? Image.network(p.image, fit: BoxFit.cover) : const Icon(Icons.image, size: 50)),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(p.name, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      Text('${p.price} تومان', style: const TextStyle(color: Colors.green)),
                      TextButton(
                        onPressed: () {
                          setState(() => cart.add(p));
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${p.name} به سبد اضافه شد'), duration: const Duration(seconds: 1)));
                        },
                        child: const Text('افزودن به سبد'),
                      )
                    ],
                  ),
                );
              },
            ),
    );
  }
}
