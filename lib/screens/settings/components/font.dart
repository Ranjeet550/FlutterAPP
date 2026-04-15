import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/font_size_provider.dart';

class Font_Widget extends StatelessWidget {
  const Font_Widget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Consumer<FontSizeProvider>(
      builder: (context, fontSizeProvider, _) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Theme.of(context).primaryColor.withOpacity(0.08),
                Theme.of(context).primaryColor.withOpacity(0.03),
              ],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.text_fields,
                        color: Theme.of(context).primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Text Size',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Theme.of(context).primaryColor.withOpacity(0.3),
                        ),
                      ),
                      child: Text(
                        fontSizeProvider.getFontSizeLabel(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isDark 
                              ? Theme.of(context).primaryColor.withOpacity(0.9)
                              : Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Font Size Slider
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(isDark ? 0.1 : 0.05),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.grey.withOpacity(isDark ? 0.2 : 0.1),
                    ),
                  ),
                  child: Column(
                    children: [
                      Slider(
                        value: fontSizeProvider.fontSizeScale,
                        min: fontSizeProvider.minFontSize,
                        max: fontSizeProvider.maxFontSize,
                        divisions: 7,
                        label: '${(fontSizeProvider.fontSizeScale * 100).toStringAsFixed(0)}%',
                        onChanged: (value) {
                          fontSizeProvider.setFontSizeScale(value);
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '80%',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                            Text(
                              '${(fontSizeProvider.fontSizeScale * 100).toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                            Text(
                              '150%',
                              style: TextStyle(
                                fontSize: 10,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Quick buttons
                Row(
                  children: [
                    Expanded(
                      child: _buildActionButton(
                        context,
                        Icons.remove,
                        'Dec',
                        fontSizeProvider.fontSizeScale > fontSizeProvider.minFontSize
                            ? () => fontSizeProvider.decreaseFontSize()
                            : null,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionButton(
                        context,
                        Icons.refresh,
                        'Reset',
                        fontSizeProvider.fontSizeScale != 1.0
                            ? () => fontSizeProvider.resetFontSize()
                            : null,
                        isDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildActionButton(
                        context,
                        Icons.add,
                        'Inc',
                        fontSizeProvider.fontSizeScale < fontSizeProvider.maxFontSize
                            ? () => fontSizeProvider.increaseFontSize()
                            : null,
                        isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Preview
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Theme.of(context).primaryColor.withOpacity(0.15),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Preview',
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Text preview',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Larger text',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback? onPressed,
    bool isDark,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: onPressed != null
                ? Theme.of(context).primaryColor.withOpacity(0.12)
                : Colors.grey.withOpacity(isDark ? 0.08 : 0.05),
            border: Border.all(
              color: onPressed != null
                  ? Theme.of(context).primaryColor.withOpacity(0.25)
                  : Colors.grey.withOpacity(isDark ? 0.15 : 0.1),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: onPressed != null
                    ? Theme.of(context).primaryColor
                    : (isDark ? Colors.grey[600] : Colors.grey[400]),
                size: 16,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: onPressed != null
                      ? (isDark 
                          ? Theme.of(context).primaryColor.withOpacity(0.9)
                          : Theme.of(context).primaryColor)
                      : (isDark ? Colors.grey[600] : Colors.grey[400]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
