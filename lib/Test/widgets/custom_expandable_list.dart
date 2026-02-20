import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CustomExpandableList<T> extends StatefulWidget {
  final String title;
  final List<T> items;
  final int maxVisible;
  final bool useGrid; // true para grid
  final Widget Function(BuildContext context, T item) itemBuilder;
  final bool isDark;

  const CustomExpandableList({
    super.key,
    required this.title,
    required this.items,
    required this.itemBuilder,
    this.maxVisible = 6,
    this.useGrid = false,
    this.isDark = false,
  });

  @override
  State<CustomExpandableList<T>> createState() => _CustomExpandableListState<T>();
}

class _CustomExpandableListState<T> extends State<CustomExpandableList<T>> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final visibleItems = _showAll ? widget.items : widget.items.take(widget.maxVisible).toList();

    return RepaintBoundary(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            //begin: Alignment.topLeft,
            //end: Alignment.bottomRight,
            colors: widget.isDark
                ? [const Color(0xFF1E293B), const Color(0xFF334155)]
                : [Colors.white, Colors.white],
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(widget.isDark ? 0.3 : 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: GoogleFonts.inter(
                fontSize: MediaQuery.of(context).size.width > 600 ? 20 : 18,
                fontWeight: FontWeight.bold,
                color: widget.isDark ? Colors.white : const Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 24),

            // Botão "Mostrar menos" no topo
            if (_showAll && widget.items.length > widget.maxVisible)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() => _showAll = false),
                  child: Text(
                    'Mostrar menos',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
                    ),
                  ),
                ),
              ),

            if (widget.items.isEmpty)
              Text(
                'Nenhum item disponível.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: widget.isDark ? Colors.white60 : const Color(0xFF64748B),
                ),
              )
            else
              widget.useGrid
                  ? GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 2.5,
                      ),
                      itemCount: visibleItems.length,
                      itemBuilder: (context, index) =>
                          widget.itemBuilder(context, visibleItems[index]),
                    )
                  : Column(
                      children: [...visibleItems.map((item) => widget.itemBuilder(context, item))],
                    ),

            if (!_showAll && widget.items.length > widget.maxVisible)
              Center(
                child: TextButton(
                  onPressed: () => setState(() => _showAll = true),
                  child: Text(
                    'Mostrar mais',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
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
