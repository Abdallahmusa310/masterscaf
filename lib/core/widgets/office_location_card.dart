// // lib/features/setting/widgets/office_location_card.dart
// import 'dart:async';

// import 'package:easy_localization/easy_localization.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:geolocator/geolocator.dart';
// import 'package:masterscaf/core/error/error_banner.dart';
// import 'package:masterscaf/core/error/error_mapper.dart';
// import 'package:masterscaf/core/theme/app_colors.dart';
// import 'package:masterscaf/core/theme/app_text.dart';
// import 'package:masterscaf/core/widgets/shared_button.dart';
// import 'package:masterscaf/core/widgets/shared_text_field.dart';
// import 'package:masterscaf/features/setting/data/app_settings.dart';
// import 'package:masterscaf/features/setting/data/settings_repository.dart';
// import 'package:url_launcher/url_launcher.dart';

// /// HR: where the company office is. Each check-in and check-out later shows its distance
// /// from here (information only). Loads and saves by itself, separate from the main settings form.
// class OfficeLocationCard extends StatefulWidget {
//   const OfficeLocationCard({super.key});

//   @override
//   State<OfficeLocationCard> createState() => _OfficeLocationCardState();
// }

// class _OfficeLocationCardState extends State<OfficeLocationCard> {
//   static const _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

//   final _repo = SettingsRepository();
//   final _lat = TextEditingController();
//   final _lng = TextEditingController();
//   final _radius = TextEditingController(text: '200');

//   OfficeLocation? _saved;
//   bool _loading = true;
//   String? _loadError;

//   bool _locating = false;
//   bool _saving = false;
//   String? _error;
//   String? _hint;
//   bool _hintIsWarning = false;

//   @override
//   void initState() {
//     super.initState();
//     _load();
//   }

//   @override
//   void dispose() {
//     _lat.dispose();
//     _lng.dispose();
//     _radius.dispose();
//     super.dispose();
//   }

//   Future<void> _load() async {
//     setState(() {
//       _loading = true;
//       _loadError = null;
//     });
//     try {
//       final o = await _repo.fetchOffice();
//       if (!mounted) return;
//       setState(() {
//         _saved = o;
//         if (o.isSet) {
//           _lat.text = o.lat!.toStringAsFixed(6);
//           _lng.text = o.lng!.toStringAsFixed(6);
//         }
//         _radius.text = '${o.radiusM}';
//       });
//     } catch (e) {
//       debugPrint('OFFICE LOAD ERROR: ${e.runtimeType} -> $e');
//       if (!mounted) return;
//       setState(() => _loadError = mapError(e));
//     } finally {
//       if (mounted) setState(() => _loading = false);
//     }
//   }

//   /// Accepts Arabic-Indic digits and a decimal comma, so Arabic keyboards work too.
//   String _normalize(String s) {
//     var out = s
//         .trim()
//         .replaceAll('٫', '.')
//         .replaceAll(',', '.')
//         .replaceAll('−', '-');
//     for (var i = 0; i < 10; i++) {
//       out = out.replaceAll(_arabicDigits[i], '$i');
//     }
//     return out;
//   }

//   double? _parse(String s) => double.tryParse(_normalize(s));

//   bool _validCoordinates(double? lat, double? lng) =>
//       lat != null &&
//       lng != null &&
//       lat >= -90 &&
//       lat <= 90 &&
//       lng >= -180 &&
//       lng <= 180;

//   void _fail(String key) {
//     if (mounted) setState(() => _error = tr(key));
//   }

//   Future<void> _useMyLocation() async {
//     if (_locating) return;
//     setState(() {
//       _locating = true;
//       _error = null;
//       _hint = null;
//     });
//     try {
//       if (!await Geolocator.isLocationServiceEnabled()) {
//         _fail('attendance_check_in.gps_disabled');
//         return;
//       }
//       var permission = await Geolocator.checkPermission();
//       if (permission == LocationPermission.denied) {
//         permission = await Geolocator.requestPermission();
//       }
//       if (permission == LocationPermission.denied) {
//         _fail('attendance_check_in.permission_required');
//         return;
//       }
//       if (permission == LocationPermission.deniedForever) {
//         _fail('attendance_check_in.permission_blocked');
//         return;
//       }

//       final pos = await Geolocator.getCurrentPosition(
//         locationSettings: const LocationSettings(
//           accuracy: LocationAccuracy.best,
//           timeLimit: Duration(seconds: 20),
//         ),
//       );
//       if (!mounted) return;
//       setState(() {
//         _lat.text = pos.latitude.toStringAsFixed(6);
//         _lng.text = pos.longitude.toStringAsFixed(6);
//         _hintIsWarning = pos.accuracy > 50;
//         _hint = _hintIsWarning
//             ? tr('office.low_accuracy')
//             : tr(
//                 'office.accuracy',
//                 namedArgs: {'meters': pos.accuracy.round().toString()},
//               );
//       });
//     } on TimeoutException {
//       _fail('attendance_check_in.location_unavailable');
//     } catch (e) {
//       debugPrint('OFFICE LOCATE ERROR: ${e.runtimeType} -> $e');
//       _fail('attendance_check_in.location_unavailable');
//     } finally {
//       if (mounted) setState(() => _locating = false);
//     }
//   }

//   Future<void> _openMap() async {
//     final lat = _parse(_lat.text);
//     final lng = _parse(_lng.text);
//     if (!_validCoordinates(lat, lng)) {
//       _fail('office.invalid_coordinates');
//       return;
//     }
//     try {
//       final uri = Uri.parse(
//         'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
//       );
//       final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
//       if (!opened) _fail('attendance_details.map_error');
//     } catch (e) {
//       debugPrint('OFFICE MAP ERROR: ${e.runtimeType} -> $e');
//       _fail('attendance_details.map_error');
//     }
//   }

//   Future<void> _save() async {
//     if (_saving) return;
//     FocusScope.of(context).unfocus();

//     final lat = _parse(_lat.text);
//     final lng = _parse(_lng.text);
//     final radius = int.tryParse(_normalize(_radius.text));
//     if (!_validCoordinates(lat, lng)) {
//       _fail('office.invalid_coordinates');
//       return;
//     }
//     if (radius == null || radius < 20 || radius > 5000) {
//       _fail('office.invalid_radius');
//       return;
//     }

//     final ok = await showDialog<bool>(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         title: Text(tr('office.confirm_title'), style: AppText.title),
//         content: Text(tr('office.confirm_message'), style: AppText.body),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(ctx, false),
//             child: Text(tr('common.cancel'), style: AppText.link),
//           ),
//           TextButton(
//             onPressed: () => Navigator.pop(ctx, true),
//             child: Text(tr('common.confirm'), style: AppText.link),
//           ),
//         ],
//       ),
//     );
//     if (ok != true) return;

//     setState(() {
//       _saving = true;
//       _error = null;
//     });
//     try {
//       final office = OfficeLocation(lat: lat, lng: lng, radiusM: radius);
//       await _repo.saveOffice(office);
//       if (!mounted) return;
//       setState(() => _saved = office);
//       ScaffoldMessenger.of(
//         context,
//       ).showSnackBar(SnackBar(content: Text(tr('office.saved'))));
//     } catch (e) {
//       debugPrint('OFFICE SAVE ERROR: ${e.runtimeType} -> $e');
//       if (!mounted) return;
//       setState(() => _error = mapError(e));
//     } finally {
//       if (mounted) setState(() => _saving = false);
//     }
//   }

//   Widget _field(
//     String labelKey,
//     TextEditingController controller, {
//     required bool decimal,
//   }) {
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Text(tr(labelKey), style: AppText.caption),
//         SizedBox(height: 4.h),
//         SharedTextFeild(
//           controller: controller,
//           hintText: tr(labelKey),
//           textcolor: Appcolors.black,
//           keyboardType: decimal
//               ? const TextInputType.numberWithOptions(
//                   decimal: true,
//                   signed: true,
//                 )
//               : TextInputType.number,
//           inputFormatters: [
//             FilteringTextInputFormatter.allow(
//               decimal ? RegExp(r'[0-9٠-٩.,٫\-−]') : RegExp(r'[0-9٠-٩]'),
//             ),
//           ],
//         ),
//       ],
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     final saved = _saved;
//     return Container(
//       width: double.infinity,
//       padding: EdgeInsets.all(16.w),
//       decoration: BoxDecoration(
//         color: Appcolors.white,
//         borderRadius: BorderRadius.circular(14.r),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(tr('office.title'), style: AppText.title),
//           SizedBox(height: 4.h),
//           Text(tr('office.description'), style: AppText.caption),
//           SizedBox(height: 12.h),
//           if (_loading)
//             const Center(
//               child: CircularProgressIndicator(color: Appcolors.orange),
//             )
//           else if (_loadError != null) ...[
//             ErrorBanner(message: _loadError!),
//             TextButton(
//               onPressed: _load,
//               child: Text(tr('common.retry'), style: AppText.link),
//             ),
//           ] else ...[
//             Text(
//               saved != null && saved.isSet
//                   ? tr(
//                       'office.current',
//                       namedArgs: {
//                         'lat': saved.lat!.toStringAsFixed(6),
//                         'lng': saved.lng!.toStringAsFixed(6),
//                         'radius': '${saved.radiusM}',
//                       },
//                     )
//                   : tr('office.not_set'),
//               style: AppText.bodyBold,
//             ),
//             SizedBox(height: 12.h),
//             Sharedboutton(
//               text: tr('office.use_my_location'),
//               color: Appcolors.white,
//               bordercolor: Appcolors.border,
//               colortext: Appcolors.black,
//               width: double.infinity,
//               height: 48.h,
//               fontsize: 14.sp,
//               isLoading: _locating,
//               loaderColor: Appcolors.orange,
//               onTap: _useMyLocation,
//             ),
//             if (_hint != null) ...[
//               SizedBox(height: 6.h),
//               Text(
//                 _hint!,
//                 style: AppText.caption.copyWith(
//                   color: _hintIsWarning
//                       ? Appcolors.warningFg
//                       : Appcolors.successFg,
//                 ),
//               ),
//             ],
//             SizedBox(height: 12.h),
//             _field('office.latitude', _lat, decimal: true),
//             SizedBox(height: 12.h),
//             _field('office.longitude', _lng, decimal: true),
//             SizedBox(height: 12.h),
//             _field('office.radius', _radius, decimal: false),
//             SizedBox(height: 12.h),
//             Sharedboutton(
//               text: tr('office.open_map'),
//               color: Appcolors.white,
//               bordercolor: Appcolors.border,
//               colortext: Appcolors.black,
//               width: double.infinity,
//               height: 48.h,
//               fontsize: 14.sp,
//               onTap: _openMap,
//             ),
//             SizedBox(height: 10.h),
//             Sharedboutton(
//               text: tr('office.save'),
//               color: Appcolors.orange,
//               width: double.infinity,
//               height: 52.h,
//               fontsize: 16.sp,
//               isLoading: _saving,
//               onTap: _save,
//             ),
//             if (_error != null) ...[
//               SizedBox(height: 12.h),
//               ErrorBanner(message: _error!),
//             ],
//           ],
//         ],
//       ),
//     );
//   }
// }
