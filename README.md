# 📝 Correcteur QCM — Gestion et correction automatique d'examens

> Créez vos examens QCM, générez les grilles de réponses en PDF, photographiez les copies et obtenez les notes automatiquement.

![Flutter](https://img.shields.io/badge/Flutter-Dart-0081A7?style=flat-square)
![SQLite](https://img.shields.io/badge/SQLite-sqflite-00AFB9?style=flat-square)
![OpenCV](https://img.shields.io/badge/OpenCV-OMR-F07167?style=flat-square)
![ML Kit](https://img.shields.io/badge/Google_ML_Kit-OCR-0081A7?style=flat-square)

Projet académique — ISET Charguia, Licence Technologie de l'Informatique, Systèmes Embarqués et Mobiles.

---

## 📖 Présentation

**Correcteur QCM** est une application mobile **Flutter** qui permet aux enseignants de gérer des examens à choix multiples et de les corriger automatiquement à partir d'une simple photo des copies, grâce à la reconnaissance optique de marques (**OMR**) et de texte (**OCR**).

## ✨ Fonctionnalités

- 🗂️ **Gestion des examens et des questions** (base locale SQLite)
- ⌨️ **Saisie manuelle** des questions ou **import d'un fichier JSON**
- 🌐 **Éditeur HTML** de saisie des QCM avec export JSON
- 🔀 **Plusieurs versions** de l'examen (A/B…) avec questions mélangées
- 📄 **Grilles de réponses PDF au format A4** : 6 grilles par page, 20 questions, **QR Code** par version
- 📸 **Photo des copies** : détection des cases cochées (OMR) et lecture du nom de l'étudiant (OCR)
- ✅ **Correction stricte « tout ou rien »** par question
- 📊 **Consultation des résultats** par examen et par étudiant

## ⚙️ Fonctionnement

```
1. Créer l'examen        → saisie manuelle ou import JSON
2. Générer les versions  → questions mélangées (A, B, …)
3. Imprimer les grilles  → PDF A4, 6 grilles/page, QR Code par version
4. Photographier copies  → scan du QR Code → OMR (réponses) + OCR (nom)
5. Correction auto       → note calculée, résultats enregistrés
```

## 💻 Technologies

| Technologie | Usage |
|---|---|
| **Flutter / Dart** | Application mobile |
| **SQLite (sqflite)** | Stockage local des examens, questions, résultats |
| **OpenCV** | Traitement d'image, détection des cases cochées (OMR) |
| **Google ML Kit** | Reconnaissance du nom (OCR) |
| **qr_flutter** | Génération des QR Codes |
| **mobile_scanner** | Lecture des QR Codes |
| **WebView** | Éditeur HTML de saisie des QCM |

## 🚀 Installation

```bash
# Cloner le projet
git clone https://github.com/VOTRE_COMPTE/qcm-corrector.git
cd qcm-corrector

# Installer les dépendances
flutter pub get

# Lancer l'application
flutter run
```

**Prérequis :** Flutter SDK, Android Studio, un téléphone Android (recommandé pour tester la caméra) ou un émulateur.

## 🧾 Format du fichier JSON d'import

```json
{
  "examen": "Examen Systèmes Embarqués",
  "questions": [
    {
      "question": "Quel microcontrôleur intègre le WiFi ?",
      "options": ["Arduino Uno", "ESP32", "ATmega328", "PIC16F"],
      "reponses_correctes": [1]
    }
  ]
}
```

> ⚠️ Adaptez ce format à celui réellement utilisé par votre application.

## 📁 Structure du projet

```
qcm-corrector/
├── lib/
│   ├── main.dart
│   ├── database/       # SQLite (examens, questions, résultats)
│   ├── screens/        # Pages de l'application
│   ├── services/       # PDF, QR Code, OMR, OCR, correction
│   └── models/
├── assets/
│   └── editor.html     # Éditeur HTML des QCM (export JSON)
├── docs/               # Cahier des charges, schémas
└── README.md
```

## 📸 Aperçu

> Ajouter ici les captures d'écran de l'application et un exemple de grille PDF :
>
> `![Examens](assets/screens/examens.png)`
> `![Grille PDF](docs/grille.png)`

## 🔮 Améliorations futures

- Correction avec points partiels
- Export des résultats en Excel / CSV
- Statistiques par question et par classe
- Synchronisation cloud et partage entre enseignants

## 👩‍💻 Auteure

**Eya Ben Azzouz** — ISET Charguia

## 📄 Licence

Projet académique — libre d'utilisation à des fins éducatives.
