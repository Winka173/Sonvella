import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';

/// One choice in the hold menu.
class PressAction {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool destructive;
  final Key? key;
  const PressAction(
    this.icon,
    this.label,
    this.onTap, {
    this.destructive = false,
    this.key,
  });
}

/// Wraps a row so a hold (or a right click) lifts it and opens [items]
/// beside it; the row's own tap is untouched.
class PressMenu extends StatefulWidget {
  const PressMenu({super.key, required this.items, required this.child});
  final List<PressAction> items;
  final Widget child;
  @override
  State<PressMenu> createState() => _PressMenuState();
}

class _PressMenuState extends State<PressMenu> {
  final _boundary = GlobalKey();

  void _open() => unawaited(
    showPressMenu(context, _boundary, widget.items, fallback: () {}),
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.deferToChild,
    onLongPress: _open,
    onSecondaryTap: _open,
    child: RepaintBoundary(key: _boundary, child: widget.child),
  );
}

/// Switches the lifted-item menu off, so a hold goes straight to the
/// fallback (the full sheet). Tests that drive the sheet by a long press set
/// it; the menu's own tests turn it back on.
bool pressMenuEnabled = true;

/// Opens the lifted-item menu for the [RepaintBoundary] under [boundary]
/// and runs the chosen item's action once the menu has closed. Falls back to
/// [fallback] where the item cannot be pictured.
Future<void> showPressMenu(
  BuildContext context,
  GlobalKey boundary,
  List<PressAction> items, {
  required VoidCallback fallback,
}) async {
  if (items.isEmpty || !pressMenuEnabled) {
    fallback();
    return;
  }
  final found = boundary.currentContext?.findRenderObject();
  if (found is! RenderRepaintBoundary ||
      !found.attached ||
      !found.hasSize ||
      found.size.isEmpty) {
    fallback();
    return;
  }
  final object = found;
  final navigator = Navigator.of(context);
  // The section navigator starts beside the rail and ends above the player.
  final overlay = navigator.overlay!.context.findRenderObject() as RenderBox;
  final rect =
      object.localToGlobal(Offset.zero, ancestor: overlay) & object.size;
  final time = MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 260);
  final ratio = MediaQuery.devicePixelRatioOf(context);
  final dismissLabel = MaterialLocalizations.of(context)
      .modalBarrierDismissLabel;
  // A debug build refuses a picture of a box that still has a paint
  // pending (the hold's own ink); one frame settles it.
  if (kDebugMode && object.debugNeedsPaint) {
    await WidgetsBinding.instance.endOfFrame;
  }
  final ui.Image picture;
  try {
    picture = object.toImageSync(pixelRatio: ratio);
  } catch (_) {
    return;
  }
  if (!context.mounted) {
    picture.dispose();
    return;
  }
  unawaited(HapticFeedback.mediumImpact());
  final chosen = await navigator.push<int>(
    _PressRoute(
      rect: rect,
      picture: picture,
      items: items,
      time: time,
      label: dismissLabel,
    ),
  );
  if (chosen != null) items[chosen].onTap?.call();
}

class _PressRoute extends PopupRoute<int> {
  final Rect rect;
  final ui.Image picture;
  final List<PressAction> items;
  final Duration time;
  final String label;
  _PressRoute({
    required this.rect,
    required this.picture,
    required this.items,
    required this.time,
    required this.label,
  });

  // The picture outlives the pop: it is drawn until the exit has played.
  @override
  void dispose() {
    picture.dispose();
    super.dispose();
  }

  @override
  Color? get barrierColor => null;
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => label;
  @override
  Duration get transitionDuration => time;
  @override
  Duration get reverseTransitionDuration =>
      time == Duration.zero ? Duration.zero : const Duration(milliseconds: 160);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _PressLayer(
    animation: animation,
    rect: rect,
    picture: picture,
    items: items,
    close: ([int? chosen]) {
      if (isCurrent) Navigator.of(context).pop(chosen);
    },
  );
}

const _menuWidth = 248.0;
const _rowHeight = 48.0;
const _gap = 10.0;
const _edge = 12.0;

class _PressLayer extends StatelessWidget {
  final Animation<double> animation;
  final Rect rect;
  final ui.Image picture;
  final List<PressAction> items;
  final void Function([int? chosen]) close;
  const _PressLayer({
    required this.animation,
    required this.rect,
    required this.picture,
    required this.items,
    required this.close,
  });

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _menu(context, box.biggest));

  bool _dividerAt(int i) =>
      i > 0 && items[i].destructive && !items[i - 1].destructive;

  Widget _menu(BuildContext context, Size screen) {
    final safe = MediaQuery.paddingOf(context);
    final top = safe.top + _edge, bottom = screen.height - safe.bottom - _edge;
    if (screen.width <= 2 * _edge || bottom <= top) {
      return const SizedBox.shrink();
    }
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final width = (_menuWidth * scale.clamp(1.0, 2.0)).clamp(
      0.0,
      screen.width - 2 * _edge,
    );
    final dividers = items.asMap().keys.where(_dividerAt).length;
    final height = items.length * _rowHeight + 8 + dividers;
    // Below the item if it fits, else above it, else over its lower part.
    final below = rect.bottom + _gap + height <= bottom;
    final above = rect.top - _gap - height >= top;
    final desiredY = below
        ? rect.bottom + _gap
        : above
        ? rect.top - _gap - height
        : bottom - height;
    final y = desiredY.clamp(top, (bottom - height).clamp(top, bottom));
    // Hangs from the side the item's middle is nearer to.
    final right = rect.center.dx > screen.width / 2;
    final x = (right ? rect.right - width : rect.left).clamp(
      _edge,
      screen.width - width - _edge,
    );
    final from = Alignment(right ? 1 : -1, below || !above ? -1 : 1);
    final lift = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );
    final menu = CurvedAnimation(
      parent: animation,
      curve: const Interval(.15, 1, curve: Curves.easeOutBack),
      reverseCurve: Curves.easeIn,
    );
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: FocusScope(
        autofocus: true,
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: close,
                // A second hold or a right click on the dim area closes too.
                onSecondaryTap: close,
                // The screen behind softens and darkens; the item stays sharp.
                child: AnimatedBuilder(
                  animation: fade,
                  builder: (context, _) => BackdropFilter(
                    filter: ui.ImageFilter.blur(
                      sigmaX: 8 * fade.value,
                      sigmaY: 8 * fade.value,
                    ),
                    child: ColoredBox(
                      color: Color.fromRGBO(0, 0, 0, .5 * fade.value),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: rect,
              child: IgnorePointer(
                child: ScaleTransition(
                  scale: Tween(begin: 1.0, end: 1.025).animate(lift),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x55000000),
                          blurRadius: 24,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: RawImage(
                        image: picture,
                        width: rect.width,
                        height: rect.height,
                        scale: picture.width / rect.width,
                        fit: BoxFit.fill,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: x,
              top: y,
              width: width,
              height: height.clamp(0.0, bottom - top),
              child: FadeTransition(
                opacity: fade,
                child: ScaleTransition(
                  scale: Tween(begin: .86, end: 1.0).animate(menu),
                  alignment: from,
                  child: Semantics(
                    scopesRoute: true,
                    explicitChildNodes: true,
                    child: Material(
                      color: raised,
                      elevation: 10,
                      shadowColor: Colors.black,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var i = 0; i < items.length; i++) ...[
                              if (_dividerAt(i))
                                Divider(
                                  height: 1,
                                  indent: 14,
                                  endIndent: 14,
                                  color: paper.withValues(alpha: .16),
                                ),
                              _Row(
                                items[i],
                                first: i == 0,
                                pick: () => close(i),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final PressAction item;
  final bool first;
  final VoidCallback pick;
  const _Row(this.item, {required this.first, required this.pick});

  @override
  Widget build(BuildContext context) {
    final colour = item.onTap == null
        ? paper.withValues(alpha: .38)
        : item.destructive
        ? negative
        : paper;
    return InkWell(
      key: item.key,
      autofocus: first,
      onTap: item.onTap == null ? null : pick,
      child: SizedBox(
        height: _rowHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(item.icon, size: 20, color: colour),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: colour),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
