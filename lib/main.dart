import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SabzarinApp());
}

class SabzarinApp extends StatelessWidget {
  const SabzarinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'فروشگاه سبزآرین',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.green,
        fontFamily: 'sans-serif',
      ),
      home: const ProductListPage(),
    );
  }
}

class ProductListPage extends StatefulWidget {
  const ProductListPage({super.key});

  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  // مقادیر حساس با secret جایگزین شده‌اند
  static const String baseUrl = 'https://sabzarin.ir/wp-json/wc/v3/products';
  static const String consumerKey = 'ck_54b8f30d1728d3c9aa3b4071ffede283ee5adbf8';
  static const String consumerSecret = 'cs_f58d3816f466d4a1777409be1dc32bc15826fefa';

  List<dynamic> products = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  Future<void> fetchProducts() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final auth = 'Basic ${base64Encode(utf8.encode('$consumerKey:$consumerSecret'))}';
      final response = await http.get(
        Uri.parse('$baseUrl?per_page=20'),
        headers: {
          'Authorization': auth,
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        setState(() {
          products = json.decode(response.body);
          isLoading = false;
        });
      } else {
        setState(() {
          errorMessage = 'خطای سرور (${response.statusCode}): ${response.reasonPhrase}';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        errorMessage = 'خطا در ارتباط با سایت: $e';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('محصولات سبزآرین'),
          centerTitle: true,
          backgroundColor: Colors.green[700],
        ),
        body: Builder(
          builder: (context) {
            if (isLoading) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.green),
                    SizedBox(height: 16),
                    Text('در حال دریافت محصولات از سرور...'),
                  ],
                ),
              );
            }

            if (errorMessage != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.wifi_off, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red, fontSize: 14),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: fetchProducts,
                        icon: const Icon(Icons.refresh),
                        label: const Text('تلاش مجدد'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (products.isEmpty) {
              return const Center(child: Text('هیچ محصولی یافت نشد.'));
            }

            return ListView.builder(
              itemCount: products.length,
              itemBuilder: (context, index) {
                final item = products[index];
                final name = item['name'] ?? 'بدون نام';
                final price = item['price'] ?? '';
                final images = item['images'] as List?;
                final imgUrl = (images != null && images.isNotEmpty) ? images[0]['src'] : null;

                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  elevation: 2,
                  child: ListTile(
                    leading: imgUrl != null
                        ? Image.network(
                            imgUrl,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, _, __) => const Icon(Icons.image_not_supported),
                          )
                        : const Icon(Icons.inventory_2, color: Colors.green),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(price.isNotEmpty ? '$price تومان' : 'قیمت نامشخص'),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
