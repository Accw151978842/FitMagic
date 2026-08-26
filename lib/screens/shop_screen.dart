import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/app_header.dart';
import '../widgets/section_card.dart';

class Product {
  final String brand;
  final String name;
  final int price;
  final String badge;
  final Color swatch;
  const Product(this.brand, this.name, this.price, this.badge, this.swatch);
}

class ShopScreen extends StatefulWidget {
  final VoidCallback onAvatarTap;
  final bool isDark;
  final VoidCallback onThemeToggle;
  const ShopScreen({super.key, required this.onAvatarTap, required this.isDark, required this.onThemeToggle});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  String _filter = '全部';
  static const _filters = ['全部', '上衣', '外套', '褲', '連身裙'];

  static const _products = [
    Product('BASIC LAB', '純棉圓領Tee', 129, '百搭', Color(0xFFD8D0C4)),
    Product('SOFT DAYS', '寬鬆長袖衛衣', 249, '秋冬', Color(0xFFA9C2AE)),
    Product('MARINE', '條紋針織上衣', 189, '新到', Color(0xFF8E97A3)),
    Product('DENIM CO', '牛仔外套', 399, '經典', Color(0xFF3E5C82)),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      padding: const EdgeInsets.only(bottom: 140),
      children: [
        AppHeader(
          title: '商城',
          subtitle: '示範商品，一鍵試裝＋真計尺碼',
          onAvatarTap: widget.onAvatarTap,
          onThemeToggle: widget.onThemeToggle,
          isDark: widget.isDark,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpace.s4),
                decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('🛍️', style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: AppSpace.s3),
                    Expanded(
                      child: Text(
                        '示範商品：正式版會接入真實商戶。每件商品都可以直接一鍵試裝、真實計算建議尺碼。',
                        style: TextStyle(fontSize: 12.5, color: c.text, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => PillButton(
                    label: _filters[i],
                    selected: _filter == _filters[i],
                    onTap: () => setState(() => _filter = _filters[i]),
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _products.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpace.s3,
                  crossAxisSpacing: AppSpace.s3,
                  childAspectRatio: 0.62,
                ),
                itemBuilder: (context, i) => _ProductCard(product: _products[i]),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(color: c.surfaceSolid, borderRadius: BorderRadius.circular(AppRadius.lg), border: Border.all(color: c.border)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [product.swatch.withValues(alpha: 0.9), product.swatch.withValues(alpha: 0.55)],
                    ),
                  ),
                  child: const Center(child: Icon(Icons.checkroom_rounded, color: Colors.white, size: 48)),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
                    child: Text(product.badge, style: TextStyle(fontSize: 10.5, color: c.accent, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.brand, style: TextStyle(fontSize: 10.5, color: c.faint, letterSpacing: 0.5, fontWeight: FontWeight.w700)),
                Text(product.name, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: c.text), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('HK\$${product.price}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: c.text)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(color: c.accentSoft, borderRadius: BorderRadius.circular(8)),
                      child: Text('建議 M', style: TextStyle(fontSize: 9.5, color: c.accent, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.accent,
                      side: BorderSide(color: c.accent.withValues(alpha: 0.4)),
                      backgroundColor: c.accentSoft,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
                    ),
                    onPressed: () {},
                    child: const Text('試裝睇下', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
