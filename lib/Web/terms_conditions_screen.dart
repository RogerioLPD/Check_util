import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.of(context).size.width;
    final horizontalPadding = width >= 900 ? 32.0 : 16.0;
    final sectionSpacing = width >= 900 ? 40.0 : 24.0;
    final isMobile = width < 900; // define mobile
    return Scaffold(
      appBar: isMobile
          ? AppBar(
              backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                "Termos e Condições",
                style: GoogleFonts.inter(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
            )
          : null,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? const [Color(0xFF0F172A), Color(0xFF1E293B)]
                : const [Color(0xFFF8FAFC), Color(0xFFFFFFFF)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Container(
              width: width >= 900 ? 950 : double.infinity,
              padding: EdgeInsets.all(horizontalPadding),
              child: ListView(
                children: [
                  const _TermsHeader(),
                  SizedBox(height: sectionSpacing),
                  _buildCard(
                    context,
                    title: "Termos e Condições – Check Util",
                    content: """
Última atualização: Fevereiro de 2026

Ao acessar ou utilizar o software Check Util, você concorda integralmente com estes Termos de Uso.

──────────────────────────────

1. Sobre o Check Util

O Check Util é um sistema corporativo de gestão de facilities desenvolvido pela ComCode – Fábrica de Softwares e Aplicativos, sediada em Ponta Grossa – PR – Brasil.

A plataforma permite checklists, registros fotográficos e relatórios operacionais.

──────────────────────────────

2. Responsabilidades do Usuário

O usuário compromete-se a:

• Utilizar o sistema de forma ética e legal  
• Não inserir informações falsas ou indevidas  
• Respeitar normas internas da organização  
• Não comprometer a integridade do software  

──────────────────────────────

3. Propriedade Intelectual

Todo o código, layout, identidade visual e funcionalidades pertencem exclusivamente à ComCode.

É proibida qualquer reprodução sem autorização formal.

──────────────────────────────

4. Suspensão e Encerramento

O acesso poderá ser suspenso em caso de:

• Uso indevido  
• Violação destes Termos  
• Ações que comprometam a operação do sistema  

──────────────────────────────

5. Limitação de Responsabilidade

O Check Util é uma ferramenta de apoio operacional.

A ComCode não se responsabiliza por decisões administrativas tomadas exclusivamente com base nos registros inseridos pelos usuários.

──────────────────────────────

6. Alterações

Estes Termos poderão ser atualizados periodicamente.

O uso contínuo implica aceitação automática das novas versões.

──────────────────────────────

© 2026 ComCode – Check Util. Todos os direitos reservados.
""",
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, {required String title, required String content}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            blurRadius: 12,
            color: Colors.black.withOpacity(0.08),
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              )),
          const SizedBox(height: 16),
          Text(
            content,
            style: GoogleFonts.inter(
              fontSize: 15,
              height: 1.6,
              color: isDark ? Colors.white70 : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}

/// HEADER PADRÃO CHECK UTIL
class _TermsHeader extends StatelessWidget {
  const _TermsHeader();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Termos e Condições',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Regras e diretrizes de uso do sistema',
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white60 : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
