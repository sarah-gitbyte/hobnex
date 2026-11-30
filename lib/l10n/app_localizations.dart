class AppLocalizations {
  final String locale;

  const AppLocalizations(this.locale);

  bool get isEnglish => locale == 'en';

  String tr(String ms, String en) => isEnglish ? en : ms;

  String get generateTab => tr('Jana Hobi', 'Generate Hobby');
  String get challengesTab => tr('Cabaran', 'Challenges');
  String get feedTab => tr('Feed', 'Feed');
  String get analyticsTab => tr('Analitik', 'Analytics');
  String get settingsTab => tr('Tetapan', 'Settings');

  String get hello => tr('Hai', 'Hi');
  String get login => tr('Log Masuk', 'Log In');
  String get register => tr('Daftar', 'Register');
  String get createAccount => tr('Cipta Akaun & Pilih Tema Anda', 'Create Account & Choose Your Theme');
  String get loginAccount => tr('Log Masuk ke Akaun Anda', 'Log in to Your Account');
  String get nickname => tr('Nama Panggilan', 'Nickname');
  String get age => tr('Umur', 'Age');
  String get chooseTheme => tr('Pilih Tema Pilihan:', 'Choose Your Theme:');
  String get email => tr('Emel', 'Email');
  String get password => tr('Kata Laluan', 'Password');
  String get registerAndLogin => tr('Daftar & Masuk', 'Register & Log In');
  String get alreadyAccount => tr('Sudah ada akaun? Log Masuk', 'Already have an account? Log In');
  String get newUser => tr('Pengguna baharu? Cipta Akaun', 'New user? Create Account');
  String get fillEmailPassword => tr('Sila isi emel dan kata laluan.', 'Please enter email and password.');
  String get enterName => tr('Sila masukkan nama anda.', 'Please enter your name.');
  String get emailRegistered => tr('Emel ini telah didaftarkan. Sila log masuk.', 'This email is already registered. Please log in.');
  String get invalidLogin => tr('Emel atau kata laluan tidak sepadan.', 'Email or password does not match.');

  String get generatorTitle => tr('1. Pilih 1 daripada 12 Tema Hobi', '1. Choose 1 of 12 Hobby Themes');
  String get generatorInputs => tr('2. Masukkan Bajet, Masa Lapang & Sumber Sedia Ada', '2. Enter Budget, Free Time & Available Resources');
  String get budget => tr('Bajet (RM)', 'Budget (MYR)');
  String get freeTime => tr('Masa Lapang (minit)', 'Free Time (minutes)');
  String get resources => tr('Sumber Sedia Ada (cth: kertas warna, cat air, telefon)', 'Available Resources (e.g. colored paper, paint, phone)');
  String get generate => tr('Fikirkan Hobi & Jana 3 Mini Challenges', 'Find a Hobby & Generate 3 Mini Challenges');
  String get suitableHobby => tr('Cadangan Hobi Sesuai', 'Recommended Hobby');
  String get description => tr('Penerangan', 'Description');
  String get materials => tr('Bahan Diperlukan', 'Materials Needed');
  String get difficulty => tr('Tahap Kesukaran', 'Difficulty Level');
  String get estimatedTime => tr('Anggaran Masa', 'Estimated Time');
  String get viewChallenges => tr('Lihat 3 Tahap Mini Challenges', 'View 3 Mini Challenge Levels');

  String get generateFirst => tr('Sila jana hobi dahulu pada tab Jana Hobi.', 'Please generate a hobby first in the Generate Hobby tab.');
  String get settingsTitle => tr('Tetapan Profil & Tema', 'Profile & Theme Settings');
  String get username => tr('Nama Pengguna', 'Username');
  String get language => tr('Bahasa', 'Language');
  String get chooseLanguage => tr('Pilih Bahasa Aplikasi:', 'Choose App Language:');
  String get bahasaMalaysia => 'Bahasa Melayu';
  String get english => 'English';
  String get saveChanges => tr('Simpan Perubahan Profil & Tema', 'Save Profile & Theme Changes');
  String get saved => tr('Profil & tema berjaya dikemaskini!', 'Profile & theme updated successfully!');
  String get logout => tr('Log Keluar', 'Log Out');

  String get chooseOneTheme => tr('Pilih 1 daripada 12 Tema Hobi', 'Choose 1 of 12 Hobby Themes');
  String get enterBudgetTimeResources => tr('Masukkan Bajet, Masa Lapang & Sumber Sedia Ada', 'Enter Budget, Free Time & Available Resources');
  String get noChallengesYet => tr('Sila jana hobi dahulu pada tab Jana Hobi.', 'Please generate a hobby first in the Generate Hobby tab.');
  String get allPlans => tr('Semua Pelan', 'All Plans');
  String get low => tr('Rendah', 'Low');
  String get mid => tr('Sederhana', 'Medium');
  String get high => tr('Tinggi', 'High');
  String get completed => tr('Selesai', 'Completed');
  String get markCompleted => tr('Tanda Selesai', 'Mark Completed');
  String get uploadResult => tr('Upload Gambar Hasil', 'Upload Result Image');
  String get saveShare => tr('Simpan & Kongsi ke Feed', 'Save & Share to Feed');
  String get feedTitle => tr('Feed Komuniti', 'Community Feed');
  String get noPosts => tr('Belum ada perkongsian lagi.', 'No posts yet.');
  String get analyticalDashboard => tr('Papan Analitik', 'Analytics Dashboard');
  String get noChallengeData => tr('Tiada data cabaran lagi.', 'No challenge data yet.');
  String get noThemeData => tr('Belum ada tema dicuba.', 'No themes tried yet.');
  String get plans => tr('pelan', 'plans');
  String get from => tr('daripada', 'of');
  String get finished => tr('selesai', 'completed');
  String get themeApp => tr('Pilih Tema Aplikasi:', 'Choose App Theme:');
}
