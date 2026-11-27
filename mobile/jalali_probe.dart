import 'package:shamsi_date/shamsi_date.dart';

void main() {
  print('1403/12/1 = ${Jalali(1403, 12, 1).toGregorian()}');
  print('1403/12/30 = ${Jalali(1403, 12, 30).toGregorian()}');
  print('1404/12/1 = ${Jalali(1404, 12, 1).toGregorian()}');
  print('1404/12/29 = ${Jalali(1404, 12, 29).toGregorian()}');
  print('1405/1/1 = ${Jalali(1405, 1, 1).toGregorian()}');
  print('1404/1/1 = ${Jalali(1404, 1, 1).toGregorian()}');
}
