import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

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
                "Política de Privacidade",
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
                  const _PrivacyHeader(),
                  SizedBox(height: sectionSpacing),
                  _buildCard(
                    context,
                    title: "Política de Privacidade – Check Util",
                    content: """
Última atualização: Fevereiro de 2026

O Check Util é um software de gestão de facilities desenvolvido pela ComCode – Fábrica de Softwares e Aplicativos, sediada em Ponta Grossa – Paraná – Brasil.

Esta Política descreve como coletamos, utilizamos e protegemos os dados dos usuários, conforme a Lei Geral de Proteção de Dados (LGPD – Lei nº 13.709/2018).

──────────────────────────────

1. Dados Coletados

O Check Util poderá coletar:

• Nome e e-mail do usuário  
• Fotos operacionais (antes/depois)  
• Checklists e registros administrativos  
• Informações vinculadas a QR Codes de salas/equipamentos  

O sistema NÃO coleta localização em tempo real.

──────────────────────────────

2. Finalidade do Uso

Os dados são utilizados exclusivamente para:

• Autenticação e controle de acesso  
• Execução e registro de checklists  
• Emissão de relatórios operacionais  
• Garantia de rastreabilidade e conformidade  
• Melhoria contínua do sistema  

──────────────────────────────

3. Compartilhamento

O Check Util não comercializa dados pessoais.

As informações poderão ser compartilhadas apenas:

• Por obrigação legal  
• Para execução de serviços contratados  
• Mediante solicitação de autoridades competentes  

──────────────────────────────

4. Segurança e Armazenamento

Adotamos práticas rigorosas para garantir proteção contra:

• Acessos não autorizados  
• Vazamentos  
• Alterações indevidas  
• Perda de informações  

──────────────────────────────

5. Direitos do Usuário

Nos termos da LGPD, você pode solicitar:

• Confirmação do tratamento  
• Correção de dados  
• Exclusão quando aplicável  
• Revogação de consentimento  

──────────────────────────────

6. Contato Oficial

📩 checkutil.suporte@gmail.com  
ComCode – Ponta Grossa – PR – Brasil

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
class _PrivacyHeader extends StatelessWidget {
  const _PrivacyHeader();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Política de Privacidade',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Transparência e proteção dos seus dados',
          style: GoogleFonts.inter(
            fontSize: 15,
            color: isDark ? Colors.white60 : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
