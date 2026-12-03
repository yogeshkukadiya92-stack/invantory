import 'package:flutter/material.dart';

const ink = Color(0xff172a49);
const paper = Color(0xfff7f5ef);
const lime = Color(0xffffce75);

ThemeData counterTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: Color(0xffc8d0c4)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: ink)
        .copyWith(primary: ink, onPrimary: Colors.white, surface: paper),
    scaffoldBackgroundColor: paper,
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: ink,
        fontSize: 23,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: ink, width: 2),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: shape,
      margin: const EdgeInsets.symmetric(vertical: 4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ink,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        shape: shape,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class CounterBanner extends StatelessWidget {
  const CounterBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
    this.onPressed,
  });
  final String title, subtitle;
  final String? action;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 29,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.2,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const ExcludeSemantics(
              child: CustomPaint(size: Size(80, 66), painter: _Cartons()),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(color: Color(0xffd3ded4), fontSize: 14),
        ),
        if (action != null) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: lime,
              foregroundColor: ink,
            ),
            onPressed: onPressed,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: Text(action!),
          ),
        ],
      ],
    ),
  );
}

class CounterAction extends StatelessWidget {
  const CounterAction(
    this.title,
    this.icon,
    this.onTap, {
    super.key,
    this.color = const Color(0xffe6ecd8),
  });
  final String title;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: ink, size: 26),
                const Icon(Icons.north_east, size: 16, color: ink),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class ActionGrid extends StatelessWidget {
  const ActionGrid({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth >= 620
          ? 3
          : box.maxWidth < 270 ||
                MediaQuery.textScalerOf(context).scale(16) > 23
          ? 1
          : 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final child in children)
            SizedBox(
              width: (box.maxWidth - 10 * (columns - 1)) / columns,
              child: child,
            ),
        ],
      );
    },
  );
}

// Isometric shipping cartons. Geometry is expressed in the illustration's own coordinates.
class _Cartons extends CustomPainter {
  const _Cartons();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 80, size.height / 66);
    void face(List<Offset> corners, Color color) {
      final path = Path()..addPolygon(corners, true);
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(
        path,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeJoin = StrokeJoin.round,
      );
    }

    void carton(double x, double y, double w, double h) {
      final top = Offset(x, y),
          left = Offset(x - w, y + w * .45),
          right = Offset(x + w, y + w * .45),
          front = Offset(x, y + w * .9),
          down = Offset(0, h);
      face([left, front, front + down, left + down], const Color(0xffe29155));
      face([front, right, right + down, front + down], const Color(0xffa9c4e6));
      face([top, right, front, left], lime);
      final start = Offset.lerp(top, left, .46)!,
          end = Offset.lerp(right, front, .46)!;
      canvas.drawLine(
        start,
        end,
        Paint()
          ..color = ink
          ..strokeWidth = 2,
      );
    }

    carton(23, 23, 20, 22);
    carton(56, 23, 20, 22);
    carton(40, 5, 17, 18);
  }

  @override
  bool shouldRepaint(_Cartons oldDelegate) => false;
}

class CounterProduct extends StatelessWidget {
  const CounterProduct({
    super.key,
    required this.name,
    required this.price,
    required this.availability,
    this.sku,
    this.quantity,
    this.add,
    this.remove,
    this.onOpen,
  });
  final String name, price, availability;
  final String? sku;
  final int? quantity;
  final VoidCallback? add, remove, onOpen;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (sku?.isNotEmpty == true)
              Text(
                sku!,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(letterSpacing: 1.1),
              ),
            Text(
              name,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(availability, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  price,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                if (quantity != null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Remove one',
                          onPressed: remove,
                          icon: const Icon(Icons.remove, size: 18),
                        ),
                        Text(
                          '$quantity',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          tooltip: 'Add one',
                          onPressed: add,
                          icon: const Icon(
                            Icons.add_circle,
                            color: Color(0xff36558c),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (onOpen != null)
                  TextButton(
                    onPressed: onOpen,
                    child: const Text('View batches'),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
