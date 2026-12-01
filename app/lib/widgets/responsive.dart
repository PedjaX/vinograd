import 'package:flutter/material.dart';

/// Granice širine ekrana.
class Breakpoints {
  /// Od ove širine meni ide sa strane (tablet uspravno i šire).
  static const double rail = 600;

  /// Od ove širine sadržaj ide u dve kolone.
  static const double twoColumns = 900;

  /// Od ove širine bočni meni prikazuje i nazive.
  static const double extendedRail = 1200;
}

/// Ekran koji se pomera, sa sadržajem na sredini ograničene širine.
/// Na telefonu je sve u jednoj koloni; na širokom ekranu [first] je levo,
/// [second] desno.
class ScreenScroll extends StatelessWidget {
  const ScreenScroll({
    super.key,
    this.header = const [],
    required this.first,
    this.second = const [],
    this.maxWidth = 1200,
  });

  final List<Widget> header;
  final List<Widget> first;
  final List<Widget> second;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= Breakpoints.twoColumns && second.isNotEmpty;
        final minPad = box.maxWidth >= Breakpoints.rail ? 32.0 : 16.0;
        final pad = box.maxWidth - 2 * minPad > maxWidth ? (box.maxWidth - maxWidth) / 2 : minPad;
        Widget col(List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: c);
        return ListView(
          padding: EdgeInsets.fromLTRB(pad, box.maxWidth >= Breakpoints.rail ? 32 : 20, pad, 24),
          children: [
            ...header,
            if (wide)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: col(first)),
                const SizedBox(width: 24),
                Expanded(child: col(second)),
              ])
            else ...[
              ...first,
              if (second.isNotEmpty) const SizedBox(height: 20),
              ...second,
            ],
          ],
        );
      }),
    );
  }
}

/// Ograničava širinu i centrira (npr. obrazac za unos na računaru).
class CenteredBox extends StatelessWidget {
  const CenteredBox({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}
