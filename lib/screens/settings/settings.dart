import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/color_theme_provider.dart';
import 'components/theme.dart';
import 'components/color.dart';
import 'components/font.dart';
import 'components/about.dart';

class Settings extends StatefulWidget {
  const Settings({Key? key}) : super(key: key);

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  int _expandedIndex = -1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12.0),
        children: [
          _buildThemeAccordion(context),
          const SizedBox(height: 8),
          _buildColorAccordion(context),
          const SizedBox(height: 8),
          _buildAccordionItem(
            context,
            2,
            'Font Size',
            Icons.text_fields,
            '',
            const Font_Widget(),
          ),
          const SizedBox(height: 8),
          _buildAccordionItem(
            context,
            3,
            'About',
            Icons.info_outline,
            '',
            const About_Widget(),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeAccordion(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        final themeName = themeProvider.getThemeName(themeProvider.themeMode);
        return _buildAccordionItem(
          context,
          0,
          'Appearance',
          Icons.palette,
          themeName,
          const Theme_Widget(),
        );
      },
    );
  }

  Widget _buildColorAccordion(BuildContext context) {
    return Consumer<ColorThemeProvider>(
      builder: (context, colorThemeProvider, _) {
        return _buildAccordionItem(
          context,
          1,
          'Color Theme',
          Icons.color_lens,
          colorThemeProvider.currentTheme.name,
          const Color_Widget(),
        );
      },
    );
  }

  Widget _buildAccordionItem(
    BuildContext context,
    int index,
    String title,
    IconData icon,
    String subtitle,
    Widget content,
  ) {
    final isExpanded = _expandedIndex == index;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isExpanded
              ? Theme.of(context).primaryColor.withOpacity(0.3)
              : Colors.grey.withOpacity(isDark ? 0.2 : 0.15),
          width: isExpanded ? 1.5 : 1,
        ),
        color: isExpanded
            ? Theme.of(context).primaryColor.withOpacity(isDark ? 0.08 : 0.05)
            : Colors.transparent,
        boxShadow: isExpanded
            ? [
                BoxShadow(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _expandedIndex = isExpanded ? -1 : index;
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        icon,
                        color: Theme.of(context).primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                          ),
                          if (subtitle.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                subtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? Colors.grey[400]
                                      : Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 300),
                      child: Icon(
                        Icons.expand_more,
                        color: isExpanded
                            ? Theme.of(context).primaryColor
                            : (isDark ? Colors.grey[400] : Colors.grey[600]),
                        size: 24,
                      ),
                    ),
                  ],
                ),
              ),
              if (isExpanded)
                Container(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.grey.withOpacity(isDark ? 0.15 : 0.1),
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: content,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
