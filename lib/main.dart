import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(SabzarinApp());

class SabzarinApp extends StatelessWidget {
  SabzarinApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'سبزآرین',
    locale: Locale('fa'),
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: Color(0xff2e7d32), fontFamily: 'sans'),
    home: Directionality(textDirection: TextDirection.rtl, child: StorePage()),
  );
}

class Product {
  final int id; final String name, price, image, description;
  Product({required this.id, required this.name, required this.price, required this.image, required this.description});
  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: (j['id'] as num?)?.toInt() ?? 0,
    name: _strip((j['name'] ?? 'بدون نام').toString()),
    price: (j['price'] ?? '').toString(),
    image: ((j['images'] is List && (j['images'] as List).isNotEmpty) ? (j['images'][0]['src'] ?? '') : '').toString(),
    description: _strip((j['short_description'] ?? '').toString()),
  );
  static String _strip(String s) => s.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&nbsp;', ' ').trim();
}

class StoreApi {
   final String base = 'https://sabzarin.ir/wp-json/wc/v3/products';
  Future<List<Product>> products() async {
    final key =  String.fromEnvironment('WC_CONSUMER_KEY');
    final secret =  String.fromEnvironment('WC_CONSUMER_SECRET');
    final params = <String, String>{'per_page': '40', 'status': 'publish', 'orderby': 'date', 'order': 'desc'};
    if (key.isNotEmpty && secret.isNotEmpty) { params['consumer_key'] = key; params['consumer_secret'] = secret; }
    final response = await http.get(Uri.parse(base).replace(queryParameters: params), headers: {
      'Accept': 'application/json', 'Accept-Charset': 'utf-8', 'User-Agent': 'Sabzarin-Flutter/1.0',
    }).timeout(Duration(seconds: 20));
    final body = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'خطا در دریافت اطلاعات (${response.statusCode})';
      try { final data = jsonDecode(body); message = data['message']?.toString() ?? message; } catch (_) {}
      throw Exception(message);
    }
    final data = jsonDecode(body);
    if (data is! List) throw Exception('پاسخ نامعتبر از سرور فروشگاه');
    return data.whereType<Map<String, dynamic>>().map(Product.fromJson).toList();
  }
}

class StorePage extends StatefulWidget {  StorePage({super.key}); @override State<StorePage> createState() => _StorePageState(); }
class _StorePageState extends State<StorePage> {
  final api = StoreApi(); final cart = <Product>[]; late Future<List<Product>> future;
  @override void initState() { super.initState(); future = api.products(); }
  void reload() => setState(() => future = api.products());
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('سبزآرین', style: TextStyle(fontWeight: FontWeight.bold)), centerTitle: true,
      actions: [IconButton(tooltip: 'سبد خرید', onPressed: () => _showCart(context), icon: Badge(label: Text('${cart.length}'), isLabelVisible: cart.isNotEmpty, child: Icon(Icons.shopping_bag_outlined))) ]),
    body: RefreshIndicator(onRefresh: () async => reload(), child: FutureBuilder<List<Product>>(future: future, builder: (context, snap) {
      if (snap.connectionState == ConnectionState.waiting) return  Center(child: CircularProgressIndicator());
      if (snap.hasError) return _error(snap.error.toString());
      final items = snap.data ?? []; if (items.isEmpty) return _error('محصولی برای نمایش پیدا نشد.');
      return GridView.builder(padding: EdgeInsets.all(12), gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: .68), itemCount: items.length, itemBuilder: (_, i) => _card(items[i]));
    })),
  );
  Widget _error(String text) => ListView(children: [ SizedBox(height: 100), Icon(Icons.cloud_off, size: 64, color: Colors.grey),  SizedBox(height: 12), Center(child: Padding(padding: EdgeInsets.all(16), child: Text(text.replaceFirst('Exception: ', ''), textAlign: TextAlign.center))), Center(child: FilledButton.icon(onPressed: reload, icon: Icon(Icons.refresh), label: Text('تلاش دوباره')))]);
  Widget _card(Product p) => Card(clipBehavior: Clip.antiAlias, child: InkWell(onTap: () => _showProduct(p), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: p.image.isEmpty ?  Icon(Icons.image_not_supported, size: 52) : CachedNetworkImage(imageUrl: p.image, fit: BoxFit.cover, placeholder: (_, __) => Center(child: CircularProgressIndicator()), errorWidget: (_, __, ___) => Icon(Icons.broken_image, size: 48))), Padding(padding: EdgeInsets.fromLTRB(10, 8, 10, 4), child: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold))), Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text(p.price.isEmpty ? 'تماس بگیرید' : '${p.price} تومان', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600))),  SizedBox(height: 6), Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: FilledButton.icon(onPressed: () { setState(() => cart.add(p)); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('به سبد خرید اضافه شد'))); }, icon: Icon(Icons.add_shopping_cart, size: 18), label: Text('افزودن'))),  SizedBox(height: 6)])));
  void _showProduct(Product p) => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => Directionality(textDirection: TextDirection.rtl, child: Padding(padding: EdgeInsets.all(20), child: Wrap(children: [Text(p.name, style: Theme.of(context).textTheme.titleLarge),  SizedBox(height: 12), Text(p.description.isEmpty ? 'توضیحی ثبت نشده است.' : p.description),  SizedBox(height: 18), SizedBox(width: double.infinity, child: FilledButton(onPressed: () { setState(() => cart.add(p)); Navigator.pop(context); }, child: Text('افزودن به سبد خرید')))]))));
  void _showCart(BuildContext context) => showModalBottomSheet(context: context, builder: (_) => Directionality(textDirection: TextDirection.rtl, child: SizedBox(height: 320, child: Padding(padding: EdgeInsets.all(16), child: Column(children: [Text('سبد خرید (${cart.length})', style: Theme.of(context).textTheme.titleLarge),  Divider(), Expanded(child: cart.isEmpty ?  Center(child: Text('سبد خرید خالی است')) : ListView.builder(itemCount: cart.length, itemBuilder: (_, i) => ListTile(title: Text(cart[i].name), trailing: IconButton(icon: Icon(Icons.delete_outline), onPressed: () { setState(() => cart.removeAt(i)); Navigator.pop(context); _showCart(context); }))) ]))));
}
