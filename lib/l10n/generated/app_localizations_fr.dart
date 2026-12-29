// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class L10nFr extends L10n {
  L10nFr([String locale = 'fr']) : super(locale);

  @override
  String get msg6f3e533a => 'Ouverture du document partagé...';

  @override
  String get msgbca59325 => 'Analyse du flux de contenu sécurisé';

  @override
  String get zenfile =>
      'ZenFile a besoin de l\'autorisation de stockage pour gérer, organiser et afficher vos fichiers médias de manière fluide.';

  @override
  String e(Object e) {
    return 'Échec de la suppression du répertoire de cache : $e';
  }

  @override
  String get msg21cefa9b => 'Stockage interne';

  @override
  String get smb => 'LAN/SMB';

  @override
  String get msg05d3c93c => 'Éléments déplacés avec succès';

  @override
  String get msgb7e3a1c2 => 'Éléments copiés avec succès';

  @override
  String e1(Object e) {
    return 'Échec du transfert : $e';
  }

  @override
  String get msga45bac47 => 'Opération annulée';

  @override
  String e2(Object e) {
    return 'Échec de la connexion au serveur distant : $e';
  }

  @override
  String e3(Object e) {
    return 'Erreur lors de la création du dossier : $e';
  }

  @override
  String get msg3df5ef6c => 'Limite de compression dépassée';

  @override
  String get msg5e32276d => 'Artiste inconnu';

  @override
  String get msg497ec49d => 'Dossiers locaux';

  @override
  String e4(Object e) {
    return 'Échec du téléchargement du fichier distant : $e';
  }

  @override
  String get msg6b9ca1dd =>
      'Impossible de déplacer le dossier vers lui-même ou le même emplacement';

  @override
  String e5(Object e) {
    return 'Échec du déplacement des éléments : $e';
  }

  @override
  String get msg5238524c =>
      'Impossible de copier le dossier vers lui-même ou le même emplacement';

  @override
  String e6(Object e) {
    return 'Échec de la copie des éléments : $e';
  }

  @override
  String get msgc806d0fa => 'Archive';

  @override
  String get msg03070d08 => 'APK';

  @override
  String get ftp => 'Partage FTP';

  @override
  String get web => 'Partage Web';

  @override
  String get msge86bd662 => 'Galerie de l\'appareil (Auto)';

  @override
  String get msg16166a01 => 'Bibliothèque audio de l\'appareil (Auto)';

  @override
  String get msgbb34b7ec => 'Stockage interne (Analyser tous les dossiers)';

  @override
  String get msg26a1f2d9 => 'Galerie de l\'appareil (Captures d\'écran)';

  @override
  String get msg39e11368 => 'Extraction du paquet APK...';

  @override
  String get apk => 'Aucun APK installable trouvé dans le paquet';

  @override
  String get apk1 => 'Impossible de lancer l\'installateur APK fractionné';

  @override
  String get msg2f0138ad => 'Compression des fichiers';

  @override
  String get msga2292820 => 'Archive créée avec succès';

  @override
  String get msg0683ca6b => 'Extraction de l\'archive';

  @override
  String get msg1f216eda => 'Archive extraite avec succès';

  @override
  String get msg5fa802be => 'Échec de l\'opération';

  @override
  String get msg8fccf382 => 'Oui/Non';

  @override
  String get msgc18fb099 => 'Extraction réussie. Ouvrir l\'emplacement ?';

  @override
  String get msg_compress_open_location =>
      'Compression réussie. Ouvrir l\'emplacement ?';

  @override
  String get msg4367e85a => 'Aucun fichier compressible trouvé';

  @override
  String get msg60a4545d => 'Format non pris en charge';

  @override
  String get msg226519e7 => 'Aucun fichier d\'archive trouvé';

  @override
  String get msg88d150c7 => 'Aucun élément à partager.';

  @override
  String e7(Object e) {
    return 'Erreur lors de la lecture du fichier partagé : $e';
  }

  @override
  String get zenfilesmbvirtualstoragebridgen =>
      'Pont de stockage virtuel LAN/SMB ZenFile\n';

  @override
  String get msgf3a485df => 'Nouveau dossier';

  @override
  String get msge48a7157 => 'Nouveau fichier';

  @override
  String get zenfilebackupssettings =>
      'Paramètres sauvegardés dans ZenFile/Backups/Settings/';

  @override
  String get json =>
      'Veuillez sélectionner un fichier de sauvegarde de paramètres .json valide';

  @override
  String e8(Object e) {
    return 'Échec de la restauration des paramètres : $e';
  }

  @override
  String url(Object url) {
    return 'Impossible d\'ouvrir le lien $url';
  }

  @override
  String get zenfile1 => 'À propos de ZenFile';

  @override
  String get v1041 => 'v1.0.43 (Voir)';

  @override
  String get ui_view_update => 'Mises à jour de version';

  @override
  String get update_github_check => 'Vérification de version GitHub';

  @override
  String update_current_version(String version) {
    return 'Version actuelle : $version';
  }

  @override
  String get update_checking => 'Recherche de mises à jour…';

  @override
  String get update_latest => 'Vous utilisez la dernière version';

  @override
  String update_new_version(String version) {
    return 'Nouvelle version disponible : $version';
  }

  @override
  String get update_check_failed =>
      'Échec de la vérification. Vérifiez votre réseau et réessayez.';

  @override
  String get update_retry => 'Réessayer';

  @override
  String get update_dialog_ignore => 'Ignorer';

  @override
  String get update_dialog_update => 'Mettre à jour';

  @override
  String get update_startup_prompt => 'Notifier au démarrage';

  @override
  String get update_dialog_no_remind => 'Ne plus me rappeler';

  @override
  String get update_prompt_off_hint =>
      'Notifications de démarrage désactivées. Réactivables sur la page Mise à jour.';

  @override
  String get update_changelog_empty =>
      'Aucun journal des modifications pour cette version';

  @override
  String get update_ignored_hint =>
      'L\'alerte au démarrage pour cette version est ignorée';

  @override
  String get update_download_install => 'Télécharger et installer';

  @override
  String get update_downloading => 'Téléchargement de la mise à jour…';

  @override
  String get update_download_failed =>
      'Échec du téléchargement. Veuillez réessayer.';

  @override
  String get update_view_github => 'Voir sur GitHub';

  @override
  String get zenfileflutter =>
      'ZenFile est un gestionnaire de fichiers et centre média hors ligne magnifique, fluide et open source, construit avec Flutter. Conçu pour des performances optimales, une esthétique glassmorphisme épurée et une expérience utilisateur transparente.';

  @override
  String get msga12ebf50 => 'Ultra rapide';

  @override
  String get msgfccb5a01 => 'Mise en cache sans état et analyse asynchrone';

  @override
  String get msg6d8fbdac => 'Espace de travail sécurisé chiffré';

  @override
  String get ftpsftpwebdav => 'Prend en charge FTP, LAN, SFTP et WebDAV';

  @override
  String get msge8f352b9 => 'Interface magnifique';

  @override
  String get amoled => 'AMOLED Noir pur et thèmes vibrants';

  @override
  String get msge8069659 => 'Étoiler sur le dépôt';

  @override
  String get telegram => 'Rejoindre le canal Telegram';

  @override
  String get msg5f84adea => 'Partager l\'application avec des amis';

  @override
  String get zenfilehttpsgithubcoml930203811zenfilereleases =>
      'Recommandez ZenFile, un gestionnaire de fichiers et centre média hors ligne magnifique : https://github.com/l930203811/ZenFile/releases';

  @override
  String get github => 'Voir le code source GitHub';

  @override
  String get officialWebsite => 'Visiter le site officiel';

  @override
  String get sequeldpdnsorg => 'Contact : 930203811@qq.com';

  @override
  String get msged8518d7 => 'E-mail copié dans le presse-papiers';

  @override
  String get qq => 'Numéro de groupe QQ copié dans le presse-papiers';

  @override
  String get bysequel => 'Créé avec ❤️ par Sequel';

  @override
  String get zenfile2 => 'Modifications © 2026 ZenFile. Tous droits réservés.';

  @override
  String get based_on_nfile =>
      'Basé sur NFile par Senzme. Copyright original © 2026 NFile.';

  @override
  String get msg138d3725 => 'Votre soutien me motive ❤️';

  @override
  String get msgccd097a7 => 'Alipay';

  @override
  String get msgbffe28c8 => 'WeChat Pay';

  @override
  String get msg0537b04e =>
      'Appuyez longuement sur l\'image pour la sauvegarder dans la galerie. Merci pour votre soutien !';

  @override
  String get zenfilev1041 => 'Télécharger ZenFile';

  @override
  String get msg9d287020 => 'Cloud Drive 123';

  @override
  String get msgb2b41b6a => 'Cloud Drive 115';

  @override
  String get msg77ee718b => 'Baidu Netdisk';

  @override
  String get msgbff1432a => 'Quark Cloud Drive';

  @override
  String get msge03395d0 => 'PikPak Cloud Drive';

  @override
  String get svg =>
      'Ajout du support complet SVG (aperçu miniature et visualisation)';

  @override
  String get ziprar7ztargz =>
      'Ajout du code couleur par format d\'archive (zip/rar/7z/tar/gz ont chacun des couleurs uniques)';

  @override
  String get msg09a6e11b =>
      'Ajout de la fonction de téléchargement avant lecture pour les fichiers distants';

  @override
  String get msg1c3206b8 =>
      'Corrigé : impossible de passer à la page de navigation depuis la page de catégorie après extraction';

  @override
  String get msgb1e4da91 =>
      'Corrigé : gel de la page avec \'Afficher le répertoire de cache\' et \'Ouvrir l\'emplacement après extraction\'';

  @override
  String get yyyymmdd => 'Optimisation du format de date en yyyy-MM-dd';

  @override
  String get msg4c425252 =>
      'Optimisation de l\'affichage de l\'heure par défaut sur 24 heures';

  @override
  String get msg1eaf4abb =>
      'Barre de chemin entièrement optimisée (boutons fil d\'Ariane plus compacts et styles de flèches)';

  @override
  String get msgd3381817 =>
      'Barre d\'onglets et barre de chemin déplacées vers le haut pour plus d\'espace pour la liste de fichiers';

  @override
  String get msg342688b2 =>
      'Zone d\'en-tête double fenêtre simplifiée (hauteur réduite de 30%)';

  @override
  String get msg8954452f =>
      'Le serveur distant remplace l\'onglet inactif en mode double fenêtre';

  @override
  String get msgac5a0315 =>
      'Geste retour optimisé : annule la sélection au lieu de quitter la page lorsque des éléments sont sélectionnés';

  @override
  String get msg1904388e =>
      'Balayage à deux doigts vers la droite ouvre le tiroir, balayage à deux doigts vers la gauche change la page catégorie/navigation';

  @override
  String get msg2762c070 =>
      'Ajout du commutateur de balayage à deux doigts (peut être désactivé dans les paramètres Général et Comportement)';

  @override
  String get msg48dca69a =>
      'Barre de progression changée en style anneau circulaire avec pourcentage au centre';

  @override
  String get windows =>
      'Correctif de compatibilité des chemins distants (problème de séparateur de chemin Windows)';

  @override
  String get msg65eefc98 =>
      'Le commutateur de barre d\'adresse contrôle désormais les fil d\'Ariane de chemin stylisés';

  @override
  String get msg96a6856a =>
      'Paramètre de page d\'accueil par défaut (choisir catégorie ou navigation comme page de démarrage)';

  @override
  String get msg250213fd =>
      'Nouvelle icône d\'installateur d\'application (style Zen naturel)';

  @override
  String get msg7f53e8b1 =>
      'Barre de progression circulaire en pourcentage (affichée pendant la copie/déplacement)';

  @override
  String get msg051469b5 =>
      'La barre de progression se ferme automatiquement après une opération réussie, aucune confirmation manuelle nécessaire';

  @override
  String get msge4c4d5e2 =>
      'Menu d\'opération sur les fichiers changé en popup inférieur (ne couvre plus la barre d\'onglets)';

  @override
  String get msga33dbb51 =>
      'Barre d\'actions de sélection déplacée en bas (avec indicateur de nombre sélectionné)';

  @override
  String get msge6c84f11 =>
      'Corrigé : clic pour accéder aux détails de l\'application après changement d\'icône';

  @override
  String get msg46b8ca8f =>
      'Corrigé : changement de page local anormal après copie distante';

  @override
  String get msgb3dea5f5 =>
      'Le menu appui long du visionneur de texte prend en charge copier et tout sélectionner';

  @override
  String get msga4c92214 =>
      'Disposition du popup glisser-déposer optimisée (plus compacte)';

  @override
  String get msg32854144 =>
      'Icônes de la page catégorie prennent en charge le commutateur de fond cercle/carré';

  @override
  String get msg3a93e257 =>
      'Paramètre de forme des icônes de catégorie (commutateur dans Apparence et Thème)';

  @override
  String get zenfile3 => 'Première version de ZenFile';

  @override
  String get msg47b760ed => 'Support multi-onglets';

  @override
  String get ftpsftpwebdavsmb =>
      'Connexion au serveur distant (FTP/SFTP/WebDAV/SMB)';

  @override
  String get msg4b736dfb => 'Coffre-fort de chiffrement de fichiers';

  @override
  String get ftpwebdav => 'Fonctionnalités du serveur FTP/WebDAV';

  @override
  String get msg03257c2d => 'Paramètres de thème et d\'apparence personnalisés';

  @override
  String get msg5cce42e6 =>
      'Optimisation des opérations glisser-déposer sur le serveur distant';

  @override
  String get msg074f1ce7 =>
      'Amélioration de la fonctionnalité d\'icône de bureau d\'application personnalisée';

  @override
  String get msg5c66ffab =>
      'L\'appui long dans la liste de fichiers du serveur distant peut déclencher un popup glisser-déposer (sera corrigé dans la prochaine version)';

  @override
  String get bug1sequeldpdnsorgqq792408214 =>
      'Si vous avez des suggestions ou trouvez des bugs, merci de nous faire part de vos retours par e-mail à 930203811@qq.com ou via le groupe QQ 792408214.';

  @override
  String get msgd054a84c => 'Appui long pour sauvegarder l\'image';

  @override
  String get msgb3b83e12 => 'Échec du chargement de l\'image';

  @override
  String get msgc2790d54 =>
      'Permission de stockage requise pour sauvegarder l\'image';

  @override
  String get msg1292d351 => 'Image sauvegardée dans la galerie';

  @override
  String e9(Object e) {
    return 'Échec de la sauvegarde : $e';
  }

  @override
  String get msg7a4ee0c7 => 'Aucun fichier à partager';

  @override
  String get msg45326802 => 'Éléments supprimés avec succès';

  @override
  String e10(Object e) {
    return 'Erreur de partage : $e';
  }

  @override
  String get msg4fb42e6e => 'Copié dans le presse-papiers';

  @override
  String get msge5212c58 => 'Couper vers le presse-papiers';

  @override
  String get msgc8ce4b36 => 'Renommer';

  @override
  String get msgf139c5cf => 'Entrez le nouveau nom';

  @override
  String get msg_rename_extension_warning_title =>
      'Modification de l\'extension';

  @override
  String get msg_rename_extension_warning_content =>
      'Vous modifiez l\'extension du fichier, ce qui peut empêcher son ouverture correcte. Voulez-vous vraiment continuer ?';

  @override
  String get msg_rename_extension_confirm => 'Confirmer la modification';

  @override
  String get msg53518c22 => 'Supprimer le fichier';

  @override
  String get msg47809e5d => 'Aucun fichier récent';

  @override
  String get msg7a7e6c25 =>
      'Les fichiers nouvellement créés ou téléchargés apparaîtront ici.';

  @override
  String get msg765d1698 => 'Supprimer les éléments sélectionnés';

  @override
  String get msg365f2f0a => 'Éléments supprimés avec succès ✓';

  @override
  String successcount(Object successCount) {
    return '$successCount éléments ajoutés à l\'archive avec succès ✓';
  }

  @override
  String count(Object count) {
    return '$count éléments collés dans l\'archive ✓';
  }

  @override
  String get msg39cb3352 => 'Impossible de lire l\'archive';

  @override
  String get msg99abedc6 => 'Extraire dans le dossier actuel';

  @override
  String get msg8d0cfb58 => 'Ajouter des fichiers';

  @override
  String get msg5bf1fb72 => 'Audio sans perte';

  @override
  String get msg47cab5ae => 'Minuterie de sommeil';

  @override
  String get msg50c1b248 => 'Lecture en arrière-plan arrêtée';

  @override
  String get msg6d16d396 => 'Lecture en arrière-plan activée';

  @override
  String get msg3038d9b8 => 'Aléatoire : Désactivé';

  @override
  String get msg29eed1da => 'Lecture en arrière-plan';

  @override
  String get msg4aa059f7 => 'Appuyez pour arrêter la lecture en arrière-plan';

  @override
  String get msg8f7f4490 => 'Afficher la notification avec contrôles';

  @override
  String get msgb7c87215 => 'Effets sonores et Égaliseur';

  @override
  String get msgfc449780 => 'Propriétés';

  @override
  String get msgb4fbc92c => 'Sauvegarde et restauration';

  @override
  String get zenfilebackupssettings1 =>
      'Sauvegarder les paramètres actuels vers le chemin sélectionné';

  @override
  String get json1 =>
      'Sélectionnez un fichier de sauvegarde dans la liste ci-dessous pour restaurer';

  @override
  String get msg534c621a => 'Répertoire de sauvegarde';

  @override
  String get msg396b7d3f => 'Taille du fichier';

  @override
  String get msgc047ee32 => 'Date de dernière sauvegarde';

  @override
  String get msg917fd6ef => 'Aucune donnée à exporter.';

  @override
  String get sqlite => 'Lecteur de base de données SQLite';

  @override
  String get msg03a0d224 => 'Structure de la table';

  @override
  String get sql => 'Console SQL';

  @override
  String get msge2f0fe67 => 'Échec de l\'ouverture de la base de données';

  @override
  String get msg8bb11da4 => 'Aucune table trouvée dans cette base de données.';

  @override
  String get msg7796aa3e => 'Rechercher des lignes...';

  @override
  String get msg15f26697 => 'Aucune ligne trouvée';

  @override
  String get msg0eaa935b => 'Détails de la structure non chargés.';

  @override
  String get sql1 => 'Éditeur SQL';

  @override
  String get select => 'Modèle SELECT';

  @override
  String get csv => 'Exporter les résultats en CSV';

  @override
  String get select1 =>
      'Exécuter une requête SELECT pour afficher les résultats.';

  @override
  String get msgd1ad9002 => 'Erreur lors de l\'exécution de la requête.';

  @override
  String targetpath(Object targetPath) {
    return 'Chemin copié : $targetPath';
  }

  @override
  String get msg6ed14da7 => 'Niveau suivant';

  @override
  String get msgcd0b9aca => 'Supprimer la sélection';

  @override
  String get msgee14ee27 => 'Êtes-vous sûr de vouloir supprimer cet élément ?';

  @override
  String filenamecreatedname(Object createdName, Object fileName) {
    return '\"$fileName\" existe déjà, \"$createdName\" a été créé.';
  }

  @override
  String foldernamecreatedname(Object createdName, Object folderName) {
    return '\"$folderName\" existe déjà, \"$createdName\" a été créé.';
  }

  @override
  String get msgbd165c40 => 'Créer un nouveau document texte vierge';

  @override
  String get msg68ac91eb => 'Nouvelle archive';

  @override
  String get msg881f6a80 => 'Compresser le contenu du dossier actuel';

  @override
  String get msg97301f64 => 'Options d\'affichage et de tri';

  @override
  String get msg829cb1dd => 'Vue en liste';

  @override
  String get msg0a4ebb8d => 'Options de taille et d\'espacement';

  @override
  String get msg88062f93 => 'Taille des icônes et des dossiers';

  @override
  String get msga7c781f5 => 'Taille et espacement';

  @override
  String get msga2946a1a => 'Trier par';

  @override
  String get za => 'Nom (Z-A)';

  @override
  String get msg2e2a26bb => 'Taille (Grand)';

  @override
  String get msgf437ace4 => 'Ce dossier uniquement';

  @override
  String get msg551f98ba =>
      'Ce répertoire ne contient aucun fichier ni sous-dossier.';

  @override
  String get ui_favorites => 'Favoris';

  @override
  String get ui_favorites_swipe_hint =>
      'Balayez vers le haut depuis le bas de l’écran pour ouvrir les favoris';

  @override
  String get ui_pin_browse_bar => 'Épingler la barre d’actions';

  @override
  String get ui_pin_browse_bar_hint =>
      'Garde la barre d’actions inférieure visible pendant le défilement au lieu de la replier automatiquement';

  @override
  String get ui_favorites_reorder_hint =>
      'Appuyez longuement sur un élément pour le faire glisser et le réordonner';

  @override
  String get ui_connection_reorder_hint =>
      'Appuyez longuement sur une carte pour la faire glisser et la réordonner';

  @override
  String get ui_new_favorite => 'Ajouter aux favoris';

  @override
  String get ui_bookmark_this_page => 'Ajouter cette page aux favoris';

  @override
  String get ui_favorite => 'Favori';

  @override
  String msg_favorited(Object name) {
    return '$name ajouté aux favoris';
  }

  @override
  String get ui_add_to_favorites => 'Ajouter aux favoris';

  @override
  String get ui_group => 'Groupe';

  @override
  String get ui_new_group => 'Nouveau groupe';

  @override
  String get ui_group_name => 'Nom du groupe';

  @override
  String get ui_default_group => 'Par défaut';

  @override
  String get ui_add => 'Ajouter';

  @override
  String get ui_edit_favorite => 'Modifier le favori';

  @override
  String get ui_add_favorite => 'Ajouter un favori';

  @override
  String get ui_select_group => 'Sélectionner un groupe';

  @override
  String get ui_save => 'Enregistrer';

  @override
  String get ui_rename_group => 'Renommer le groupe';

  @override
  String get ui_delete_group => 'Supprimer le groupe';

  @override
  String msg_delete_group_confirm(Object name) {
    return 'Supprimer le groupe « $name » supprimera aussi tous les favoris qu\'il contient. Cette action est irréversible.';
  }

  @override
  String get msg_please_enter_path => 'Veuillez entrer un chemin';

  @override
  String get msg_please_enter_name => 'Veuillez entrer un nom';

  @override
  String get msg_please_enter_group_name => 'Veuillez entrer un nom de groupe';

  @override
  String get msg_favorite_exists => 'Ce chemin est déjà dans les favoris';

  @override
  String get msg4dfc167a => 'Activer le tri personnalisé pour ce dossier';

  @override
  String get msge4c84f81 => 'Ajouter un raccourci';

  @override
  String get msgd730e478 => 'Racine système';

  @override
  String get msg35546526 => 'Connexions réseau';

  @override
  String get msg67a6ea5e => 'Ajouter une connexion réseau';

  @override
  String get msgcc51d6c2 => 'Supprimer la connexion';

  @override
  String get msg6e0f9cef => 'Catégories d\'accueil';

  @override
  String get msge9691076 => 'Dossier vide';

  @override
  String get msg17093362 => 'Annuler l\'opération';

  @override
  String get msg681c0f39 => 'Recherche globale';

  @override
  String get msg0c36f64f => 'Documents uniquement';

  @override
  String get msg26b041dd => 'Audio uniquement';

  @override
  String get msge632ba85 => 'Archives uniquement';

  @override
  String label(Object label) {
    return 'Filtre $label activé';
  }

  @override
  String get msg0e77af8a => 'Dossiers cachés';

  @override
  String e11(Object e) {
    return 'Erreur de chargement : $e';
  }

  @override
  String get msg5937f822 => '(Diapositive vide)';

  @override
  String get msg360d0b37 => 'Sauvegardé avec succès ✓';

  @override
  String get pdf => 'Paramètres d\'affichage PDF';

  @override
  String get msg09c933bf =>
      'Optimiser les performances de rendu pour les documents volumineux, complexes ou numérisés.';

  @override
  String get msg701a85d4 => 'Mode standard';

  @override
  String get msg2722d1a7 => 'Idéal pour les documents texte';

  @override
  String get msgb2b08d54 => 'Adapté aux brochures et photos';

  @override
  String get msg8b519c02 => 'Mise en page';

  @override
  String get msg7f2cd152 => 'Continu (liste de défilement vertical)';

  @override
  String get msg151ea324 => 'Direction de défilement';

  @override
  String get msg7d45ded6 => 'Vertical (défilement de haut en bas)';

  @override
  String get msg176ef589 => 'Activer la sélection de texte';

  @override
  String get msg864f8706 =>
      'La désactivation peut améliorer considérablement la vitesse de rendu des pages et éliminer les retards de défilement.';

  @override
  String get msgd28847a2 => 'Nouveau document';

  @override
  String get msg3007c452 => 'Plus d\'options';

  @override
  String get msg452dba7c => 'Retour à la ligne';

  @override
  String get msgc31f9440 => 'Afficher les numéros de ligne';

  @override
  String get msg1d93c30b => 'Ouvrir avec une autre application';

  @override
  String get msgace80573 => '(Fichier vide)';

  @override
  String get msg030f48bd => 'Ouvrir avec l\'application';

  @override
  String get msgfd96af00 => 'Fonctionnalité de partage à venir';

  @override
  String get ui_share => 'Partager';

  @override
  String get ftp1 => 'Serveur FTP arrêté avec succès';

  @override
  String ftpe(Object e) {
    return 'Erreur lors du démarrage du serveur FTP : $e';
  }

  @override
  String get msg5c202e56 =>
      'Veuillez arrêter le serveur avant de modifier la configuration';

  @override
  String get msgfca29cb3 => 'Changer le port';

  @override
  String get msg8a0b5bf5 => 'Numéro de port invalide';

  @override
  String get msg3bce2199 => 'Définir le nom d\'utilisateur';

  @override
  String get msg0b62b5ce => 'Le nom d\'utilisateur ne peut pas être vide';

  @override
  String get ftp2 => 'Serveur FTP';

  @override
  String get msg5ab96a6d =>
      'Veuillez arrêter le serveur avant de modifier les paramètres';

  @override
  String get msgc400f106 => 'Changer de répertoire';

  @override
  String get msgb5eb59fc => 'Définir l\'utilisateur';

  @override
  String get msg70c53afb => 'Accès anonyme';

  @override
  String get msg8e2021aa => 'Créer un raccourci';

  @override
  String get msgd70e9bdf => 'Inactif';

  @override
  String get msg7ae644e4 => 'État du réseau';

  @override
  String get msg5d57821d => 'Adresse du serveur';

  @override
  String get msgfefea1b3 => 'Répertoire principal';

  @override
  String get msg124d9054 => 'Afficher les fichiers cachés';

  @override
  String get tlsftp => 'Connexion FTP sécurisée basée sur TLS explicite';

  @override
  String get msg1f4c1042 => 'Dossier';

  @override
  String get msgf2ef53c0 => 'Rechercher dans ce dossier...';

  @override
  String get msgfff96ede => 'Plus d\'actions';

  @override
  String get msg88e45bb8 => 'Rechercher dans votre stockage';

  @override
  String query(Object _query) {
    return 'Aucun résultat pour \"$_query\"';
  }

  @override
  String get msge109d1ea => 'Tableau de bord actualisé avec succès';

  @override
  String get msg05cea075 => 'Appuyez à nouveau pour quitter l\'application';

  @override
  String get msg7498c202 => 'Quitter l\'application';

  @override
  String get msg03247b17 =>
      'Êtêtes-vous sûr de vouloir quitter ? Appuyez sur Retour ou appuyez sur Quitter pour fermer l\'application.';

  @override
  String get msg354c1c9a => 'Actualiser le tableau de bord';

  @override
  String get msg19021d08 => 'Catégories rapides personnalisées';

  @override
  String get html => 'Aperçu HTML';

  @override
  String get msgfba1f416 => 'Entrez le nom du dossier';

  @override
  String get msg33b0b21c => 'Sélectionner un dossier';

  @override
  String get msgff3200cc => 'Effacer la sélection';

  @override
  String get msg4614630a => 'Le dossier est vide';

  @override
  String get msg5dc1fa7b => 'Utiliser ce dossier';

  @override
  String get selectStorageDrive => 'Sélectionner le lecteur de stockage';

  @override
  String get markdown => 'Aperçu Markdown';

  @override
  String get items => 'éléments';

  @override
  String count1(Object count) {
    return 'Êtes-vous sûr de vouloir supprimer les $count éléments sélectionnés ?';
  }

  @override
  String count2(Object count) {
    return '$count éléments supprimés avec succès';
  }

  @override
  String pastedcountdestdir(Object destDir, Object pastedCount) {
    return '$pastedCount éléments collés dans $destDir';
  }

  @override
  String get msgfadbb0bc => 'Aucun fichier à partager.';

  @override
  String get msg3ad97542 => 'Aucun fichier physique trouvé pour le renommage';

  @override
  String get msg1303e638 => 'Date de modification';

  @override
  String get prop_created => 'Date de création';

  @override
  String get msg5bab3781 => 'Informations sur le média';

  @override
  String get msg880a18f3 => 'Éléments sélectionnés';

  @override
  String get msgea9ecb93 => 'Taille totale';

  @override
  String get msg5556baa3 => 'Appui long pour ouvrir avec';

  @override
  String get msg631cd220 => 'Confirmer la suppression';

  @override
  String name(Object name) {
    return '$name supprimé';
  }

  @override
  String get msgcd8264f1 => 'Localiser';

  @override
  String get msg2a4cfb07 => 'Ouvrir avec';

  @override
  String get msg8bf52387 => 'Fichier introuvable ou ne peut pas être partagé.';

  @override
  String get msg419be096 => 'Coller ici';

  @override
  String get msg5093bc80 => 'Plus récents d\'abord';

  @override
  String get msgbc74b5a8 => 'Par date';

  @override
  String get msgef7ae768 => 'Plus récents d\'abord (groupés par mois)';

  @override
  String get msgb8140039 => 'Plus anciens d\'abord (groupés par mois)';

  @override
  String ui_month_group_header(int year, int month) {
    return '$month/$year';
  }

  @override
  String get msg424a0110 => 'Date inconnue';

  @override
  String get msgb19671d6 => 'Tous les éléments';

  @override
  String get msg11fea612 => 'Date et heure';

  @override
  String get msg12e86877 => 'Taille du fichier / Nombre d\'éléments';

  @override
  String get msg7908038f => 'Aucun / Masqué';

  @override
  String get msg9136d4dc =>
      'Ne pas afficher d\'informations supplémentaires sur la droite';

  @override
  String get msg84986f91 =>
      'Afficher la date et l\'heure de dernière modification';

  @override
  String get msgfc000737 =>
      'Les fichiers affichent la taille, les dossiers affichent le nombre d\'éléments';

  @override
  String get msg83de16cc => 'Choisir le style d\'information en fin de ligne';

  @override
  String get msgaa2a18a1 =>
      'Choisir ce qui est affiché à droite des fichiers et dossiers lorsque le bouton d\'action à trois points est masqué.';

  @override
  String get msg26e4c5d6 => 'Afficher la barre d\'adresse';

  @override
  String get windows1 =>
      'Afficher une barre de fil d\'Ariane du chemin actuel en haut de la liste de fichiers ; toucher un segment pour y accéder';

  @override
  String get msg74e86197 =>
      'Ouvrir les raccourcis image/vidéo directement dans le dossier (galerie) en vue préférée';

  @override
  String get msga1fbf3c6 => 'Masquer la barre de navigation Android';

  @override
  String get msg02dddc02 =>
      'Masquer la barre de navigation inférieure pour maximiser l\'espace d\'écran (balayez vers le haut pour afficher)';

  @override
  String get msg50923c95 =>
      'Effacer toutes les associations \'Ouvrir avec\' mémorisées';

  @override
  String get msg6fdc09ac => 'Ignorer la boîte de dialogue \'Ouvrir avec\'';

  @override
  String get msg0a4b0442 =>
      'Ignorer la boîte de dialogue de sélection d\'application, ouvrir les fichiers directement avec le visionneur par défaut';

  @override
  String get msge1157984 =>
      'Choisir de démarrer en page de catégorie ou de navigation';

  @override
  String get msgae1854a2 =>
      'Balayer à deux doigts vers la gauche ou la droite pour changer de page Catégories/Navigation ou ouvrir le tiroir';

  @override
  String get msg11b1ec65 =>
      'Afficher la barre d\'actions sur la page de navigation (précédent, suivant, nouveau, dupliquer l\'onglet, haut)';

  @override
  String get msg7e7765b6 =>
      'Afficher les fichiers et dossiers système commençant par un point (.) ; s\'applique aussi aux pages de catégories';

  @override
  String get msg86f3d70f =>
      'Afficher les en-têtes de nombre de dossiers et de fichiers';

  @override
  String get msg40e9c325 =>
      'Afficher le nombre total de dossiers et de fichiers sous l\'en-tête de stockage';

  @override
  String get ampm24 =>
      'Basculer entre le format 12 heures (AM/PM) et 24 heures dans la liste';

  @override
  String get msg25ee6612 => 'Masquer l\'heure et la date dans la liste';

  @override
  String get msg337359a6 =>
      'Masquer complètement la date et l\'heure de modification pour les fichiers et dossiers';

  @override
  String get msga517863e =>
      'Calculer et afficher le nombre total de fichiers et de dossiers dans le répertoire';

  @override
  String get msg59a24fcb =>
      'Calculer et afficher la taille totale de tous les fichiers du répertoire (peut affecter les performances de la liste)';

  @override
  String get msg309e2a28 => 'Afficher la barre de navigation en haut ou en bas';

  @override
  String get msge34c23ff => 'En haut';

  @override
  String get msg3341e3ed => 'Barre de navigation affichée en haut de la page';

  @override
  String get msg8c414b06 => 'En bas';

  @override
  String get msg5d2c8e7f => 'Barre de navigation affichée en bas de la page';

  @override
  String get msg9b7639ac =>
      'Afficher uniquement les icônes dans la barre d\'actions de sélection sur les pages de navigation et média';

  @override
  String get msgdd69671b =>
      'Flash bref et défilement vers le dossier quitté lors du retour';

  @override
  String get msg57736228 =>
      'Afficher les vignettes réelles d\'images et de vidéos au lieu des icônes de fichiers génériques';

  @override
  String get msg1eda8a50 =>
      'Autoriser les noms de fichiers à passer à 3 lignes au lieu de les tronquer';

  @override
  String get msgc7196afd =>
      'Masquer le bouton de menu à trois points à côté des dossiers et fichiers';

  @override
  String get msgad54815d =>
      'Appui long et glisser des fichiers : déplacer sur le même stockage, copier entre stockages';

  @override
  String get msg5dff8f2d =>
      'Afficher une fenêtre d\'options Copier/Déplacer lors du dépôt de fichiers';

  @override
  String get msg4b0a7063 =>
      'Autoriser l\'ouverture de plusieurs dossiers dans des onglets séparés pour une navigation rapide';

  @override
  String get msgf04ac00d =>
      'Parcourir deux répertoires côte à côte et transférer facilement des fichiers';

  @override
  String get msgd1591ba4 =>
      'Ouvrir le dernier dossier parcouru au démarrage de l\'application';

  @override
  String get msg25792550 =>
      'Déplacer les fichiers et dossiers supprimés vers la corbeille cachée au lieu de la suppression définitive';

  @override
  String get msg1b9633fe => 'Couleur de thème / Thème dynamique';

  @override
  String get msg64db4c2d => 'Style d\'icône de dossier';

  @override
  String get msgece44aa5 => 'Style du bouton du tiroir d\'application';

  @override
  String get amoled1 => 'Mode AMOLED noir pur';

  @override
  String get amoled2 =>
      'Utiliser un fond noir pur pour les écrans AMOLED en mode sombre';

  @override
  String get msg5228b59f => 'Typographie de l\'application / Police';

  @override
  String get msge7d18d73 => 'Raccourcis personnalisés';

  @override
  String get msg036fe6a4 =>
      'Réorganiser et basculer la visibilité des éléments de catégorie rapide';

  @override
  String get msgead3e5c5 => 'Rechercher dans les paramètres...';

  @override
  String get msg2590095f => 'Catégories de paramètres';

  @override
  String get msgfdae44c3 => 'Général et comportement';

  @override
  String get msgeae34685 =>
      'Écran par défaut, contrôles de navigation et raccourcis';

  @override
  String get msg91b228b8 =>
      'Thème, icône d\'application, style de dossier et typographie';

  @override
  String get msgad6e8bb8 => 'Options du navigateur de fichiers';

  @override
  String get msg8ddc4963 =>
      'Barre d\'adresse, fichiers cachés, onglets et glisser-déposer';

  @override
  String get msg45db4e2a => 'Taille du dossier, nombre et format de date/heure';

  @override
  String get msg09ca4d86 => 'Vue de galerie par défaut et aperçu miniature';

  @override
  String get msgeb3693fb =>
      'Configuration des actions d\'ouverture et du visionneur par défaut';

  @override
  String get msg3a6a39ae =>
      'Commutateur de corbeille et durée de suppression automatique';

  @override
  String get msg9edfaff3 =>
      'Sauvegarder ou restaurer tous les paramètres de l\'application';

  @override
  String get msg99c9cc56 => 'Essayez de rechercher d\'autres mots-clés';

  @override
  String get msga432d127 => 'Page d\'accueil par défaut';

  @override
  String get msg226fc6ae => 'Page de catégorie';

  @override
  String get msgd48a082d => 'Balayage à deux doigts pour changer de page';

  @override
  String get msgaac01f32 => 'Balayage à un doigt';

  @override
  String get msg59c7debc => 'Se souvenir du dernier dossier ouvert';

  @override
  String get msgce732d8a =>
      'Masquer les étiquettes de texte dans la barre inférieure (Accueil/Navigation) pour un look plus propre et compact';

  @override
  String get msg1cfeaace => 'Navigateur de fichiers et navigation';

  @override
  String get msgd33e3082 => 'Surligner le dossier quitté';

  @override
  String get msga4333788 => 'Média et actions par défaut';

  @override
  String get msg20c87c8e => 'Vue préférée de la galerie par défaut';

  @override
  String get msg72b1f919 =>
      'Toutes les sélections de visionneur par défaut ont été réinitialisées';

  @override
  String get msge99f4762 => 'Activer la corbeille';

  @override
  String get msg2c8a394a => 'Page de navigation';

  @override
  String get msg2c3c5a35 => 'Forme de l\'icône';

  @override
  String get msg267fcd86 => 'Tous les 3 jours';

  @override
  String get msg9104c0c5 => 'Toutes les 2 semaines';

  @override
  String days(Object days) {
    return 'Tous les $days jours';
  }

  @override
  String get msg673ad9d4 => 'Cache du serveur distant effacé';

  @override
  String get msgd9f142c4 => 'Nettoyage automatique du cache';

  @override
  String get msg5472ef41 =>
      'Effacer immédiatement les fichiers en cache téléchargés depuis les serveurs réseau';

  @override
  String get msgac7687d9 =>
      'Parcourir le répertoire de fichiers cache du serveur distant';

  @override
  String get msg_remote_thumb_cache => 'Vignettes de médias distants';

  @override
  String get msg_zip_thumb_cache => 'Vignettes des entrées d\'archive';

  @override
  String get msg_temp_download_cache => 'Téléchargements temporaires';

  @override
  String get msg_public_cache_dir =>
      'Répertoire de diagnostic du stockage public';

  @override
  String get msg_cache_dir_private_hint =>
      'Le cache privé de l\'application est automatiquement récupéré par le système lorsque l\'espace de stockage est faible. Touchez « Effacer maintenant » pour vider tous les caches et les régénérer.';

  @override
  String get msg225f6249 =>
      'Afficher les aperçus miniatures pour les images et vidéos sur les serveurs réseau';

  @override
  String get materialyou => 'Material You (Couleur de fond dynamique)';

  @override
  String get msg05cff3ad => 'Orange vif';

  @override
  String get msg5ed35657 => 'Violet royal';

  @override
  String get msge74a7283 => 'Or ambré';

  @override
  String get msg3904ba87 => 'Rose cybernétique';

  @override
  String get msgd58d230a => 'Bleu saphir';

  @override
  String get msg508b005e => 'Vert citron vert';

  @override
  String get msgefdde083 => 'Pêche de coucher de soleil';

  @override
  String get msg628e73a9 => 'Bleu par défaut (Bleu signature)';

  @override
  String get msg8244d240 => 'Classique uni';

  @override
  String get msgf08d9b15 => 'Moderne arrondi';

  @override
  String get msge5fba3dd => 'Étoile spéciale';

  @override
  String get msgfe4254dc => 'Fragment de document';

  @override
  String get msg84719fd5 => 'Contour minimaliste';

  @override
  String get zenfile4 => 'Contour en pointillés';

  @override
  String get vuesax => 'Grille de catégories / Grille Vuesax';

  @override
  String get msg5dc988f4 => 'Menu hamburger / Menu classique';

  @override
  String get msgd06ba04f => 'M3 Expressif 1';

  @override
  String get msg5090469e => 'M3 Expressif 2';

  @override
  String get d => 'M3 Expressif 3';

  @override
  String get msg67836b24 => 'Minimaliste';

  @override
  String get msgf08c8dc4 => 'Glassmorphisme';

  @override
  String get msgdesign6 => 'Cyberpunk';

  @override
  String get msgdesign7 => 'Neumorphisme';

  @override
  String get msgdesign8 => 'Classique 2';

  @override
  String get msgdesign9 => 'Classique 3';

  @override
  String get msgdesign10 => 'Design utilisateur 1';

  @override
  String get msgdesign11 => 'Design utilisateur 2';

  @override
  String get msg7372dc9f => 'Icône personnalisée';

  @override
  String get msg3004e40a => 'Logo par défaut (Zen naturel)';

  @override
  String get msgc540e940 => 'Matrice de points et Sans Serif';

  @override
  String get msg00ea5776 => 'Ofit Modern Sans Serif';

  @override
  String get msg7bdbfaa5 => 'Jienao Tech Monospace';

  @override
  String get msgdcb4082d => 'Mont Urban Sans Serif';

  @override
  String get msg9d7001d9 => 'Police personnalisée importée';

  @override
  String get msgc2f5e9e4 => 'Signature par défaut';

  @override
  String get msg6a7c758f => 'Jamais (désactiver la suppression automatique)';

  @override
  String days1(Object days) {
    return 'Après $days jours';
  }

  @override
  String get msgfe76ae54 =>
      'Choisir la page affichée par défaut au lancement de l\'application';

  @override
  String get msg8af2412a => 'Afficher la page de catégorie rapide au démarrage';

  @override
  String get msg245c3258 =>
      'Afficher la page de navigation de fichiers au démarrage';

  @override
  String get msg4439669d =>
      'Balayer à deux doigts vers la gauche ou la droite pour changer de page Catégories/Navigation ou ouvrir le tiroir';

  @override
  String get msg46978666 =>
      'Balayage à un doigt pour changer la page catégorie/navigation ou ouvrir le tiroir';

  @override
  String get msgbc9bf336 => 'Balayage à deux doigts';

  @override
  String get msg563871d3 =>
      'Balayage à deux doigts pour changer la page catégorie/navigation ou ouvrir le tiroir';

  @override
  String get msgca71ac0c => 'Choisir la couleur de thème';

  @override
  String get msg732630c1 => 'Choisir le style d\'icône de dossier';

  @override
  String get msgf9224d98 => 'Choisir le style du bouton de tiroir';

  @override
  String get msgc337ecfa => 'Choisir la forme des icônes de catégorie';

  @override
  String get msgf18bc3d9 => 'Icône du lanceur d\'application';

  @override
  String get logo =>
      'Choisissez un logo personnalisé pour l\'icône du lanceur d\'application. Certains lanceurs peuvent prendre quelques secondes pour se mettre à jour.';

  @override
  String get msg64a6476a => 'Par défaut';

  @override
  String get app_icon_classic2 => 'Classique 2';

  @override
  String get app_icon_classic3 => 'Classique Or';

  @override
  String get app_icon_cyberpunk => 'Cyberpunk';

  @override
  String get app_icon_glassmorphism => 'Verre Dépoli';

  @override
  String get app_icon_m3_expressive => 'M3 Expressif';

  @override
  String get app_icon_minimal_flat => 'Plat Minimaliste';

  @override
  String get app_icon_neumorphism => 'Néomorphisme';

  @override
  String get app_icon_classic4 => 'Classique 4';

  @override
  String get app_icon_3d_gradient => 'Dégradé 3D';

  @override
  String get app_icon_glossy_blue => 'Bleu brillant';

  @override
  String get app_icon_paper_gray => 'Gris papier';

  @override
  String get app_icon_metal_frost => 'Métal givré';

  @override
  String get app_icon_blue_folder => 'Dossier bleu';

  @override
  String get app_icon_blue_gold => 'Bleu profond doré';

  @override
  String get app_icon_blue_folder_white => 'Dossier bleu et blanc';

  @override
  String get app_icon_blue_folder_gradient => 'Dossier bleu dégradé';

  @override
  String get app_icon_deep_blue_gold => 'Dossier bleu profond et or';

  @override
  String get app_icon_sunset_zf => 'Violet crépusculaire';

  @override
  String title(Object title) {
    return 'Icône de l\'application changée en $title';
  }

  @override
  String get msgad76161f => 'Choisir une icône personnalisée';

  @override
  String get pngjpgwebp =>
      'Veuillez sélectionner un fichier image (PNG/JPG/WEBP)';

  @override
  String get msgb06c5c34 => 'Icône personnalisée appliquée';

  @override
  String e12(Object e) {
    return 'Échec de l\'application de l\'icône personnalisée : $e';
  }

  @override
  String get msg375c9eb8 => 'Style géométrique minimaliste brut';

  @override
  String get msg817e321b =>
      'Titre rétro haute technologie en matrice de points + corps propre';

  @override
  String get msg3c2a24cc =>
      'Esthétique géométrique ultra-lisse, minimaliste et premium';

  @override
  String get msg978f8d11 => 'Style monospace développeur propre et futuriste';

  @override
  String get msg93b657aa => 'Typographie audacieuse, moderne et accrocheuse';

  @override
  String get msg9db40ad6 => 'Votre fichier de police personnalisée chargé';

  @override
  String get zenfile5 =>
      'Choisissez une belle police pour personnaliser le thème visuel global de ZenFile';

  @override
  String get msg7372efa5 => 'Remplacer le fichier de police personnalisée';

  @override
  String get msg3186839b =>
      'Échec du chargement du fichier de police sélectionné.';

  @override
  String get opentypeotftruetypettf =>
      'Veuillez sélectionner un fichier de police OpenType (.otf) ou TrueType (.ttf) valide.';

  @override
  String get msgcf42dedc => 'Supprimer la police personnalisée';

  @override
  String get msg2b9abfaa => 'Police personnalisée supprimée.';

  @override
  String get msgfdef8c23 => '7 jours';

  @override
  String get msg25436ba3 => '15 jours';

  @override
  String get msg85e7f60c => '30 jours (Recommandé)';

  @override
  String get msgd61e706f => 'Jamais (Nettoyage manuel)';

  @override
  String get msgf0ef894a => 'Durée de suppression automatique de la corbeille';

  @override
  String get msg1200d6b7 =>
      'Les éléments de la corbeille seront définitivement supprimés après cette durée.';

  @override
  String get msg432fbb31 => 'Supprimer la connexion';

  @override
  String msgdeleteconn(Object name) {
    return 'Êtêtes-vous sûr de vouloir supprimer \"$name\" ?';
  }

  @override
  String get msg3358aa10 => 'Ajouter une connexion';

  @override
  String get msgc9c900d0 => 'Pas encore de connexions distantes';

  @override
  String get ftpsftpwebdavsmb1 =>
      'Ajouter une connexion FTP, SFTP, WebDAV ou SMB';

  @override
  String e13(Object e) {
    return 'Échec de la connexion : $e';
  }

  @override
  String get msgb5bc0bf1 => 'Résolution de l\'adresse hôte...';

  @override
  String get msgc3d4e5f6 => 'Vérification du statut du port...';

  @override
  String get msg3005ba4d => 'Vérification des identifiants...';

  @override
  String get msgab36a8c6 => 'Montage du volume de stockage...';

  @override
  String name1(Object name) {
    return '\"$name\" ajouté avec succès !';
  }

  @override
  String connectedtype(Object name) {
    return '\"$name\" connecté avec succès !';
  }

  @override
  String get msgdf434415 => 'Application système désactivée';

  @override
  String get documentsui =>
      'Votre appareil n\'a pas l\'application système de fichiers/documents par défaut (DocumentsUI) activée,';

  @override
  String get androidnn =>
      'Ceci est nécessaire pour qu\'Android puisse sélectionner et monter des répertoires.\n\n';

  @override
  String get saf_enable_docs =>
      'ou activez-le pour utiliser la fonctionnalité de dossier SAF.';

  @override
  String get msgb2af4e30 =>
      'Veuillez vérifier si l\'application système \'Fichiers\' ou \'Documents\' est désactivée dans les paramètres de l\'appareil,';

  @override
  String safe(Object e) {
    return 'Échec de la demande du dossier SAF : $e';
  }

  @override
  String get msg65c7ecb6 => 'Veuillez entrer le nom de la connexion';

  @override
  String get msg69e3963c =>
      'Veuillez entrer l\'adresse/le nom d\'hôte du serveur';

  @override
  String get msgce1ec2ce => 'Connexion distante';

  @override
  String get msg25557d1f => 'Protocole standard de transfert de fichiers';

  @override
  String get ssh => 'Serveur de transfert de fichiers sécurisé SSH';

  @override
  String get http => 'HTTP Web Distributed Authoring';

  @override
  String get androidsd =>
      'Android Storage Access Framework (Carte SD / Stockage externe)';

  @override
  String get msg8486035b => 'Choisir le service réseau';

  @override
  String get naszenfile =>
      'Monter le serveur distant ou le partage NAS comme lecteur dynamique dans la liste de stockage ZenFile.';

  @override
  String selectedtype(Object _selectedType) {
    return 'Paramètres $_selectedType';
  }

  @override
  String get msg5c808d9a =>
      'Entrez les détails de connexion pour lier ce volume de stockage réseau.';

  @override
  String get nas => 'Exemple : NAS de bureau, Partage maison';

  @override
  String get dav => 'Exemple : 192.168.1.100 ou 192.168.1.100/dav';

  @override
  String get naslocal => 'Exemple : 192.168.1.100 ou nas.local';

  @override
  String get dav1 => 'Exemple : /dav ou /';

  @override
  String get anonymousadmin => 'Exemple : anonymous ou admin';

  @override
  String get msgeec70cd2 => 'Mot de passe (facultatif)';

  @override
  String get msgf1fa9d44 => 'Création du point de montage...';

  @override
  String selectedtype1(Object _selectedType) {
    return 'Veuillez patienter, nous établissons une connexion fiable au serveur $_selectedType.';
  }

  @override
  String e14(Object e) {
    return 'Erreur lors de la restauration de l\'élément : $e';
  }

  @override
  String e15(Object e) {
    return 'Erreur lors de la suppression de l\'élément : $e';
  }

  @override
  String get msg62187f1b =>
      'Êtêtes-vous sûr de vouloir supprimer définitivement tous les éléments de la corbeille ? Cette action est irréversible.';

  @override
  String get msg8cd6bc18 => 'Vider la corbeille';

  @override
  String get msga4dfc0c6 => 'Corbeille vidée avec succès';

  @override
  String get msg07d80ac5 => 'Recherche de fichiers supprimés...';

  @override
  String get msg96d2b75f => 'Supprimer définitivement';

  @override
  String get msg0d824a24 => 'La corbeille est vide';

  @override
  String get msg4c478216 => 'Emplacement d\'origine';

  @override
  String get msgc44a57b6 => 'Téléchargement du texte...';

  @override
  String get msgd6d8292d => 'Mise en tampon du média...';

  @override
  String e16(Object e) {
    return 'Échec du téléchargement : $e';
  }

  @override
  String get msg66d723c5 =>
      'Dépassement du délai de tampon, veuillez vérifier la connexion réseau';

  @override
  String get msg53082c55 => 'Impossible de coller au même emplacement';

  @override
  String get msg108feeed => 'Copie...';

  @override
  String get msg2d4b44ec => 'Éléments collés avec succès';

  @override
  String filenamee(Object e, Object fileName) {
    return 'Échec du téléchargement de \"$fileName\" : $e';
  }

  @override
  String newname(Object newName) {
    return 'Renommé en \"$newName\"';
  }

  @override
  String get msg4b342999 => 'Supprimer l\'élément';

  @override
  String e17(Object e) {
    return 'Échec de la suppression : $e';
  }

  @override
  String get msg79d7fef7 => 'Nouveau dossier distant';

  @override
  String get msga98473f2 => 'Nom du dossier';

  @override
  String e18(Object e) {
    return 'Échec de la création du dossier : $e';
  }

  @override
  String get msg5ca05a9b => 'Répertoire distant';

  @override
  String get msga636c09d => 'Copier vers l\'appareil local';

  @override
  String get msga4c461a4 =>
      'Télécharger le fichier dans le presse-papiers local';

  @override
  String get msg425502fa => 'Télécharger et supprimer du serveur';

  @override
  String get msgc2b9f4b9 => 'Répertoire racine';

  @override
  String get msg2f7cd487 =>
      'Télécharger le presse-papiers local vers le serveur';

  @override
  String get msg905c34fa => 'Coller le presse-papiers distant';

  @override
  String get msg8439c155 => 'Connexion déconnectée';

  @override
  String get msgda43df27 => 'Réessayer la connexion';

  @override
  String get msga21f6ab1 => 'Répertoire vide';

  @override
  String get msge1c538b8 => 'Télécharger le contenu du presse-papiers ici';

  @override
  String e19(Object e) {
    return 'Échec du téléchargement : $e';
  }

  @override
  String get msg50eaf94d => 'Confirmation de suppression';

  @override
  String get msgcb0da17b => 'Suppression...';

  @override
  String get msg4805c385 => 'Gestion des applications';

  @override
  String get msg93bc1f09 => 'Actualiser la liste';

  @override
  String get msg32e490fe => 'Applications utilisateur installées';

  @override
  String get apk2 => 'APK sauvegardés';

  @override
  String get msg8936ded6 => 'Rechercher un nom de paquet ou d\'application...';

  @override
  String get msgd8b3fc58 => 'Trier par taille';

  @override
  String get msgbe1399f0 => 'Trier alphabétiquement';

  @override
  String get msg9ad67f11 => 'Trier par date de sauvegarde';

  @override
  String get msgb0681bd4 => 'Calcul de stockage précis';

  @override
  String get msg34cd846c => 'Accorder la permission d\'accès à l\'utilisation';

  @override
  String get msga22ddaae => 'Analyse de stockage';

  @override
  String get msgaae779d4 => 'Rescanner le stockage';

  @override
  String get msg7ae97495 => 'Analyse du stockage de l\'appareil';

  @override
  String get msga5e5bf71 => 'Stockage total';

  @override
  String get msg652be256 => 'Répartition par catégorie';

  @override
  String get msgb1a2c3d4 => 'Initializing...';

  @override
  String get msgc2d3e4f5 => 'Reading system memory...';

  @override
  String get msgd3e4f5a6 => 'Calculating app storage...';

  @override
  String get msge4f5a6b7 =>
      'Analyzing files, categorizing assets, and reading installed apps space...';

  @override
  String msgf5a6b7c8(Object size) {
    return '$size free';
  }

  @override
  String msga6b7c8d9(Object size, Object percent) {
    return '$size used ($percent%)';
  }

  @override
  String msgb7c8d9e0(Object percent) {
    return '$percent% of total storage';
  }

  @override
  String get msgc8d9e0f1 => 'System / Other';

  @override
  String ui_drag_archive_created(Object name) {
    return 'Archive \"$name\" created successfully';
  }

  @override
  String ui_drag_archive_failed(Object error) {
    return 'Failed to create archive: $error';
  }

  @override
  String get ui_backup_success =>
      'Paramètres sauvegardés dans ZenFile/Backups/Settings/';

  @override
  String ui_backup_failed(Object error) {
    return 'Échec de la sauvegarde : $error';
  }

  @override
  String get ui_restore_invalid_file =>
      'Veuillez sélectionner un fichier de sauvegarde de paramètres .json valide';

  @override
  String get ui_restore_success => 'Paramètres restaurés avec succès !';

  @override
  String ui_restore_failed(Object error) {
    return 'Échec de la restauration : $error';
  }

  @override
  String get msgeb3d7d70 => 'Désinstaller l\'application';

  @override
  String get msg6eb319a1 => 'Sauvegarde de l\'application sélectionnée...';

  @override
  String get msg7fbfdce6 => 'Aucune application trouvée';

  @override
  String get msg753cdb55 => 'Lancer l\'application';

  @override
  String get apk3 => 'Extraire l\'APK';

  @override
  String get apk4 => 'Extraction de l\'APK…';

  @override
  String get apk5 => 'Échec de l\'extraction de l\'APK';

  @override
  String get apk6 => 'Partager le fichier APK';

  @override
  String get copy_package_name => 'Copier le nom du paquet';

  @override
  String get msga0b18169 => 'Partager le fichier de sauvegarde';

  @override
  String get msgb443cd06 => 'Supprimer le fichier de sauvegarde';

  @override
  String e20(Object e) {
    return 'Erreur lors du chargement du fichier : $e';
  }

  @override
  String get ui_text_editor_unopenable =>
      'Le fichier est trop volumineux ou contient des données binaires et ne peut pas être ouvert dans l’éditeur de texte. Ouvrez-le d’une autre manière.';

  @override
  String get msg24c6ab0f => 'Fichier sauvegardé avec succès';

  @override
  String count3(Object count) {
    return '$count occurrences remplacées';
  }

  @override
  String get msgffb01e5b => 'Texte brut';

  @override
  String get msg7902d9c0 => 'Choisir la syntaxe';

  @override
  String get msgc856a077 => 'Rechercher / Remplacer';

  @override
  String get msg7f2c95cd => 'Sauvegarder le fichier';

  @override
  String get msg084e9388 => 'Déverrouiller le zoom';

  @override
  String get msgf387265a => 'Retour à la ligne : Activé';

  @override
  String get msg1045ba75 => 'Retour à la ligne : Désactivé';

  @override
  String get msg96f0ad7d => 'Verrouillage d\'édition : Activé';

  @override
  String get msg349ab61d => 'Verrouillage d\'édition : Désactivé';

  @override
  String get msg0cee3cd1 => 'Masquer les numéros de ligne';

  @override
  String selectedlanguage(Object _selectedLanguage) {
    return 'Syntaxe ($_selectedLanguage)';
  }

  @override
  String get msg0dac421f => 'Remplacer par...';

  @override
  String get msg52709ae1 => 'Tout remplacer';

  @override
  String get msg4ecba8f6 => 'Tabulation';

  @override
  String e21(Object e) {
    return 'Erreur lors du chargement du coffre-fort : $e';
  }

  @override
  String get msg4828116a => 'Fichiers cachés';

  @override
  String get msg3bf31dfe => 'Entrez le mot de passe pour déverrouiller';

  @override
  String get pin => 'Entrez le PIN pour déverrouiller le portefeuille';

  @override
  String get pin1 => 'Définissez votre PIN à 4 chiffres';

  @override
  String get pin2 => 'Confirmez votre PIN à 4 chiffres';

  @override
  String get msgbb590f19 => 'Coffre-fort privé';

  @override
  String get msgaa43fa46 => 'Tout effacer';

  @override
  String get msgc16eed0e => 'Vitesse de lecture';

  @override
  String get msg8f106217 => 'Verrouiller les contrôles';

  @override
  String get msg1f41f25d => 'Mode répétition';

  @override
  String get msg4d2abc8c => 'Chemin du média copié dans le presse-papiers.';

  @override
  String get http1 => 'Serveur de partage HTTP local arrêté.';

  @override
  String get msg2904d894 => 'Établissement du relais proxy sécurisé...';

  @override
  String get msga1b2c3d4 => 'Retour au dossier parent';

  @override
  String get msga1b2c3d5 => 'Comment configurer Shizuku ?';

  @override
  String get msga1b2c3d6 => 'Permission de stockage requise';

  @override
  String get msga1b2c3d7 => 'Accorder la permission';

  @override
  String get msg_media_only_permission_title =>
      'Accès aux fichiers multimédias uniquement';

  @override
  String get msg_media_only_permission_desc =>
      'Seul l\'accès aux fichiers multimédias a été accordé. Le gestionnaire de fichiers ne pourra pas utiliser correctement les fonctions de renommage, de coupe, de suppression, etc. Veuillez accorder \"Accès à tous les fichiers\" pour bénéficier de toutes les fonctionnalités.';

  @override
  String get msg_grant_full_storage_permission =>
      'Accorder un accès de stockage complet';

  @override
  String get msg_permission_request_title => '授权请求';

  @override
  String get msg_permission_request_desc =>
      '为了访问您设备上的文件，您需要手动为 ZenFile 授予[所有文件访问]权限，点击确定后进入设置界面，选择[ZenFile]并开启授权。';

  @override
  String get ui_open_settings => 'Ouvrir les paramètres';

  @override
  String get ui_open_settings_desc =>
      'L\'autorisation de stockage a été définitivement refusée. Veuillez accéder aux paramètres système pour accorder manuellement l\'autorisation de gestion des fichiers.';

  @override
  String get msg2c146598 =>
      'Tunnel cloud Internet en ligne ! Lien temporaire activé.';

  @override
  String get msg4a5d26f4 => 'Lien copié dans le presse-papiers !';

  @override
  String type(Object type) {
    return 'Scannez avec un autre appareil pour ouvrir $type immédiatement.';
  }

  @override
  String get msgc8390d74 => 'Centre de partage Web';

  @override
  String get msg5345cdce => 'Lien de partage Internet';

  @override
  String get http2 => 'Serveur de partage HTTP local';

  @override
  String get wifi =>
      'Permettre aux autres appareils sur le même Wi-Fi d\'accéder, d\'afficher et de diffuser vos fichiers via le navigateur Web.';

  @override
  String get msg73c512df => 'Serveur en ligne et en diffusion';

  @override
  String get url1 => 'Copier l\'URL';

  @override
  String get msg22b03c02 => 'Code QR';

  @override
  String sharedir(Object shareDir) {
    return 'Répertoire de partage : $shareDir';
  }

  @override
  String get msge6a29aa4 => 'Serveur en veille';

  @override
  String get wifi1 =>
      'Veuillez vous assurer que les autres appareils sont sur le même réseau Wi-Fi, puis démarrez le serveur.';

  @override
  String get msg974465c1 => 'Démarrer le serveur Web';

  @override
  String get msg27d5bd3c =>
      'Générez un lien de tunnel public temporaire sécurisé. Partagez ce lien avec n\'importe qui sur Internet pour leur permettre de télécharger des fichiers à haute vitesse, quelle que soit la taille du fichier.';

  @override
  String get msg66a09a42 => 'Lien de partage temporaire (valable 24 heures) :';

  @override
  String get msg879058ce => 'Copier le lien';

  @override
  String get msg7ed199f8 => 'Clients navigateur connectés';

  @override
  String get msgb77e4adf =>
      'En attente de téléchargements Internet entrants...';

  @override
  String get msga61778bc => 'Partage Internet non activé';

  @override
  String get msga3c80551 => 'Désactiver le partage cloud';

  @override
  String get msg6466e61e => 'Activer le lien de partage Internet';

  @override
  String web_share_internet_failed(String error) {
    return 'Échec de l\'activation du lien de partage Internet : $error';
  }

  @override
  String ui_remote_load_failed(String error) {
    return 'Échec du chargement du répertoire distant : $error';
  }

  @override
  String get msg67bd9375 => 'Traitement en cours...';

  @override
  String get msg3fa72416 => 'Renommage des fichiers...';

  @override
  String get msg7dbbef0e =>
      'Veuillez patienter, mise à jour du contenu du dossier';

  @override
  String get msg1a2d9a44 => 'Nom original (%)';

  @override
  String get msgcb029197 => 'Numéro séquentiel (#)';

  @override
  String get msgb6d8a14f => 'Numéro séquentiel à trois chiffres (###)';

  @override
  String n(Object n) {
    return 'Nom de fichier sans extension ($n)';
  }

  @override
  String de(Object de) {
    return 'Extension avec point ($de)';
  }

  @override
  String e22(Object e) {
    return 'Extension sans point ($e)';
  }

  @override
  String n1(Object N) {
    return 'Nom de fichier complet avec extension ($N)';
  }

  @override
  String get msg0e9dc63a => 'Modèle de nom';

  @override
  String get msg4a63edba => 'Extension';

  @override
  String get msga420ad79 => 'Numéro de départ';

  @override
  String get msg9857973d => 'Rechercher le texte';

  @override
  String get msg1605701e => 'Remplacer par';

  @override
  String get msgd35f80c8 => 'Remplacer le contenu';

  @override
  String get msg32c61dab => 'Aperçu du renommage';

  @override
  String get msg92642e0e => 'Retour à l\'édition';

  @override
  String get msgde88d67a => 'Le fichier existe déjà';

  @override
  String get msge59e35b5 => 'Appliquer à tous les conflits restants';

  @override
  String get msg27dfaae5 => 'Conserver les deux';

  @override
  String get msg6cfbf05d => 'Renommer le fichier';

  @override
  String get msg25f747ce => 'Créer une archive';

  @override
  String get msged5f808e => 'Format de compression';

  @override
  String get mb => 'Taille de fractionnement (Mo, facultatif)';

  @override
  String get msgac52af6a => 'Laisser vide pour créer une archive unique';

  @override
  String get msgdf2ef7f5 => 'Créer une archive séparée pour chaque fichier';

  @override
  String get msgb52d4a73 => 'Nouvel onglet';

  @override
  String get msg4e9c344a => 'Dupliquer l\'onglet';

  @override
  String get msg7716532d => 'Fermer les autres onglets';

  @override
  String get msgd78603eb => 'Double tap pour fermer l\'onglet';

  @override
  String selectedcount(Object selectedCount) {
    return '$selectedCount éléments';
  }

  @override
  String e23(Object e) {
    return 'Échec de la création de l\'archive : $e';
  }

  @override
  String get msgc4d7eece => 'Extraire l\'archive';

  @override
  String get msgf15821d0 => 'Extraire dans le dossier';

  @override
  String get msg_extract_to => 'Extraire vers…';

  @override
  String get ui_current_directory => 'Répertoire actuel';

  @override
  String get ui_custom_directory => 'Répertoire personnalisé';

  @override
  String get msgff69affd => 'Mot de passe (si chiffré)';

  @override
  String get msg67eda5e6 => 'Tous les fichiers';

  @override
  String get msg8b2fcb31 =>
      'Afficher tous les fichiers et dossiers de ce répertoire';

  @override
  String get pdfword =>
      'PDF, documents Word, tableurs, textes et livres électroniques';

  @override
  String get jpegpngwebp => 'JPEG, PNG, WebP et formats photo bruts';

  @override
  String get mp3wavaac => 'MP3, WAV, AAC et audio haute fidélité';

  @override
  String get mp4mkvwebm => 'MP4, MKV, WebM et clips vidéo haute résolution';

  @override
  String get zip7zrar => 'ZIP, 7Z, RAR et autres fichiers compressés';

  @override
  String get msg6d3e48cc =>
      'Choisir une catégorie pour afficher uniquement les fichiers correspondants';

  @override
  String e24(Object e) {
    return 'Échec du chargement de la miniature distante : $e';
  }

  @override
  String get msg32a1bd25 => '1 élément';

  @override
  String count4(Object count) {
    return '$count éléments';
  }

  @override
  String get msg9d69d7a0 => 'Déplacement des fichiers...';

  @override
  String get ui_transferring_files => 'Transfert des fichiers';

  @override
  String get ui_time_remaining => 'restant';

  @override
  String get zenfile6 => 'Expérience native personnalisée ZenFile';

  @override
  String get built_in_zenfile_viewer => 'Visionneuse intégrée ZenFile';

  @override
  String get msg42be43e6 => 'Application système externe';

  @override
  String get msgd1fca831 =>
      'Ouvrir avec une application tierce sur l\'appareil';

  @override
  String get msgdb75b769 => 'Une seule fois';

  @override
  String get msg959429a5 => 'Parcourir les fichiers de l\'appareil';

  @override
  String get msgc31116e3 => 'Ajouter une nouvelle connexion';

  @override
  String get msgf1d4ff50 => 'Personnalisé';

  @override
  String get msg490ac572 =>
      'Aucun raccourci épinglé. Appuyez sur Personnaliser pour en ajouter.';

  @override
  String get msg445a43cb =>
      'Faites glisser la poignée (=) pour réorganiser les icônes de la page d\'accueil.';

  @override
  String get msg944d5ecd => 'Ajouter un raccourci dossier/fichier';

  @override
  String get msg4f356348 => 'Chemin personnalisé';

  @override
  String get msg94733bec => 'Supprimer le raccourci';

  @override
  String get msg5c29ad2f => 'Restaurer l\'emplacement';

  @override
  String get msg21de5dd7 => 'Emplacement d\'analyse personnalisé :';

  @override
  String get msg4bb81f99 => 'Aucun chemin personnalisé ajouté.';

  @override
  String get msgf544c399 => 'Octobre';

  @override
  String get msgc0615eb3 => 'Décembre';

  @override
  String get msg54355dd8 => 'Fichiers récents';

  @override
  String get msgd5eac3a3 => 'Dossiers système restreints';

  @override
  String get android11androiddataandroidobbzenfile =>
      'Android 11+ restreint l\'accès standard aux dossiers Android/data et Android/obb pour protéger les données des applications. Pour afficher et modifier ces fichiers, ZenFile a besoin d\'autorisations avancées.';

  @override
  String get root => 'Utiliser l\'accès root (Superutilisateur)';

  @override
  String get shizukuroot => 'Accorder l\'accès Shizuku (Pas de root requis)';

  @override
  String get fusebypass => '一键兼容访问';

  @override
  String selectedcount1(Object selectedCount) {
    return '$selectedCount éléments sélectionnés';
  }

  @override
  String selectedcount2(Object selectedCount) {
    return 'Êtêtes-vous sûr de vouloir supprimer $selectedCount éléments ? Cette action est irréversible.';
  }

  @override
  String get msga9b87614 => 'Éléments sélectionnés désépinglés';

  @override
  String get msg84e4fac9 => 'Désépingler';

  @override
  String get msg3be9abab => 'Calcul de la taille...';

  @override
  String get msg7704aa2c => 'Chemin sélectionné :';

  @override
  String label1(Object label) {
    return '$label copié dans le presse-papiers';
  }

  @override
  String selectedcount3(Object selectedCount) {
    return '$selectedCount éléments sélectionnés';
  }

  @override
  String get msg8b73264b => 'Fichiers (appui long pour choisir ouvrir avec)';

  @override
  String get msgc5c0646c => 'Copier la sélection';

  @override
  String get msg8e6d4604 => 'Couper la sélection';

  @override
  String get msg1058354c => 'Propriétés et informations';

  @override
  String usedstoragestr(Object usedStorageStr) {
    return '$usedStorageStr utilisé';
  }

  @override
  String freestoragestr(Object freeStorageStr) {
    return '$freeStorageStr disponible';
  }

  @override
  String get msgc823e21b => 'Désépingler l\'onglet';

  @override
  String get msg7d6c1284 => 'Aucun répertoire ou fichier correspondant trouvé';

  @override
  String path(Object path) {
    return 'Le chemin n\'existe pas : $path';
  }

  @override
  String get msg6cbbf7d9 => 'Entrez le chemin absolu...';

  @override
  String get msgf13fc21c => 'Distant';

  @override
  String get msg41e625d1 => 'Ajouter une connexion distante';

  @override
  String get msg8755e992 => 'Mode clair';

  @override
  String get msg1cf6fcd3 => 'Plus de paramètres';

  @override
  String get msgeef7e30c => 'Suite média premium';

  @override
  String msg2ad64aa7(Object urlString) {
    return 'Impossible d\'ouvrir le lien : $urlString';
  }

  @override
  String get msg30d17f96 => 'Points forts';

  @override
  String get msgaba638c4 => 'Sécurité du coffre-fort';

  @override
  String get msgd309e9ea => 'Centre serveur';

  @override
  String get msg4a5f936c => 'Contact et partage';

  @override
  String get msg4d48a010 => 'ZenFile - Gestionnaire de fichiers magnifique';

  @override
  String get msg1f4c0192 => 'Offrir un café à l\'auteur';

  @override
  String get msg2eceaa85 => 'Pourboire pour l\'auteur';

  @override
  String get msg305734ce => 'Journal des modifications';

  @override
  String get msg1c80891a =>
      'Ajout de l\'aperçu miniature des fichiers distants dans la page de navigation';

  @override
  String get msg212f8f9e =>
      'Corrigé : le fichier distant ne peut pas être ouvert/lue';

  @override
  String get msgd0cf310e =>
      'Optimisation de la gestion unifiée du répertoire de cache des fichiers distants';

  @override
  String get msg072f2022 =>
      'Le balayage à un doigt changé en balayage à deux doigts (pour éviter le geste retour accidentel)';

  @override
  String get msg66517dc4 =>
      'Titres des options de police entièrement localisés';

  @override
  String get msgacad92c8 =>
      'Suppression de la fonctionnalité \'Empêcher le geste retour gauche d\'ouvrir le tiroir\'';

  @override
  String get msg09d0e1b6 =>
      'Corrigé : le changement d\'icône alternative ne fonctionne pas';

  @override
  String get msg2d1872c8 => 'Menu de l\'éditeur de texte entièrement localisé';

  @override
  String get msg2e35eef7 => 'Navigateur de fichiers double panneau';

  @override
  String get msge96aa2cd => 'Lecteur média intégré';

  @override
  String get msg49a6c41e =>
      'Changement d\'icône d\'application (plusieurs styles disponibles)';

  @override
  String get msg4d82be7c => 'Plan de mise à jour de la prochaine version';

  @override
  String get msg2c8957dd => 'Problèmes connus';

  @override
  String get msg11cb01fc =>
      'Lecture vidéo du serveur distant pendant la mise en cache';

  @override
  String get msg60a4d643 =>
      'L\'icône personnalisée ne change pas l\'icône de bureau après le téléchargement (sera amélioré dans la prochaine version)';

  @override
  String get msg9e68ea42 => 'Échec de la sauvegarde, veuillez réessayer';

  @override
  String get cat_images => 'Images';

  @override
  String get cat_videos => 'Vidéos';

  @override
  String get cat_audios => 'Audio';

  @override
  String get cat_documents => 'Documents';

  @override
  String get cat_downloads => 'Téléchargements';

  @override
  String get cat_screenshots => 'Captures d\'écran';

  @override
  String get cat_recent => 'Récent';

  @override
  String get cat_network => 'Distant';

  @override
  String get cat_apps => 'Applications';

  @override
  String get cat_settings => 'Paramètres';

  @override
  String get cat_storage => 'Espace';

  @override
  String get cat_service => 'Service';

  @override
  String get cat_manage => 'Gérer';

  @override
  String get cat_config => 'Configuration';

  @override
  String get cat_analyze => 'Analyser';

  @override
  String get cat_clean => 'Nettoyer';

  @override
  String get junk_clean_title => 'Nettoyage';

  @override
  String get junk_clean_scanning => 'Analyse des fichiers inutiles…';

  @override
  String junk_clean_scannable(Object size) {
    return '$size récupérables';
  }

  @override
  String get junk_clean_button => 'Nettoyer';

  @override
  String get junk_clean_confirm_title => 'Nettoyer les fichiers inutiles';

  @override
  String junk_clean_confirm_body(Object size) {
    return 'Le cache de l\'application et les fichiers temporaires seront nettoyés, libérant environ $size. Les sauvegardes, rapports de plantage et fichiers reçus sont conservés.';
  }

  @override
  String get junk_clean_cache_item =>
      'Cache de l\'app (miniatures, cache distant)';

  @override
  String get junk_clean_temp_item =>
      'Fichiers temporaires (restes de téléchargements)';

  @override
  String junk_clean_done(Object size) {
    return '$size libérés';
  }

  @override
  String get junk_clean_none => 'Aucun fichier inutile à nettoyer';

  @override
  String get junk_clean_failed => 'Échec du nettoyage, réessayez plus tard';

  @override
  String get cat_vault => 'Coffre-fort';

  @override
  String get cat_vault_desc => 'Stockage sécurisé';

  @override
  String get cat_quick_categories => 'Catégories';

  @override
  String get ui_nav => 'Local';

  @override
  String e25(Object e) {
    return 'Échec du renommage : $e';
  }

  @override
  String e26(Object e) {
    return 'Échec de l\'ouverture : $e';
  }

  @override
  String get rename_failed => 'Échec du renommage';

  @override
  String get delete_failed => 'Échec de la suppression';

  @override
  String get reload_page => 'Recharger';

  @override
  String get display_settings => 'Paramètres d\'affichage';

  @override
  String get empty_table => 'Tableau vide';

  @override
  String get find_hint => 'Rechercher...';

  @override
  String get volume => 'Volume';

  @override
  String get mute => 'Couper le son';

  @override
  String get unmute => 'Activer le son';

  @override
  String get fullscreen => 'Plein écran';

  @override
  String get exit_fullscreen => 'Quitter le plein écran';

  @override
  String get pin_tab => 'Épingler l\'onglet';

  @override
  String paste_here_count(Object count) {
    return 'Coller ici ($count)';
  }

  @override
  String items_copied_to_clipboard(Object count) {
    return '$count éléments copiés dans le presse-papiers ✓';
  }

  @override
  String preview_image_failed(Object e) {
    return 'Impossible de prévisualiser l\'image : $e';
  }

  @override
  String get delete_items_failed => 'Échec de la suppression des éléments';

  @override
  String get restricted_dir_unauthorized =>
      'Impossible d\'accéder aux fichiers du répertoire restreint sélectionné. Vérifiez que l\'accès à Android/data est autorisé.';

  @override
  String get tar_zstd_size_warning =>
      'Les formats TAR.ZSTD et TAR.LZ4 consomment beaucoup de mémoire et sont optimisés pour les fichiers de moins de 600 Mo. Utilisez ZIP ou TAR pour les fichiers plus volumineux.';

  @override
  String get port_label => 'Port';

  @override
  String get port_range_hint => 'Plage : 1024 - 65535';

  @override
  String get image_fallback_title => 'Image';

  @override
  String get video_fallback_title => 'Vidéo';

  @override
  String get external_subtitle_track => 'Externe';

  @override
  String desktop_lyric_overlay_failed(Object e) {
    return 'Échec de l\'affichage de la superposition : $e';
  }

  @override
  String get install_status_installed => 'Installé';

  @override
  String get install_status_not_installed => 'Non installé';

  @override
  String get ui_backup_passphrase_title => 'Phrase secrète de sauvegarde';

  @override
  String get ui_backup_passphrase_hint =>
      'Saisissez une phrase secrète pour chiffrer les données sensibles de la sauvegarde (mots de passe des connexions distantes, du coffre, etc.). Laissez vide pour exclure les données sensibles ; elles devront être reconfigurées après la restauration.';

  @override
  String get ui_backup_passphrase_optional_hint =>
      'Facultatif — laisser vide pour une sauvegarde non chiffrée';

  @override
  String get ui_backup_encrypt_option =>
      'Chiffrer cette sauvegarde (définir une phrase secrète, requise à la restauration)';

  @override
  String get ui_backup_passphrase_empty =>
      'La phrase secrète ne peut pas être vide. Saisissez-la ou désactivez le chiffrement.';

  @override
  String get ui_restore_passphrase_title => 'Saisir la phrase secrète';

  @override
  String get ui_restore_passphrase_hint =>
      'Cette sauvegarde contient des données sensibles chiffrées. Saisissez la phrase secrète pour les restaurer ; sinon, les mots de passe devront être reconfigurés manuellement après la restauration.';

  @override
  String get ui_backup_passphrase_wrong =>
      'Phrase secrète incorrecte, réessayez';

  @override
  String get ui_restore_secrets_skipped =>
      'Données sensibles non restaurées ; les mots de passe doivent être reconfigurés manuellement';

  @override
  String get ui_restore_passphrase_required =>
      'Restauration annulée : cette sauvegarde est chiffrée et nécessite la phrase secrète correcte.';

  @override
  String get update_err_network =>
      'Impossible de joindre le serveur. Vérifiez votre réseau et réessayez.';

  @override
  String get update_err_timeout =>
      'Délai de connexion dépassé. Vérifiez votre réseau ou votre proxy et réessayez.';

  @override
  String get update_err_rate_limit =>
      'Limite GitHub atteinte. Veuillez réessayer plus tard.';

  @override
  String update_err_http(String code) {
    return 'Le serveur a renvoyé une erreur (HTTP $code)';
  }

  @override
  String get update_err_malformed =>
      'Réponse inattendue du serveur. Veuillez réessayer plus tard.';

  @override
  String get update_err_version_unknown =>
      'Impossible de lire la version actuelle. Redémarrez l\'application et réessayez.';

  @override
  String update_remote_version(String version) {
    return 'Dernière : $version';
  }

  @override
  String update_checked_at(String time) {
    return 'Vérifié à $time';
  }

  @override
  String get update_degraded_hint =>
      'Repli sur la vérification web — téléchargement intégré indisponible';

  @override
  String get update_source_label => 'Source de mise à jour';

  @override
  String get update_source_default => 'GitHub officiel';

  @override
  String get update_source_custom => 'Source personnalisée';

  @override
  String get update_source_dialog_title =>
      'Source de mise à jour personnalisée';

  @override
  String get update_source_dialog_desc =>
      'Laissez vide pour utiliser l\'API GitHub officielle. Vous pouvez saisir un miroir ou votre propre point d\'accès renvoyant un JSON de même structure ; REPO dans l\'URL désigne le chemin du dépôt.';

  @override
  String get update_source_hint => 'https://example.com/…/releases/latest';

  @override
  String get update_source_invalid =>
      'Adresse invalide — elle doit commencer par http:// ou https://';

  @override
  String get ui_paste_and_clear => 'Coller et vider';

  @override
  String get ui_cut_paste_hint => 'Couper = déplacer ; vidé après le collage';

  @override
  String get ui_search_in_settings => 'Rechercher dans les paramètres';

  @override
  String get ui_search_group_nav => 'Navigation';

  @override
  String get ui_home => 'Accueil';

  @override
  String get ui_recycle_bin => 'Corbeille';

  @override
  String get ui_dark_mode => 'Mode sombre';

  @override
  String get ui_personalize_settings => 'Paramètres';

  @override
  String get ui_compress => 'Compresser';

  @override
  String get ui_copy => 'Copier';

  @override
  String get ui_cut => 'Couper';

  @override
  String get ui_move => 'Move';

  @override
  String get ui_apply => 'Apply';

  @override
  String get ui_delete => 'Supprimer';

  @override
  String get ui_select_all => 'Tout sélectionner';

  @override
  String get ui_invert_selection => 'Inverser la sélection';

  @override
  String get ui_cancel => 'Annuler';

  @override
  String get ui_confirm => 'Confirmer';

  @override
  String get ui_move_here => 'Déplacer ici';

  @override
  String get ui_properties => 'Propriétés';

  @override
  String get ui_info => 'Infos';

  @override
  String get ui_open => 'Ouvrir';

  @override
  String get ui_close => 'Fermer';

  @override
  String get ui_more => 'Plus';

  @override
  String get ui_appearance_theme => 'Apparence et thème';

  @override
  String get ui_list_layout_style => 'Style de liste et de mise en page';

  @override
  String get ui_media_preferences => 'Préférences média';

  @override
  String get ui_file_actions_viewers => 'Actions et visionneurs de fichiers';

  @override
  String get ui_no_settings_found => 'Aucun paramètre trouvé';

  @override
  String get ui_show_action_bar => 'Afficher la barre d\'actions';

  @override
  String get ui_show_remote_cloud_badge =>
      'Afficher le badge cloud des fichiers distants';

  @override
  String get msg_remote_cloud_badge =>
      'Affiche une icône cloud sur les fichiers et dossiers distants pour les distinguer des locaux';

  @override
  String get ui_use_24h_format => 'Utiliser le format 24 heures';

  @override
  String get ui_show_folder_contents_count =>
      'Afficher le nombre de contenu du dossier';

  @override
  String get ui_set_as_home => 'Définir comme accueil';

  @override
  String get ui_show_folder_size => 'Afficher la taille du dossier';

  @override
  String get ui_show_bottom_action_bar => 'Position de la barre de navigation';

  @override
  String get ui_hide_action_text =>
      'Masquer les étiquettes de texte de la barre d\'actions';

  @override
  String get ui_show_media_previews => 'Miniatures média locales';

  @override
  String get ui_adaptive_multiline_names =>
      'Noms de fichiers multilignes adaptatifs';

  @override
  String get ui_hide_action_menu_buttons =>
      'Masquer les boutons du menu d\'actions';

  @override
  String get ui_show_action_menu_buttons =>
      'Afficher les boutons du menu d\'actions';

  @override
  String get ui_action_menu_subtitle =>
      'Choisir le mode d\'affichage du bouton de menu trois points. Désactivé, aucun bouton ne s\'affiche à côté des fichiers et dossiers.';

  @override
  String get ui_action_menu_mode_all => 'Afficher dans tous les modes';

  @override
  String get ui_action_menu_mode_single => 'Mode fenêtre unique uniquement';

  @override
  String get ui_action_menu_mode_dual => 'Mode double fenêtre uniquement';

  @override
  String get ui_time_date_format => 'Affichage date & heure';

  @override
  String get ui_select_time_date_format =>
      'Choisir le format de date et d\'heure';

  @override
  String get ui_date_format => 'Format de date';

  @override
  String get ui_time_format => 'Format d\'heure';

  @override
  String get ui_date_fmt_dmy => 'Jour/Mois/Année';

  @override
  String get ui_date_fmt_mdy => 'Mois/Jour/Année';

  @override
  String get ui_date_fmt_ymd => 'Année/Mois/Jour';

  @override
  String get ui_time_fmt_12h => '12 heures (AM/PM)';

  @override
  String get ui_time_fmt_24h => '24 heures';

  @override
  String get ui_select_action_menu_mode => 'Sélectionner le mode d\'affichage';

  @override
  String get ui_enable_drag_drop => 'Activer le glisser-déposer';

  @override
  String get ui_confirm_drag_drop => 'Confirmer le glisser-déposer';

  @override
  String get ui_enable_multi_tabs => 'Activer les onglets multiples';

  @override
  String get ui_multi_tab_scope_title => 'Portée des onglets multiples';

  @override
  String get ui_multi_tab_scope_single_only => 'Fenêtre unique uniquement';

  @override
  String get ui_multi_tab_scope_split_only => 'Écran partagé uniquement';

  @override
  String get ui_multi_tab_scope_all => 'Toutes les fenêtres';

  @override
  String get ui_multi_tab_scope_split_only_desc =>
      'Activer les onglets multiples uniquement en mode double fenêtre';

  @override
  String get ui_multi_tab_scope_all_desc =>
      'Activer les onglets multiples en mode fenêtre unique et double';

  @override
  String get ui_multi_tab_scope_subtitle =>
      'Choisissez la portée des onglets multiples';

  @override
  String get ui_enable_split_screen => 'Activer l\'écran partagé';

  @override
  String get ui_password_auth => 'Authentification par mot de passe';

  @override
  String get ui_ssh_key_auth => 'Authentification par clé SSH';

  @override
  String get ui_private_key_file => 'Fichier de clé privée';

  @override
  String get ui_passphrase => 'Phrase de passe';

  @override
  String get ui_optional => 'Facultatif';

  @override
  String get ui_ssh_key_password_hint =>
      'Requis uniquement si la clé privée est protégée par un mot de passe';

  @override
  String get ui_single_window => 'Fenêtre unique';

  @override
  String get ui_dual_window => 'Fenêtre double';

  @override
  String get ui_swap_panes => 'Inverser les volets';

  @override
  String get ui_filter_by_category => 'Filtrer par catégorie';

  @override
  String get ui_all_files => 'Tous';

  @override
  String get ui_filter_others => 'Autres';

  @override
  String get ui_remember_filter => 'Mémoriser le filtre';

  @override
  String get msg_remember_filter_desc =>
      'Effectif uniquement pour cette session si désactivé';

  @override
  String get ui_app_icon => 'Icône de l\'application';

  @override
  String get ui_emerald_green => 'Cyan néon';

  @override
  String get ui_deep_red => 'Rouge foncé';

  @override
  String get ui_square => 'Carré';

  @override
  String get ui_circle => 'Cercle';

  @override
  String get ui_1_day_after => '1 jour plus tard';

  @override
  String get ui_no_auto_clean => 'Pas de nettoyage automatique';

  @override
  String get ui_daily => 'Quotidien';

  @override
  String get ui_weekly => 'Hebdomadaire';

  @override
  String get ui_monthly => 'Mensuel';

  @override
  String ui_every_n_days(Object days) {
    return 'Tous les $days jours';
  }

  @override
  String ui_clear_cache_failed(Object e) {
    return 'Échec de la suppression du cache : $e';
  }

  @override
  String get ui_clear_remote_cache => 'Effacer le cache distant';

  @override
  String get ui_view_cache_dir => 'Afficher le répertoire de cache';

  @override
  String get ui_remote_media_thumbnail => 'Miniatures média distantes';

  @override
  String ui_auto_clean_remote_cache(Object label) {
    return 'Nettoyer automatiquement le cache du serveur distant périodiquement : $label';
  }

  @override
  String ui_custom_font_with_name(Object name) {
    return 'Police personnalisée ($name)';
  }

  @override
  String get ui_import_custom_font =>
      'Importer un fichier de police personnalisé (.ttf/.otf)';

  @override
  String ui_custom_font_applied(Object name) {
    return 'Police personnalisée \"$name\" appliquée avec succès !';
  }

  @override
  String get ui_invalid_file_type => 'Type de fichier invalide';

  @override
  String get ui_language => 'Langue';

  @override
  String get ui_follow_system => 'Automatique (suivre le système)';

  @override
  String get ui_follow_system_font => 'Suivre la police du système';

  @override
  String get ui_follow_system_font_desc =>
      'Utilise la police actuellement affichée par le système, y compris celle choisie dans les paramètres ou le thème du système.';

  @override
  String get ui_hide_nav_labels => 'Masquer les étiquettes de navigation';

  @override
  String get ui_reset_default_viewers =>
      'Réinitialiser les visionneurs par défaut';

  @override
  String get ui_trailing_info_when_hidden =>
      'Info en fin de ligne quand le menu est masqué';

  @override
  String get ui_go_up => 'Remonter';

  @override
  String ui_cut_copy_items(String prefix, int count) {
    return '$prefix · $count éléments';
  }

  @override
  String get ui_clipboard => 'Presse-papiers';

  @override
  String get ui_clear => 'Effacer';

  @override
  String get ui_paste => 'Coller';

  @override
  String get ui_file_name => 'Nom du fichier';

  @override
  String get ui_create => 'Créer';

  @override
  String get ui_create_new_directory => 'Créer un nouveau répertoire';

  @override
  String get ui_layout_mode => 'Mode de mise en page';

  @override
  String get ui_grid_view => 'Vue en grille';

  @override
  String get ui_name_asc => 'Nom (A-Z)';

  @override
  String get ui_newest => 'Plus récents';

  @override
  String get ui_oldest => 'Plus anciens';

  @override
  String get ui_size_small => 'Taille (Petit)';

  @override
  String get ui_type => 'Type';

  @override
  String get ui_storage_volume => 'Volume de stockage';

  @override
  String get ui_browse => 'Parcourir';

  @override
  String get ui_new => 'Nouveau';

  @override
  String ui_folders_count(int count) {
    return 'Dossiers : $count';
  }

  @override
  String ui_files_count(int count) {
    return 'Fichiers : $count';
  }

  @override
  String get ui_selection_mode => 'Mode sélection';

  @override
  String get ui_storage_and_sd => 'Stockage et carte SD';

  @override
  String get ui_images_only => 'Images uniquement';

  @override
  String get ui_videos_only => 'Vidéos uniquement';

  @override
  String get ui_show_folders => 'Afficher les dossiers';

  @override
  String get ui_files => 'Fichiers';

  @override
  String get ui_delete_file_confirm =>
      'Êtêtes-vous sûr de vouloir supprimer ce fichier ? Cette action est irréversible.';

  @override
  String get ui_done => 'Terminé';

  @override
  String get ui_name => 'Nom';

  @override
  String get ui_path => 'Chemin';

  @override
  String get ui_size => 'Taille';

  @override
  String get ui_permissions => 'Permissions';

  @override
  String get ui_contains => 'Contient';

  @override
  String get ui_extract => 'Extraire';

  @override
  String get ui_pin_to_top => 'Épingler en haut';

  @override
  String get msg_select_all => 'Tout sélectionner';

  @override
  String get ui_pinned_selected => 'Éléments sélectionnés épinglés';

  @override
  String get ui_filter_by_type => 'Filtrer les fichiers par type';

  @override
  String get ui_default_scan_locations =>
      'Emplacements d\'analyse par défaut :';

  @override
  String get ui_exclude_location => 'Exclure l\'emplacement';

  @override
  String get ui_add_custom_path => 'Ajouter un chemin personnalisé';

  @override
  String ui_added_custom_paths(int count) {
    return '$count chemins personnalisés ajoutés';
  }

  @override
  String get ui_close_tab => 'Fermer l\'onglet';

  @override
  String get ui_close_tab_hint => 'Double-tap pour fermer cet onglet';

  @override
  String get ui_close_all_tabs => 'Fermer tous les onglets';

  @override
  String get ui_close_current_tab => 'Fermer l\'onglet actuel';

  @override
  String get ui_close_all_tabs_message =>
      'Fermer tous les onglets ouverts ? Cette action est irréversible.';

  @override
  String ui_not_found_title(String title) {
    return 'Aucun $title trouvé';
  }

  @override
  String get ui_oldest_first => 'Plus anciens d\'abord';

  @override
  String get ui_sort_options => 'Options de tri';

  @override
  String get ui_show_player_controller => 'Afficher le contrôleur de lecture';

  @override
  String get ui_hide_player_controller => 'Masquer le contrôleur de lecture';

  @override
  String get ui_scanning_category =>
      'Analyse des dossiers par défaut… Les éléments chargés restent accessibles';

  @override
  String get ui_refresh => 'Actualiser';

  @override
  String get ui_refresh_done => 'Actualisation terminée';

  @override
  String ui_selected_count(int count) {
    return '$count sélectionné(s)';
  }

  @override
  String ui_permanently_delete_name(String name) {
    return 'Supprimer définitivement \"$name\" ?';
  }

  @override
  String ui_copied_count(int count) {
    return '$count éléments copiés dans le presse-papiers';
  }

  @override
  String ui_cut_count(int count) {
    return '$count éléments coupés dans le presse-papiers';
  }

  @override
  String get ui_read => 'Lire';

  @override
  String get ui_write => 'Écrire';

  @override
  String get ui_file => 'Fichier';

  @override
  String get ui_backup_settings => 'Démarrer la sauvegarde';

  @override
  String get ui_restore_settings => 'Démarrer la restauration';

  @override
  String get ui_backup_info => 'Informations de sauvegarde';

  @override
  String get ui_backup_file => 'Fichier de sauvegarde';

  @override
  String get ui_no_backup_file => 'Aucun fichier de sauvegarde';

  @override
  String get ui_remote_connection => 'Connexion distante';

  @override
  String ui_step_n_of_3(Object step) {
    return 'Étape $step / 3';
  }

  @override
  String get ui_choose_network_service => 'Choisir le service réseau';

  @override
  String get ui_connection_name => 'Nom de la connexion';

  @override
  String get ui_protocol => 'Protocole';

  @override
  String get ui_port => 'Port';

  @override
  String get ui_path_label => 'Chemin';

  @override
  String get ui_username_optional => 'Nom d\'utilisateur (facultatif)';

  @override
  String get ui_share_name_optional => 'Nom de partage (facultatif)';

  @override
  String get ui_share_name_hint =>
      'ex. /Public ou laisser vide pour la détection auto';

  @override
  String get ui_smb_desc => 'Réseau local & partage NAS SMB';

  @override
  String get ui_connection_suffix => 'Connexion';

  @override
  String get ui_back => 'Retour';

  @override
  String get ui_connect => 'Connecter';

  @override
  String get ui_web_share => 'Partage Web';

  @override
  String get ui_network => 'Distant';

  @override
  String get log_i18n_full =>
      'Internationalisation complète pour l\'interface chinoise/anglaise';

  @override
  String get log_fix_selection_count =>
      'Corrigé : le nombre de sélection de fichiers ne s\'affiche pas';

  @override
  String get log_fix_remote_title =>
      'Corrigé : problème d\'affichage du titre de la page de connexion distante';

  @override
  String get log_svg_thumbnail_category =>
      'Les miniatures SVG s\'affichent désormais dans les pages de catégorie';

  @override
  String get log_language_btn_top =>
      'Bouton de changement de langue déplacé en haut des paramètres';

  @override
  String get log_fix_category_missing =>
      'Corrigé : certaines catégories ne s\'affichent pas en mode anglais';

  @override
  String get log_text_editor =>
      'Nouvelles fonctionnalités de l\'éditeur de texte : nouveau fichier, enregistrer sous, annuler/rétablir';

  @override
  String get log_text_editor_settings =>
      'Persistance des paramètres de l\'éditeur de texte (retour à la ligne, numéros de ligne, mode lecture)';

  @override
  String get log_10_languages =>
      'Support de 10 langues (chinois, anglais, japonais, coréen, allemand, français, espagnol, russe, arabe)';

  @override
  String get log_fix_l10n_hardcode =>
      'Correction de plusieurs problèmes de texte codé en dur l10n';

  @override
  String get log_language_scroll =>
      'Optimisation du dialogue de sélection de langue avec support du défilement';

  @override
  String get log_remote_media_cache =>
      'Les médias distants s\'ouvrent immédiatement dans le lecteur avec mise en cache en arrière-plan';

  @override
  String get log_remote_to_remote =>
      'Ajout de la copie/coupe entre serveurs distants';

  @override
  String get log_remote_cut_progress =>
      'Correction de la barre de progression pour les opérations de coupe distante';

  @override
  String get log_audio_scan_stable =>
      'Amélioration de la stabilité du scan de la catégorie audio';

  @override
  String get log_extract_dialog_redesign =>
      'Dialogue d\'extraction redessiné avec sélection du répertoire actuel/personnalisé';

  @override
  String get log_vault_quick_category =>
      'Raccourci coffre-fort ajouté aux catégories rapides (désactivé par défaut)';

  @override
  String get log_vault_l10n_fix =>
      'Correction du texte anglais codé en dur et du gel lors de l\'ajout de plusieurs fichiers dans le coffre-fort';

  @override
  String get log_compression_path_fix =>
      'Unification des chemins de compression pour le bouton 3 points et le menu appui long';

  @override
  String get log_compression_progress =>
      'Amélioration du dialogue de progression avec affichage multi-étapes et fermeture automatique fiable';

  @override
  String get log_web_share_category =>
      'Le portail de partage Web affiche les fichiers par catégories (dossiers, vidéos, audio, images, documents, autres)';

  @override
  String get log_web_share_l10n =>
      'Le portail de partage Web prend en charge l\'affichage multilingue selon la langue de l\'application';

  @override
  String get log_music_lyrics_fullscreen_removed =>
      'Panneau plein écran des paroles supprimé du menu du lecteur musical';

  @override
  String get log_music_lyrics_centered =>
      'Affichage des paroles actuelles centré dans le lecteur musical';

  @override
  String get log_music_player_button =>
      'Bouton du lecteur musical ajouté en haut de la catégorie Musique';

  @override
  String get log_music_remember_progress =>
      'Le lecteur musical mémorise la position de lecture et reprend automatiquement';

  @override
  String get log_image_icon_redesign =>
      'Icônes de fichiers image redesignées avec étiquette de format (jpg, png, etc.)';

  @override
  String get log_doc_icon_redesign =>
      'Icônes de fichiers document redesignées avec étiquette de format';

  @override
  String get log_archive_icon_redesign =>
      'Icônes d\'archives redesignées avec étiquette de format (zip, 7z, rar, etc.)';

  @override
  String get log_music_lrc_lyrics =>
      'Chargement automatique des paroles LRC et sélection manuelle de fichiers de paroles';

  @override
  String get log_remote_copy_paste_fix =>
      'Correction de la copie depuis le serveur distant: progression à 0% et fichiers absents';

  @override
  String get log_navbar_position_setting =>
      'Added navigation bar position setting, support top or bottom display';

  @override
  String get log_browse_top_area_optimize =>
      'Optimized browse page top area layout when bottom navigation bar is enabled, increasing file list display space';

  @override
  String get log_thanks_feedback =>
      'Merci aux utilisateurs suivants pour leurs commentaires et suggestions : 越界, 猕猴桃, Sir Jagadeesh Chandra Bose, Silence';

  @override
  String get log_smb_native_rewrite =>
      'Client SMB entièrement réécrit utilisant la bibliothèque native smbj d\'Android pour un véritable protocole SMB, avec détection automatique des noms de partage';

  @override
  String get log_ftp_sftp_streaming =>
      'Correction de la lecture en streaming FTP/SFTP utilisant Socket brut avec connexion de données indépendante, prenant en charge la mise en cache progressive';

  @override
  String get log_remote_l10n_fix =>
      'Corrigé les chaînes codées en dur dans la page de connexion distante, ajouté des clés l10n pour la description du protocole SMB et le suffixe du nom de connexion';

  @override
  String get log_image_viewer_menu =>
      'Menu en haut à droite de la visionneuse d\'images modifié en feuille inférieure, 9 éléments d\'action, fond semi-transparent noir pour la visibilité';

  @override
  String get log_breadcrumb_border =>
      'Ajout d\'une bordure complète en forme de V aux boutons de fil d\'Ariane utilisant CustomPaint, garantissant une connexion transparente et des limites claires';

  @override
  String get log_three_dot_button_position =>
      'Boutons d\'action à trois points des fichiers/dossiers déplacés vers le coin supérieur droit des cartes pour éviter les touchers accidentels pendant le glissement';

  @override
  String get log_three_dot_button_setting =>
      'Paramètre de bouton à trois points renommé en \'Afficher les boutons à trois points\' avec trois modes : tous/fenêtre unique uniquement/fenêtre double uniquement';

  @override
  String get log_category_back_select =>
      'En mode de sélection multiple de catégorie, le bouton retour annule désormais la sélection au lieu de quitter la catégorie';

  @override
  String get log_desktop_lyric =>
      'Ajout d\'une fenêtre flottante de paroles de bureau avec vérification des permissions, position glissable et appui pour basculer lecture/pause';

  @override
  String get log_notification_panel =>
      'Correction du panneau de notification n\'affichant pas les contrôles de lecture, notification conservée en pause, avec invites de refus de permission';

  @override
  String get log_lyric_word_highlight =>
      'Les paroles flottantes prennent en charge le surlignage mot par mot utilisant SpannableStringBuilder pour un effet karaoké';

  @override
  String get log_floating_window_resize =>
      'La fenêtre flottante de paroles prend en charge l\'appui long pour afficher la poignée de redimensionnement, glisser pour ajuster la fenêtre et la taille du texte';

  @override
  String get log_background_play_fix =>
      'Correction de la musique qui se met en pause lors de l\'activation de la lecture en arrière-plan, attach réutilise l\'instance du lecteur sans interruption';

  @override
  String get log_category_button_sync =>
      'Correction du bouton de lecture de la page de catégorie affichant des informations audio obsolètes lorsque la lecture en arrière-plan est désactivée, se rafraîchit au retour';

  @override
  String get log_build_stability =>
      'Correction du OOM de compilation R8, écran blanc de démarrage x86_64/armv7, ajustement de la mémoire JVM Gradle et des téléchargements ABI';

  @override
  String get log_lyric_scale_animation =>
      'Ajout d\'un effet de mise à l\'échelle à l\'animation de transition de paroles mot par mot, correction des problèmes de synchronisation, durée de transition fixée à 300ms';

  @override
  String get log_quick_action_panel => '重新调整了顶部导航栏按钮，新增快捷操作页面，在浏览页可左滑弹出快捷操作面板';

  @override
  String get log_favorites => '新增了收藏夹，用户可以收藏本地或远程文件/文件夹收藏到快捷操作面板的收藏夹中';

  @override
  String get log_drawer_redesign => '重构了抽屉页，抽屉页更加简洁美观，持久化记住抽屉页所有展开/折叠状态，操作更加便捷';

  @override
  String get log_video_player_rotation => '视频播放器新增了顺时针旋转画面，新增缩放比例';

  @override
  String get log_category_reorder =>
      '优化了分类页可长按类别图标拖动调整位置顺序，新增每行 3 列/4 列可选，现在支持重命名类别名称';

  @override
  String get log_compression_fix => '修复了压缩一些问题';

  @override
  String get log_progress_bar_redesign => '重新设计了进度条窗口样式';

  @override
  String get log_dual_pane_status_bar => '双窗口模式顶部新增状态栏，显示激活窗口指示器和剪贴板内容摘要';

  @override
  String get log_transfer_fixes => '修复传输进度条不更新、无法取消、远程列表空白、传输速度不显示等问题';

  @override
  String get log_drawer_font_consistency => '修复了抽屉页「设置」按钮字体与其他栏目不一致的问题';

  @override
  String get log_landscape_layout => '优化平板/车机横屏模式下的文件网格布局';

  @override
  String get log_progress_i18n => '进度条窗口新增完整的多语言翻译支持';

  @override
  String get msg_remember_choice =>
      'Se souvenir de ce choix pour les opérations futures';

  @override
  String get ui_caching => 'Mise en cache, veuillez patienter...';

  @override
  String get ui_username => 'Nom d\'utilisateur';

  @override
  String get ui_anonymous => 'Anonyme';

  @override
  String get ui_start => 'Démarrer';

  @override
  String get ui_stop => 'Arrêter';

  @override
  String get ui_connected => 'Connecté';

  @override
  String get ui_activated => 'Activé';

  @override
  String get ui_web_sharing_center => 'Centre de partage Web';

  @override
  String get ui_local_web_share => 'Partage Web local';

  @override
  String get ui_http_local_share_server => 'Serveur de partage HTTP local';

  @override
  String get ui_server_idle => 'Serveur en veille';

  @override
  String get ui_pick_files_folders => 'Sélectionner des fichiers et dossiers';

  @override
  String get ui_secure_storage => 'Stockage sécurisé';

  @override
  String get ui_protected_total_space => 'Espace total protégé';

  @override
  String get ui_hidden_files_count => 'Fichiers cachés';

  @override
  String get ui_search_obfuscated => 'Rechercher les fichiers masqués...';

  @override
  String get ui_vault_empty => 'Votre coffre-fort sécurisé est vide';

  @override
  String get ui_hide_files => 'Masquer les fichiers';

  @override
  String get ui_global_search => 'Recherche globale';

  @override
  String get ui_all => 'Tous';

  @override
  String get ui_folders => 'Dossiers';

  @override
  String get ui_images => 'Images';

  @override
  String get ui_videos => 'Vidéos';

  @override
  String get ui_audio => 'Audio';

  @override
  String get ui_documents => 'Documents';

  @override
  String get ui_no_matching_files => 'Aucun fichier correspondant trouvé';

  @override
  String get ui_try_modify_search =>
      'Essayez de modifier votre texte de recherche pour trouver les éléments masqués.';

  @override
  String get ui_vault_empty_desc =>
      'Le chiffrement AES-256-GCM rend les fichiers totalement inouvrables par le système ou d\'autres applications, et les cache du scanner multimédia. Appuie sur le bouton ci-dessous pour les protéger.';

  @override
  String ui_copied_n_items(Object count) {
    return '$count élément(s) copié(s) dans le presse-papiers';
  }

  @override
  String ui_cut_n_items(Object count) {
    return '$count élément(s) coupé(s) dans le presse-papiers';
  }

  @override
  String get ui_copy_tooltip => 'Copier';

  @override
  String get ui_cut_tooltip => 'Couper';

  @override
  String get ui_delete_tooltip => 'Supprimer';

  @override
  String get ui_search_this_folder => 'Rechercher dans ce dossier';

  @override
  String ui_search_files_subfolders_in(Object path) {
    return 'Rechercher des fichiers et sous-dossiers dans : $path';
  }

  @override
  String get ui_no_results => 'Aucun résultat trouvé';

  @override
  String ui_no_match_for(Object query) {
    return 'Aucun résultat pour \"$query\"';
  }

  @override
  String ui_n_selected(Object count, Object size) {
    return '$count sélectionné(s) ($size)';
  }

  @override
  String get ui_select_language_title => 'Sélectionner la langue';

  @override
  String get ui_select_language_desc =>
      'Veuillez sélectionner votre langue préférée';

  @override
  String get ui_language_chinese => '中文';

  @override
  String get ui_language_english => 'English';

  @override
  String msgDefaultZoom(Object fontSize) {
    return 'Zoom par défaut (${fontSize}pt)';
  }

  @override
  String get msgLockZoom => 'Verrouiller le zoom';

  @override
  String get ui_background => 'Arrière-plan';

  @override
  String get ui_overall_progress => 'Progression globale';

  @override
  String get ui_archive_name => 'Nom de l\'archive';

  @override
  String get ui_compression_level => 'Niveau de compression';

  @override
  String get ui_delete_source_after =>
      'Supprimer les fichiers source après la fin';

  @override
  String get ui_no_compression => 'Aucune (Stockage uniquement)';

  @override
  String get ui_fast => 'Rapide';

  @override
  String get ui_standard => 'Standard';

  @override
  String get ui_maximum => 'Maximum';

  @override
  String get ui_new_txt => 'Nouveau fichier texte';

  @override
  String get ui_save_as => 'Enregistrer sous';

  @override
  String get ui_undo => 'Annuler';

  @override
  String get ui_redo => 'Rétablir';

  @override
  String ui_add_selected(Object count) {
    return 'Ajouter la sélection ($count)';
  }

  @override
  String ui_pin_selected(Object count) {
    return 'Utiliser la sélection ($count)';
  }

  @override
  String get msg_file_exists => 'Le fichier existe déjà';

  @override
  String msg_file_exists_desc(String fileName) {
    return 'Un fichier du même nom \"$fileName\" existe déjà dans le dossier de destination. Comment souhaitez-vous procéder ?';
  }

  @override
  String get msg_existing_file => 'Fichier existant';

  @override
  String get msg_cancel_paste => 'Annuler le collage';

  @override
  String get msg_skip_file => 'Ignorer';

  @override
  String get msg_overwrite_file => 'Remplacer';

  @override
  String get msg_newer => 'Plus récent';

  @override
  String get msg_new_file_name => 'Nouveau nom de fichier';

  @override
  String get msg_vault_choose_mode => 'Choisir le mode de protection';

  @override
  String get msg_vault_mode_desc =>
      'Choisis comment protéger les fichiers sélectionnés. Les fichiers sécurisés sont chiffrés avec AES-256-GCM.';

  @override
  String get ui_secure_import => 'Importation sécurisée (Sandbox)';

  @override
  String get ui_in_place_scramble => 'Brouillage sur place (Rapide)';

  @override
  String get msg_scrambling => 'Brouillage et protection...';

  @override
  String msg_protected_count(Object successCount) {
    return '$successCount éléments protégés avec succès.';
  }

  @override
  String msg_protect_failed_count(Object failCount) {
    return 'Échec du verrouillage de $failCount éléments.';
  }

  @override
  String msg_restored(Object name) {
    return '「$name」a été restauré à son emplacement d\'origine.';
  }

  @override
  String msg_restore_failed(Object error) {
    return 'Échec de la restauration du fichier : $error';
  }

  @override
  String get msg_decrypting => 'Déchiffrement sécurisé...';

  @override
  String get msg_security_details => 'Détails de sécurité';

  @override
  String get ui_restore_unhide => 'Restaurer (Afficher)';

  @override
  String get msg_permanent_delete => 'Supprimer définitivement ?';

  @override
  String msg_permanent_delete_content(Object name) {
    return 'Êtes-vous sûr de vouloir supprimer définitivement 「$name」? Cette action est irréversible.';
  }

  @override
  String get msg_file_deleted => 'Le fichier a été supprimé définitivement.';

  @override
  String msg_delete_failed(Object error) {
    return 'Échec de la suppression du fichier : $error';
  }

  @override
  String get msg_original_name => 'Nom d\'origine';

  @override
  String get msg_original_path => 'Chemin d\'origine';

  @override
  String get msg_scrambled_path => 'Chemin brouillé';

  @override
  String get msg_size_label => 'Taille';

  @override
  String get msg_locked_at => 'Verrouillé le';

  @override
  String get msg_protection_mode => 'Mode de protection';

  @override
  String get msg_in_place_scrambling => 'Brouillage sur place';

  @override
  String get msg_isolated_move => 'Déplacement isolé (Sandbox)';

  @override
  String get web_share_search => 'Rechercher des fichiers et dossiers...';

  @override
  String get web_share_upload => 'Télécharger';

  @override
  String get web_share_drop_title =>
      'Déposez les fichiers ici pour les télécharger';

  @override
  String get web_share_drop_desc =>
      'Vos fichiers seront instantanément téléchargés dans ce dossier partagé';

  @override
  String get web_share_empty_search =>
      'Aucun élément ne correspond à votre recherche';

  @override
  String get web_share_empty_desc =>
      'Vérifiez l\'orthographe ou essayez un terme de recherche différent';

  @override
  String get web_share_copy_link => 'Copier le lien';

  @override
  String get web_share_download => 'Télécharger';

  @override
  String web_share_uploading(String name) {
    return 'Téléchargement de $name...';
  }

  @override
  String get web_share_upload_success => 'Téléchargement terminé avec succès';

  @override
  String web_share_upload_failed(String name) {
    return 'Échec du téléchargement de $name';
  }

  @override
  String get web_share_preview_unsupported =>
      'L\'aperçu n\'est pas pris en charge pour ce type de fichier';

  @override
  String get web_share_preview_download =>
      'Cliquez sur Télécharger ci-dessous pour l\'enregistrer sur votre appareil';

  @override
  String get web_share_footer =>
      'Partage et diffusion sécurisés de fichiers via ZenFile';

  @override
  String get web_share_parent_dir => 'Répertoire parent';

  @override
  String get web_share_go_up => 'Remonter d\'un niveau';

  @override
  String web_share_items_count(int count) {
    return '$count éléments';
  }

  @override
  String get web_share_link_copied => 'Lien copié dans le presse-papiers';

  @override
  String get web_share_copy_failed => 'Échec de la copie du lien';

  @override
  String get web_share_local => 'Partage Wi-Fi local';

  @override
  String get web_share_internet => 'Partage Internet';

  @override
  String get web_share_category_folders => 'Dossiers';

  @override
  String get web_share_category_videos => 'Vidéos';

  @override
  String get web_share_category_audio => 'Audio';

  @override
  String get web_share_category_images => 'Images';

  @override
  String get web_share_category_documents => 'Documents';

  @override
  String get web_share_category_others => 'Autres';

  @override
  String get web_share_loading_preview => 'Chargement de l\'aperçu...';

  @override
  String get web_share_preview_error =>
      'Impossible de diffuser le document. Vous pouvez toujours le télécharger directement.';

  @override
  String get msg_custom_shortcut => 'Icône personnalisée';

  @override
  String get msg_add_custom_shortcut => 'Ajouter à l\'écran d\'accueil';

  @override
  String get msg_shortcut_added => 'Ajouté à l\'écran d\'accueil';

  @override
  String get msg_shortcut_failed => 'Échec de l\'ajout';

  @override
  String get ui_lyrics_loaded => 'Paroles chargées';

  @override
  String get ui_lyrics_load_failed =>
      'Impossible d\'analyser ce fichier de paroles';

  @override
  String get ui_select_lyrics_file => 'Importer des paroles locales';

  @override
  String get ui_lyrics_menu => 'Menu des paroles';

  @override
  String get lyric_animation_style => 'Style d\'animation des paroles';

  @override
  String get lyric_style_classic => 'Balayage classique';

  @override
  String get lyric_style_classic_desc =>
      'Balayage mot à mot, les lignes voisines s\'estompent avec la distance';

  @override
  String get lyric_style_typewriter => 'Machine à écrire';

  @override
  String get lyric_style_typewriter_desc =>
      'Les caractères apparaissent un à un avec curseur clignotant, sans lueur ni zoom';

  @override
  String get lyric_style_meteor => 'Chute de météores';

  @override
  String get lyric_style_meteor_desc =>
      'Toute la ligne s\'allume d\'abord, puis chaque mot chanté descend en tournant lentement et s\'empile en bas';

  @override
  String get ui_no_lyrics_found => 'Aucune parole trouvée';

  @override
  String get ui_lyrics_auto_load_hint =>
      'Placez le fichier .lrc dans le même dossier que l\'audio\n(avec le même nom de fichier) pour le charger automatiquement';

  @override
  String get ui_lyrics_panel => 'Panneau des paroles';

  @override
  String get ui_show_lyrics => 'Afficher les paroles';

  @override
  String get ui_hide_lyrics => 'Masquer les paroles';

  @override
  String get ui_sound_effects_speed => 'Effets sonores et vitesse';

  @override
  String get ui_pitch_adjustment => 'Réglage de la tonalité';

  @override
  String get ui_restore_default => 'Restaurer par défaut';

  @override
  String get ui_sound_effects => 'Effets sonores';

  @override
  String get eq_presets => 'Préréglages de l\'égaliseur';

  @override
  String get eq_custom => 'Personnalisé';

  @override
  String get eq_system => 'Égaliseur système';

  @override
  String get eq_unavailable => 'Égaliseur non disponible sur cet appareil';

  @override
  String get eq_open_system => 'Ouvrir l\'EQ système';

  @override
  String get eq_system_hint =>
      'Le lecteur intégré utilise libmpv pour la sortie audio. Pour appliquer les effets EQ, veuillez utiliser l\'égaliseur système.';

  @override
  String get eq_apply_hint =>
      'Sélectionnez un preset ci-dessous, puis appuyez sur \"Ouvrir l\'EQ système\" pour l\'appliquer.';

  @override
  String get eq_preset_flat => 'Plat';

  @override
  String get eq_preset_vocal => 'Voix HD';

  @override
  String get eq_preset_bass => 'Basse';

  @override
  String get eq_preset_live => 'En direct';

  @override
  String get eq_preset_jazz => 'Jazz';

  @override
  String get ui_playback_queue => 'File de lecture';

  @override
  String get ui_repeat_off => 'Répéter : Désactivé';

  @override
  String get ui_repeat_one => 'Répéter : Un titre';

  @override
  String get ui_repeat_all => 'Répéter : Tous';

  @override
  String get ui_shuffle_on => 'Lecture aléatoire : Activée';

  @override
  String get ui_play_mode_sequential => 'Séquentiel';

  @override
  String get ui_play_mode_list_loop => 'Répéter la liste';

  @override
  String get ui_play_mode_single_loop => 'Répéter le titre';

  @override
  String get ui_play_mode_shuffle => 'Lecture aléatoire';

  @override
  String get ui_lyrics_mode_off => 'Paroles désactivées';

  @override
  String get ui_lyrics_mode_single_line => 'Paroles sur une ligne';

  @override
  String get ui_lyrics_mode_multi_line => 'Paroles sur plusieurs lignes';

  @override
  String get ui_lyrics_mode_full_panel => 'Panneau complet des paroles';

  @override
  String ui_minutes_format(int minutes) {
    return '$minutes minutes';
  }

  @override
  String ui_sleep_timer_set(int minutes) {
    return 'Minuterie de sommeil réglée sur $minutes minutes.';
  }

  @override
  String get ui_enter_minutes => 'Entrer les minutes';

  @override
  String get ui_sleep_timer_end => 'Minuterie terminée, lecture en pause';

  @override
  String get ui_close_player => 'Fermer le lecteur';

  @override
  String get ui_open_player => 'Ouvrir le lecteur';

  @override
  String get ui_now_playing => 'Lecture en cours';

  @override
  String get ui_resume_playback => 'Reprendre la lecture';

  @override
  String get ui_single => 'Single';

  @override
  String get ui_add_remote_path => 'Ajouter un chemin distant';

  @override
  String get ui_select_remote_server => 'Sélectionner un serveur distant';

  @override
  String get ui_no_remote_connections =>
      'Aucune connexion distante enregistrée';

  @override
  String get ui_retry => 'Réessayer';

  @override
  String get ui_media_load_failed =>
      'Échec du chargement des médias. Vérifiez l\'autorisation de stockage et réessayez';

  @override
  String get ui_no_subfolders => 'Aucun sous-dossier';

  @override
  String get ui_select_this_folder => 'Sélectionner ce dossier';

  @override
  String ui_downloading_file(String file) {
    return 'Téléchargement: $file';
  }

  @override
  String ui_sent(String amount) {
    return 'Envoyé: $amount';
  }

  @override
  String ui_recycle_restore_success(int count) {
    return '$count élément(s) restauré(s) avec succès';
  }

  @override
  String ui_recycle_restore_failed(String error) {
    return 'Erreur lors de la restauration : $error';
  }

  @override
  String get ui_recycle_perm_delete_title => 'Supprimer définitivement ?';

  @override
  String ui_recycle_perm_delete_message(int count) {
    return 'Êtes-vous sûr de vouloir supprimer définitivement ces $count élément(s) ? Cette action est irréversible.';
  }

  @override
  String ui_recycle_perm_delete_success(int count) {
    return '$count élément(s) supprimé(s) définitivement';
  }

  @override
  String ui_recycle_perm_delete_failed(String error) {
    return 'Erreur lors de la suppression : $error';
  }

  @override
  String get ui_recycle_empty_title => 'Vider la corbeille ?';

  @override
  String ui_recycle_empty_failed(String error) {
    return 'Erreur lors de la vidange de la corbeille : $error';
  }

  @override
  String ui_recycle_selected_count(int count) {
    return '$count sélectionné(s)';
  }

  @override
  String ui_recycle_deleted_at(String date, String size) {
    return 'Supprimé le : $date • $size';
  }

  @override
  String get ui_recycle_restore => 'Restaurer';

  @override
  String get ui_recycle_empty_hint =>
      'Les éléments que vous supprimez lorsque la corbeille est activée apparaîtront ici. Vous pouvez les restaurer ou les supprimer définitivement.';

  @override
  String get ui_recycle_disabled_hint =>
      '回收站已关闭。开启后，删除的文件和文件夹将暂存到这里，可随时恢复或永久删除。';

  @override
  String get ui_recycle_deleted_date => 'Date de suppression';

  @override
  String get ui_recycle_type => 'Type';

  @override
  String get ui_recycle_file => 'Fichier';

  @override
  String get ui_db_browse_data => 'Parcourir les données';

  @override
  String get ui_db_table_schema => 'Structure de la table';

  @override
  String get ui_db_sql_console => 'Console SQL';

  @override
  String ui_db_export_success(String fileName) {
    return 'Exporté avec succès vers $fileName';
  }

  @override
  String ui_db_export_failed(String error) {
    return 'Échec de l\'export : $error';
  }

  @override
  String get ui_db_export_csv => 'Exporter la table en CSV';

  @override
  String get ui_db_primary_key => 'PK';

  @override
  String get ui_db_not_null => 'NOT NULL';

  @override
  String ui_db_type(String type) {
    return 'Type : $type';
  }

  @override
  String ui_db_default(String value) {
    return 'Défaut : $value';
  }

  @override
  String get ui_db_execute_query => 'Exécuter la requête';

  @override
  String get ui_db_enter_query => 'Entrez la requête SELECT ici...';

  @override
  String ui_db_showing_range(int start, int end) {
    return 'Affichage de $start - $end';
  }

  @override
  String ui_db_query_returned(int count) {
    return 'La requête a retourné $count lignes';
  }

  @override
  String get ui_app_installed_user_apps =>
      'Applications utilisateur installées';

  @override
  String get ui_app_system_packages => 'Paquets système';

  @override
  String get ui_app_backup_apk => 'APK sauvegardés';

  @override
  String get ui_app_precise_storage => 'Calcul de stockage précis';

  @override
  String get ui_app_grant_usage_access =>
      'Accorder l\'accès aux données d\'utilisation';

  @override
  String get ui_app_usage_access_description =>
      'Pour voir la taille exacte du stockage des applications (APK + données + cache) au lieu de la simple taille d\'installation, veuillez activer l\'autorisation d\'accès aux données d\'utilisation pour ZenFile dans les paramètres système.';

  @override
  String get ui_backup_apk_open_folder => 'Ouvrir le dossier de sauvegarde';

  @override
  String ui_backup_apk_success_with_path(String path) {
    return 'Sauvegarde réussie vers $path. Ouvrir le dossier ?';
  }

  @override
  String get ui_backup_apk_open => 'Ouvrir';

  @override
  String get ui_clear_remote_cache_success => 'Cache distant effacé.';

  @override
  String get ui_clear_remote_cache_failed =>
      'Échec de l\'effacement du cache distant.';

  @override
  String get ui_app_system_settings => 'Paramètres système / Détails';

  @override
  String get ui_app_restore_install => 'Restaurer / Installer l\'application';

  @override
  String get ui_app_size_label => 'Taille :';

  @override
  String get ui_app_installed_label => 'Installée le :';

  @override
  String get ui_app_backup_date_label => 'Sauvegardée le :';

  @override
  String get ui_batch_backup_progress =>
      'Sauvegarde des applications sélectionnées...';

  @override
  String ui_batch_backup_success(int count) {
    return '$count application(s) sauvegardée(s) dans ZenFile/Backups/Apps/';
  }

  @override
  String ui_batch_backup_failed(String error) {
    return 'Échec de la sauvegarde de certaines applications : $error';
  }

  @override
  String get ui_app_search_backup => 'Rechercher des sauvegardes...';

  @override
  String get ui_app_sort_by_install_date => 'Trier par date d\'installation';

  @override
  String get ui_app_no_backup_found => 'Aucune sauvegarde trouvée';

  @override
  String get ui_app_backup_empty_subtitle =>
      'Une liste de vos fichiers APK et APKS sauvegardés s\'affichera ici.';

  @override
  String ui_app_backup_search_not_found(String query) {
    return 'Nous n\'avons trouvé aucune sauvegarde correspondant à « $query »';
  }

  @override
  String ui_app_backup_size_date(String size, String date) {
    return 'Taille : $size • Date de sauvegarde : $date';
  }

  @override
  String get ui_app_split_apk => 'APK fractionné (APKS)';

  @override
  String get ui_app_single_apk => 'APK unique';

  @override
  String get ui_desktop_lyric => 'Paroles de bureau';

  @override
  String get ui_auto_download_lyrics =>
      'Téléchargement automatique des paroles';

  @override
  String get ui_auto_download_lyrics_desc =>
      'Recherche automatique en ligne si aucune parole locale n’est trouvée, en privilégiant l’affichage mot à mot';

  @override
  String get ui_lyric_priority => 'Priorité d\'affichage des paroles';

  @override
  String get ui_lyric_priority_desc =>
      'Ordre de lecture lorsque des paroles intégrées et un fichier .lrc local existent';

  @override
  String get ui_lyric_priority_embedded => 'Paroles intégrées en priorité';

  @override
  String get ui_lyric_priority_local => 'Fichier .lrc local en priorité';

  @override
  String get ui_search_history => 'Historique de recherche';

  @override
  String get ui_clear_search_history => 'Effacer';

  @override
  String get ui_lyrics_auto_downloaded =>
      'Paroles téléchargées automatiquement';

  @override
  String get msg_overlay_permission_required =>
      'L\'autorisation de fenêtre flottante est requise pour afficher les paroles de bureau. Veuillez l\'accorder dans les Paramètres et réessayer.';

  @override
  String get msg_notification_permission_denied =>
      'L\'autorisation de notifications est requise pour afficher le panneau de contrôle de lecture. Ouvrir les Paramètres pour l\'accorder ?';

  @override
  String get msg_open_settings => 'Aller aux paramètres';

  @override
  String get msg_notification_not_granted =>
      'L\'autorisation de notification n\'est pas accordée, la notification de contrôle de lecture ne peut donc pas être affichée. Veuillez activer l\'autorisation de notification dans les paramètres.';

  @override
  String get msg_notification_blocked_hint =>
      'La notification ne s\'affiche pas. Le canal de notification est peut-être désactivé ou l\'optimisation de la batterie limite l\'exécution en arrière-plan. Veuillez vérifier l\'autorisation de notification et les paramètres d\'optimisation de la batterie.';

  @override
  String get msg_audio_service_init_failed =>
      'Le service de lecture en arrière-plan n\'a pas pu être initialisé, les boutons de contrôle de notification ne peuvent donc pas être affichés. Veuillez redémarrer l\'application ; si le problème persiste, effacez les données de l\'application dans les paramètres système et rouvrez-la.';

  @override
  String get msg_notification_channel_disabled =>
      'Le canal de notification est désactivé. Allez dans Paramètres → Gestion des applications → ZenFile → Notifications, recherchez le canal « ZenFile Audio Player » et activez-le.';

  @override
  String get ui_search_lyrics_online => 'Rechercher des paroles en ligne';

  @override
  String get ui_lyrics_searching => '正在搜索歌词...';

  @override
  String get ui_lyrics_download_success_enhanced => '增强歌词下载成功！逐字显示已就绪';

  @override
  String get ui_lyrics_download_success => '歌词下载成功';

  @override
  String get ui_lyrics_not_found_online => '未找到匹配的歌词，试试调整歌曲信息后重试';

  @override
  String get ui_lyric_search_source => 'Source des paroles';

  @override
  String get ui_lyric_source_auto => 'Auto';

  @override
  String get ui_lyric_source_qq => 'QQ Music';

  @override
  String get ui_lyric_source_kugou => 'Kugou';

  @override
  String get ui_lyric_source_lrclib => 'LRCLIB';

  @override
  String get ui_lyric_enhanced_tag => 'Mot';

  @override
  String get ui_lyric_plain_tag => 'Ligne';

  @override
  String get ui_lyric_no_result_all_sources =>
      'Aucune source n\'a trouvé de paroles';

  @override
  String get ui_lyric_search_song_title => 'Titre';

  @override
  String get ui_lyric_search_artist => 'Artiste';

  @override
  String get msg_rotate_video => 'Faire pivoter la vidéo';

  @override
  String get msg_aspect_fit => 'Format d\'origine';

  @override
  String get msg_aspect_fill => 'Étirer pour remplir';

  @override
  String get msg_aspect_center => 'Centré';

  @override
  String get msg_aspect_16_9 => '16:9';

  @override
  String get msg_aspect_4_3 => '4:3';

  @override
  String get msg_aspect_custom => 'Personnalisé';

  @override
  String get msg_aspect_fill_screen => 'Remplir l\'écran';

  @override
  String get msg_custom_aspect_ratio => 'Rapport d\'aspect personnalisé';

  @override
  String get drawer_tools => 'Outils';

  @override
  String get open_with_native => 'Ouvrir avec cette application';

  @override
  String get open_with_external => 'Ouvrir avec une application externe';

  @override
  String get open_once => 'Une seule fois';

  @override
  String get open_always => 'Toujours';

  @override
  String get video_reset_zoom => 'Réinitialiser le zoom';

  @override
  String get gesture_settings => 'Paramètres des gestes';

  @override
  String get long_press_speed => 'Vitesse d\'appui long';

  @override
  String get vertical_sides => 'Balayage vertical';

  @override
  String get brightness_on_left => 'Gauche : luminosité, droite : volume';

  @override
  String get volume_on_left => 'Gauche : volume, droite : luminosité';

  @override
  String get pick_file_type => 'Sélectionner le type de fichier';

  @override
  String get file_type_text => 'Texte';

  @override
  String get file_type_audio => 'Audio';

  @override
  String get file_type_video => 'Vidéo';

  @override
  String get file_type_image => 'Image';

  @override
  String get file_type_text_desc => 'Ouvrir comme texte';

  @override
  String get file_type_audio_desc => 'Lire comme audio';

  @override
  String get file_type_video_desc => 'Lire comme vidéo';

  @override
  String get file_type_image_desc => 'Afficher comme image';

  @override
  String get drawer_edit_connection => 'Modifier';

  @override
  String get cat_system => 'Système';

  @override
  String get cat_backup_restore => 'Sauvegarde / Restauration';

  @override
  String get cat_backup_restore_desc => 'Sauvegarder';

  @override
  String get cat_storage_volume => 'Stockage';

  @override
  String get ui_columns_per_row => 'Colonnes par ligne';

  @override
  String get ui_category_card_style => 'Style des cartes';

  @override
  String get ui_category_card_style_filled => 'Bordure';

  @override
  String get ui_category_card_style_minimal => 'Minimal';

  @override
  String get ui_category_card_style_list => 'Liste';

  @override
  String get ui_2columns => '2 Colonnes';

  @override
  String get ui_3columns => '3 Colonnes';

  @override
  String get ui_4columns => '4 Colonnes';

  @override
  String get ui_show_custom_entry => 'Personnalisé';

  @override
  String get msge8b8e9b3 => 'Actions rapides';

  @override
  String get msg04b7de53 => 'Accès rapide aux fonctions courantes';

  @override
  String get prop_read => 'Read';

  @override
  String get prop_write => 'Write';

  @override
  String get prop_folder_directory => 'Folder / Directory';

  @override
  String get prop_file => 'File';

  @override
  String prop_contains_format(int folderCount, int fileCount) {
    return '$folderCount subfolder(s), $fileCount file(s)';
  }

  @override
  String get prop_bytes => 'bytes';

  @override
  String prop_items_selected(int count) {
    return '$count items selected';
  }

  @override
  String prop_items_summary(int count, int folderCount, int fileCount) {
    return '$count items ($folderCount folder(s), $fileCount file(s))';
  }

  @override
  String get prop_calc_hash => 'Calculer le hachage';

  @override
  String get prop_md5 => 'MD5';

  @override
  String get prop_sha256 => 'SHA-256';

  @override
  String get prop_hashing => 'Calcul du hachage…';

  @override
  String get prop_hash_failed => 'Échec du calcul du hachage';

  @override
  String get prop_tab_checksum => 'Somme de contrôle';

  @override
  String get prop_sha1 => 'SHA-1';

  @override
  String get prop_checksum_note =>
      'Les empreintes sont calculées localement sur votre appareil. Rien n\'est envoyé.';

  @override
  String get prop_verify_hint => 'Collez l\'empreinte officielle pour comparer';

  @override
  String get prop_verify_match => 'Correspondance — le fichier est intact';

  @override
  String get prop_verify_mismatch =>
      'Aucune correspondance — le fichier est peut-être endommagé ou altéré';

  @override
  String get prop_verify_unknown =>
      'Format d\'empreinte non reconnu (32 / 40 / 64 caractères hexadécimaux attendus)';

  @override
  String get msg_add_subtitle => 'Ajouter des sous-titres';

  @override
  String get msg_subtitle_menu => 'Sous-titres';

  @override
  String get msg_subtitle_size => 'Taille des sous-titres';

  @override
  String get msg_subtitle_position => 'Position des sous-titres';

  @override
  String get msg_subtitle_pos_top => 'Haut';

  @override
  String get msg_subtitle_pos_bottom => 'Bas';

  @override
  String get msg_subtitle_no_background =>
      'Supprimer l\'arrière-plan des sous-titres';

  @override
  String get msg_auto_clean_cache => 'Nettoyage automatique du cache';

  @override
  String get msg_auto_clean_cache_hint =>
      'Appuyez pour définir l\'intervalle de nettoyage';

  @override
  String get msg_auto_clean_cache_picker_hint =>
      'Glissez pour sélectionner l\'intervalle de nettoyage';

  @override
  String get msg_cache_clean_unit_day => 'Jours';

  @override
  String get msg_cache_clean_unit_hour => 'Heures';

  @override
  String get msg_cache_clean_unit_minute => 'Minutes';

  @override
  String get msg_cache_clean_confirm => 'Confirmer';

  @override
  String get msg_quick_actions => 'Actions rapides';

  @override
  String get msg_hwdec => 'HW';

  @override
  String get msg_swdec => 'SW';

  @override
  String get msg_toggle_decode => 'Basculer décodage matériel/logiciel';

  @override
  String get msg_subtitle_on => 'Activer les sous-titres';

  @override
  String get msg_subtitle_off => 'Désactiver les sous-titres';

  @override
  String get msg_no_subtitle => 'Aucun sous-titre';

  @override
  String get msg_audio_track => 'Piste audio';

  @override
  String get msg_subtitle_track => 'Piste de sous-titres';

  @override
  String get msg_no_audio_track => 'Aucune piste audio';

  @override
  String get msg_no_subtitle_track => 'Aucune piste de sous-titres';

  @override
  String get msg_playlist => 'Liste de lecture';

  @override
  String get msg_no_playlist => 'Aucune liste de lecture';

  @override
  String get msg_slide_to_unlock => 'Glisser / Appuyer pour déverrouiller';

  @override
  String get msg_seconds_short => 's';

  @override
  String msg_long_press_speed(String speed) {
    return 'Vitesse ${speed}x';
  }

  @override
  String get log_v1_1_1_line1 => '📹 视频播放器';

  @override
  String get log_v1_1_1_line2 =>
      '支持外挂字幕：自动识别与视频同目录、同文件名的字幕文件（如 .srt、.ass），同时保留手动加载字幕文件的入口。';

  @override
  String get log_v1_1_1_line3 => '新增自定义画面缩放比例，可灵活适配各类异形屏及非标准比例屏幕。';

  @override
  String get log_v1_1_1_line4 => '🎵 音频播放器';

  @override
  String get log_v1_1_1_line5 => '修复了在平板、车机等横屏设备上的界面显示异常问题，提升大屏体验。';

  @override
  String get log_v1_1_1_line6 => '📂 文件浏览与操作';

  @override
  String get log_v1_1_1_line7 => '优化侧滑菜单与快捷操作弹窗的宽度一致性，视觉更统一。';

  @override
  String get log_v1_1_1_line8 => '快捷操作面板中的常用功能现支持折叠/展开，且状态会持久记忆，下次打开保留您的偏好。';

  @override
  String get log_v1_1_1_line9 =>
      '调整文件打开逻辑：点击文件默认使用本应用直接打开；如需切换其他应用，可在选中文件后，通过顶部三点菜单或底部操作栏的\"更多\"选项选择\"打开方式\"。';

  @override
  String get log_v1_1_1_line10 => '🗂️ 分类页界面';

  @override
  String get log_v1_1_1_line11 => '默认布局改为每行4列，显示更紧凑高效。';

  @override
  String get log_v1_1_1_line12 => '您可在\"自定义快捷方式\"设置中自由切换每行3列或4列。';

  @override
  String get log_v1_1_1_line13 => '支持长按分类图标并拖拽，随意调整类别排列顺序。';

  @override
  String get ui_close_category => 'Désactiver la catégorie';

  @override
  String get ui_open_category => 'Activer la catégorie';

  @override
  String get msg_custom_scan_paths => 'Chemins de scan personnalisés';

  @override
  String get notification_web_share_local_title => 'ZenFile Partage Web Local';

  @override
  String get notification_web_share_internet_title =>
      'ZenFile Partage Web Internet';

  @override
  String notification_web_share_running(Object url) {
    return 'En cours d\'exécution sur $url';
  }

  @override
  String get notification_ftp_title => 'ZenFile Serveur FTP';

  @override
  String notification_ftp_running(Object ip, Object port) {
    return 'En cours d\'exécution sur ftp://$ip:$port';
  }

  @override
  String get ui_download_links => 'Liens de téléchargement';

  @override
  String get msg_editor_lines => 'lignes';

  @override
  String get msg_editor_modified => 'Modifié';

  @override
  String get go_to_path => 'Aller au chemin';

  @override
  String get copy_path => 'Copier le chemin';

  @override
  String get enter_path_hint => 'Entrer le chemin absolu...';

  @override
  String get breadcrumb_context_title => 'Options de fil d\'Ariane';

  @override
  String get ui_instrumental_track_hint =>
      'Ce morceau n\'a pas de paroles, profitez de la musique.';

  @override
  String get changelog_section_new => '✨ New Features';

  @override
  String get changelog_section_optimizations => '🔧 Optimizations';

  @override
  String get changelog_section_fixes => '🐛 Bug Fixes';

  @override
  String get changelog_section_known_issues => '⚠️ Known Issues';

  @override
  String get changelog_v1127_new_1 =>
      'Favoris : ajout d\'un bouton \'+\' pour ajouter manuellement des chemins/noms personnalisés en favoris, regroupés par catégorie.';

  @override
  String get changelog_v1127_new_2 =>
      'Favoris : les éléments favoris peuvent désormais être modifiés (nom/chemin/groupe) ; les groupes prennent en charge le repli/dépli avec persistance.';

  @override
  String get changelog_v1127_new_3 =>
      'Favoris : tous les points d\'entrée d\'ajout (menu à trois points / appui long / bouton \'+\' en haut) peuvent désormais choisir un groupe ; appui long sur un groupe pour renommer/supprimer, appui long sur un élément pour modifier/supprimer.';

  @override
  String get changelog_v1127_opt_1 =>
      'Correction systématique des saccades de l\'UI sur Android 15/16 (éviction du repli Impeller au niveau rendu + couche E/S + couche de décodage, optimisation tridimensionnelle).';

  @override
  String get changelog_v1127_fix_1 =>
      'Corrigé : en mode sélection, l\'action \'Favori\' n\'affichait pas le sélecteur de groupe.';

  @override
  String get changelog_v1127_known_1 =>
      'La lecture vidéo distante SMB / FTP / SFTP peut encore saccader dans certains cas ; l\'optimisation se poursuit.';

  @override
  String get batch_rename_title => 'Batch Rename';

  @override
  String batch_rename_subtitle(Object count) {
    return 'Configuring $count items';
  }

  @override
  String get batch_rename_empty_preview => '(Empty)';

  @override
  String batch_rename_tooltip_basename(Object n) {
    return 'Filename without extension ($n)';
  }

  @override
  String batch_rename_tooltip_ext_with_dot(Object de) {
    return 'Extension with dot ($de)';
  }

  @override
  String batch_rename_tooltip_ext_no_dot(Object e) {
    return 'Extension without dot ($e)';
  }

  @override
  String batch_rename_tooltip_full_name(Object N) {
    return 'Full filename with extension ($N)';
  }

  @override
  String get batch_rename_hint_pattern => 'e.g.: Image_#';

  @override
  String get batch_rename_hint_extension => 'txt';

  @override
  String get batch_rename_label_padding => 'Padding';

  @override
  String get batch_rename_hint_padding => 'e.g.: 3';

  @override
  String get batch_rename_hint_start => 'e.g.: 1';

  @override
  String get batch_rename_hint_find => 'Search term';

  @override
  String get batch_rename_label_fewer_options => 'Fewer options';

  @override
  String get batch_rename_btn_preview => 'Preview';

  @override
  String get batch_rename_btn_cancel => 'Cancel';

  @override
  String get batch_rename_btn_confirm => 'Confirm';

  @override
  String batch_rename_preview_subtitle(Object count) {
    return 'Viewing $count items';
  }

  @override
  String get batch_rename_btn_apply => 'Apply Changes';

  @override
  String get msg_pdf_quick_presets => 'Préréglages de performance rapides';

  @override
  String get msg_pdf_smooth_mode => 'Mode fluide';

  @override
  String get msg_pdf_detail_tuning => 'Options de réglage détaillé';

  @override
  String get msg_pdf_large_title => 'Ce PDF est volumineux';

  @override
  String msg_pdf_large_body(String size) {
    return 'Le fichier fait environ $size. La visionneuse intégrée doit analyser tout le document et peut être signalée comme « ne répond pas ». Il est conseillé de l\'ouvrir avec une autre application.';
  }

  @override
  String get msg_pdf_large_try_inline =>
      'Essayer quand même la visionneuse intégrée';

  @override
  String get msg_pdf_large_render_failed =>
      'Rendu intégré indisponible, ouvrez avec une autre application';

  @override
  String get msg_pdf_large_empty => 'Ce PDF na aucune page lisible';

  @override
  String get msg_pdf_single_page_scroll =>
      'Page unique (balayer page par page)';

  @override
  String get msg_pdf_horizontal_scroll =>
      'Horizontal (balayer de gauche à droite)';

  @override
  String get msg_pdf_continuous => 'Continu';

  @override
  String get msg_pdf_single_page => 'Unique';

  @override
  String get msg_pdf_vertical => 'Vertical';

  @override
  String get msg_pdf_horizontal => 'Horizontal';

  @override
  String get changelog_v1125_new_1 =>
      'Le bouton paroles du lecteur audio alterne désormais entre quatre états, et la lecture aléatoire est intégrée au bouton de mode de lecture.';

  @override
  String get changelog_v1125_opt_1 =>
      'Optimisation de la planification de l\'analyse multimédia au démarrage (concurrence et limitation) pour atténuer les blocages quelques secondes après l\'ouverture sur certains appareils.';

  @override
  String get changelog_v1125_opt_2 =>
      'La catégorie « Réseau » affiche désormais en temps réel le nombre de serveurs enregistrés.';

  @override
  String get changelog_v1125_opt_3 =>
      'Localisation du texte de comptage des pages de catégories et du titre « Sélectionner le lecteur de stockage ».';

  @override
  String get changelog_v1125_fix_1 =>
      'Correction : après l\'effacement des données de l\'app, l\'invite d\'autorisation « Accès à tous les fichiers » ne réapparaissait pas, provoquant des plantages à l\'ouverture de fichiers audio.';

  @override
  String get changelog_v1125_fix_2 =>
      'Correction : la carte de contrôle multimédia des notifications ne s\'affichait pas sous Android 13+ et Android 11 (création anticipée du canal de notification et logique d\'état de lecture selon la version du système).';

  @override
  String get changelog_v1125_fix_3 =>
      'Correction : les éléments sélectionnés dans la vue en grille ne pouvaient pas être désélectionnés d\'un nouveau tap.';

  @override
  String get changelog_v1125_fix_4 =>
      'Amélioration de la stabilité du streaming vidéo distant SMB / FTP / SFTP ; correction du gel de l\'image après quelques secondes entraînant le plantage de l\'application.';

  @override
  String get changelog_v1125_known_1 =>
      'La lecture vidéo distante SMB / FTP / SFTP peut encore saccader dans certains cas ; l\'optimisation se poursuit.';

  @override
  String get changelog_v1126_opt_1 =>
      'Accélération des téléchargements SMB : suppression de la prélecture à double tampon et passage à une lecture/écriture séquentielle monothread, améliorant nettement la vitesse de transfert des gros fichiers.';

  @override
  String get changelog_v1126_opt_2 =>
      'Suppression du jeu d\'icônes de secours, réduisant significativement la taille d\'installation de l\'application (APK).';

  @override
  String get changelog_v1126_opt_3 =>
      'Détails polis : le bouton à trois points de la liste « Réseau » du tiroir est désormais aligné à droite, et les titres de la page d\'actions rapides passent à la ligne automatiquement.';

  @override
  String get changelog_v1126_fix_1 =>
      'Correction de la vitesse de téléchargement FTP erroneusement plafonnée à 30-40 Mo/s (causée par un intervalle de flush d\'écriture trop court).';

  @override
  String get changelog_v1126_fix_2 =>
      'Correction de trois problèmes des clients distants (SMB/FTP/SFTP) : annulation de transfert, saccades de la liste et rafraîchissement de page.';

  @override
  String get changelog_v1126_fix_3 =>
      'Correction des anomalies provoquées par des références openlist résiduelles.';

  @override
  String get changelog_v1126_known_1 =>
      'La lecture vidéo distante SMB / FTP / SFTP peut encore saccader dans certains cas ; l\'optimisation se poursuit.';

  @override
  String get ui_select_backup_path => 'Chemin de sauvegarde personnalisé';

  @override
  String get ui_backup_path_local => 'Local';

  @override
  String get ui_backup_path_remote => 'Distant';

  @override
  String get ui_select_remote_connection =>
      'Sélectionner la connexion distante';

  @override
  String get ui_no_backup_files => 'Aucun fichier de sauvegarde';

  @override
  String get ui_please_select_backup_file =>
      'Veuillez sélectionner un fichier de sauvegarde à restaurer';

  @override
  String get ui_restore_restart_title => 'Redémarrage requis';

  @override
  String get ui_restore_restart_message =>
      'Certains paramètres nécessitent un redémarrage de l\'application pour prendre effet. Redémarrer maintenant ?';

  @override
  String get ui_restart => 'Redémarrer';

  @override
  String get ui_later => 'Plus tard';

  @override
  String get ui_parent_directory => 'Dossier parent';

  @override
  String get ui_compress_progress => '正在压缩';

  @override
  String get ui_extract_progress => '正在解压';

  @override
  String get ui_speed => 'Vitesse';

  @override
  String get ui_file_size => 'Taille du fichier';

  @override
  String get changelog_v1128_new_1 =>
      'Actions rapides ajoute un basculement fenêtre unique/double, synchronisé avec Paramètres → Navigateur → Écran partagé';

  @override
  String get changelog_v1128_new_2 =>
      'Tri et filtres prennent en charge le filtrage multi-catégories (images/vidéos/audio/docs/archives/paquets/autres combinables) avec mémorisation';

  @override
  String get changelog_v1128_new_3 =>
      'Page catégories ajoute un raccourci Sauvegarde/Restauration, activé par défaut';

  @override
  String get changelog_v1128_new_4 =>
      'Fichiers et dossiers distants affichent un badge cloud ; ajout de l\'option \'Afficher le badge cloud\'';

  @override
  String get changelog_v1128_opt_1 =>
      'Compression de gros ou nombreux fichiers ne plante plus : compression/extraction en streaming (~1MB RAM), avec garde-fou mémoire et découpe/fusion';

  @override
  String get changelog_v1128_opt_2 =>
      'Lecture vidéo distante (SMB/FTP/SFTP) plus fluide, sans à-coups';

  @override
  String get changelog_v1128_opt_3 =>
      'En mode double fenêtre, tri, taille/espacement et filtre s\'appliquent aux deux volets';

  @override
  String get changelog_v1128_opt_4 =>
      'Icônes de catégories uniformisées à la couleur du thème ; chaque catégorie affiche la taille occupée';

  @override
  String get changelog_v1128_opt_5 =>
      'La recherche globale démarre dans le dossier courant (racine = recherche globale)';

  @override
  String get changelog_v1128_fix_1 =>
      'Corrigé : le filtre persistait après désactivation de \'Mémoriser le filtre\'';

  @override
  String get changelog_v1128_known_1 =>
      'Réglage taille/espacement inactif en mode double fenêtre (amélioration à venir)';

  @override
  String get changelog_v1129_opt_1 =>
      'Merged the separate \"Categories\" and \"Browse\" buttons in the category/browse page navigation into a single centered toggle (shows \"Browse\" on the categories page, \"Categories\" on the browse page).';

  @override
  String get changelog_v1129_opt_2 =>
      'When renaming a file, the filename body (without extension) is now auto-selected with the cursor placed before the extension, preventing accidental extension changes. Covers all entry points: 3-dot menu, long-press menu, image viewer, global search, selection mode, remote, and conflict dialog.';

  @override
  String get changelog_v1129_opt_3 =>
      'Fixed preview of large archive images (>4MB) and added swipe-to-switch between images; a single failed preview no longer breaks the whole group.';

  @override
  String get changelog_v1129_opt_4 =>
      'Remote media thumbnails now use concurrency throttling and unique temp filenames for more stable loading without cross-mixing.';

  @override
  String get changelog_v1129_opt_5 =>
      'Hide the remote cloud badge in split-screen (dual-pane) mode for a cleaner UI.';

  @override
  String get changelog_v1129_opt_6 =>
      'Swapped the icons of the \"Images\" and \"Screenshots\" categories (Images now shows a camera icon, Screenshots shows an image icon).';

  @override
  String get changelog_v1129_fix_1 =>
      'Fixed thumbnails not refreshing for same-named files, and cross-mixing of thumbnails between remote and local same-named files.';

  @override
  String get changelog_v1129_fix_2 =>
      'Fixed the issue where tapping \"OK\" after extracting an archive did not navigate to the extracted folder.';

  @override
  String get changelog_v1129_fix_3 =>
      'Fixed the remote folder \"item count\" always showing 0.';

  @override
  String get changelog_v1129_fix_4 =>
      'Fixed single-pane mode overwriting an already-open remote connection when opening a new one, and the remote tab title not being fixed to the connection name.';

  @override
  String get changelog_v1129_fix_5 =>
      'Fixed breadcrumb horizontal swipe accidentally triggering page switching in the browse page.';

  @override
  String get changelog_v1129_fix_6 =>
      'Fixed long-press dragging of category tiles accidentally triggering left/right page switching.';

  @override
  String get changelog_v1129_fix_7 =>
      'Fixed screenshots disappearing after drilling into a folder under the Images category\'s folder view.';

  @override
  String get changelog_v1129_fix_8 =>
      'Fixed archive image preview failing entirely due to name normalization mismatch, and missing feedback on extraction failure.';

  @override
  String get changelog_v1129_fix_9 =>
      'Global search empty state and delete confirmation texts now support multiple languages (removed hardcoded English).';

  @override
  String get changelog_v1129_known_1 =>
      'SMB / FTP / SFTP remote video playback may still stutter in some scenarios; optimization is ongoing.';

  @override
  String get ui_global_search_hint =>
      'Rechercher des fichiers, applications et paramètres';

  @override
  String get ui_delete_item_confirm =>
      'Voulez-vous vraiment supprimer cet élément ? Cette action est irréversible.';

  @override
  String ui_delete_items_confirm(int count) {
    return 'Voulez-vous vraiment supprimer les $count éléments sélectionnés ? Cette action est irréversible.';
  }

  @override
  String get changelog_v1130_new_1 =>
      'PIN de protection à distance : après avoir défini un code à 4 chiffres, l\'accès aux serveurs distants enregistrés, l\'entrée dans la page d\'édition et le passage d\'une catégorie à la portée distante nécessitent d\'abord un déverrouillage, protégeant la confidentialité des données distantes';

  @override
  String get changelog_v1130_new_2 =>
      'Bascule Local/Distant sur la page des catégories : toutes les catégories prenant en charge les répertoires distants peuvent basculer indépendamment entre contenu local et distant';

  @override
  String get changelog_v1130_new_3 =>
      'Fonction de sauvegarde (local→distant) : prend en charge « Sauvegarde automatique » et « Sauvegarder maintenant » ; la détection de nouveaux fichiers se déclenche automatiquement, seuls les fichiers du format de la catégorie sont sauvegardés';

  @override
  String get changelog_v1130_new_4 =>
      'L\'assistant de connexion distante ajoute un bouton « Tester » pour vérifier la connexion avant d\'enregistrer la configuration';

  @override
  String get changelog_v1130_new_5 =>
      'Menu des catégories vidéo/audio : ajout d’un interrupteur « Afficher les contrôles du lecteur »';

  @override
  String get changelog_v1130_new_6 =>
      'Boîte de dialogue « Ouvrir avec » unifiée : les pages Parcourir/Récent/Catégories affichent le sélecteur intégré depuis les menus 3 points et appui long';

  @override
  String get changelog_v1130_new_7 =>
      'Pour les fichiers de format inconnu, « Ouvrir avec cette app » affiche un sélecteur de type (texte/audio/vidéo/image) puis ouvre dans la visionneuse intégrée';

  @override
  String get changelog_v1130_opt_1 =>
      'Les boutons « Catégories » et « Parcourir » sont fusionnés ; bascule par appui central';

  @override
  String get changelog_v1130_opt_2 =>
      'Le renommage sélectionne automatiquement le nom du fichier (sans extension) ; le curseur se place avant l’extension';

  @override
  String get changelog_v1130_opt_3 =>
      'La bascule grille/liste est intégrée au menu de tri';

  @override
  String get changelog_v1130_opt_4 =>
      'Chaque catégorie mémorise séparément le mode « Dossiers/Tous les éléments » ; vidéo/audio en affichage dossiers par défaut';

  @override
  String get changelog_v1130_opt_5 =>
      'La catégorie Téléchargements prend en charge la sauvegarde distante';

  @override
  String get changelog_v1130_opt_6 =>
      'Miniatures distantes des images/vidéos téléchargées à la demande';

  @override
  String get changelog_v1130_opt_7 =>
      'Le scan local exclut les répertoires de cache de l’app ; corrige la duplication d’images locales après l’affichage de miniatures distantes';

  @override
  String get changelog_v1130_opt_8 =>
      'Menu 3 points et appui long des fichiers distants : suppression/renommage/copie/couper/localiser par lots opérationnels';

  @override
  String get changelog_v1130_opt_9 =>
      'La navigation dans les dossiers distants préserve la structure (répertoires racine comme DCIM/Pictures)';

  @override
  String get changelog_v1130_fix_1 =>
      'Corrigé : mauvaise évaluation des autorisations de stockage MIUI provoquant une boucle de dialogue au démarrage';

  @override
  String get changelog_v1130_fix_2 =>
      'Corrigé : le glisser par appui long sur la page des catégories changeait accidentellement de page';

  @override
  String get changelog_v1130_fix_3 =>
      'Corrigé : les captures d’écran disparaissaient après la navigation « Par dossier » dans la catégorie images';

  @override
  String get ui_remote_guard => 'Protection distante';

  @override
  String get ui_remote_guard_desc =>
      'Set a password to protect remote server access. Enter it after app launch or manual lock.';

  @override
  String get ui_remote_guard_enabled => 'Activé';

  @override
  String get ui_remote_guard_disabled => 'Désactivé';

  @override
  String get ui_remote_guard_set_pin => 'Définir le code PIN';

  @override
  String get ui_remote_guard_enter_pin => 'Saisir le code PIN';

  @override
  String get ui_remote_guard_confirm_pin => 'Confirmer le code PIN';

  @override
  String get ui_remote_guard_pin_mismatch =>
      'Les codes PIN ne correspondent pas. Veuillez réessayer.';

  @override
  String get ui_remote_guard_wrong_pin =>
      'Code PIN incorrect. Veuillez réessayer.';

  @override
  String get ui_remote_guard_change_pin => 'Modifier le mot de passe';

  @override
  String get ui_remote_guard_pin_hint =>
      'Mot de passe (lettres, chiffres ou symboles)';

  @override
  String get ui_remote_guard_lock_now => 'Verrouiller maintenant';

  @override
  String get ui_remote_guard_lock_now_desc =>
      'Après le verrouillage, vous devez saisir votre code PIN pour accéder aux serveurs distants.';

  @override
  String get ui_security_settings => 'Paramètres de sécurité';

  @override
  String get ui_remote_guard_switch_desc =>
      'Les serveurs distants enregistrés sont protégés; un code PIN est requis avant l\'accès';

  @override
  String get ui_app_lock => 'Protection au lancement';

  @override
  String get ui_app_lock_desc =>
      'Require your password to unlock the app each time it launches';

  @override
  String get ui_app_lock_set_pin_first => 'Set a password before enabling';

  @override
  String get ui_remote_guard_enter_current_pin =>
      'Saisissez le code PIN actuel';

  @override
  String get ui_remote_guard_reencrypting =>
      'Rechiffrement des fichiers masqués…';

  @override
  String get ui_remote_guard_pin_changed => 'Code PIN modifié';

  @override
  String get ui_remote_guard_change_pin_failed =>
      'Certains fichiers n\'ont pas pu être rechiffrés, code PIN inchangé';

  @override
  String get ui_change_vault_pin_desc =>
      'Modifier le mot de passe de sécurité et de déverrouillage du coffre. Les fichiers chiffrés ne sont pas affectés';

  @override
  String get ui_auto_backup => 'Sauvegarde automatique';

  @override
  String get ui_backup => 'Sauvegarde';

  @override
  String get ui_backup_now => 'Sauvegarder maintenant';

  @override
  String get ui_local => 'Local';

  @override
  String get ui_no_remote_path => 'Aucun chemin distant personnalisé ajouté';

  @override
  String get ui_remote => 'Distant';

  @override
  String get ui_sync_done => 'Sauvegarde terminée';

  @override
  String get ui_syncing => 'Sauvegarde en cours...';

  @override
  String get ui_test => 'Tester';

  @override
  String get ui_test_failed => 'Échec du test';

  @override
  String get ui_test_failed_reason => 'Raison de l\'échec';

  @override
  String get ui_test_success => 'Test réussi';

  @override
  String get ui_test_success_desc =>
      'Connexion réussie, la configuration du serveur est correcte';

  @override
  String get ui_show_remote_files => 'Afficher les fichiers distants';

  @override
  String get ui_hide_remote_files => 'Masquer les fichiers distants';

  @override
  String get changelog_v1130_new_8 =>
      'Le lecteur vidéo ajoute un commutateur de décodage logiciel/matériel, vous permettant de privilégier la qualité ou les performances selon les capacités de décodage de l\'appareil.';

  @override
  String get changelog_v1130_new_9 =>
      'La page catégorie affiche désormais un message « Actualisation terminée » après rafraîchissement, avec prise en charge multilingue.';

  @override
  String get changelog_v1130_opt_10 =>
      'Images/Vidéos/Captures bénéficient désormais d\'un cache disque : les catégories s\'affichent instantanément au lancement sans re-scanner la bibliothèque multimédia à chaque fois (corrige l\'attente d\'environ 1 minute sur les appareils à gros stockage et nombreux fichiers).';

  @override
  String get changelog_v1130_opt_11 =>
      'Les compteurs de catégorie sont désormais exacts immédiatement : les nombres et listes sont rafraîchis dès la restauration du cache, ne montrant plus les valeurs obsolètes du lancement précédent.';

  @override
  String get changelog_v1130_opt_12 =>
      'Le chargement audio est désormais prioritaire et exclusif : l\'audio se charge avant vidéos/images, évitant que la contention de la bibliothèque sur les gros appareils ne vide l\'audio à zéro.';

  @override
  String get changelog_v1130_opt_13 =>
      'Le cache d\'index audio utilise désormais une écriture atomique + décodage en thread isolé : une coupure en cours d\'écriture ne corrompt pas le cache et le thread principal ne bloque plus ni ne subit d\'OOM sur les gros caches.';

  @override
  String get changelog_v1130_opt_14 =>
      'Les nouvelles tentatives de chargement audio conservent le plus grand ensemble de résultats, empêchant un résultat partiel (bibliothèque occupée) d\'écraser le contenu déjà affiché.';

  @override
  String get changelog_v1130_fix_4 =>
      'Corrigé sur les appareils à gros stockage (ex. 512 Go, dizaines de milliers de fichiers) où la catégorie audio était vidée après le lancement et disparaissait une fois vidéos/images chargées.';

  @override
  String get changelog_v1130_fix_5 =>
      'Corrigé les erreurs de compilation du build de publication (usage de SongModel.getMap, VideoController n\'a pas de dispose()).';

  @override
  String get changelog_v1131_fix_1 =>
      'Fixed residual blank icons on category page after deleting files from browse page or other apps (new pruneDeletedMediaPaths + pruneDeletedMedia instant pruning mechanism)';

  @override
  String get changelog_v1131_fix_2 =>
      'Fixed residual blank icons for non-media categories (Documents/Archives/Downloads/APKs) after delete or move in browse page';

  @override
  String get changelog_v1131_fix_3 =>
      'Fixed category total size \"shows ~1 second → zeros out → reload restores\" flicker on startup';

  @override
  String get changelog_v1131_fix_4 =>
      'Fixed category \"Select All\" mixing remote/local files (local page selects local only, remote page selects remote only)';

  @override
  String get changelog_v1131_fix_5 =>
      'Fixed remote file deletion not refreshing the list';

  @override
  String get changelog_v1131_fix_6 =>
      'Fixed image viewer residual siblingItems preview after delete, list not refreshing after 3-dot menu delete, and local delete thumbnail cache invalidation';

  @override
  String get changelog_v1131_fix_7 =>
      'Fixed remote image residual thumbnail after delete, \"Show in Location\" navigating to local cache path instead of remote, and delete only removing local cache not remote original';

  @override
  String get changelog_v1131_fix_8 =>
      'Fixed image viewer 3-dot menu \"Show in Location\" not navigating';

  @override
  String get changelog_v1131_fix_9 =>
      'Fixed long-press batch backup APK SnackBar not showing, progress dialog stuck (multiple iterations, final solution uses rootNavigator + backupDialogOpen flag), and unable to cancel via back key';

  @override
  String get changelog_v1131_fix_10 =>
      'Added \"Open Location\" button to backed-up APK popup; fixed issue requiring manual back press to see navigation (now popUntil(isFirst) then switch Tab)';

  @override
  String get changelog_v1131_fix_11 =>
      'Changed batch action bar \"Clear\" button to \"Cancel\"; backup/share/uninstall buttons now use multilingual translations instead of hardcoded Chinese';

  @override
  String get changelog_v1131_fix_12 =>
      'Fixed refresh button not scanning non-media files (APK not loading), corrected category branch logic and added onlyApk parameter for supplementary scan';

  @override
  String get changelog_v1131_fix_13 =>
      'Simplified \"Change PIN\" entry: tap on vault home goes directly to number pad, removed redundant \"Remote Guard\" toggle and \"Lock Now\" from remote guard page';

  @override
  String get changelog_v1131_fix_14 =>
      'Fixed auto-backup toggle not taking effect (new _autoSyncTriggered guard); fixed remote delete-then-backup falsely reporting success';

  @override
  String get changelog_v1131_fix_15 =>
      'Fixed browse page Tab bar horizontal swipe accidentally triggering page switch (new tabBarInteracting flag + Listener protection)';

  @override
  String get changelog_v1131_fix_16 =>
      'Added ui_app_open_location, ui_batch_backup, ui_batch_share, ui_batch_uninstall, ui_batch_uninstall_confirm translation keys, all 10 languages covered';

  @override
  String get changelog_v1132_new_1 =>
      'Wake on LAN (WOL): New entry in Drawer → Tools. Add/Edit/Delete devices (name, MAC address, broadcast address, port), send magic packets to wake devices on LAN. Device list persisted locally. Full 10-language localization.';

  @override
  String get changelog_v1132_new_2 =>
      'Image Editor: New \'Edit\' button on image viewer page (top toolbar + 3-dot menu). 5 editing tabs: Adjust (brightness/contrast/saturation), Filters (original/B&W/sepia/vintage/cool/warm), Resize (exact dimensions + lock aspect ratio + 6 ID-photo presets: Passport 413×531, 1-inch 295×413, 2-inch 413×579, Small 1-inch 260×378, Large 1-inch 390×567, US Visa 600×600), Rotate & Flip (90°/180°/270° + horizontal/vertical), Crop (handle gestures + aspect ratio constraints).';

  @override
  String get changelog_v1132_new_3 =>
      'One-tap Metadata Removal: New \'Remove Metadata\' option in image viewer 3-dot menu. Re-encodes image stripping EXIF/GPS/ICC metadata, saves as new file.';

  @override
  String get changelog_v1132_new_4 =>
      'Immersive Info Bar: Image viewer shows filename·dimensions·size·format on touch; Properties dialog adds Dimensions row.';

  @override
  String get changelog_v1132_fix_1 =>
      'Fixed Select All button in category page cross-selecting files from other folders when browsing by folder: Images/Videos/Audios/Screenshots/Documents/Archives/Downloads/APKs — 8 categories now only select files within the current folder when in folder view; Select All selects all files only in \'All Items\' view.';

  @override
  String get changelog_v1132_fix_2 =>
      'Fixed Select All button failing to select files in the Screenshots folder (DCIM/Screenshots) when browsing by folder in the Images category.';

  @override
  String get changelog_v1132_fix_3 =>
      'Fixed \'Show in Location\' not navigating to the browse page for images/screenshots (works for both local and remote paths).';

  @override
  String get changelog_v1132_fix_4 =>
      'Fixed batch operation backup button title showing \'Backing up...\' (changed to \'Backup\', updated across all 10 languages).';

  @override
  String get changelog_v1132_fix_5 =>
      'Fixed image viewer Dismissible widget missing closing bracket causing compile errors.';

  @override
  String get changelog_v1132_fix_6 =>
      'Fixed Select All in category page mixing remote/local files (now filters by current scope).';

  @override
  String get changelog_v1132_fix_7 =>
      'Fixed residual blank icons on category page after deleting or moving files in non-media categories (Documents/Archives/Downloads/APKs).';

  @override
  String get changelog_v1132_fix_8 =>
      'Fixed residual thumbnails and unsynchronized siblingItems after deleting remote images.';

  @override
  String get changelog_v1132_fix_9 =>
      'Fixed category total size flickering \'shows ~1s → zeros out → reload restores\' on startup.';

  @override
  String get changelog_v1132_fix_10 =>
      'Fixed tab bar horizontal swipe accidentally triggering page switch (new tabBarInteracting flag).';

  @override
  String get changelog_v1132_fix_11 =>
      'Fixed auto-backup toggle not taking effect (new _autoSyncTriggered guard + isLoaded check).';

  @override
  String get changelog_v1132_fix_12 =>
      'Fixed backup logic errors (re-uploads missing remote files instead of discarding records).';

  @override
  String get changelog_v1132_fix_13 =>
      'Fixed \'Open Location\' requiring manual back press to see navigation (now uses popUntil(isFirst) to navigate home directly).';

  @override
  String get changelog_v1132_fix_14 =>
      'Fixed refresh button not scanning non-media files (APKs not loading), corrected category branch logic and added onlyApk parameter.';

  @override
  String get changelog_v1132_fix_15 =>
      'Fixed batch backup progress dialog stuck and not dismissing (switched to rootNavigator mode + backupDialogOpen flag).';

  @override
  String get ui_batch_backup => 'Sauvegarder';

  @override
  String get ui_batch_share => 'Partager';

  @override
  String get ui_batch_uninstall => 'Désinstaller';

  @override
  String ui_batch_uninstall_confirm(Object count) {
    return 'Voulez-vous vraiment désinstaller les $count applications sélectionnées ?';
  }

  @override
  String get ui_app_open_location => 'Localiser';

  @override
  String get img_dimensions => 'Dimensions';

  @override
  String get edit_image => 'Edit Image';

  @override
  String get editor_adjust => 'Adjust';

  @override
  String get editor_filters => 'Filters';

  @override
  String get editor_resize => 'Resize';

  @override
  String get editor_crop => 'Crop';

  @override
  String get ui_draw => 'Dessin';

  @override
  String get ui_edit => 'Modifier';

  @override
  String get ui_color => 'Couleur';

  @override
  String get ui_width => 'Épaisseur';

  @override
  String get ui_text => 'Texte';

  @override
  String get ui_rect => 'Rectangle';

  @override
  String get ui_ellipse => 'Ellipse';

  @override
  String get ui_line => 'Ligne';

  @override
  String get ui_mosaic => 'Mosaïque';

  @override
  String get ui_pen => 'Crayon';

  @override
  String get ui_arrow => 'Flèche';

  @override
  String get ui_brush_size => 'Taille du pinceau';

  @override
  String get editor_rotate_flip => 'Rotate & Flip';

  @override
  String get editor_flip => 'Retourner';

  @override
  String get editor_brightness => 'Brightness';

  @override
  String get editor_contrast => 'Contrast';

  @override
  String get editor_saturation => 'Saturation';

  @override
  String get editor_exact_dimensions => 'Exact Dimensions';

  @override
  String get editor_width => 'Width';

  @override
  String get editor_height => 'Height';

  @override
  String get editor_lock_ratio => 'Lock aspect ratio';

  @override
  String get editor_passport_413_531 => 'Passeport';

  @override
  String get editor_preset_1inch => '1 pouce';

  @override
  String get editor_preset_2inch => '2 pouces';

  @override
  String get editor_preset_small_1inch => 'Petit 1 pouce';

  @override
  String get editor_preset_large_1inch => 'Grand 1 pouce';

  @override
  String get editor_preset_us_visa => 'Visa US';

  @override
  String get editor_id_presets => 'Préréglages photo';

  @override
  String get editor_quality => 'Qualité (taille du fichier)';

  @override
  String get editor_mode_pixel => 'Pixel';

  @override
  String get editor_mode_physical => 'Taille physique';

  @override
  String get editor_physical_title =>
      'Taille physique → Pixels (conversion DPI)';

  @override
  String get editor_width_mm => 'Largeur (mm)';

  @override
  String get editor_height_mm => 'Hauteur (mm)';

  @override
  String get editor_dpi => 'DPI';

  @override
  String get editor_preset_id_photo => 'Photo d\'identité 35×25mm';

  @override
  String get editor_preset_passport => 'Passeport 35×45mm';

  @override
  String get editor_preset_us_visa_mm => 'Visa US 51×51mm';

  @override
  String editor_pixel_auto(int w, int h) {
    return '→ $w × $h px';
  }

  @override
  String get editor_pixel_result => 'pixels (auto)';

  @override
  String get editor_width_px => 'Largeur (px)';

  @override
  String get editor_height_px => 'Hauteur (px)';

  @override
  String get editor_file_size_limit_title => 'Limite de taille (JPEG)';

  @override
  String get editor_file_size_limit_label =>
      'Taille cible (KB), vide = illimité';

  @override
  String get editor_strip_metadata => 'Remove all metadata (EXIF / GPS / ICC)';

  @override
  String get editor_save_as_copy => 'Save as copy';

  @override
  String get editor_overwrite_original => 'Overwrite original';

  @override
  String get editor_reset => 'Réinitialiser';

  @override
  String get editor_exit_confirm_title => 'Quitter l\'édition ?';

  @override
  String get editor_exit_confirm_message =>
      'Les modifications non enregistrées seront perdues';

  @override
  String get editor_exit_discard => 'Quitter';

  @override
  String get editor_filter_original => 'Original';

  @override
  String get editor_filter_bw => 'B&W';

  @override
  String get editor_filter_sepia => 'Sepia';

  @override
  String get editor_filter_vintage => 'Vintage';

  @override
  String get editor_filter_cool => 'Cool';

  @override
  String get editor_filter_warm => 'Warm';

  @override
  String get editor_strip_only => 'Strip metadata only';

  @override
  String get editor_saved => 'Image saved';

  @override
  String editor_save_failed(Object e) {
    return 'Save failed: $e';
  }

  @override
  String get editor_processing => 'Processing...';

  @override
  String get editor_aspect_free => 'Free';

  @override
  String get editor_aspect_square => 'Square';

  @override
  String get editor_aspect_4_3 => '4:3';

  @override
  String get editor_aspect_3_4 => '3:4';

  @override
  String get editor_scale => 'Scale';

  @override
  String get menu_edit_image => 'Edit';

  @override
  String get img_rotate => 'Pivoter';

  @override
  String get img_info_format => 'Format';

  @override
  String get img_info_file_time => 'Heure';

  @override
  String get img_info_file_info => 'Infos fichier';

  @override
  String get img_info_save_path => 'Chemin de sauvegarde';

  @override
  String get img_info_shoot_location => 'Lieu de prise de vue';

  @override
  String get img_info_camera_params => 'Paramètres caméra';

  @override
  String get img_info_device => 'Appareil';

  @override
  String get img_info_shutter => 'Obturateur';

  @override
  String get img_info_iso => 'ISO';

  @override
  String get img_info_ev => 'EV';

  @override
  String get img_info_aperture => 'Ouverture';

  @override
  String get img_info_focal_length => 'Distance focale';

  @override
  String get img_info_flash => 'Flash';

  @override
  String get img_info_histogram => 'Histogramme';

  @override
  String get img_info_no_exif => 'Aucune info EXIF';

  @override
  String get img_info_no_location => 'Aucune localisation';

  @override
  String get menu_remove_metadata => 'Remove Metadata';

  @override
  String get editor_downloading => 'Downloading image...';

  @override
  String get editor_unsupported => 'This image format cannot be edited';

  @override
  String editor_output_size(Object size) {
    return 'Output: $size';
  }

  @override
  String get quick_transfer => 'Transfert rapide';

  @override
  String get quick_transfer_send => 'Envoyer';

  @override
  String get quick_transfer_receive => 'Recevoir';

  @override
  String get quick_transfer_send_hint =>
      'Choisissez un dossier à partager; les appareils sur le même Wi-Fi ouvrent l\'adresse dans le navigateur pour télécharger.';

  @override
  String get quick_transfer_receive_hint =>
      'Choisissez un dossier de sauvegarde; les appareils sur le même Wi-Fi ouvrent l\'adresse dans le navigateur pour envoyer des fichiers vers cet appareil.';

  @override
  String get quick_transfer_share_dir => 'Dossier à partager';

  @override
  String get quick_transfer_save_dir => 'Enregistrer dans';

  @override
  String get quick_transfer_default_share =>
      'Par défaut : racine du stockage interne';

  @override
  String get quick_transfer_default_save =>
      'Par défaut : racine du stockage interne';

  @override
  String get quick_transfer_online => 'Actif';

  @override
  String get quick_transfer_address => 'Adresse de cet appareil';

  @override
  String get quick_transfer_copy => 'Copier';

  @override
  String get quick_transfer_copied => 'Adresse copiée';

  @override
  String get quick_transfer_send_tip =>
      'Envoyez l\'adresse ci-dessus à l\'autre personne ; elle l\'ouvre dans le navigateur et télécharge les fichiers du dossier sélectionné.';

  @override
  String get quick_transfer_receive_tip =>
      'Envoyez l\'adresse ci-dessus à l\'autre personne ; elle l\'ouvre dans le navigateur et envoie des fichiers vers le dossier sélectionné sur cet appareil.';

  @override
  String get quick_transfer_connected => 'Appareils connectés';

  @override
  String quick_transfer_started(Object url) {
    return 'Transfert rapide démarré : $url';
  }

  @override
  String get quick_transfer_stopped => 'Transfert rapide arrêté';

  @override
  String get quick_transfer_running =>
      'Transfert rapide en cours, arrêtez d\'abord';

  @override
  String quick_transfer_running_at(Object url) {
    return 'En cours : $url';
  }

  @override
  String quick_transfer_failed(Object error) {
    return 'Échec du démarrage du Transfert rapide : $error';
  }

  @override
  String get wol_title => 'Wake on LAN';

  @override
  String get wol_add_device => 'Ajouter un appareil';

  @override
  String get wol_edit_device => 'Modifier l\'appareil';

  @override
  String get wol_name => 'Nom de l\'appareil';

  @override
  String get wol_name_hint => 'ex. Mon PC';

  @override
  String get wol_mac => 'Adresse MAC';

  @override
  String get wol_broadcast => 'Adresse de diffusion';

  @override
  String get wol_port => 'Port';

  @override
  String get wol_wake => 'Réveiller';

  @override
  String get wol_sent => 'Paquet de réveil envoyé';

  @override
  String get wol_send_failed =>
      'Échec de l\'envoi, vérifiez la connexion réseau';

  @override
  String get wol_invalid_mac => 'Format d\'adresse MAC invalide';

  @override
  String get wol_empty =>
      'Aucun appareil. Appuyez sur le bouton pour en ajouter un';

  @override
  String wol_delete_confirm(Object name) {
    return 'Supprimer l\'appareil « $name » ?';
  }

  @override
  String get editor_undo => 'Annuler';

  @override
  String get editor_text_hint => 'Saisir du texte';

  @override
  String get editor_font_bold => 'Gras';

  @override
  String get editor_font_italic => 'Italique';

  @override
  String get editor_font_underline => 'Souligné';

  @override
  String get wol_port_hint => 'Facultatif';

  @override
  String get quick_transfer_nearby_devices => 'Appareils à proximité';

  @override
  String get quick_transfer_pair_show => 'Afficher le code d\'appariement';

  @override
  String get quick_transfer_pair_scan => 'Scanner le code d\'appariement';

  @override
  String get quick_transfer_pair_hint =>
      'Demandez à l\'autre appareil de scanner ce code pour vous apparier automatiquement';

  @override
  String get quick_transfer_pair_invalid =>
      'Code d\'appariement invalide ou expiré. Veuillez en générer un nouveau.';

  @override
  String get quick_transfer_scanning => 'Recherche d\'appareils à proximité…';

  @override
  String get quick_transfer_scan_hint =>
      'Les deux appareils doivent ouvrir Quick Transfer et garder cette page au premier plan';

  @override
  String get quick_transfer_tap_to_connect =>
      'Appuyez sur un nom d\'appareil pour vous connecter';

  @override
  String quick_transfer_connecting(Object name) {
    return 'Connexion à $name…';
  }

  @override
  String quick_transfer_connected_as(Object role) {
    return 'Connecté (cet appareil est $role)';
  }

  @override
  String get quick_transfer_role_owner => 'expéditeur';

  @override
  String get quick_transfer_role_client => 'destinataire';

  @override
  String get quick_transfer_select_files =>
      'Sélectionnez les fichiers / dossiers à envoyer';

  @override
  String quick_transfer_selected_summary(Object count, Object size) {
    return '$count éléments, $size au total';
  }

  @override
  String get quick_transfer_begin_send => 'Démarrer l\'envoi';

  @override
  String quick_transfer_incoming(Object name) {
    return 'Demande d’envoi entrante de $name';
  }

  @override
  String quick_transfer_incoming_files(Object count, Object size) {
    return '$count fichiers, $size';
  }

  @override
  String get quick_transfer_accept => 'Accepter';

  @override
  String get quick_transfer_reject => 'Refuser';

  @override
  String get quick_transfer_sending => 'Envoi en cours…';

  @override
  String get quick_transfer_receiving => 'Réception en cours…';

  @override
  String get quick_transfer_complete => 'Transfert terminé';

  @override
  String get quick_transfer_waiting_peer =>
      'En attente de la connexion de l\'autre appareil…';

  @override
  String get quick_transfer_connected_waiting_files =>
      'Connecté. En attente de l\'envoi des fichiers par l\'expéditeur…';

  @override
  String get quick_transfer_permission_why =>
      'Le scan WiFi Direct nécessite l\'autorisation de localisation/appareils à proximité. Votre position n\'est pas collectée.';

  @override
  String get quick_transfer_permission_required =>
      'Quick Transfer nécessite la permission de localisation / d\'appareils à proximité pour découvrir les appareils';

  @override
  String get quick_transfer_not_supported =>
      'Cet appareil ne prend pas en charge le transfert rapide WiFi Direct';

  @override
  String get quick_transfer_disconnect => 'Déconnecter';

  @override
  String get quick_transfer_cancel => 'Annuler';

  @override
  String get quick_transfer_save_to => 'Enregistrer sous';

  @override
  String get quick_transfer_send_mode => 'Envoyer';

  @override
  String get quick_transfer_receive_mode => 'Recevoir';

  @override
  String get quick_transfer_device_name => 'Cet appareil';

  @override
  String get quick_transfer_retry => 'Réessayer';

  @override
  String get quick_transfer_permission_grant => 'Autoriser et continuer';

  @override
  String get quick_transfer_open_settings => 'Ouvrir les paramètres';

  @override
  String get quick_transfer_wifi_required =>
      'Veuillez activer le WLAN (WiFi). Le transfert rapide nécessite WiFi Direct.';

  @override
  String get quick_transfer_create_group_failed =>
      'Échec de l\'établissement de la connexion. Veuillez activer le WLAN et accorder les autorisations.';

  @override
  String get quick_transfer_receive_path => 'Chemin de réception';

  @override
  String get quick_transfer_change_path => 'Modifier';

  @override
  String get quick_transfer_back => 'Retour';

  @override
  String get quick_transfer_send_button => 'Envoyer';

  @override
  String get quick_transfer_receive_button => 'Recevoir';

  @override
  String get quick_transfer_open_location => 'Ouvrir l\'emplacement du fichier';

  @override
  String get quick_transfer_receive_complete => 'Réception terminée';

  @override
  String quick_transfer_files_saved_to(Object path) {
    return 'Fichiers enregistrés dans $path';
  }

  @override
  String get quick_transfer_connect_btn => 'Se connecter';

  @override
  String get quick_transfer_connected_btn => 'Connecté';

  @override
  String get quick_transfer_forget_device => 'Retirer l\'appareil';

  @override
  String get quick_transfer_peer_unreachable =>
      'Impossible de se connecter à cet appareil. Assurez-vous que l\'autre partie a ouvert le transfert rapide et est à proximité.';

  @override
  String get quick_transfer_available_peers => 'Appareils disponibles';

  @override
  String quick_transfer_selected_count(Object count) {
    return '$count sélectionné(s)';
  }

  @override
  String get changelog_v1133_new_1 =>
      'Transfert rapide (LAN) : modes d\'envoi/réception indépendants, détection radar des appareils à proximité, états de connexion, confirmation avant transfert, ouverture en un toucher dans le navigateur de l\'application après réception, avec indications de permissions. Entièrement localisé en 10 langues.';

  @override
  String get changelog_v1133_new_2 =>
      'Bascule de visibilité des libellés d\'icônes de catégorie.';

  @override
  String get changelog_v1133_new_3 => 'Thème AMOLED pleine page en noir pur.';

  @override
  String get changelog_v1133_new_4 =>
      'Lecture en arrière-plan sans mise en veille (liste blanche d\'optimisation batterie + verrou de réveil).';

  @override
  String get changelog_v1133_new_5 =>
      'Éditeur d\'images : dimensions physiques (mm + DPI), modèles prédéfinis (photo d\'identité / passeport / visa US), limite de taille de fichier.';

  @override
  String get changelog_v1133_new_6 =>
      'Égaliseur audio avec 5 préréglages (Origine / Voix HD / Graves / Live / Jazz).';

  @override
  String get changelog_v1133_new_7 =>
      'Lecteur vidéo : sélection intégrée de plusieurs pistes audio/sous-titres ; optimisation des gestes (double-tap pour pause/lecture, appui long pour la vitesse, glisser gauche/droite pour avancer/reculer).';

  @override
  String get changelog_v1133_new_8 =>
      'Tiroir / Raccourcis personnalisés : ajout de l\'entrée Transfert rapide.';

  @override
  String get changelog_v1133_opt_1 =>
      'Visionneuse d\'images : barre d\'information supérieure reconstruite (dimensions/temps/format/taille/EXIF), rotation modifiée en simple aperçu (sans enregistrement), affichage EXIF en direct, titre du nom de fichier restauré.';

  @override
  String get changelog_v1133_opt_2 =>
      'Lecteur vidéo : disposition/ordre des boutons inférieurs, correction du débordement en portrait, rotation automatique en paysage du système, échelle (remplissage écran / cover), correction des bandes noires caméra en paysage plein écran.';

  @override
  String get changelog_v1133_opt_3 =>
      'Lecteur audio : le changement de préréglage de l\'égaliseur prend effet, distorsion graves/voix corrigée.';

  @override
  String get changelog_v1133_opt_4 =>
      'Volume vidéo : le curseur du lecteur se synchronise désormais en temps réel avec le volume multimédia du système.';

  @override
  String get changelog_v1133_opt_5 =>
      'Mode de lecture audio : désormais conservé après redémarrage de l\'application.';

  @override
  String get changelog_v1133_opt_6 =>
      'Édition d\'images : correction du ratio de recadrage (carré / 4:3 / 3:4 / photo d\'identité).';

  @override
  String get changelog_v1133_fix_1 =>
      'Éditeur de texte : le message d\'erreur codé en dur lors de l\'ouverture de fichiers inconnus via « Ouvrir comme texte » est désormais localisé.';

  @override
  String get changelog_v1133_fix_2 =>
      'Paroles sur le bureau : le Toast chinois codé en dur pour les permissions est désormais localisé.';

  @override
  String get changelog_v1133_fix_3 =>
      'Sélecteur de répertoire : le bouton chinois codé en dur « Épingler la sélection » est désormais localisé.';

  @override
  String get changelog_v1133_fix_4 =>
      'Répertoires restreints (Android/data | obb) : correction des erreurs de copie vers le local/distant (seconde correction).';

  @override
  String get changelog_v1133_fix_5 =>
      'Menu contextuel (appui long) : structure d\'affichage de la v1.1.32 restaurée avec fond à contraste élevé et contour.';

  @override
  String get changelog_v1134_fix_1 =>
      'Fixed the app UI freezing when Web Sharing was accessed by another device — the whole-storage scan is now asynchronous and no longer blocks the UI thread.';

  @override
  String get changelog_v1134_fix_2 =>
      'Fixed FTP failing to connect or picking the wrong network interface — local IP selection now prefers wlan/eth and skips Docker/VPN/virtual adapters.';

  @override
  String get changelog_v1134_fix_3 =>
      'FTP sharing now supports a custom port — configurable and persisted in settings, with live apply and auto-restart of the listener while running.';

  @override
  String get changelog_v1134_fix_4 =>
      'Fixed FTP control-port binding & PASV: the control port is now bound to the concrete LAN IP and PASV resolution is simplified, fixing connection failures behind VPN/proxy.';

  @override
  String get changelog_v1134_fix_5 =>
      'Added an \'FTP server stopped\' notification that replaces the previous incorrect \'port changed / not active\' message when the server stops.';

  @override
  String get changelog_v1134_fix_6 =>
      'Text editor save/save-as merged into a single Save button that opens a menu to choose Save or Save As.';

  @override
  String get changelog_v1134_new_1 =>
      'Added a Toolbox entry on the Categories page.';

  @override
  String get changelog_v1134_new_2 =>
      'Consolidated the Encrypted Vault, Wake-on-LAN, and Quick Transfer into the Toolbox for centralized access.';

  @override
  String get changelog_v1134_new_3 =>
      'Quick Transfer now remembers connected devices — reconnect with one tap next time, and remove a remembered device individually from the list.';

  @override
  String get changelog_v1134_opt_1 =>
      'Quick Transfer is now symmetric — after connecting, either side can initiate sending; the send/receive mode toggle and top switch button were removed.';

  @override
  String get changelog_v1134_opt_2 =>
      'Quick Transfer UI fully refreshed — section cards, device-row cards, icon badges, filled selection boxes, and a circular progress badge for a more unified look.';

  @override
  String get changelog_v1134_opt_3 =>
      'Quick Transfer main screen tightened — reduced card padding and spacing to minimize first-screen scrolling so the radar/device list is visible immediately.';

  @override
  String get ftp_server_stopped => 'Serveur FTP arrêté';

  @override
  String get cat_toolbox => 'Boîte à outils';

  @override
  String get cat_toolbox_desc => 'Outils';

  @override
  String quick_transfer_waiting_for_x(Object name) {
    return 'En attente que $name appuie sur Connecter…';
  }

  @override
  String get quick_transfer_ask_peer_connect =>
      'Demandez à l\'autre appareil d\'appuyer également sur le bouton Connecter de cet appareil dans Quick Transfer';

  @override
  String get ui_scan_shares => 'Analyser les partages';

  @override
  String get ui_scanning_shares => 'Analyse des partages…';

  @override
  String get ui_select_share_to_fill =>
      'Appuyez sur un nom de partage pour le saisir';

  @override
  String get ui_no_shares_found => 'Aucun partage trouvé';

  @override
  String get ui_anonymous_login => 'Connexion anonyme';

  @override
  String ui_share_scan_failed(Object error) {
    return 'Échec de l\'analyse des partages : $error';
  }

  @override
  String get ui_scan_lan_devices => 'Scanner les appareils du réseau';

  @override
  String get ui_scanning_lan => 'Scan des appareils du réseau…';

  @override
  String get ui_lan_no_devices => 'Aucun appareil SMB trouvé sur le réseau';

  @override
  String get ui_lan_scan_hint =>
      'Appuyez sur un appareil pour remplir son adresse et son nom de partage';

  @override
  String get ui_lan_no_server_devices =>
      'Aucun serveur de fichiers trouvé sur le réseau local';

  @override
  String ui_lan_scan_failed(Object error) {
    return 'Échec du scan des appareils du réseau : $error';
  }

  @override
  String get ui_lan_tap_to_fill =>
      'Appuyez sur un appareil pour remplir son adresse et son port';

  @override
  String get ui_enter_host_first =>
      'Saisissez d\'abord l\'adresse et le port de l\'hôte';

  @override
  String get vault_enter_password =>
      'Saisissez le mot de passe pour déverrouiller';

  @override
  String get vault_set_password => 'Définir un mot de passe';

  @override
  String get vault_confirm_password => 'Saisissez à nouveau pour confirmer';

  @override
  String get vault_pins_mismatch => 'Les mots de passe ne correspondent pas';

  @override
  String get vault_incorrect_password => 'Mot de passe incorrect';

  @override
  String get vault_password_set => 'Mot de passe défini';

  @override
  String get vault_next => 'Suivant';

  @override
  String get vault_unlock => 'Déverrouiller';

  @override
  String get vault_use_keypad => 'Utiliser le clavier numérique';

  @override
  String get vault_use_text_input => 'Utiliser alphanumérique';

  @override
  String get vault_fingerprint => 'Déverrouiller avec l\'empreinte';

  @override
  String get vault_fingerprint_failed =>
      'Échec de l\'authentification par empreinte';

  @override
  String get vault_min_length =>
      'Le mot de passe doit comporter au moins 4 caractères';

  @override
  String get vault_pwd_alphanumeric =>
      'Mot de passe (lettres, chiffres ou symboles)';

  @override
  String get vault_enable_fingerprint =>
      'Activer le déverrouillage par empreinte';

  @override
  String get vault_biometric_desc =>
      'Utilisez votre empreinte pour déverrouiller le coffre rapidement';

  @override
  String get vault_export_backup => 'Exporter la sauvegarde';

  @override
  String get vault_export_backup_desc =>
      'Exporter une sauvegarde chiffrée du coffre (.zip)';

  @override
  String get vault_import_backup => 'Importer la sauvegarde';

  @override
  String get vault_backup_restore => 'Sauvegarde / Restauration';

  @override
  String get vault_import_backup_desc =>
      'Restaurer le coffre à partir d\'une sauvegarde (.zip)';

  @override
  String get vault_uninstall_warning_title =>
      'Avertissement de désinstallation';

  @override
  String get vault_uninstall_warning =>
      'La désinstallation de l\'application efface le chiffrement en bac à sable. Exportez une sauvegarde d\'abord.';

  @override
  String get vault_backup_exported => 'Sauvegarde exportée vers';

  @override
  String get vault_backup_imported => 'Éléments importés';

  @override
  String get vault_export_failed => 'Échec de l\'exportation de la sauvegarde';

  @override
  String get vault_import_failed => 'Échec de l\'importation de la sauvegarde';

  @override
  String get ui_font_size => 'Police';

  @override
  String get ui_line_width => 'Épaisseur';

  @override
  String archive_open_failed_with_reason(String e) {
    return 'Impossible d\'ouvrir : $e';
  }

  @override
  String archive_extract_failed_with_reason(String e) {
    return 'Échec de l\'extraction : $e';
  }

  @override
  String get archive_unsupported_format =>
      'Le fichier est vide ou ne peut pas être décompressé (il est peut-être trop volumineux, corrompu ou utilise un format non pris en charge)';

  @override
  String get vault_export_backup_confirm =>
      'La sauvegarde sera enregistrée à l\'emplacement suivant :';

  @override
  String get vault_import_only_zip =>
      'Seuls les fichiers de sauvegarde .zip sont pris en charge';

  @override
  String get vault_import_password_hint =>
      'Cette sauvegarde utilise un mot de passe différent. Déverrouillez à nouveau le coffre avec le mot de passe utilisé lors de sa création';

  @override
  String get vault_open_backup_location =>
      'Ouvrir le dossier où la sauvegarde est enregistrée ?';

  @override
  String get open_file => 'Open';

  @override
  String get open_in_location => 'Open file location';

  @override
  String get open_with_title => 'Open with';

  @override
  String get open_with_no_apps =>
      'Aucune application trouvée pour ouvrir ce fichier';

  @override
  String get share_permission_title => 'Permission required';

  @override
  String get share_permission_message =>
      'ZenFile does not have permission to access this file. Please share it again or grant permission and retry.';

  @override
  String get qqGroup => 'Groupe QQ: 792408214';

  @override
  String get emailCopied => 'E-mail copié dans le presse-papiers';

  @override
  String get vt_scanning =>
      'Analyse VirusTotal en cours (recherche par hash)...';

  @override
  String get vt_uploading =>
      'Envoi vers VirusTotal et attente de l’analyse, environ 1-2 minutes...';

  @override
  String get vt_safe_title => 'Résultat de l’analyse : sûr';

  @override
  String get vt_risk_title => 'Résultat de l’analyse : risque détecté';

  @override
  String get vt_unknown_title => 'Résultat de l’analyse : non référencé';

  @override
  String vt_malicious_count(Object n) {
    return 'Moteurs malveillants : $n';
  }

  @override
  String vt_suspicious_count(Object n) {
    return 'Moteurs suspects : $n';
  }

  @override
  String vt_harmless_count(Object n) {
    return 'Moteurs inoffensifs : $n';
  }

  @override
  String vt_undetected_count(Object n) {
    return 'Moteurs sans détection : $n';
  }

  @override
  String get vt_not_found_msg =>
      'Ce fichier n’est pas encore référencé dans VirusTotal. Vous pouvez l’envoyer pour une analyse complète ou ignorer et continuer l’installation.';

  @override
  String vt_scan_failed(Object error) {
    return 'Échec de l’analyse : $error';
  }

  @override
  String get vt_no_key_msg =>
      'Aucune clé API VirusTotal configurée. Analyse ignorée et installation directe. Configurez la clé dans les paramètres pour activer l’analyse avant installation.';

  @override
  String get vt_continue_install => 'Installer quand même';

  @override
  String get vt_upload_scan => 'Envoyer pour analyse complète';

  @override
  String get vt_open_report => 'Voir le rapport complet';

  @override
  String get vt_apikey_title => 'Clé API VirusTotal';

  @override
  String get vt_apikey_subtitle =>
      'Analyser les APK avant installation (clé gratuite sur virustotal.com)';

  @override
  String get vt_apikey_dialog_title => 'Configurer la clé API VirusTotal';

  @override
  String get vt_apikey_hint =>
      'Collez votre clé API (gratuit : 4 requêtes/min)';

  @override
  String get vt_save => 'Enregistrer';

  @override
  String get vt_key_saved => 'Clé API VirusTotal enregistrée';

  @override
  String get vt_key_invalid => 'Clé API invalide, vérifiez et réessayez';

  @override
  String vt_key_masked(Object mask) {
    return 'Configurée ($mask)';
  }

  @override
  String get vt_scan_before_install => 'Analyse APK par VirusTotal...';

  @override
  String get vt_skip => 'Ignorer';

  @override
  String get vt_retry => 'Réessayer';

  @override
  String get vt_cancel => 'Annuler';

  @override
  String get vt_analyzing => 'Attente des résultats VirusTotal...';

  @override
  String get vt_settings_title =>
      'Analyse de sécurité à l’installation des APK';

  @override
  String get vt_settings_subtitle =>
      'Détecte automatiquement les logiciels malveillants avant l’installation des APK (via VirusTotal)';

  @override
  String get vt_what_is_title => 'Qu’est-ce que c’est ?';

  @override
  String get vt_what_is_desc =>
      'Une fois activé, les fichiers sont automatiquement analysés par VirusTotal à la recherche de logiciels malveillants avant l’installation d’un APK. Sans clé API, l’installation fonctionne comme avant et n’est pas affectée.';

  @override
  String get vt_api_key_label => 'Clé API';

  @override
  String get vt_current_key_configured => 'Configurée';

  @override
  String get vt_not_configured => 'Non configurée';

  @override
  String get vt_api_key_hint => 'Collez votre clé API VirusTotal';

  @override
  String get vt_save_key => 'Enregistrer et vérifier';

  @override
  String get vt_how_to_get_title => 'Comment obtenir une clé API ?';

  @override
  String get vt_step_1 =>
      '1. Ouvrez virustotal.com et connectez-vous (inscription gratuite avec un compte Google)';

  @override
  String get vt_step_2 =>
      '2. Appuyez sur votre avatar en haut à droite, puis sélectionnez « API key »';

  @override
  String get vt_step_3 =>
      '3. Appuyez sur l’icône de copie pour copier votre clé API';

  @override
  String get vt_step_4 =>
      '4. Revenez sur cette page et collez-la dans le champ ci-dessus';

  @override
  String get vt_step_5 =>
      '5. Appuyez sur « Enregistrer et vérifier » ; une clé invalide sera signalée';

  @override
  String get vt_open_vt => 'Ouvrir le site';

  @override
  String get vt_limit_note =>
      'Limite du compte gratuit : 4 requêtes/minute, suffisant pour les analyses d’installation quotidiennes.';

  @override
  String get vt_privacy_note =>
      'Note de confidentialité : par défaut, seul le hachage du fichier est envoyé pour la recherche, pas le fichier lui-même ; les fichiers ne sont envoyés que lorsque vous choisissez activement « Envoyer pour analyse complète ».';

  @override
  String get vt_silent_install => 'Installation silencieuse';

  @override
  String get vt_silent_install_ready =>
      'Accès Root ou Shizuku détecté — les installations se poursuivent sans confirmation';

  @override
  String get vt_silent_install_requires =>
      'Nécessite une autorisation Root ou Shizuku pour activer';

  @override
  String get vt_install_success => 'Installation réussie';

  @override
  String get vt_keep_apk => 'Conserver l\'APK après installation';

  @override
  String get vt_keep_apk_desc =>
      'Créer une copie temporaire avant l\'installation pour empêcher le programme d\'installation système de supprimer l\'APK source';

  @override
  String get apk_open_mode_title => 'Méthode d\'ouverture des APK';

  @override
  String get apk_open_mode_desc =>
      'Utilise le sélecteur système pour ouvrir les APK afin que des installateurs tiers comme InstallerX les prennent en charge ; si désactivé, l\'installateur intégré est utilisé.';

  @override
  String get vt_install => 'Installer';

  @override
  String get vt_direct_install => 'Installer directement';

  @override
  String get biometric_verify_hint => 'Vérifiez votre empreinte pour continuer';

  @override
  String get biometric_reason_vault =>
      'Vérifiez votre empreinte pour déverrouiller le coffre';

  @override
  String get biometric_reason_remote_guard =>
      'Vérifiez votre empreinte pour passer la Protection distante';

  @override
  String get biometric_reason_app_lock =>
      'Vérifiez votre empreinte pour accéder à l\'application';

  @override
  String get vt_install_settings_title => 'Paramètres d\'installation APK';

  @override
  String get vt_install_settings_subtitle =>
      'Installation silencieuse, conserver l\'installateur, analyse de sécurité';

  @override
  String get ui_noise_filter_images_subtitle =>
      'Masquer les icônes et mini-images (<30 Ko)';

  @override
  String get ui_noise_filter_videos_subtitle =>
      'Masquer clips courts et fragments (<1 Mo)';

  @override
  String get ui_noise_filter_screenshots_subtitle =>
      'Masquer les icônes de notification/raccourci (<5 Ko)';

  @override
  String get ui_noise_filter_audios_subtitle =>
      'Masquer effets, alertes et enregistrements (<60s)';

  @override
  String get ui_noise_filter_documents_subtitle =>
      'Masquer les documents vides ou endommagés (0 Ko)';

  @override
  String get ui_noise_filter_archives_subtitle =>
      'Masquer archives vides ou endommagées (<100 o)';

  @override
  String get ui_noise_filter_downloads_subtitle =>
      'Masquer téléchargements vides ou endommagés (0 Ko)';

  @override
  String get ui_noise_filter_apks_subtitle =>
      'Masquer les APK endommagés ou trop petits (<100 Ko)';

  @override
  String get ui_media_filter_title => 'Paramètres du Filtre';

  @override
  String get ui_media_filter_description =>
      'Personnaliser les conditions de filtrage des fichiers pour cette catégorie';

  @override
  String get ui_media_filter_master_switch => 'Activer le Filtre Intelligent';

  @override
  String get ui_media_filter_master_hint =>
      'Lorsqu\'activé, les petits fichiers, courtes vidéos/audios et autres bruits seront filtrés selon les règles ci-dessous';

  @override
  String get ui_media_filter_rules => 'Règles de Filtre';

  @override
  String get ui_media_filter_restore_default => 'Réinitialiser';

  @override
  String get ui_category_settings_title => 'Paramètres de catégorie';

  @override
  String get ui_category_settings_description =>
      'Gérer les règles de filtrage et les emplacements d\'analyse de cette catégorie';

  @override
  String get ui_excluded_folders_title => 'Blocked folders';

  @override
  String get ui_excluded_folders_empty =>
      'No blocked folders yet. After adding, this category will no longer scan files in that folder';

  @override
  String get ui_add_excluded_folder => 'Add blocked folder';

  @override
  String get ui_remove_excluded_folder => 'Remove block';

  @override
  String get vt_extracting => 'Extraction…';

  @override
  String get vt_no_apk_in_bundle =>
      'Aucun APK installable trouvé dans le bundle';

  @override
  String get vt_split_installer_launch_failed =>
      'Impossible de lancer l\'installateur d\'APK fractionnés';

  @override
  String get vt_extract_failed => 'Échec de l\'extraction du paquet : ';

  @override
  String get vt_open_report_failed => 'Impossible d\'ouvrir le lien du rapport';

  @override
  String get vt_silent_fallback =>
      'Installation silencieuse tentée mais sans permission ; installation par le programme système';

  @override
  String get ui_nav_back => 'Retour';

  @override
  String get ui_nav_forward => 'Suivant';

  @override
  String get ui_custom_theme => 'Personnalisé';

  @override
  String get ui_preset_colors => 'Couleurs prédéfinies';

  @override
  String get crypt_settings_title => 'Configuration du mot de passe';

  @override
  String get vault_config_password => 'Configuration du mot de passe';

  @override
  String get ui_playback_resume_group => 'Lecture et reprise';

  @override
  String get ui_show_player_controller_desc =>
      'Afficher la barre de reprise en haut de la liste';

  @override
  String get ui_remember_playback_position =>
      'Mémoriser la position de lecture';

  @override
  String get ui_remember_playback_position_desc =>
      'Désactivé, la position n’est pas mémorisée mais le dernier fichier lu est conservé (lecture depuis le début)';

  @override
  String get dual_host_test_direct => 'Direct';

  @override
  String get dual_host_test_fallback => 'Secours';

  @override
  String get transfer_mode_title => 'Transfert simultané de fichiers';

  @override
  String get transfer_mode_desc =>
      'Une fois activé, plusieurs fichiers sont envoyés simultanément pour une vitesse maximale ; une fois désactivé, ils sont envoyés un par un et chacun est immédiatement enregistré, afin que les fichiers terminés surviennent à une coupure (idéal en données mobiles / tunnel VPN)';

  @override
  String get more_transfer_short => 'Simultané';

  @override
  String get more_summary_none => 'Aucun';

  @override
  String get multi_thread_title => 'Transfert multi-thread';

  @override
  String get multi_thread_desc =>
      'Divise un seul gros fichier en segments et le télécharge via des connexions parallèles ; plus rapide en cas de latence élevée ou de limitation par connexion. WebDAV/FTP reviennent à une seule connexion si le découpage n’est pas pris en charge.';

  @override
  String get multi_thread_short => 'Multi-thread';

  @override
  String get remote_download_progress => 'Téléchargement vers le cache local';

  @override
  String get dual_host_title => 'Double route (accès distant)';

  @override
  String get dual_host_desc =>
      'L\'adresse primaire se connecte directement via le réseau local (LAN). Si elle est injoignable dans les 1,2 s, ZenFile bascule automatiquement vers l\'adresse de secours ci-dessous';

  @override
  String get dual_host_fallback_host =>
      'Adresse distante de secours (ex. IP Tailscale)';

  @override
  String get dual_host_fallback_port => 'Port de secours';

  @override
  String get dual_host_use_proxy =>
      'Utiliser un proxy SOCKS5 pour l\'adresse de secours';

  @override
  String get dual_host_route_indicator =>
      'Afficher l\'indicateur d\'état de la route';

  @override
  String get dual_host_route_indicator_desc =>
      'L\'indicateur d\'état de connexion s\'affiche dans la barre de navigation sur l\'icône de la connexion double créée : maison verte (LAN), tunnel bleu (SOCKS5), recherche jaune (aucune connexion).';

  @override
  String get dual_host_vpn_indicator =>
      'Afficher le badge VPN quand un VPN système est actif';

  @override
  String get dual_host_vpn_indicator_desc =>
      'Badge VPN compact en haut à gauche de l\'icône de connexion';

  @override
  String get dual_host_ping_interval => 'Intervalle de sondage du NAS';

  @override
  String get dual_host_seconds => 's';

  @override
  String get remote_shortcut_pin_title => 'Ajouter à l\'écran d\'accueil';

  @override
  String remote_shortcut_pin_sent(String name) {
    return 'Demande de raccourci pour « $name » envoyée à l\'écran d\'accueil';
  }

  @override
  String get remote_intent_dialog_title =>
      'Intent d\'automatisation (MacroDroid)';

  @override
  String get remote_intent_dialog_body_intent =>
      '1. Utilisez l\'action « Envoyer un Intent » :\n• Cible : Activity\n• Paquet et classe : laisser vide\n• Extras — type « Chaîne » :';

  @override
  String get remote_intent_dialog_body_url => '2. Ou via « Ouvrir une URL » :';

  @override
  String get remote_intent_label_action => 'Action (action)';

  @override
  String get remote_intent_label_conn_id =>
      'Extra 1 : connection_id (nom ou ID)';

  @override
  String get remote_intent_label_remote_path =>
      'Extra 2 : remote_path (chemin du dossier cible)';

  @override
  String get remote_intent_label_uri => 'Lien URI';

  @override
  String remote_shortcut_open_failed(String name, String error) {
    return 'Impossible d\'ouvrir $name : $error';
  }

  @override
  String get cl211_features => 'Nouveautés';

  @override
  String get cl211_feat_1 =>
      'Icône d\'application avec votre propre image : Paramètres → Apparence et thème → Icône d\'application. Après avoir choisi une image, vous pouvez l\'ajouter à l\'écran d\'accueil en tant que raccourci ou widget 1×1. Correction également du cas où il indiquait « ajouté » sans rien ajouter ; si votre lanceur bloque les raccourcis, utilisez le widget.';

  @override
  String get cl211_feat_2 =>
      'La confirmation de suppression peut désormais être désactivée : la boîte de dialogue de suppression comporte une case « Ne plus demander », et dans Paramètres → Opérations et visionneuses de fichiers se trouve un interrupteur « Confirmer avant de supprimer ».';

  @override
  String get cl211_ui => 'Interface et interaction';

  @override
  String get cl211_ui_1 =>
      'Toutes les boîtes de progression utilisent désormais un double anneau : l\'extérieur pour la progression globale, l\'intérieur vert pour le fichier en cours. Couvre copier/couper, compresser/extraire, chiffrer/déchiffrer, import et restauration du coffre, et la sauvegarde par catégorie.';

  @override
  String get cl211_ui_2 =>
      'Les commandes de lecture vidéo sont plus petites et déplacées vers le bas, juste au-dessus de la barre de progression, elles ne cachent donc plus le centre de l\'image.';

  @override
  String get cl211_ui_3 =>
      'La liste de chiffrement sur place du coffre dispose désormais d\'une action « Retirer » : elle masque uniquement l\'entrée, le fichier chiffré sur le disque reste intact.';

  @override
  String get cl211_fixes => 'Corrections';

  @override
  String get cl211_fix_1 =>
      'Correction de l\'écran noir (son uniquement, pas d\'image) lors de la lecture vidéo sur certains appareils, dû à un problème de compatibilité du moteur de rendu introduit en 1.1.42. Le rendu utilise désormais le chemin universellement compatible et bascule automatiquement en décodage logiciel si le décodage matériel échoue.';

  @override
  String get cl211_fix_2 =>
      'Correction de la lecture vidéo distante via SMB / FTP / SFTP qui s\'interrompait toutes les quelques secondes, et de la barre de progression qui revenait au début après un repérage.';

  @override
  String get cl211_fix_3 =>
      'Correction du cas où FTP mettait parfois très longtemps à ouvrir un dossier ou à revenir en arrière.';

  @override
  String get cl211_fix_4 =>
      'Correction de la compression de fichiers volumineux ou nombreux bloquée à 100 % : la compression ZIP est désormais diffusée fichier par fichier, réduisant fortement l\'usage mémoire tout en faisant avancer la progression.';

  @override
  String get cl211_fix_5 =>
      'Correction de l\'affichage par le lecteur de musique de chaque piste comme « FLAC • 24-bit » ; le format réel s\'affiche désormais, ainsi que la profondeur de bits réelle pour les formats sans perte.';

  @override
  String get cl211_fix_6 =>
      'Correction : après la configuration du coffre ou le chiffrement sur place, les fichiers non chiffrés demandaient à tort le mot de passe du coffre.';

  @override
  String get cl211_fix_7 =>
      'Correction de deux messages du coffre : un mot de passe erroné indiquait à tort « définissez d\'abord le mot de passe principal » ; les notifications de résultat de chiffrement/déchiffrement restaient en chinois dans les langues non chinoises.';

  @override
  String get cl212_features => 'Nouveautés';

  @override
  String get cl212_feat_1 =>
      'Méthode d\'ouverture des APK commutables : les Paramètres → Paramètres d\'installation APK ajoutent une « Méthode d\'ouverture des APK » pour choisir entre l\'installateur intégré et le sélecteur système. Avec le sélecteur système, ZenFile n\'intercepte plus l\'ouverture des APK, donc des installateurs tiers comme InstallerX et InstallWithOptions peuvent les prendre en charge — plus besoin d\'appuyer longuement sur chaque fichier pour choisir « Ouvrir avec » lors des installations par lot.';

  @override
  String get cl212_ui => 'Interface et interaction';

  @override
  String get cl212_ui_1 =>
      'Plage « Taille et espacement » élargie : la limite basse du curseur d\'espacement entre cartes passe de 40 % à -50 % ; à 0 % les bordures des cartes se touchent, et les valeurs négatives font chevaucher les bordures des cartes adjacentes en une seule ligne. La valeur par défaut passe aussi à 0 % (les nouvelles installations sont d\'emblée collées ; les réglages existants sont conservés).';

  @override
  String get cl212_ui_2 =>
      'Boîte de dialogue des raccourcis personnalisés : « Forme de l\'icône » et « Colonnes par ligne » sont désormais des listes déroulantes au lieu de boutons côte à côte, pour une disposition plus compacte.';

  @override
  String get cl212_fixes => 'Corrections';

  @override
  String get cl212_fix_1 =>
      'Le déverrouillage par empreinte est maintenant désactivé par défaut : après l\'installation, le déverrouillage par empreinte dans Paramètres → Sécurité reste désactivé jusqu\'à ce que vous l\'activiez, le déverrouillage biométrique n\'étant plus activé automatiquement.';

  @override
  String get cl212_fix_2 =>
      'Correction de l\'impossibilité de reconfigurer la clé API de l\'analyse de sécurité APK : auparavant, une fois la clé enregistrée, désactiver puis réactiver le commutateur ne rouvrait pas la page de configuration. La page s\'ouvre désormais au niveau du commutateur et en appuyant sur la carte.';

  @override
  String get cl212_fix_3 =>
      'Correction de l\'erreur « permission refusée » lors de l\'installation silencieuse même avec Shizuku autorisé : le chemin Shizuku installe désormais via une session PackageInstaller système au lieu de la commande shell interdite sur certains systèmes ; le chemin root ne passe plus de drapeau de rétrogradation inutile.';

  @override
  String get cl213_fixes => 'Corrections de bugs';

  @override
  String get cl213_feat_2 =>
      'Le choix « toujours ouvrir avec » est désormais mémorisé pour les fichiers distants : après avoir choisi cette application ou une application externe, les fichiers du même type s’ouvrent directement sans redemander.';

  @override
  String get cl213_fix_1 =>
      'Corrigé : dans la visionneuse d’images distantes, le balayage ne parcourait que les images déjà téléchargées. Il parcourt désormais les autres images du dossier distant et les télécharge à la demande.';

  @override
  String get cl213_fix_2 =>
      'Corrigé : certains écrans (par ex. la boîte de dialogue de test de connexion) affichaient du chinois en coréen, japonais, allemand, etc. — ces valeurs n’avaient jamais été traduites. Tout est désormais traduit.';

  @override
  String get cl213_fix_3 =>
      'Corrigé : en chinois traditionnel (Taïwan), de nombreux textes s’affichaient en chinois simplifié.';

  @override
  String get cl213_features => 'Navigation distante et messages d’erreur';

  @override
  String get cl213_feat_1 =>
      'Les erreurs des clients distants (FTP / WebDAV / SFTP / SMB) affichent désormais des messages localisés et clairs au lieu d\'exceptions anglaises brutes - par exemple connexion échouée, échec de connexion, expiration, accès refusé, fichier introuvable.';

  @override
  String get remote_err_cancelled => 'Opération annulée';

  @override
  String get remote_err_auth =>
      'Échec de la connexion : nom d\'utilisateur ou mot de passe incorrect. En cas d\'authentification par clé, vérifiez la clé privée et sa phrase de passe.';

  @override
  String get remote_err_not_connected =>
      'Non connecté au serveur. Connectez-vous d\'abord et réessayez.';

  @override
  String get remote_err_not_found =>
      'Le fichier ou le dossier n\'existe pas (il a peut-être été déplacé ou supprimé).';

  @override
  String get remote_err_timeout =>
      'Délai de connexion dépassé : le serveur répond trop lentement ou le réseau est instable. Réessayez plus tard.';

  @override
  String get remote_err_connection =>
      'Impossible de se connecter au serveur : vérifiez l\'adresse, le port, le réseau et que le serveur est démarré.';

  @override
  String get remote_err_reconnect =>
      'La connexion au serveur a été perdue et tente de se reconnecter.';

  @override
  String get remote_err_download =>
      'Échec du téléchargement. Vérifiez le réseau et réessayez.';

  @override
  String get remote_err_upload =>
      'Échec de l\'envoi. Vérifiez le réseau et réessayez.';

  @override
  String get remote_err_delete => 'Échec de la suppression. Réessayez.';

  @override
  String get remote_err_rename => 'Échec du renommage. Réessayez.';

  @override
  String get remote_err_create_dir =>
      'Échec de la création du dossier. Réessayez.';

  @override
  String get remote_err_dir_open =>
      'Impossible d\'ouvrir ce dossier. Assurez-vous que vous y avez accès.';

  @override
  String remote_err_server(Object code) {
    return 'Le serveur a renvoyé une erreur (code d\'état $code). Contactez l\'administrateur du serveur.';
  }

  @override
  String get remote_err_generic => 'Échec de l\'opération. Réessayez.';

  @override
  String get app_icon_add_title => 'Ajouter à l\'écran d\'accueil';

  @override
  String get app_icon_add_body =>
      'Android n\'autorise pas le remplacement de l\'icône de l\'application par une image externe. Utilisez l\'une des options ci-dessous pour placer votre image sur l\'écran d\'accueil :';

  @override
  String get app_icon_add_shortcut => 'Raccourci';

  @override
  String get app_icon_add_shortcut_desc =>
      'Ajoute une icône de lancement avec votre image';

  @override
  String get app_icon_add_widget => 'Widget d\'écran d\'accueil';

  @override
  String get app_icon_add_widget_desc =>
      'Un widget 1×1, compatible avec tous les lanceurs';

  @override
  String get app_icon_add_change_image => 'Changer d\'image';

  @override
  String get app_icon_add_change_image_desc =>
      'Choisir une autre image comme icône';

  @override
  String get app_icon_add_cancelled => 'Non ajouté : annulé';

  @override
  String get app_icon_add_unsupported =>
      'Votre lanceur ne prend pas en charge l\'ajout automatique — appuyez longuement sur l\'écran d\'accueil pour l\'ajouter manuellement';

  @override
  String get vault_encrypt_done => 'Chiffrement réussi';

  @override
  String get vault_decrypt_done => 'Déchiffrement réussi';

  @override
  String vault_encrypt_partial(Object failed, Object success) {
    return 'Chiffrement terminé : $success réussi(s), $failed échoué(s)';
  }

  @override
  String vault_decrypt_partial(Object failed, Object success) {
    return 'Déchiffrement terminé : $success réussi(s), $failed échoué(s)';
  }

  @override
  String get vault_no_encrypted_selected => 'Aucun élément chiffré sélectionné';

  @override
  String vault_decrypt_confirm_multi_desc(Object count) {
    return 'Déchiffrer les $count fichiers sélectionnés ? Ils redeviendront des fichiers normaux après déchiffrement.';
  }

  @override
  String get vault_removed_from_list => 'Retiré de la liste';

  @override
  String get cl210_feat_6 =>
      'Sonomètre : ouvrez-le depuis la boîte à outils ou le menu latéral pour mesurer le bruit ambiant en temps réel, avec la courbe de bruit, l évaluation de l environnement et des indications sur les effets sur l audition.';

  @override
  String get cl210_features => 'Nouveautés';

  @override
  String get cl210_feat_1 =>
      'Lecture vidéo en arrière-plan : une nouvelle entrée poursuit la lecture après la fermeture du lecteur, et la notification permet de lire, mettre en pause et déplacer la position.';

  @override
  String get cl210_feat_2 =>
      'Minuterie d arrêt pour la vidéo : arrête la lecture après 15, 30, 45 ou 60 minutes ; une minuterie réglée peut être annulée à tout moment.';

  @override
  String get cl210_feat_3 =>
      '« Ouvrir avec » pour les dossiers : cette entrée n existait que pour les fichiers ; elle fonctionne désormais en grille, en liste et en double panneau.';

  @override
  String get cl210_feat_4 =>
      'Propriétés partout : le menu à trois points du navigateur, de Récents et des catégories affiche les propriétés des fichiers et des dossiers.';

  @override
  String get cl210_feat_5 =>
      'Le dossier d accueil peut être annulé : un dossier déjà défini comme accueil propose « Annuler comme accueil » dans son menu.';

  @override
  String get cl210_ui => 'Interface et utilisation';

  @override
  String get cl210_ui_1 =>
      'Le menu à trois points devient une grille d icônes : l icône en haut, le libellé en dessous, les libellés longs sur deux lignes, et trois ou quatre colonnes selon le nombre d éléments.';

  @override
  String get cl210_ui_2 =>
      'Les menus du navigateur et des catégories partagent le même ordre ; « Définir comme accueil » occupe la place de « Afficher dans le dossier ».';

  @override
  String get cl210_ui_3 =>
      'Meilleur alignement dans la grille : même si un libellé traduit passe sur deux lignes, les icônes d une rangée restent sur la même ligne horizontale.';

  @override
  String get cl210_ui_4 =>
      'Le bouton à trois points des fichiers et dossiers est désormais vertical, en vues grille, liste et compacte.';

  @override
  String get cl210_ui_5 =>
      'Lecture vidéo améliorée : balayer pour avancer n interrompt plus la lecture, et le bouton de verrouillage se place au centre du bord gauche, toujours visible.';

  @override
  String get cl210_fixes => 'Corrections';

  @override
  String get cl210_fix_1 =>
      'Corrigé : impossible de créer fichiers, dossiers ou archives dans les dossiers restreints Android/data et Android/obb. La stratégie de chemin d écriture a été corrigée et l autorisation est désormais accordée par dossier d application.';

  @override
  String get cl210_fix_2 =>
      'Les échecs de création ne sont plus silencieux : le motif s affiche, et créer directement dans Android/data invite à ouvrir d abord un dossier d application.';

  @override
  String get cl210_fix_3 =>
      'Corrigé : « Épingler en haut » dans le menu de sélection multiple des catégories ne faisait rien (l épinglage était enregistré mais la liste n était pas retriée) ; le libellé correct est « Retirer l épingle ».';

  @override
  String get cl210_fix_4 =>
      'Corrigé : « Annuler comme accueil » ne fonctionnait pas, le réglage n étant pas réellement effacé.';

  @override
  String get cl210_fix_5 =>
      'Corrigé : « Propriétés » ne répondait pas sur certaines pages.';

  @override
  String get cl200_notice =>
      'Changement de version et de nom de paquet (à lire)';

  @override
  String get cl200_notice_1 =>
      'La version passe à 2.0.0 et le nom du paquet (ID d application) change de com.sequl.zenfile à com.sequl.zenfile2. La version 2.0 s installe comme une application distincte et n écrase pas la 1.x.';

  @override
  String get cl200_notice_2 =>
      'Raison : l architecture de chiffrement du coffre a été repensée et n est plus compatible avec les données des anciennes versions. Un nouveau nom de paquet permet aux deux versions de cohabiter et évite qu une installation par-dessus ne détruise vos anciennes données.';

  @override
  String get cl200_notice_3 =>
      'Faites d abord votre propre sauvegarde : dans l ancienne version ouvrez « Coffre → Sauvegarde / Restauration → Exporter », puis dans la nouvelle « Coffre → Sauvegarde / Restauration → Importer ».';

  @override
  String get cl200_notice_4 =>
      'Ne désinstallez l ancienne version qu après avoir vérifié que tout est complet dans la nouvelle. Les fichiers chiffrés en bac à sable se trouvent dans le répertoire privé de l application et sont supprimés à la désinstallation : ne désinstallez jamais en premier.';

  @override
  String get cl200_notice_5 =>
      'Le nom du paquet ayant changé, les autorisations accordées par paquet comme Shizuku doivent être accordées à nouveau dans la nouvelle version.';

  @override
  String get cl200_vault => 'Coffre-fort';

  @override
  String get cl200_vault_1 =>
      'Plusieurs profils de mot de passe : vous pouvez associer un profil différent à chaque dossier. Le chiffrement et le déchiffrement ont lieu entièrement sur l appareil et le mot de passe principal ainsi que le sel n en sortent jamais.';

  @override
  String get cl200_vault_2 =>
      'Dossiers chiffrés distants : associez directement un dossier rclone crypt de votre cloud ; il est déchiffré sur l appareil et listé avec des noms lisibles, avec lecture en continu de l audio et de la vidéo et sans télécharger le fichier entier.';

  @override
  String get cl200_vault_3 =>
      'Chiffrement sur place : les fichiers sont chiffrés là où ils se trouvent, l emplacement et la structure des dossiers ne changent pas. Le navigateur affiche un badge cadenas et les autres applications ne voient que des noms chiffrés.';

  @override
  String get cl200_vault_4 =>
      'Page d aide : le badge « Activé » en haut à droite du coffre est remplacé par un bouton « Aide » qui présente les points forts, les opérations de base et la compatibilité.';

  @override
  String get cl200_settings => 'Changements dans les paramètres';

  @override
  String get cl200_settings_1 =>
      'Les paramètres de sécurité qui se trouvaient sur la page d accueil du coffre ont été déplacés vers la page « Paramètres ».';

  @override
  String get cl200_fixes => 'Corrections et améliorations';

  @override
  String get cl200_fix_1 =>
      'Corrigé : dans le navigateur, tous les fichiers d un dossier chiffré distant affichaient l icône de format inconnu.';

  @override
  String get cl200_fix_2 =>
      'Corrigé : l audio et la vidéo chiffrés à distance ne pouvaient pas être lus en continu et les images ne s affichaient pas, ce qui se produisait lorsqu un service cloud n indique pas la taille et que la taille déchiffrée tombait à 0.';

  @override
  String get cl200_fix_3 =>
      'Corrigé : les miniatures ne se chargeaient jamais dans les dossiers chiffrés distants.';

  @override
  String get cl200_fix_4 =>
      'Performances de lecture en continu améliorées grâce à la suppression d une requête réseau inutile par bloc : la lecture et le déplacement dans les médias chiffrés à distance sont bien plus fluides.';

  @override
  String get vault_help => 'Aide';

  @override
  String get vault_help_title => 'Aide du coffre-fort';

  @override
  String get vault_help_intro =>
      'Le coffre utilise le même format crypt que rclone. Le chiffrement et le déchiffrement ont lieu entièrement sur l appareil et la clé n en sort jamais.';

  @override
  String get vault_help_highlights => 'Points forts';

  @override
  String get vault_help_hl1_title => 'Chiffrement zéro connaissance';

  @override
  String get vault_help_hl1_desc =>
      'Le mot de passe principal et le sel restent sur l appareil : aucun service cloud ni tiers ne peut déchiffrer vos fichiers.';

  @override
  String get vault_help_hl2_title => 'Compatible rclone et OpenList';

  @override
  String get vault_help_hl2_desc =>
      'Le format crypt est identique, rclone sur ordinateur peut donc déchiffrer exactement les mêmes fichiers.';

  @override
  String get vault_help_hl3_title =>
      'Plusieurs mots de passe, lecture à distance';

  @override
  String get vault_help_hl3_desc =>
      'Associez un profil différent à chaque dossier et parcourez ou lisez les dossiers chiffrés distants sans tout télécharger.';

  @override
  String get vault_help_basics => 'Opérations de base';

  @override
  String get vault_help_b1_title =>
      '1. Définir d abord le mot de passe principal';

  @override
  String get vault_help_b1_desc =>
      'Configurez le mot de passe principal et le sel dans « Profils de mot de passe » et retenez-les : ils sont indépendants du code de déverrouillage.';

  @override
  String get vault_help_b2_title => '2. Chiffrer des fichiers';

  @override
  String get vault_help_b2_desc =>
      'Sélectionnez les fichiers dans le navigateur, touchez Chiffrer, puis choisissez chiffrement sur place ou en bac à sable.';

  @override
  String get vault_help_b3_title => '3. Consulter et ouvrir';

  @override
  String get vault_help_b3_desc =>
      'Les éléments chiffrés sont listés dans le coffre ; les toucher les déchiffre temporairement pour l aperçu.';

  @override
  String get vault_help_b4_title => '4. Déchiffrer';

  @override
  String get vault_help_b4_desc =>
      'Sélectionnez un élément et touchez Déchiffrer pour le restaurer en fichier normal à son emplacement d origine.';

  @override
  String get vault_help_b5_title => '5. Sauvegarder et restaurer';

  @override
  String get vault_help_b5_desc =>
      'Exportez depuis « Sauvegarde / Restauration » une sauvegarde contenant vos profils avant de désinstaller l application.';

  @override
  String get vault_help_compat => 'Compatibilité';

  @override
  String get vault_help_c1_title => 'Format de chiffrement';

  @override
  String get vault_help_c1_desc =>
      'Le contenu utilise XSalsa20-Poly1305 ; les noms sont chiffrés par EME puis encodés en base32/base64, avec suffixe .bin facultatif.';

  @override
  String get vault_help_c2_title => 'Cloud et synchronisation';

  @override
  String get vault_help_c2_desc =>
      'Le texte chiffré se synchronise avec n importe quel cloud ou outil ; le serveur ne voit que du chiffré, jamais les vrais noms.';

  @override
  String get vault_help_c3_title => 'Limites connues';

  @override
  String get vault_help_c3_desc =>
      'Les noms chiffrés sont bien plus longs et les noms très longs peuvent échouer ; renommez uniquement dans l application, modifier le nom chiffré le rend indéchiffrable.';

  @override
  String get vault_help_inplace => 'Chiffrement sur place';

  @override
  String get vault_help_inplace_intro =>
      'Le chiffrement sur place chiffre les fichiers là où ils se trouvent : contenu et nom deviennent du texte chiffré et le fichier reste dans son dossier d origine au lieu d entrer dans le répertoire privé du coffre.';

  @override
  String get vault_help_ip1_title => 'Lien avec le dossier d origine';

  @override
  String get vault_help_ip1_desc =>
      'L emplacement et la structure des dossiers ne changent pas ; les fichiers chiffrés reçoivent un badge cadenas dans le navigateur.';

  @override
  String get vault_help_ip2_title => 'Ce que voient les autres applications';

  @override
  String get vault_help_ip2_desc =>
      'Les autres gestionnaires et lecteurs ne voient que des noms chiffrés sans signification et ne peuvent pas les ouvrir : c est précisément la protection.';

  @override
  String get vault_help_ip3_title => 'Quand l utiliser';

  @override
  String get vault_help_ip3_desc =>
      'Pour conserver la structure des dossiers tout en laissant des applications cloud tierces continuer à synchroniser ces fichiers.';

  @override
  String get vault_help_ip4_title => 'Risques et conseils';

  @override
  String get vault_help_ip4_desc =>
      'Le chiffrement remplace directement le fichier d origine, une interruption peut laisser des restes. Sauvegardez avant et vérifiez les droits d écriture au déchiffrement.';

  @override
  String get vault_help_notice => 'Remarques';

  @override
  String get vault_help_n1 =>
      'Le mot de passe et le sel déjà utilisés pour chiffrer ne sont pas modifiables ; créez un nouveau profil si besoin.';

  @override
  String get vault_help_n2 =>
      'Les fichiers chiffrés en bac à sable résident dans le répertoire privé de l application et sont supprimés à la désinstallation.';

  @override
  String get vault_help_n3 =>
      'En cas d oubli du mot de passe principal, aucun fichier chiffré n est récupérable : exportez toujours une sauvegarde.';

  @override
  String get vault_remote_encrypt => 'Chiffrement distant';

  @override
  String get vault_import_source_title => 'Choisir la source de chiffrement';

  @override
  String get vault_import_source_remote => 'Distant';

  @override
  String get vault_import_source_remote_desc =>
      'Associer un dossier chiffré distant ou chiffrer et envoyer des fichiers locaux';

  @override
  String get vault_link_remote_crypt_desc =>
      'Associer un dossier rclone crypt existant sur le serveur (déchiffré sur l appareil)';

  @override
  String get vault_encrypt_upload =>
      'Chiffrer et envoyer vers le serveur distant';

  @override
  String get vault_encrypt_upload_desc =>
      'Choisir des fichiers locaux, les chiffrer puis les envoyer vers le serveur distant';

  @override
  String get vault_encrypt_uploading => 'Chiffrement et envoi en cours…';

  @override
  String get vault_encrypt_upload_done => 'Envoi chiffré terminé';

  @override
  String get vault_encrypt_upload_failed => 'Échec de l envoi chiffré';

  @override
  String get crypt_remote_upload => 'Chiffrer et envoyer';

  @override
  String get crypt_remote_download => 'Déchiffrer et télécharger';

  @override
  String get crypt_remote_downloading =>
      'Déchiffrement et téléchargement en cours…';

  @override
  String get crypt_remote_download_done => 'Téléchargement déchiffré terminé';

  @override
  String get crypt_remote_download_failed =>
      'Échec du téléchargement déchiffré';

  @override
  String get vault_remote_crypt_open_failed =>
      'Échec de l\'ouverture du fichier chiffré distant';

  @override
  String get vault_remote_crypt_unsupported =>
      'Ce type de fichier n\'est pas pris en charge pour la lecture en streaming chiffré distant';

  @override
  String get vault_link_remote_crypt => 'Associer un dossier chiffre distant';

  @override
  String get vault_link_remote_crypt_success =>
      'Dossier chiffre distant associe';

  @override
  String get vault_unlink_remote_crypt => 'Dissocier';

  @override
  String get vault_exporting => 'Exportation...';

  @override
  String get vault_importing => 'Importation...';

  @override
  String get vault_importing_backup => 'Importation de la sauvegarde...';

  @override
  String get vault_restoring => 'Restauration...';

  @override
  String get vault_decrypting => 'Déchiffrement...';

  @override
  String get vault_decrypt_open_progress => 'Déchiffrement et ouverture...';

  @override
  String get crash_report_saved =>
      'Arrêt anormal précédent détecté. Rapport de diagnostic enregistré dans ZenFile/crash';

  @override
  String get vault_import_backup_confirm =>
      'L\'importation remplacera le sandbox et la configuration de chiffrement actuels par le contenu de la sauvegarde (le mot de passe de déverrouillage n\'est pas affecté). Continuer ?';

  @override
  String vault_load_error(Object error) {
    return 'Erreur de chargement du coffre : $error';
  }

  @override
  String get vault_restore_folder_hint =>
      'Pour les dossiers, appuyez longuement et choisissez « Restaurer » pour les voir à leur emplacement d\'origine';

  @override
  String vault_decrypt_open_failed(Object error) {
    return 'Échec du déchiffrement et de l\'ouverture : $error';
  }

  @override
  String get vault_badge_inplace => 'Sur place';

  @override
  String get vault_badge_sandbox => 'Sandbox';

  @override
  String get vault_item_folder => 'Dossier';

  @override
  String get crypt_need_master_title =>
      'Mot de passe maître de chiffrement non défini';

  @override
  String get crypt_need_master_body =>
      'Le chiffrement sur place et le sandbox utilisent le mot de passe maître des paramètres de chiffrement. Veuillez d\'abord le configurer.';

  @override
  String get crypt_master_banner =>
      'Le mot de passe maître et le sel configurés ici servent au chiffrement sur place et au sandbox. Gardez-les en mémoire ; ils sont indépendants du mot de passe de déverrouillage du coffre.';

  @override
  String get crypt_profile_name => 'Nom du chiffrement';

  @override
  String get crypt_profile_name_hint => 'ex. Travail / Personnel';

  @override
  String get crypt_profile_name_required =>
      'Veuillez saisir un nom de chiffrement';

  @override
  String get crypt_profile_name_duplicate => 'Ce nom existe déjà';

  @override
  String get crypt_profile_title_new => 'Nouveau profil de chiffrement';

  @override
  String get crypt_profile_title_edit => 'Modifier le profil de chiffrement';

  @override
  String get crypt_profile_section => 'Configuration du mot de passe';

  @override
  String get crypt_profile_add => 'Nouveau profil';

  @override
  String get crypt_profile_default => 'Par défaut';

  @override
  String get crypt_profile_set_default => 'Définir par défaut';

  @override
  String get crypt_profile_set_default_desc =>
      'Les fichiers sans profil associé utilisent celui-ci';

  @override
  String get crypt_profile_default_done => 'Profil par défaut mis à jour';

  @override
  String get crypt_profile_delete_message =>
      'Supprimer ce profil rendra illisibles les fichiers chiffrés avec celui-ci.';

  @override
  String get crypt_profile_empty => 'Aucun profil de chiffrement';

  @override
  String get crypt_profile_action_config => 'Profil';

  @override
  String get crypt_profile_select_title => 'Choisir un profil de chiffrement';

  @override
  String get crypt_profile_bound_done => 'Profil associé';

  @override
  String get crypt_profile_credential_locked => 'Verrouillé';

  @override
  String get crypt_profile_credential_locked_desc =>
      'Le mot de passe et le sel déterminent la clé. Les modifier rendra les fichiers chiffrés illisibles - créez plutôt un nouveau profil.';

  @override
  String get crypt_profile_suffix_none => 'sans suffixe';

  @override
  String get crypt_profile_sandbox_title => 'Changer le profil du sandbox';

  @override
  String get crypt_profile_sandbox_message =>
      'Le sandbox utilise un seul profil dans son ensemble. Après le changement, d\'autres fichiers peuvent s\'afficher en texte chiffré. Continuer ?';

  @override
  String get crypt_mount_section => 'Emplacements chiffrés';

  @override
  String get crypt_settings_subtitle =>
      'Gérer les dossiers chiffrés et les points de montage';

  @override
  String get crypt_add_mount => 'Ajouter un dossier chiffré';

  @override
  String get crypt_edit_mount => 'Modifier le dossier chiffré';

  @override
  String get crypt_no_mounts_title => 'Aucun dossier chiffré';

  @override
  String get crypt_no_mounts_subtitle =>
      'Appuyez sur le bouton ci-dessous pour ajouter votre premier dossier chiffré';

  @override
  String get crypt_field_name => 'Nom';

  @override
  String get crypt_field_name_hint =>
      'Facultatif ; le nom du dossier sera utilisé si vide';

  @override
  String get crypt_field_path => 'Chemin du dossier';

  @override
  String get crypt_field_path_hint => 'Sélectionner le dossier à chiffrer';

  @override
  String get crypt_field_password => 'Mot de passe';

  @override
  String get crypt_field_confirm_password => 'Confirmer le mot de passe';

  @override
  String get crypt_error_path_required =>
      'Veuillez sélectionner un chemin de dossier';

  @override
  String get crypt_error_password_required => 'Veuillez saisir un mot de passe';

  @override
  String get crypt_error_password_short =>
      'Le mot de passe doit contenir au moins 4 caractères';

  @override
  String get crypt_error_password_mismatch =>
      'Les mots de passe ne correspondent pas';

  @override
  String get crypt_section_mode => 'Mode de chiffrement';

  @override
  String get crypt_mode_inplace => 'Chiffrement sur place';

  @override
  String get crypt_mode_inplace_desc =>
      'Les fichiers restent en place, noms et contenus sont chiffrés';

  @override
  String get crypt_mode_sandbox => 'Chiffrement en sandbox';

  @override
  String get crypt_mode_sandbox_desc =>
      'Les fichiers sont déplacés dans le sandbox ; plus sûr mais un peu plus lent';

  @override
  String get crypt_section_advanced => 'Options avancées';

  @override
  String get crypt_advanced_toggle =>
      'Afficher les options de chiffrement avancées';

  @override
  String get crypt_field_filename_enc => 'Chiffrement des noms de fichiers';

  @override
  String get crypt_field_dirname_enc => 'Chiffrer les noms de dossiers';

  @override
  String get crypt_field_filename_encoding => 'Encodage des noms de fichiers';

  @override
  String get crypt_field_suffix => 'Suffixe de chiffrement';

  @override
  String get crypt_field_salt => 'Sel (facultatif)';

  @override
  String get crypt_field_salt_hint => 'Généré automatiquement si vide';

  @override
  String get crypt_action_browse => 'Parcourir';

  @override
  String get crypt_delete_title => 'Supprimer le dossier chiffré';

  @override
  String crypt_delete_message(Object name) {
    return 'Supprimer la configuration de chiffrement de « $name » ? Les fichiers ne seront pas supprimés.';
  }

  @override
  String get crypt_filename_enc => 'Noms de fichiers';

  @override
  String get crypt_share_title => 'Partager le dossier chiffré';

  @override
  String get crypt_share_hint =>
      'Scannez le QR code pour importer la configuration de chiffrement. Le mot de passe est requis pour déchiffrer les fichiers.';

  @override
  String get crypt_action_share => 'Partager';

  @override
  String get crypt_share_password_note =>
      'Le mot de passe n\'est PAS inclus dans le QR code. Partagez-le séparément via un canal sécurisé.';

  @override
  String get crypt_action_encrypt => 'Chiffrer maintenant';

  @override
  String get crypt_action_decrypt => 'Déchiffrer';

  @override
  String get crypt_encrypt_title => 'Confirmation du chiffrement';

  @override
  String get crypt_encrypt_message =>
      'Tous les fichiers et sous-dossiers seront chiffrés. Les autres gestionnaires de fichiers ne pourront plus voir leur contenu ni leur nom. Continuer ?';

  @override
  String get crypt_encrypting => 'Chiffrement...';

  @override
  String get crypt_encrypt_success => 'Chiffrement terminé';

  @override
  String crypt_encrypt_failed(Object error) {
    return 'Échec du chiffrement : $error';
  }

  @override
  String get crypt_decrypt_title => 'Confirmation du déchiffrement';

  @override
  String get crypt_decrypt_message =>
      'Tous les fichiers et sous-dossiers seront déchiffrés et redeviendront normaux. Continuer ?';

  @override
  String get crypt_decrypting => 'Déchiffrement...';

  @override
  String get crypt_decrypt_success => 'Déchiffrement terminé';

  @override
  String crypt_decrypt_failed(Object error) {
    return 'Échec du déchiffrement : $error';
  }

  @override
  String get crypt_filename_enc_off => 'Désactivé';

  @override
  String get crypt_filename_enc_standard => 'Standard';

  @override
  String get crypt_filename_enc_obfuscate => 'Obfuscation';

  @override
  String get crypt_filename_enc_base64 => 'Base64';

  @override
  String get crypt_filename_enc_base32 => 'Base32';

  @override
  String get crypt_filename_enc_base32768 => 'Base32768';

  @override
  String get crypt_dirname_enc_yes => 'Oui';

  @override
  String get crypt_dirname_enc_no => 'Non';

  @override
  String get crypt_params_locked_hint =>
      'Les paramètres de chiffrement sont verrouillés après la création. Les modifier rend les fichiers chiffrés existants illisibles, car les noms sur le disque ont été générés avec ces réglages. Créez un nouveau profil si vous avez besoin d\'autres paramètres.';

  @override
  String get vault_encrypt_new_files => 'Chiffrer les nouveaux fichiers';

  @override
  String get vault_encrypt_new_files_none => 'Aucun nouveau fichier à chiffrer';

  @override
  String get vault_encrypt_new_files_done =>
      'Nouveaux fichiers chiffrés et fusionnés dans ce dossier';

  @override
  String get vault_encrypt_files => '+ Chiffrer des fichiers';

  @override
  String get vault_select_encryption_method =>
      'Sélectionner la méthode de chiffrement';

  @override
  String get vault_inplace_encrypt => 'Chiffrement sur place';

  @override
  String get vault_inplace_encrypt_desc =>
      'Les fichiers restent dans le dossier d\'origine, les noms sont chiffrés après chiffrement, badge 🔐 affiché dans le navigateur';

  @override
  String get vault_sandbox_encrypt => 'Chiffrement en sandbox';

  @override
  String get vault_sandbox_encrypt_desc =>
      'Les fichiers sont déplacés dans le dossier privé du coffre, les noms sont masqués, visibles uniquement sur la page du coffre';

  @override
  String get vault_need_set_password =>
      'Définir d\'abord le mot de passe maître';

  @override
  String get vault_need_set_password_desc =>
      'Configurez d\'abord le mot de passe maître et le sel dans les paramètres de chiffrement, puis vous pourrez effectuer un chiffrement sur place.';

  @override
  String get vault_go_set_password => 'Définir le mot de passe';

  @override
  String get vault_encrypting => 'Chiffrement...';

  @override
  String get vault_encrypting_desc =>
      'Chiffrement des fichiers/dossiers sélectionnés, veuillez patienter...';

  @override
  String vault_inplace_encrypt_done(Object count) {
    return 'Chiffrement sur place terminé, $count fichiers/dossiers chiffrés';
  }

  @override
  String vault_encrypt_failed(Object error) {
    return 'Échec du chiffrement : $error';
  }

  @override
  String get vault_inplace_section => 'Chiffrement sur place';

  @override
  String get vault_open_location => 'Ouvrir l\'emplacement';

  @override
  String get vault_decrypt_action => 'Déchiffrer';

  @override
  String get vault_decrypt_confirm_title => 'Déchiffrer le fichier';

  @override
  String vault_decrypt_confirm_desc(Object name) {
    return 'Déchiffrer « $name » ? Le fichier redeviendra normal après le déchiffrement.';
  }

  @override
  String get vault_decrypt_success => 'Déchiffrement réussi';

  @override
  String vault_decrypt_failed(Object error) {
    return 'Échec du déchiffrement : $error';
  }

  @override
  String get crypt_set_master_password =>
      'Définir le mot de passe maître de chiffrement';

  @override
  String get vault_section_unencrypted => 'Fichiers non chiffrés';

  @override
  String get vault_section_inplace_files => 'Fichiers chiffrés sur place';

  @override
  String get vault_section_sandbox_files => 'Fichiers chiffrés en bac à sable';

  @override
  String get vault_import_files => 'Importer des fichiers/dossiers';

  @override
  String get vault_action_encrypt => 'Chiffrer';

  @override
  String vault_import_done(Object enc, Object plain) {
    return 'Importé : $plain non chiffrés, $enc chiffrés';
  }

  @override
  String vault_import_partial(Object enc, Object failed, Object plain) {
    return 'Importé : $plain non chiffré(s), $enc chiffré(s), $failed échec(s)';
  }

  @override
  String vault_import_failed_detail(Object error) {
    return 'Échec de l\'importation : $error';
  }

  @override
  String get vault_no_files => 'Aucun fichier';

  @override
  String get vault_decrypt_password_mismatch =>
      'Le mot de passe ou le sel configuré ne permet pas de déchiffrer ce fichier. Veuillez saisir le mot de passe principal et le sel corrects.';

  @override
  String get vault_remove_from_list => 'Retirer';

  @override
  String get security_vault_switch_desc =>
      'Activer la fonction coffre-fort privé';

  @override
  String get security_verify_password_desc =>
      'Saisissez votre mot de passe pour ouvrir les paramètres de sécurité';

  @override
  String get vault_verify_password_title => 'Vérifier le mot de passe';

  @override
  String get vault_verify_password_hint =>
      'Saisissez votre mot de passe de sécurité';

  @override
  String get vault_go_security_settings => 'Accéder aux paramètres de sécurité';

  @override
  String get security_settings_subtitle =>
      'Coffre, garde à distance, protection de l\'application et déverrouillage par empreinte';

  @override
  String get vault_disabled_hint =>
      'Le coffre est désactivé. Activez-le dans Paramètres → Paramètres de sécurité';

  @override
  String get security_set_password_desc =>
      'Définissez un mot de passe de sécurité pour accéder aux paramètres de sécurité et déverrouiller le coffre';

  @override
  String get security_confirm_password =>
      'Saisissez à nouveau le mot de passe pour confirmer';

  @override
  String get biometric_reason_security_settings =>
      'Vérifiez votre empreinte pour accéder aux paramètres de sécurité';

  @override
  String get toolbox_scan => 'Scanner';

  @override
  String get scan_result_title => 'Résultat du scan';

  @override
  String get scan_copy => 'Copier';

  @override
  String get scan_copied => 'Copié dans le presse-papiers';

  @override
  String get scan_open_link => 'Ouvrir le lien';

  @override
  String get scan_continue => 'Continuer';

  @override
  String get scan_torch => 'Lampe de poche';

  @override
  String get scan_switch_camera => 'Changer de caméra';

  @override
  String get scan_camera_error =>
      'Impossible d\'accéder à la caméra. Veuillez vérifier l\'autorisation.';

  @override
  String get scan_hint =>
      'Placez le code QR/barre dans le cadre pour scanner automatiquement';

  @override
  String get scan_from_gallery => 'Depuis la galerie';

  @override
  String get scan_no_barcode =>
      'Aucun code QR ou code-barres détecté dans l\'image';

  @override
  String get ui_backup_confirm_title => 'Confirmer la sauvegarde';

  @override
  String ui_backup_confirm_message(String path) {
    return 'Sauvegarde vers le chemin suivant :\n$path\n\nContinuer ?';
  }

  @override
  String get ui_cancel_set_as_home => 'Retirer l\'accueil';

  @override
  String get ui_unpin => 'Détacher';

  @override
  String get decibel_meter_title => 'Sonomètre';

  @override
  String get decibel_meter_current => 'Niveau actuel';

  @override
  String get decibel_meter_verdict => 'Condition';

  @override
  String get decibel_meter_curve => 'Courbe de bruit';

  @override
  String get decibel_meter_start => 'Démarrer';

  @override
  String get decibel_meter_stop => 'Arrêter';

  @override
  String get decibel_meter_level_quiet => 'Calme';

  @override
  String get decibel_meter_level_normal => 'Normal';

  @override
  String get decibel_meter_level_noisy => 'Bruyant';

  @override
  String get decibel_meter_level_very_noisy => 'Très bruyant';

  @override
  String get decibel_meter_level_dangerous => 'Dangereux';

  @override
  String get decibel_meter_health_impact => 'Impact sur la santé';

  @override
  String get decibel_meter_health_safe =>
      'Environnement normal, sans danger pour la santé.';

  @override
  String get decibel_meter_health_moderate =>
      'Bruyant, une exposition prolongée peut affecter l\'audition.';

  @override
  String get decibel_meter_health_harmful =>
      'Très bruyant, une exposition prolongée peut endommager l\'audition.';

  @override
  String get decibel_meter_health_dangerous =>
      'Niveau dangereux, éloignez-vous et protégez votre audition !';

  @override
  String get decibel_meter_examples => 'Exemples courants';

  @override
  String get decibel_meter_examples_safe =>
      'Conversation normale (environ 50-60 dB), bureau calme, ronronnement du réfrigérateur.';

  @override
  String get decibel_meter_examples_moderate =>
      'Aspirateur (environ 70 dB), rue animée, restaurant bruyant.';

  @override
  String get decibel_meter_examples_harmful =>
      'Moto (environ 90 dB), atelier d\'usine, tondeuse à gazon, circulation dense.';

  @override
  String get decibel_meter_examples_dangerous =>
      'Tronçonneuse (environ 110 dB), concert de rock au premier rang, pétards, décollage d\'un jet.';

  @override
  String get decibel_meter_perm_denied =>
      'L\'autorisation du microphone est requise pour mesurer le son ambiant. Veuillez l\'activer dans les paramètres.';

  @override
  String get decibel_meter_perm_title => 'Autorisation du microphone requise';

  @override
  String get decibel_meter_perm_settings =>
      'L\'autorisation du microphone a été refusée définitivement. Veuillez l\'activer pour ZenFile dans les paramètres système et réessayer.';

  @override
  String get decibel_meter_perm_open_settings => 'Ouvrir les paramètres';

  @override
  String get msg_background_play => 'Lecture en arrière-plan';

  @override
  String get msg_sleep_timer => 'Minuteur de mise en veille';

  @override
  String get msg_background_play_active =>
      'Lecture en arrière-plan, contrôlez depuis la notification';

  @override
  String get ui_delete_confirm_enabled => 'Confirmation de suppression';

  @override
  String get ui_delete_confirm_subtitle =>
      'Afficher une confirmation avant de supprimer des fichiers. Désactivé = suppression directe.';

  @override
  String ui_delete_more_items(int count) {
    return 'et $count de plus';
  }

  @override
  String get ui_open_with_text_editor => 'Ouvrir avec l\'éditeur de texte';

  @override
  String get ui_delete_confirm_dont_ask => 'Ne plus demander';

  @override
  String get ui_delete_confirm_dont_ask_title =>
      'Désactiver la confirmation de suppression ?';

  @override
  String get ui_delete_confirm_dont_ask_hint =>
      'Les fichiers seront supprimés sans confirmation. Vous pouvez la réactiver dans Général → Média et actions par défaut → Confirmation de suppression.';

  @override
  String get ui_move_to_recycle_bin => 'Déplacer vers la corbeille';

  @override
  String get video_auto_fallback_soft =>
      'Problème de décodage matériel détecté. Bascule automatique en décodage logiciel.';

  @override
  String get video_vo_compat =>
      'Problème de rendu vidéo détecté. Passage en mode de rendu de compatibilité.';

  @override
  String get audio_opensles_title => 'Mode de sortie audio (AO)';

  @override
  String get audio_opensles_desc =>
      'Les applications d’effets audio (RootlessJamesDSP, etc.) ne peuvent s’attacher qu’aux modes AudioTrack ; OpenSL ES utilise une session attribuée par le système, à laquelle elles ne peuvent pas s’attacher. Le changement est immédiat.';

  @override
  String get ui_transfers => 'Connexions';

  @override
  String get ui_profile => 'Profil';

  @override
  String get msg_coming_soon => 'Bientôt disponible';

  @override
  String get toolbox_text_editor => 'Éditeur de texte';

  @override
  String get ui_video_progress_always_show =>
      'Toujours afficher la barre de progression';

  @override
  String get video_playback_info => 'Infos de lecture';

  @override
  String get video_screenshot => 'Capture d\'image';

  @override
  String get video_screenshot_saved => 'Capture enregistrée dans la galerie';

  @override
  String get video_screenshot_failed => 'Échec de la capture';

  @override
  String get ui_image_fit_width => 'Ajuster à la largeur';

  @override
  String get ui_image_fit_height => 'Ajuster à la hauteur';

  @override
  String get ui_image_fit_original => 'Taille originale';

  @override
  String get ui_image_fit_mode => 'Mode d\'affichage';

  @override
  String get ui_image_seamless => 'Défilement continu';

  @override
  String get ui_text_editor_new_file => 'Nouveau fichier texte';

  @override
  String get ui_text_editor_import => 'Importer un fichier texte';

  @override
  String get ui_bottom_tab_bar => 'Barre de navigation';

  @override
  String get ui_nav_bar_settings => 'Paramètres de la barre de navigation';

  @override
  String get ui_show_nav_bar => 'Afficher la barre de navigation';

  @override
  String get ui_nav_bar_opacity => 'Opacité de la barre de navigation';

  @override
  String get ui_nav_bar_opacity_hint =>
      'Plus bas = plus transparent, maximum = totalement opaque';

  @override
  String get ui_nav_bar_opacity_reset => 'Rétablir la valeur par défaut';

  @override
  String get ui_category_settings => 'Paramètres de la page des catégories';

  @override
  String get ui_persistent_tab_bar =>
      'Conserver la barre de navigation sur les autres pages';

  @override
  String get ui_pick_bottom_tab => 'Personnaliser les entrées';

  @override
  String get ui_long_press_switch => 'Appui long pour changer';

  @override
  String ui_bottom_tab_slot(Object index) {
    return 'Emplacement $index';
  }

  @override
  String get ui_bottom_tab_custom_hint =>
      'Les entrées inférieures peuvent être remplacées par n\'importe quel raccourci';

  @override
  String get app_icon_original => 'Icône classique';

  @override
  String get cut_to_clipboard => 'Couper vers le presse-papiers';

  @override
  String get cut_to_other_window => 'Couper vers l\'autre fenêtre';

  @override
  String get copy_to_clipboard => 'Copier vers le presse-papiers';

  @override
  String get copy_to_other_window => 'Copier vers l\'autre fenêtre';

  @override
  String get auto_open_created_folder =>
      'Ouvrir automatiquement les dossiers créés';

  @override
  String get auto_open_created_folder_desc =>
      'Entrer automatiquement dans le dossier après sa création';

  @override
  String get paste_keep_clipboard =>
      'Conserver le presse-papiers après le collage';

  @override
  String get paste_keep_clipboard_desc =>
      'Le presse-papiers est vidé après le collage si non coché';

  @override
  String get netdisk => 'Disque réseau';

  @override
  String get netdisk_add => 'Ajouter un disque réseau';

  @override
  String get netdisk_quark => 'Quark';

  @override
  String get netdisk_alipan => 'Aliyun Drive';

  @override
  String get netdisk_logged_in => 'Connecté';

  @override
  String get netdisk_empty => 'Aucun disque réseau';

  @override
  String get netdisk_empty_hint =>
      'Ajoutez un disque réseau pour parcourir, télécharger et lire les fichiers cloud';

  @override
  String get netdisk_login_hint =>
      'Connectez-vous sur la page officielle ouverte ; retour automatique après connexion';

  @override
  String get netdisk_login_loading => 'Chargement de la page de connexion…';

  @override
  String get netdisk_auth_expired =>
      'Connexion expirée. Veuillez vous reconnecter';

  @override
  String get netdisk_unsupported =>
      'Opération non prise en charge pour ce disque réseau';

  @override
  String get share_quick_transfer => 'QR de partage rapide';

  @override
  String get share_quick_transfer_hint =>
      'Envoie les fichiers d’origine tels quels ; affiche un QR code à scanner par le destinataire. Idéal pour les gros fichiers/dossiers';

  @override
  String get share_normal_share => 'Partage normal';

  @override
  String get share_normal_share_hint =>
      'Partager le fichier original sans le modifier';

  @override
  String get share_safe_share => 'Partage sécurisé';

  @override
  String get share_safe_share_hint =>
      'Supprime la localisation, l\'appareil et les métadonnées du document ; le fichier original reste intact';

  @override
  String get share_nothing_found => 'Aucun élément à partager.';

  @override
  String share_prepare_error(Object error) {
    return 'Erreur lors de la préparation des fichiers : $error';
  }

  @override
  String get share_preparing_title => 'Préparation du partage…';

  @override
  String get share_preparing_body =>
      'Traitement des fichiers, veuillez patienter';

  @override
  String share_safe_unsupported(Object count) {
    return 'Impossible de supprimer les métadonnées de $count fichier(s) (peut-être chiffrés) ; ils ont été partagés tels quels';
  }

  @override
  String get ui_ftp_password => 'Mot de passe FTP';

  @override
  String get ui_ftp_password_required =>
      'Veuillez définir un mot de passe, sinon le serveur FTP refusera tous les clients';

  @override
  String get ui_web_share_password => 'Mot de passe d\'accès';

  @override
  String get ui_web_share_password_hint =>
      'Laisser vide pour désactiver l\'authentification (LAN de confiance uniquement)';

  @override
  String ui_web_share_password_generated(Object password) {
    return 'Mot de passe généré automatiquement pour l\'accès Internet : $password';
  }

  @override
  String get ui_web_share_password_required_for_tunnel =>
      'Un mot de passe d\'accès est requis pour le partage Internet';

  @override
  String get crypt_auto_encrypt_section => 'Association automatique';

  @override
  String get crypt_auto_encrypt_title =>
      'Associer automatiquement les fichiers chiffrés locaux';

  @override
  String get crypt_auto_encrypt_desc =>
      'Si activé, le parcours des dossiers locaux détecte le chiffrement, l\'enregistre dans la liste « chiffrement sur place » du coffre et affiche immédiatement les noms en clair ; si désactivé, le navigateur affiche les fichiers tels qu\'ils sont sur le disque (les fichiers chiffrés apparaissent sous leur nom chiffré, mais s\'ouvrent et se déchiffrent normalement) ; désactivé par défaut';

  @override
  String crypt_auto_encrypt_watching(Object count) {
    return '$count dossier(s) chiffré(s) local(aux) associé(s)';
  }

  @override
  String get crypt_auto_remote_title =>
      'Associer automatiquement les fichiers chiffrés distants';

  @override
  String get crypt_auto_remote_desc =>
      'Si activé, le parcours des dossiers distants détecte les fichiers chiffrés, les enregistre et fait passer immédiatement le dossier courant à l\'affichage en clair ; vous pourrez ensuite aussi les ouvrir et les déchiffrer depuis le coffre. Si désactivé, seuls les dossiers distants chiffrés liés manuellement s\'appliquent ; désactivé par défaut';

  @override
  String get crypt_auto_assoc_note =>
      'Remarque : les deux interrupteurs se basent uniquement sur la liste déjà chargée (aucune requête réseau supplémentaire côté distant), l’impact sur les performances est négligeable. Seul le chiffrement des noms « standard » est détectable de façon fiable ; le mode obfuscate ne peut pas être identifié à partir des noms.';

  @override
  String get msg_name_invalid_title => 'Nom invalide';

  @override
  String get msg_name_invalid_separator =>
      'Le nom ne peut pas contenir de séparateurs de chemin tels que / ou \\';

  @override
  String get msg_name_invalid_dot => 'Le nom ne peut pas être . ou ..';

  @override
  String get msg_name_invalid_chars =>
      'Le nom contient des caractères non valides (caractères de contrôle ou se terminant par .)';

  @override
  String get msg_transfer_target_conflict =>
      'Un fichier ou dossier du même nom existe déjà à destination ; ignoré';

  @override
  String get msg_archive_password_required =>
      'Cette archive est chiffrée. Veuillez saisir le mot de passe';

  @override
  String get msg_archive_password_invalid =>
      'Mot de passe incorrect. Veuillez réessayer';

  @override
  String get msg_archive_content_unavailable =>
      'Impossible de lire le contenu de l\'archive. Le fichier est peut-être corrompu ou le mot de passe est incorrect';

  @override
  String get msg_archive_compress_failed => 'Échec de la compression';

  @override
  String get msg_archive_extract_failed => 'Échec de l\'extraction';

  @override
  String get msg_extract_target_folder => 'Dossier de destination';

  @override
  String get lyric_display => 'Paroles';

  @override
  String get lyric_mode_off => 'Désactivé';

  @override
  String get lyric_mode_single => 'Une ligne';

  @override
  String get lyric_mode_half => 'Demi-écran';

  @override
  String get lyric_mode_full => 'Plein écran';

  @override
  String get lyric_settings => 'Réglages des paroles';

  @override
  String get audioSpectrumToggle => 'Visualisation du spectre';

  @override
  String get lyric_style_pv => 'PV textuel';

  @override
  String get lyric_style_pv_desc =>
      'Ligne géante : lettres volantes, traînées de particules et étincelles';

  @override
  String get lyric_style_echo => 'Fragments d\'écho';

  @override
  String get lyric_style_echo_desc =>
      'Les mots chantés éclatent en fragments creux qui dérivent lentement';

  @override
  String get lyric_style_drop => 'Chute gravitaire';

  @override
  String get lyric_style_drop_desc =>
      'Les caractères chantés tombent d\'en haut et s\'écrasent en place avec un anneau de lumière ; les autres attendent au-dessus';

  @override
  String get lyric_style_burst => 'Jet latéral';

  @override
  String get lyric_style_burst_desc =>
      'Les caractères jaillissent alternativement de gauche et de droite, avec traînée et rebond ; celui qui est chanté projette des rayons';

  @override
  String get lyric_style_cube => 'Rotation 3D';

  @override
  String get lyric_style_cube_desc =>
      'Chaque caractère entre en tournant sur son axe vertical avec épaisseur et ombre ; celui qui est chanté continue de tourner';

  @override
  String get lyric_style_punch => 'Impact';

  @override
  String get lyric_style_punch_desc =>
      'Le caractère chanté passe de deux fois sa taille à sa place en jaillissant, avec ondes de choc et lignes de vitesse';

  @override
  String get lyric_style_wave => 'Ondulation';

  @override
  String get lyric_style_wave_desc =>
      'Les caractères ondulent, et leur reflet miroir se dissipe en dessous';

  @override
  String get lyric_style_mixed => 'Mixte';

  @override
  String get lyric_style_mixed_desc =>
      'Seule la ligne chantée s\'affiche ; chaque ligne reçoit au hasard un style complet parmi dix';

  @override
  String get lyric_color_settings => 'Couleurs des paroles';

  @override
  String get lyric_color_unplayed => 'Non lu';

  @override
  String get lyric_color_unplayed_desc => 'Paroles pas encore chantées';

  @override
  String get lyric_color_current => 'En cours';

  @override
  String get lyric_color_current_desc => 'Le mot en cours de chant';

  @override
  String get lyric_color_played => 'Déjà lu';

  @override
  String get lyric_color_played_desc => 'Paroles déjà chantées';

  @override
  String get lyric_color_default => 'Par défaut';

  @override
  String get lyric_color_reset => 'Réinitialiser';

  @override
  String get lyric_offset => 'Décalage des paroles';

  @override
  String get lyric_offset_desc =>
      'Décale le timing de toutes les lignes : négatif = plus tôt, positif = plus tard';

  @override
  String get lyric_offset_swipe_hint =>
      'Vous pouvez aussi glisser sur la zone des paroles du lecteur : vers la droite pour avancer, vers la gauche pour retarder, puis toucher « Réinitialiser »';

  @override
  String get lyric_offset_earlier => 'Avancer';

  @override
  String get lyric_offset_later => 'Retarder';

  @override
  String get lyric_offset_scope_current => 'Morceau actuel';

  @override
  String get lyric_offset_scope_global => 'Global';

  @override
  String get lyric_offset_effective => 'Effectif';

  @override
  String get lyric_offset_reset => 'Réinitialiser';

  @override
  String get lyric_offset_clear_current => 'Effacer le décalage du morceau';

  @override
  String get lyric_offset_input_title => 'Saisir le décalage';

  @override
  String get lyric_offset_input_hint => 'Décalage (secondes)';

  @override
  String get ui_bottom_tab_slot_disabled => 'Masqué';

  @override
  String get ui_settings_general => 'Général';

  @override
  String get ui_settings_general_desc =>
      'Langue, apparence, date et heure, actions média';

  @override
  String get ui_settings_category_page => 'Page des catégories';

  @override
  String get ui_settings_category_page_desc =>
      'Disposition de l\'écran d\'accueil et raccourcis';

  @override
  String get ui_settings_browse_page => 'Page de navigation';

  @override
  String get ui_settings_browse_page_desc =>
      'Barre d\'adresse, onglets, glisser-déposer et liste';

  @override
  String get ui_settings_nav_and_bar => 'Paramètres de la barre de navigation';

  @override
  String get ui_settings_nav_and_bar_desc =>
      'Affichage, position, opacité et libellés';

  @override
  String get ui_settings_appearance_desc =>
      'Couleur d\'accent, icônes, police et mode noir AMOLED';

  @override
  String get ui_settings_behavior_desc =>
      'Page d\'accueil, mode de balayage et format de l\'heure';

  @override
  String get ui_settings_media_ops_desc =>
      'Miniatures, ouverture des fichiers et cache des visionneuses';

  @override
  String get ui_settings_apk_install_desc =>
      'Installation silencieuse, conservation de l\'APK et analyse de sécurité';

  @override
  String get ui_settings_browser_nav_desc =>
      'Barre d\'adresse, onglets, écran scindé et glisser-déposer';

  @override
  String get ui_settings_list_layout_desc =>
      'Compteurs, tailles et boutons de menu';

  @override
  String get ui_clone_feature_title => 'Cloner des applis';

  @override
  String get ui_clone_feature_desc =>
      'Reconditionne un APK sous un autre nom de paquet afin que le clone puisse être installé aux côtés de l\'original et exécuté en parallèle. Les clons sont enregistrés dans Backups/Apps pour installation manuelle.';

  @override
  String get ui_clone_menu => 'Cloner l\'appli';

  @override
  String get ui_clone_limit_note =>
      'Les clons sont signés avec une clé intégrée différente de celle de l\'appli d\'origine ; les applis à vérification stricte de signature (banque, paiement) peuvent ne pas fonctionner après clonage.';

  @override
  String get ui_clone_count_title => 'Nombre de clons';

  @override
  String ui_clone_count_desc(int n) {
    return 'Génère $n fichier(s) d\'installation avec des noms de paquet distincts, enregistrés dans Backups/Apps. Chacun peut être installé aux côtés de l\'appli d\'origine.';
  }

  @override
  String get ui_clone_working => 'Génération du clone…';

  @override
  String ui_clone_count_progress(int done, int total) {
    return 'Génération des clons ($done/$total)…';
  }

  @override
  String get ui_clone_done_one => 'Clone généré';

  @override
  String ui_clone_done_many(int n) {
    return '$n clons générés';
  }

  @override
  String get ui_clone_view => 'Voir';

  @override
  String get ui_clone_split_unsupported =>
      'Cette appli est un APK fractionné (App Bundle), le clonage n\'est pas encore pris en charge.';

  @override
  String get ui_clone_read_failed =>
      'Impossible de lire cet APK ; le fichier est peut-être corrompu.';

  @override
  String ui_clone_failed(String e) {
    return 'Échec du clonage : $e';
  }

  @override
  String get ui_clone_list_title => 'Clons générés';

  @override
  String get ui_clone_list_empty_title => 'Aucun clone pour le moment';

  @override
  String get ui_clone_list_empty_desc =>
      'Générez depuis le menu « Cloner l\'appli » d\'un fichier APK ou d\'une appli installée';

  @override
  String get ui_clone_install => 'Installer';

  @override
  String get ui_clone_share => 'Partager';

  @override
  String get ui_clone_delete => 'Supprimer';

  @override
  String ui_clone_delete_confirm(String name) {
    return 'Supprimer « $name » ?';
  }

  @override
  String get ui_clone_deleted => 'Supprimé';

  @override
  String get ui_clone_install_failed =>
      'Échec de l\'installation, veuillez installer manuellement';

  @override
  String ui_clone_count_item(int n) {
    return 'Générer $n';
  }

  @override
  String ui_clone_saved_ask(String path) {
    return 'Enregistré dans $path. Ouvrir l\'emplacement ?';
  }

  @override
  String get ui_clone_open_ask => 'Ouvrir cette application ?';

  @override
  String get ui_clone_hardened_title =>
      'Renforcement ou packing de l\'app détecté';

  @override
  String get ui_clone_hardened_warn =>
      'Cette application est protégée par un renforcement du code (une coque déchiffrée à l\'exécution). Son nom de package et les autorités du fournisseur sont intégrés dans du code protégé ou des bibliothèques natives. Le clonage ne réécrit que le manifest et les ressources, donc le clone peut être installé en parallèle mais risque de planter ou de mal fonctionner à l\'exécution.';

  @override
  String get ui_clone_hardened_continue => 'Cloner quand même';

  @override
  String get ui_proxy_settings => 'Proxy';

  @override
  String get ui_proxy_direct => 'Direct';

  @override
  String get ui_proxy_host => 'Hôte du proxy';

  @override
  String get ui_proxy_port => 'Port du proxy';

  @override
  String get ui_proxy_username => 'Nom d\'utilisateur du proxy';

  @override
  String get ui_proxy_password => 'Mot de passe du proxy';

  @override
  String get ui_proxy_hint =>
      'Les connexions passent par le proxy SOCKS5 pour atteindre les serveurs d\'un intranet virtuel.';

  @override
  String get ui_feedback_title => 'Envoyer des commentaires';

  @override
  String get ui_crash_dialog_title => 'Sortie inattendue détectée';

  @override
  String get ui_crash_dialog_body =>
      'L\'application s\'est arrêtée de manière inattendue et un rapport de diagnostic a été généré. Vous pouvez décrire le problème et l\'envoyer au développeur pour nous aider à le localiser et le corriger.';

  @override
  String get ui_feedback_dialog_body =>
      'Décrivez le problème ou la suggestion ; ils seront envoyés au développeur avec les informations de l\'appareil et les journaux de diagnostic.';

  @override
  String get ui_feedback_hint =>
      'Décrivez le problème ou la suggestion (facultatif)';

  @override
  String get ui_feedback_email_label => 'E-mail de contact (facultatif)';

  @override
  String get ui_feedback_email_hint =>
      'Laissez-le pour que nous puissions vous recontacter';

  @override
  String ui_crash_attach_logs(int count) {
    return 'Joindre les journaux de diagnostic ($count)';
  }

  @override
  String get ui_feedback_send => 'Envoyer';

  @override
  String get ui_feedback_later => 'Plus tard';

  @override
  String get ui_feedback_sent => 'Commentaires envoyés. Merci de votre aide !';

  @override
  String get ui_feedback_failed =>
      'Échec de l\'envoi. Vérifiez le réseau et réessayez';

  @override
  String get ui_feedback_no_logs => 'Aucun journal de diagnostic disponible';

  @override
  String get ui_privacy_policy_title => 'Politique de confidentialité';

  @override
  String get privacy_intro =>
      'Dernière mise à jour : 2026-10-30\n\nZenFile (« l\'application ») est fournie par le développeur l930203811. Nous traitons les informations selon le principe de minimisation : l\'application ne contient aucun SDK publicitaire ni de suivi, toutes les opérations sur les fichiers s\'effectuent localement sur votre appareil, et nous ne téléchargeons, vendons ni partageons jamais le contenu de vos fichiers avec des tiers. Veuillez lire attentivement cette politique avant utilisation :';

  @override
  String get privacy_perm_storage =>
      'Autorisation de stockage (gérer tous les fichiers / fichiers multimédias) : pour parcourir, organiser, transférer et classer vos fichiers locaux et votre bibliothèque audio/vidéo. Les données restent uniquement sur votre appareil.';

  @override
  String get privacy_perm_mic =>
      'Autorisation du micro : uniquement pour le décibelmètre (niveau sonore ambiant en direct) et le visualiseur de spectre du lecteur audio. L\'application n\'enregistre jamais, ne stocke aucun audio et n\'envoie aucune donnée du micro à un serveur.';

  @override
  String get privacy_perm_location =>
      'Autorisation de localisation (position précise jusqu\'à Android 12 ; appareils à proximité à partir d\'Android 13) : uniquement pour le transfert rapide afin de découvrir les appareils du réseau local. L\'application ne suit jamais votre position GPS ni vos déplacements.';

  @override
  String get privacy_perm_others =>
      'Notifications : lecture en arrière-plan et progression des transferts ; Superposition : paroles de bureau ; Installation/désinstallation de paquets : gestion des applications ; Liste des applications et accès à l\'usage : gestion des applications et analyse du stockage ; Localisation des photos : uniquement pour organiser la médiathèque par lieu de prise de vue.';

  @override
  String get privacy_logs =>
      'Journaux de plantage et de diagnostic : en cas de sortie anormale (plantage/sans réponse), un rapport de plantage est généré localement (pile d\'appels, modèle d\'appareil, versions système et application). Les rapports ne sont téléversés qu\'après votre confirmation explicite (dialogue de démarrage ou « Retour »), uniquement pour diagnostiquer et corriger les défauts. Vous pouvez refuser le téléversement et supprimer les rapports locaux à tout moment.';

  @override
  String get privacy_local_third =>
      'Stockage des données : toutes les données ci-dessus sont conservées localement sur votre appareil (répertoire privé de l\'application). Hormis les rapports que vous confirmez explicitement, rien n\'est transmis à un serveur. Composants tiers : l\'application intègre Tencent Bugly pour les statistiques de plantage, actif uniquement avec votre accord.';

  @override
  String get privacy_rights =>
      'Vos droits : vous pouvez révoquer toute autorisation à tout moment dans les réglages système ; effacer les données de l\'application supprime tous les enregistrements locaux. Questions sur cette politique : via GitHub Issues (github.com/l930203811/ZenFile/issues) ou les canaux de « Contact & partage » dans l\'application.\n\nCette politique est mise à jour avec les versions de l\'application ; en cas de changement substantiel, votre consentement sera redemandé au prochain lancement.';

  @override
  String get ui_privacy_agree => 'Accepter et continuer';

  @override
  String get ui_privacy_disagree => 'Refuser';

  @override
  String get ui_privacy_read => 'J\'ai compris';

  @override
  String get ui_privacy_exit_title =>
      'Politique de confidentialité non acceptée';

  @override
  String get ui_privacy_exit_body =>
      'Vous devez accepter la Politique de confidentialité pour utiliser cette application.';

  @override
  String get ui_privacy_exit_yes => 'Quitter l\'application';

  @override
  String get ui_privacy_exit_no => 'Relire';

  @override
  String get ui_special_thanks_title => 'Remerciements';

  @override
  String get thanks_donors_section => 'Donateurs';

  @override
  String get thanks_donors_note =>
      'Merci aux amis suivants pour leur soutien et leur confiance — votre générosité est la plus grande motivation du développement continu de ZenFile :';

  @override
  String get thanks_author_section => 'Auteur d\'origine';

  @override
  String get thanks_author_note =>
      'Ce projet est développé à partir de NFile, le projet open source de Senzme. Merci pour cette excellente base :';

  @override
  String get thanks_icon_section => 'Design de l\'icône';

  @override
  String get thanks_icon_note =>
      'Merci à l\'utilisateur qui a conçu l\'icône de l\'application — c\'est d\'elle que vient la première impression de ZenFile :';

  @override
  String get thanks_opensource_section => 'Open Source';

  @override
  String get thanks_opensource_note =>
      'ZenFile repose sur les épaules de ces excellents composants open source (sans ordre particulier) :';

  @override
  String get thanks_feedback_section => 'Suggestions et retours';

  @override
  String get thanks_feedback_note =>
      'Merci aux utilisateurs suivants pour leurs précieuses suggestions et rapports de bugs qui ont rendu ZenFile meilleur :';

  @override
  String get thanks_github_note =>
      'Ainsi qu\'à toutes les personnes ayant signalé des problèmes via GitHub Issues :';

  @override
  String get dup_files_title => 'Fichiers en double';

  @override
  String get dup_files_desc =>
      'Repère les fichiers au contenu identique et présélectionne les copies les plus anciennes à nettoyer';

  @override
  String get dup_scan_button => 'Rechercher';

  @override
  String get dup_scanning => 'Recherche des fichiers en double…';

  @override
  String get dup_none => 'Aucun fichier en double trouvé';

  @override
  String dup_found(int count, String size) {
    return '$count groupes de doublons trouvés, $size récupérables';
  }

  @override
  String get dup_auto_hint =>
      'Les copies les plus anciennes sont présélectionnées et la plus récente de chaque groupe est conservée ; ajustez avant de nettoyer';

  @override
  String dup_group_count(int count) {
    return '$count fichiers identiques';
  }

  @override
  String dup_reclaimable(String size) {
    return '$size récupérables';
  }

  @override
  String get dup_keep_label => 'Conserver';

  @override
  String dup_selected(int count) {
    return '$count fichiers sélectionnés';
  }

  @override
  String get dup_clean_button => 'Nettoyer';

  @override
  String get dup_clean_confirm_title => 'Nettoyer les fichiers en double ?';

  @override
  String dup_clean_confirm_body(int count, String size) {
    return '$count fichiers seront supprimés, libérant $size. Annulable si la corbeille est activée, définitif sinon.';
  }

  @override
  String dup_clean_done(int count, String size) {
    return '$count fichiers nettoyés, $size libérés';
  }

  @override
  String get dup_failed =>
      'Échec du nettoyage, vérifiez les autorisations et réessayez';

  @override
  String get smb_share_enum_failed_title =>
      'Impossible de récupérer la liste des partages';

  @override
  String get smb_share_enum_failed_body =>
      'Le serveur a refusé la requête de liste des partages (fréquent sous Windows avec un compte standard). Vous pouvez saisir le nom du partage pour vous connecter directement.';

  @override
  String get smb_share_manual_btn => 'Saisir le nom du partage';

  @override
  String get smb_share_input_title => 'Nom du partage';

  @override
  String get smb_share_input_body =>
      'Saisissez le nom du partage lui-même (par ex. Share, D, Documents), sans adresse IP ni barres obliques.';

  @override
  String get smb_share_input_hint => 'par ex. Share ou D';

  @override
  String get smb_share_input_ok => 'Connecter';

  @override
  String get smb_share_input_cancel => 'Annuler';

  @override
  String docSheetPreviewTruncated(int shown) {
    return 'Cette feuille est volumineuse ; seules les $shown premières lignes sont affichées. Utilisez le bouton en haut à droite pour l\'ouvrir dans une application externe';
  }

  @override
  String ui_storage_total_free(Object free, Object total) {
    return '$total au total, $free libres';
  }

  @override
  String get path_alias_mapped => 'Ouvert via le chemin standard mappé';

  @override
  String get path_alias_internal_mapped =>
      'Ce chemin se trouve dans le stockage interne privé d\'une autre application ; la vue du répertoire externe mappé a été ouverte (illisible si elle n\'y existe pas)';

  @override
  String get ui_category_page_enable => 'Activer la page de catégories';

  @override
  String get ui_category_page_enable_desc =>
      'Désactivé, l\'application démarre sur la page de navigation et la page de catégories n\'apparaît pas dans la barre inférieure';

  @override
  String get ui_time_date_off => 'Désactivé (masquer la date et l\'heure)';

  @override
  String get cancelling_operation => 'Annulation de l\'opération…';

  @override
  String socks5_imported(String tag) {
    return 'SOCKS5 importé : $tag';
  }

  @override
  String get import_sagernet_link_title => 'Importer un lien SagerNet / SOCKS5';

  @override
  String get sagernet_link_invalid =>
      'Format de lien invalide. Attendu : socks5://user:pass@host:port';

  @override
  String get paste_sagernet_link => 'Coller le lien SagerNet (socks5://...)';

  @override
  String get socks5_auth_failed =>
      'SOCKS5 : nom d\'utilisateur ou mot de passe incorrect';

  @override
  String get socks5_proxy_invalid => 'SOCKS5 : hôte ou port du proxy invalide';

  @override
  String get remote_err_access_denied =>
      'Accès refusé : le serveur a refusé l\'accès à ce répertoire (droits de partage insuffisants).';

  @override
  String get editor_toc => 'Sommaire';

  @override
  String get editor_toc_empty => 'Aucun chapitre détecté';

  @override
  String get editor_prev_match => 'Correspondance précédente';

  @override
  String get editor_next_match => 'Correspondance suivante';

  @override
  String get qt_mode_p2p => 'Wi-Fi Direct';

  @override
  String get qt_mode_lan => 'Réseau local';

  @override
  String get qt_lan_discovered_devices => 'Appareils détectés';

  @override
  String get qt_scan_p2p_hint =>
      'Code d\'appairage Wi-Fi Direct détecté : passage à la page Wi-Fi Direct, veuillez scanner à nouveau';

  @override
  String get qt_lan_manual_connect => 'Connexion manuelle';

  @override
  String get qt_lan_manual_hint =>
      'Saisissez l\'IP de l\'appareil, avec port en option (8989 par défaut)';

  @override
  String get qt_lan_favorites => 'Favoris';

  @override
  String get qt_lan_scanning_hint =>
      'Les appareils sur le même Wi-Fi apparaissent automatiquement ; pour les autres réseaux, scannez le QR code ou saisissez l\'IP';

  @override
  String get qt_auto_save => 'Enregistrement auto';

  @override
  String get qt_auto_save_desc =>
      'Recevoir les fichiers sans confirmation manuelle';

  @override
  String get qt_lan_favorite_hint => 'Appui long pour supprimer un favori';

  @override
  String get qt_lan_connect_failed =>
      'Échec de connexion. Vérifiez l\'IP et l\'accessibilité du réseau';

  @override
  String get qt_pair_code_title => 'Mon code d\'appairage';

  @override
  String get qt_pair_code_input_hint =>
      'Saisissez le code d\'appairage à 6 chiffres';

  @override
  String get qt_pair_code_connect => 'Appairer et connecter';

  @override
  String get qt_pair_code_not_found =>
      'Aucun appareil correspondant trouvé. Vérifiez que l\'autre appareil est sur l\'onglet Réseau local et sur le même réseau';

  @override
  String get qt_pair_code_expires_hint =>
      'Valable 5 minutes, actualisé automatiquement à l\'expiration';

  @override
  String get audioSourceTitle => 'Sources audio';

  @override
  String get audioSourceSubtitle =>
      'Importer des sources JS pour rechercher, lire et télécharger';

  @override
  String get audioSourceTabSources => 'Sources';

  @override
  String get audioSourceTabSearch => 'Rechercher des chansons en ligne';

  @override
  String get audioSourceImportFile => 'Importer .js';

  @override
  String get audioSourceImportPaste => 'Coller le script';

  @override
  String get audioSourceLoadExample => 'Charger l’exemple';

  @override
  String get audioSourceGuide => 'Guide du script';

  @override
  String get audioSourceGuideBody =>
      'Importez des scripts JS suivant le modèle d’événements des sources personnalisées de LX Music : nom via @name, sources via lx.send(EVENT_NAMES.inited, sources), gestion de search / musicUrl / lyric / pic via lx.on(EVENT_NAMES.request, ...) et HTTP via lx.request. ZenFile n’inclut aucun catalogue en ligne — la légalité et l’exactitude des sources relèvent de votre responsabilité.';

  @override
  String get audioSourceNoScripts =>
      'Aucun script de source. Importez un .js ou chargez l’exemple';

  @override
  String get audioSourceSelectSource => 'Choisir une source';

  @override
  String get audioSourceSearchHint => 'Saisir des mots-clés';

  @override
  String get audioSourceSearchButton => 'Rechercher';

  @override
  String get audioSourceNoResults => 'Aucun résultat';

  @override
  String get audioSourceDownload => 'Télécharger';

  @override
  String get audioSourceDownloading => 'Téléchargement';

  @override
  String get audioSourceDownloadDone => 'Enregistré dans';

  @override
  String get audioSourcePasteTitle => 'Coller le script source';

  @override
  String get audioSourcePasteHint => 'Coller le script JS complet';

  @override
  String get audioSourceImportUrl => 'Importer depuis URL';

  @override
  String get audioSourceImportUrlTitle => 'Importer une source depuis une URL';

  @override
  String get audioSourceImportUrlHint =>
      'Saisir l’URL http(s) du script source';

  @override
  String get audioSourceNeedSource =>
      'Conserver au moins une source sélectionnée';

  @override
  String get audioSourceNoSearchSupport =>
      'Les sources sélectionnées ne prennent pas en charge la recherche (URL de lecture uniquement). Sélectionnez des sources compatibles avec la recherche.';

  @override
  String get audioSourceChipSearchTip =>
      'Prend en charge la recherche et l’URL de lecture';

  @override
  String get audioSourceChipUrlOnlyTip => 'URL de lecture uniquement';

  @override
  String get audioSourcePreview => 'Écoute en ligne';

  @override
  String get audioSourceDownloadDir => 'Emplacement de téléchargement';

  @override
  String get audioSourceDownloadDirPick =>
      'Choisir le répertoire de téléchargement';

  @override
  String get audioSourceDownloadDirReset => 'Rétablir la valeur par défaut';

  @override
  String get audioSourceSearchEmpty =>
      'Aucun plugin de source audio ajouté. Ajoutez d\'abord des sources sur la page du plugin.';

  @override
  String get audioSourceGoAdd => 'Ajouter une source';

  @override
  String get sevenz_size_warning =>
      'La création d\'archives 7z met en mémoire les données compressées et consomme beaucoup de RAM ; optimisé pour les fichiers de moins de 600 Mo. Utilisez ZIP ou TAR pour les fichiers plus volumineux.';

  @override
  String get ui_queue_local => 'Musique locale';

  @override
  String get ui_queue_online => 'Aperçu en ligne';

  @override
  String get ui_queue_new => 'Nouvelle file';

  @override
  String get ui_queue_delete => 'Supprimer la file';

  @override
  String get ui_queue_rename => 'Renommer la file';

  @override
  String get ui_queue_empty => 'File vide';

  @override
  String get ui_queue_name_hint => 'Nom de la file';

  @override
  String ui_queue_delete_confirm(Object name) {
    return 'Supprimer la file « $name » ?';
  }

  @override
  String get ui_queue_import_songs => 'Importer depuis les files existantes';

  @override
  String get ui_queue_add_to => 'Ajouter à la file';

  @override
  String get ui_queue_added => 'Ajouté à la file';

  @override
  String ui_queue_selected_count(Object count) {
    return '$count sélectionnée(s)';
  }

  @override
  String get ui_file_name_lines => 'Lignes d’affichage du nom';

  @override
  String get ui_file_name_lines_1 => '1 ligne (compact)';

  @override
  String get ui_file_name_lines_3 => '3 lignes';

  @override
  String get ui_file_name_lines_auto => 'Complet auto (jusqu’à 8 lignes)';

  @override
  String get dup_settings_title => 'Paramètres d’analyse';

  @override
  String get dup_scope => 'Portée';

  @override
  String get dup_scope_all => 'Tout le stockage interne';

  @override
  String dup_scope_custom(Object count) {
    return 'Dossiers personnalisés ($count)';
  }

  @override
  String get dup_scope_pick => 'Choisir les dossiers';

  @override
  String get dup_min_size => 'Taille minimale';

  @override
  String get dup_ext_filter => 'Filtre de type';

  @override
  String get dup_ext_hint => 'ex. .mp4,.mkv,.jpg (vide = tous)';

  @override
  String get dup_exclude_keywords => 'Mots-clés à exclure';

  @override
  String get dup_exclude_hint =>
      'ex. Android,DCIM/.thumb (séparés par des virgules)';

  @override
  String get dup_match_mode => 'Méthode de comparaison';

  @override
  String get dup_match_strict => 'Contenu identique (SHA-256)';

  @override
  String get dup_match_quick => 'Même nom et taille (rapide)';

  @override
  String get dup_keep_strategy => 'Conserver par défaut';

  @override
  String get dup_keep_newest => 'Le plus récent';

  @override
  String get dup_keep_oldest => 'Le plus ancien';

  @override
  String get dup_keep_manual => 'Sélection manuelle';

  @override
  String get dup_settings_saved => 'Paramètres enregistrés, nouvelle analyse…';

  @override
  String get analyzer_title => 'Analyseur de fichiers';

  @override
  String get analyzer_desc =>
      'Analyse et nettoie gros fichiers, doublons, fichiers vides et paquets superflus';

  @override
  String get analyzer_open_button => 'Lancer l’analyse';

  @override
  String get analyzer_start_scan => 'Lancer l’analyse';

  @override
  String get analyzer_scope => 'Dossiers analysés';

  @override
  String get analyzer_scope_all => 'Tout le stockage interne';

  @override
  String analyzer_scope_custom(Object count) {
    return 'Dossiers personnalisés ($count)';
  }

  @override
  String get analyzer_scope_pick => 'Choisir les dossiers';

  @override
  String get analyzer_scanning => 'Analyse des fichiers…';

  @override
  String get analyzer_empty => 'Aucun fichier dans cette catégorie';

  @override
  String analyzer_found(Object count, Object size) {
    return '$count éléments, $size au total';
  }

  @override
  String get analyzer_deselect_all => 'Tout désélectionner';

  @override
  String get analyzer_delete => 'Nettoyer la sélection';

  @override
  String analyzer_delete_confirm(Object count, Object size) {
    return 'Supprimer $count fichiers et libérer $size ? Annulable si la corbeille est activée.';
  }

  @override
  String analyzer_done(Object count, Object size) {
    return '$count éléments nettoyés, $size libérés';
  }

  @override
  String get analyzer_sort_size_desc => 'Taille décroissante';

  @override
  String get analyzer_sort_size_asc => 'Taille croissante';

  @override
  String get analyzer_sort_name => 'Nom';

  @override
  String get analyzer_sort_date => 'Date de modification';

  @override
  String get analyzer_dim_large => 'Gros fichiers';

  @override
  String get analyzer_dim_large_threshold => 'Seuil des gros fichiers';

  @override
  String get analyzer_dim_duplicate => 'Doublons';

  @override
  String get analyzer_dim_empty_file => 'Fichiers vides';

  @override
  String get analyzer_dim_empty_folder => 'Dossiers vides';

  @override
  String get analyzer_dim_apk => 'Installateurs';

  @override
  String get analyzer_dim_archive => 'Archives';

  @override
  String get analyzer_dim_temp => 'Fichiers temporaires';

  @override
  String get analyzer_dim_similar_image => 'Images similaires';

  @override
  String get analyzer_dim_similar_video => 'Vidéos similaires';

  @override
  String analyzer_similar_group(Object count) {
    return 'Groupe similaire ($count)';
  }

  @override
  String get analyzer_similar_hint =>
      'Similaire ne signifie pas identique ; vérifiez avant de supprimer';

  @override
  String get analyzer_rescan => 'Réanalyser';

  @override
  String analyzer_scanned_files(Object count) {
    return '$count fichiers analysés';
  }

  @override
  String analyzer_delete_folder_confirm(Object count) {
    return 'Supprimer $count dossiers vides ?';
  }
}
