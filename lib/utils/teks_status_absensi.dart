String teksStatusAbsensi(String? status) {
  switch (status) {
    case 'late':
      return 'terlambat';
    case 'ontime':
      return 'tepat waktu';
    case 'before the time':
      return 'pulang sebelum waktunya';
    case 'nodistance':
      return 'terlalu jauh dari lokasi';
    default:
      return status ?? '';
  }
}
