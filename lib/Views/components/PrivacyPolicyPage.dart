import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Politique de Confidentialité',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Dernière mise à jour : 11 août 2025'),
              const SizedBox(height: 30),
              _buildSectionTitle('1. Introduction'),
              _buildParagraph(
                'Marché Express ("nous", "notre", "nos") s\'engage à protéger votre vie privée. Cette politique de confidentialité explique comment nous collectons, utilisons et protégeons vos informations personnelles lorsque vous utilisez notre application mobile de mise en relation entre revendeurs et clients.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('2. Informations que nous collectons'),
              _buildBulletPoint(
                'Informations de compte : Nom, adresse email, numéro de téléphone, photo de profil',
              ),
              _buildBulletPoint(
                'Informations transactionnelles : Historique d\'achat, préférences de paiement',
              ),
              _buildBulletPoint(
                'Données d\'utilisation : Pages visitées, fonctionnalités utilisées, durée des sessions',
              ),
              _buildBulletPoint(
                'Informations de localisation : Pour faciliter les transactions locales',
              ),
              _buildBulletPoint(
                'Contenu généré : Photos de produits, descriptions, avis clients',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('3. Comment nous utilisons vos informations'),
              _buildBulletPoint(
                'Faciliter les transactions entre revendeurs et clients',
              ),
              _buildBulletPoint('Personnaliser votre expérience utilisateur'),
              _buildBulletPoint('Améliorer nos services et fonctionnalités'),
              _buildBulletPoint(
                'Communiquer avec vous (notifications, mises à jour, support)',
              ),
              _buildBulletPoint(
                'Prévenir les activités frauduleuses et assurer la sécurité',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('4. Partage des informations'),
              _buildParagraph(
                'Nous ne vendons ni ne louons vos informations personnelles à des tiers. Nous pouvons partager des informations avec :',
              ),
              _buildBulletPoint(
                'Fournisseurs de services : Pour le traitement des paiements, l\'hébergement, etc.',
              ),
              _buildBulletPoint(
                'Autres utilisateurs : Dans le cadre des transactions (ex: coordonnées entre acheteur et vendeur)',
              ),
              _buildBulletPoint(
                'Autorités légales : Lorsque requis par la loi',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('5. Sécurité des données'),
              _buildParagraph(
                'Nous mettons en œuvre des mesures de sécurité techniques et organisationnelles pour protéger vos données contre tout accès non autorisé, altération ou destruction. Cependant, aucune méthode de transmission sur Internet n\'est totalement sécurisée.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('6. Vos droits'),
              _buildParagraph(
                'Conformément au RGPD et autres réglementations, vous avez le droit de :',
              ),
              _buildBulletPoint('Accéder à vos données personnelles'),
              _buildBulletPoint('Demander la correction de données inexactes'),
              _buildBulletPoint('Demander la suppression de vos données'),
              _buildBulletPoint('S\'opposer au traitement de vos données'),
              _buildParagraph(
                'Pour exercer ces droits, contactez-nous à marcheexpresscontact@gmail.com',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('7. Cookies et technologies similaires'),
              _buildParagraph(
                'Nous utilisons des cookies et technologies similaires pour améliorer votre expérience, analyser l\'utilisation de l\'application et personnaliser le contenu.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('8. Modifications de cette politique'),
              _buildParagraph(
                'Nous pouvons mettre à jour cette politique occasionnellement. Les modifications seront publiées dans l\'application avec une date de mise à jour révisée.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('9. Nous contacter'),
              _buildParagraph(
                'Pour toute question concernant cette politique de confidentialité, veuillez nous contacter :',
              ),
              _buildBulletPoint('Email : marcheexpresscontact@gmail.com'),
              _buildBulletPoint(
                'Adresse : Recasement 3é laterite, 8000 Niamey',
              ),
              const SizedBox(height: 30),
              Center(
                child: Text(
                  '© 2025 Marché Express. Tous droits réservés.',
                  style: GoogleFonts.poppins(color: Colors.grey[600]),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        // color: Colors.black87,
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 16,
          height: 1.5,
          // color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: GoogleFonts.poppins(fontSize: 20)),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 16,
                height: 1.5,
                // color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
