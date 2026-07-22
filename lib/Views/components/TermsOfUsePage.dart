import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TermsOfUsePage extends StatelessWidget {
  const TermsOfUsePage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Conditions d\'Utilisation',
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
              _buildSectionTitle('1. Acceptation des conditions'),
              _buildParagraph(
                'En utilisant l\'application Marché Express, vous acceptez d\'être lié par les présentes conditions d\'utilisation. Si vous n\'acceptez pas ces conditions, veuillez ne pas utiliser notre application.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('2. Description du service'),
              _buildParagraph(
                'Marché Express est une plateforme de mise en relation entre revendeurs ("Vendeurs") et clients ("Acheteurs") pour faciliter la vente et l\'achat de produits. Nous agissons uniquement en tant qu\'intermédiaire technique.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('3. Compte utilisateur'),
              _buildParagraph(
                'Pour utiliser certaines fonctionnalités, vous devez créer un compte :',
              ),
              _buildBulletPoint(
                'Vous devez fournir des informations exactes et à jour',
              ),
              _buildBulletPoint(
                'Vous êtes responsable de la sécurité de votre compte',
              ),
              _buildBulletPoint(
                'Vous devez être âgé d\'au moins 18 ans pour créer un compte',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('4. Responsabilités des vendeurs'),
              _buildBulletPoint(
                'Fournir des descriptions précises et complètes des produits',
              ),
              _buildBulletPoint('Respecter les prix annoncés'),
              _buildBulletPoint(
                'Honorer les commandes dans des délais raisonnables',
              ),
              _buildBulletPoint('Respecter les lois applicables à la vente'),
              const SizedBox(height: 20),
              _buildSectionTitle('5. Responsabilités des acheteurs'),
              _buildBulletPoint('Payer les produits commandés'),
              _buildBulletPoint(
                'Communiquer poliment et respectueusement avec les vendeurs',
              ),
              _buildBulletPoint(
                'Vérifier les produits à la réception et signaler tout problème dans les 48 heures',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('6. Transactions et paiements'),
              _buildParagraph(
                'Les transactions sont effectuées directement entre les utilisateurs. Marché Express peut proposer un système de paiement intégré mais n\'est pas responsable des litiges liés aux transactions.',
              ),
              _buildBulletPoint(
                'Les vendeurs sont responsables de la définition des méthodes de paiement acceptées',
              ),
              _buildBulletPoint(
                'Les frais de service applicables seront clairement indiqués',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('7. Contenu utilisateur'),
              _buildParagraph(
                'En publiant du contenu sur Marché Express, vous nous accordez une licence non exclusive pour utiliser, afficher et distribuer ce contenu dans le cadre du service.',
              ),
              _buildBulletPoint(
                'Vous êtes responsable de la légalité de votre contenu',
              ),
              _buildBulletPoint(
                'Interdiction de publier du contenu illégal, trompeur ou offensant',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('8. Propriété intellectuelle'),
              _buildParagraph(
                'Tous les droits de propriété intellectuelle relatifs à l\'application Marché Express sont notre propriété exclusive. Les marques, logos et contenus des utilisateurs restent leur propriété respective.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('9. Limitation de responsabilité'),
              _buildParagraph(
                'Marché Express décline toute responsabilité concernant :',
              ),
              _buildBulletPoint(
                'La qualité, la sécurité ou la légalité des produits vendus',
              ),
              _buildBulletPoint('L\'exactitude des descriptions de produits'),
              _buildBulletPoint(
                'Les litiges entre utilisateurs ou dommages résultant de transactions',
              ),
              _buildParagraph(
                'Dans la mesure maximale permise par la loi, notre responsabilité est limitée au montant des frais de service que vous avez payés au cours des 6 derniers mois.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('10. Suspension et résiliation'),
              _buildParagraph(
                'Nous nous réservons le droit de suspendre ou résilier votre compte en cas de :',
              ),
              _buildBulletPoint('Violation des présentes conditions'),
              _buildBulletPoint('Activités frauduleuses'),
              _buildBulletPoint('Comportement préjudiciable à la communauté'),
              const SizedBox(height: 20),
              _buildSectionTitle('11. Modifications des conditions'),
              _buildParagraph(
                'Nous pouvons modifier ces conditions occasionnellement. Les modifications prendront effet dès leur publication dans l\'application. Votre utilisation continue de l\'application constitue votre acceptation des nouvelles conditions.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('12. Loi applicable'),
              _buildParagraph(
                'Les présentes conditions sont régies par les lois françaises. Tout litige relatif à ces conditions sera soumis à la compétence exclusive des tribunaux de Paris.',
              ),
              const SizedBox(height: 20),
              _buildSectionTitle('13. Nous contacter'),
              _buildParagraph(
                'Pour toute question concernant ces conditions d\'utilisation :',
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
