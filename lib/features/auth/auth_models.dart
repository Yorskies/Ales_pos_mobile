class UserProfile {
  const UserProfile({
    required this.idUser,
    required this.username,
    required this.namaUser,
    required this.kasir,
  });

  final String idUser;
  final String username;
  final String namaUser;
  final String kasir;

  /// Definisi admin di backend (`User::isAdmin()`): Kasir bernilai '0' atau 'N'.
  bool get isAdmin => kasir == '0' || kasir.toUpperCase() == 'N';

  String get displayName => namaUser.trim().isNotEmpty ? namaUser.trim() : username;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      idUser: json['ID_User']?.toString() ?? '',
      username: json['Usern']?.toString() ?? '',
      namaUser: json['NamaUser']?.toString() ?? '',
      kasir: json['Kasir']?.toString().trim() ?? '',
    );
  }
}

class StoreProfile {
  const StoreProfile({
    required this.storeName,
    required this.storeTagline,
    required this.storeAddress,
    required this.storePhone,
  });

  final String storeName;
  final String storeTagline;
  final String storeAddress;
  final String storePhone;

  factory StoreProfile.fromJson(Map<String, dynamic> json) {
    return StoreProfile(
      storeName: json['store_name']?.toString() ?? 'POS ALES',
      storeTagline: json['store_tagline']?.toString() ?? '',
      storeAddress: json['store_address']?.toString() ?? '',
      storePhone: json['store_phone']?.toString() ?? '',
    );
  }
}

class SyncStatus {
  const SyncStatus({
    required this.mode,
    required this.aktif,
    required this.waktu,
    required this.terlambat,
    required this.galat,
  });

  final String mode;
  final bool aktif;
  final String? waktu;
  final bool terlambat;
  final String? galat;

  bool get isCloudMirror => mode == 'cloud';

  factory SyncStatus.fromJson(Map<String, dynamic> json) {
    return SyncStatus(
      mode: json['mode']?.toString() ?? 'toko',
      aktif: json['aktif'] == true,
      waktu: json['waktu']?.toString(),
      terlambat: json['terlambat'] == true,
      galat: json['galat']?.toString(),
    );
  }
}
