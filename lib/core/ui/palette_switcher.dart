import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme_manager.dart';
import 'glass_card.dart';

/// One-tap theme palette modal / button allowing instant switching between the 4 palettes
class PaletteSwitcherButton extends StatelessWidget {
  const PaletteSwitcherButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.palette_outlined),
      tooltip: 'Change Color Theme',
      onPressed: () => showPalettePicker(context),
    );
  }

  static void showPalettePicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _PalettePickerModal(),
    );
  }
}

class _PalettePickerModal extends StatelessWidget {
  const _PalettePickerModal();

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final activeMode = themeProvider.currentMode;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GlassCard(
        blur: 24,
        opacity: 0.25,
        borderRadius: 24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Color Palette & Theme',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...AppPaletteMode.values.map((mode) {
              final palette = ThemeProvider.palettes[mode]!;
              final isSelected = mode == activeMode;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: InkWell(
                  onTap: () {
                    themeProvider.setPalette(mode);
                    Navigator.pop(context);
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? palette.primary.withValues(alpha: 0.25)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? palette.secondary
                            : Colors.white.withValues(alpha: 0.15),
                        width: isSelected ? 1.8 : 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        // Swatch dots
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.primary,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.secondary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          palette.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        if (isSelected)
                          Icon(Icons.check_circle, color: palette.secondary, size: 20),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
