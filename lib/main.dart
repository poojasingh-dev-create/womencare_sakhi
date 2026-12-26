import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:gal/gal.dart';
import 'dart:math';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/rendering.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:csv/csv.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:path_provider/path_provider.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final String _ghHost = 'raw.' + 'githubusercontent.com';
final Uri kContentJsonUri = Uri.https(
  _ghHost,
  '/poojasingh-dev-create/womencare_sakhi/main/content.json',
);
final String kPlayStoreUrl = Uri.https(
  'play.' + 'google.' + 'com',
  '/store/apps/details',
  {'id': 'com.shecare.sakhi.womencare_sakhi'},
).toString();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
  
  const AndroidInitializationSettings initAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(android: initAndroid),
    onDidReceiveNotificationResponse: (NotificationResponse details) {
      if (details.payload == 'water_tracker') {
        navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const WaterPage()));
      } else if (details.payload == 'alarm_page') {
                } else if (details.payload == 'alarm_page') {
          navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const AlarmPage()));
        } else if (details.payload == 'deals_page') {
          navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const SakhiDealsPage()));
        }

    },
  );
    Timer.periodic(const Duration(seconds: 20), (_) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final minuteStamp = '${now.year}-${now.month}-${now.day}_${now.hour}:${now.minute}';
      if (prefs.getString('last_fired_minute') == minuteStamp) return;

      final rawAlarms = prefs.getString('saved_permanent_alarms');
      if (rawAlarms != null) {
        final list = jsonDecode(rawAlarms) as List;
        for (final a in list) {
          if (a['hour'] == now.hour && a['minute'] == now.minute) {
            await prefs.setString('last_fired_minute', minuteStamp);
            const details = NotificationDetails(
              android: AndroidNotificationDetails(
                'shecare_alarm_live_v8',
                'SheCare Alarm',
                importance: Importance.max,
                priority: Priority.max,
                playSound: true,
                enableVibration: true,
              ),
            );
            await flutterLocalNotificationsPlugin.show(
              (a['id'] ?? 101) as int,
              '⏰ SheCare Sakhi अलार्म!',
              (a['task'] ?? 'आपका अलार्म समय हो गया है!').toString(),
              details,
            );
            break;
          }
        }
      }

      if ((prefs.getBool('water_reminder_on') ?? false) && now.minute == 0 && now.hour >= 8 && now.hour <= 21) {
        await prefs.setString('last_fired_minute', minuteStamp);
        const wDetails = NotificationDetails(
          android: AndroidNotificationDetails(
            'shecare_water_live_v8',
            'SheCare Water Reminder',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        await flutterLocalNotificationsPlugin.show(
          88008,
          '💧 पानी पीने का समय हो गया है!',
          'सखी, सेहत और ताज़गी के लिए 1 गिलास पानी पिएं 💧',
          wDetails,
        );
      }
    } catch (_) {}
  });
       MobileAds.instance.initialize();


  runApp(const SheCareApp());
}
Future<void> schedule24HourReminder(int id, String title, String body) async {
  try {
    final target = tz.TZDateTime.now(tz.local).add(const Duration(hours: 24));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'shecare_24h_channel',
        'SheCare 24-Hour Alerts',
        channelDescription: 'Daily unlock alerts for Garden, Envelope & Glow Journey',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        sound: UriAndroidNotificationSound('content://settings/system/notification_sound'),
        enableVibration: true,
      ),
    );
    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      target,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  } catch (_) {}
}
final Map<String, String> _sakhiTransCache = {};

Future<String> translateToSelectedLang(String text, String langCode) async {
  if (text.trim().isEmpty || langCode == 'hi') return text;
  final key = '${langCode}_$text';
  if (_sakhiTransCache.containsKey(key)) return _sakhiTransCache[key]!;
  try {
        final uri = Uri.https(
      'https://googleapis.com',
      '/translate_a/single',
      {'client': 'gtx', 'sl': 'hi', 'tl': langCode, 'dt': 't', 'q': text},
    );

    final res = await http.get(uri).timeout(const Duration(seconds: 6));
    if (res.statusCode == 200) {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      final sb = StringBuffer();
      for (final part in (decoded[0] as List)) {
        if (part[0] != null) sb.write(part[0]);
      }
      final out = sb.toString().trim();
      if (out.isNotEmpty) {
        _sakhiTransCache[key] = out;
        return out;
      }
    }
  } catch (_) {}
  return text;
}

Future<void> checkAndNotifyNewDeals() async {
  try {
    final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 7));
    if (res.statusCode == 200) {
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      final deals = list.where((e) => (e['category'] ?? '').toString().toLowerCase() == 'deals').toList();
      if (deals.isEmpty) return;
      final latestTitle = (deals.first['title'] ?? 'नई सखी शॉपिंग डील!').toString();
      final prefs = await SharedPreferences.getInstance();
      final lastSeen = prefs.getString('last_notified_deal_title') ?? '';
      if (latestTitle != lastSeen) {
        await prefs.setString('last_notified_deal_title', latestTitle);
        const details = NotificationDetails(
          android: AndroidNotificationDetails(
            'shecare_deals_alert_v1',
            'SheCare Shopping Deals Alerts',
            channelDescription: 'Instant notifications when new shopping deals arrive',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            sound: UriAndroidNotificationSound('content://settings/system/notification_sound'),
            enableVibration: true,
          ),
        );
        await flutterLocalNotificationsPlugin.show(
          77001,
          '🛍️ नई सखी महा-डील आ गई है!',
          '$latestTitle — टच करके अभी देखें ✨',
          details,
          payload: 'deals_page',
        );
      }
    }
  } catch (_) {}
}
class SakhiAdManager {
    static const String bannerId = 'ca-app-pub-1589655891673524/5091293424';

  static const String interstitialId = 'ca-app-pub-1589655891673524/8129627528';
  static const String rewardedId = 'ca-app-pub-1589655891673524/6893080822';

  static InterstitialAd? _interstitialAd;
  static RewardedAd? _rewardedAd;
  static int _clickCount = 0;

  static void loadInterstitial() {
    InterstitialAd.load(
      adUnitId: interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (_) => _interstitialAd = null,
      ),
    );
  }

  static void showInterstitialOccasionally() {
    _clickCount++;
    if (_clickCount % 3 == 0 && _interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null;
      loadInterstitial();
    } else if (_interstitialAd == null) {
      loadInterstitial();
    }
  }

  static void loadRewarded() {
    RewardedAd.load(
      adUnitId: rewardedId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => _rewardedAd = ad,
        onAdFailedToLoad: (_) => _rewardedAd = null,
      ),
    );
  }

  static void showRewarded(VoidCallback onReward) {
    if (_rewardedAd != null) {
      _rewardedAd!.show(onUserEarnedReward: (_, __) => onReward());
      _rewardedAd = null;
      loadRewarded();
    } else {
      loadRewarded();
    }   
        }
    static Widget bannerWidget() => const SakhiBannerWidget();
}
class SakhiBannerWidget extends StatefulWidget {
  const SakhiBannerWidget({super.key});
  @override
  State<SakhiBannerWidget> createState() => _SakhiBannerWidgetState();
}

class _SakhiBannerWidgetState extends State<SakhiBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _bannerAd = BannerAd(
      adUnitId: SakhiAdManager.bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) return const SizedBox.shrink();
    return Container(
      alignment: Alignment.center,
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

class SheCareApp extends StatelessWidget {
  const SheCareApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'SheCare Sakhi',
      theme: ThemeData(primaryColor: const Color(0xFFE91E63), scaffoldBackgroundColor: const Color(0xFFFFF5F7), useMaterial3: true),
      home: const SplashScreen(),
    );
  }
}




class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}


class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1000), () {

      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const GreetingScreen()));
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(image: DecorationImage(image: AssetImage('image_280732b5.jpg'), fit: BoxFit.cover)),
        child: Container(
          decoration: BoxDecoration(gradient: LinearGradient(colors: [Colors.pink.shade900.withOpacity(0.5), Colors.pink.shade700.withOpacity(0.75)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('SheCare Sakhi', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 8, color: Colors.black54)])),
              SizedBox(height: 8),
              Text('Har Nari Ki Sacchi Saheli ✨', style: TextStyle(fontSize: 17, color: Colors.white, fontWeight: FontWeight.w500)),
              SizedBox(height: 70),
            ],
          ),
        ),
      ),
    );
  }
}


class GreetingScreen extends StatefulWidget {
  const GreetingScreen({super.key});
  @override
  State<GreetingScreen> createState() => _GreetingScreenState();
}


class _GreetingScreenState extends State<GreetingScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1000), () {

      if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage()));
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFFFF0F5), Color(0xFFF8BBD0)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('💖✨', style: TextStyle(fontSize: 60)),
            SizedBox(height: 16),
            Text('Hello Beautiful!', style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Color(0xFF880E4F))),
            SizedBox(height: 10),
            Text('Your Daily Companion for Care & Joy 🌸', style: TextStyle(fontSize: 16, color: Color(0xFFAD1457))),
          ],
        ),
      ),
    );
  }
}
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}


class _LoginPageState extends State<LoginPage> {
  final TextEditingController _phoneCtrl = TextEditingController();
  bool agreed = true;


  @override
  void initState() {
    super.initState();
    _checkAlreadyLoggedIn();
  }


  Future<void> _checkAlreadyLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString('user_phone') != null && mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeDashboard()));
    }
  }


  void _showTerms() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('📜 Terms & Conditions'),
        content: const SingleChildScrollView(
          child: Text('1. SheCare Sakhi is designed for women safety, health & home utility.\n2. Period Tracker, BMI & Health Tips are for general awareness only; consult a doctor for medical advice.\n3. Your Secret Diary PIN, notes & emergency contacts stay securely on your own device.\n4. Use SOS only during real emergencies.'),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('I Agree ✅'))],
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFFFF0F5), Color(0xFFFCE4EC)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🌸', style: TextStyle(fontSize: 60)),
            const SizedBox(height: 10),
            const Text('Welcome to SheCare Sakhi', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF880E4F))),
            const SizedBox(height: 6),
            const Text('Login with your mobile number for alerts & safety', style: TextStyle(color: Colors.black54)),
            const SizedBox(height: 20),
            TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, maxLength: 10, decoration: const InputDecoration(prefixText: '+91 ', labelText: 'Enter 10-Digit Mobile Number', border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
            Row(
              children: [
                Checkbox(value: agreed, activeColor: const Color(0xFFE91E63), onChanged: (v) => setState(() => agreed = v!)),
                Expanded(child: InkWell(onTap: _showTerms, child: const Text('I agree to Terms & Conditions (Read)', style: TextStyle(decoration: TextDecoration.underline, fontSize: 12, color: Color(0xFF880E4F))))),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
                onPressed: () async {
                  if (_phoneCtrl.text.length == 10 && agreed) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('user_phone', _phoneCtrl.text);
                    if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeDashboard()));
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter valid 10-digit number & accept Terms')));
                  }
                },
                child: const Text('Login & Continue 🚀', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class HomeDashboard extends StatefulWidget {
  const HomeDashboard({super.key});
  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}


class _HomeDashboardState extends State<HomeDashboard> {
  String lang = 'EN';
  bool isGridView = true;
  double fontScale = 1.0;
  double iconSize = 30.0;
  String timeStr = '';
  Timer? _clockTimer;
  int quoteIndex = 0;


  final Map<String, Map<String, String>> tr = {
    'EN': {'welcome': 'Hello Beautiful! ✨', 'quoteTitle': 'आज का सुविचार', 'alarm': 'Alarm & Reminder', 'water': 'Water Tracker', 'tiffin': 'Kids Tiffin', 'recipe': 'Quick Recipes', 'kitchen': 'Kitchen & Home', 'beauty': 'Health & Beauty', 'salon': 'Home Salon', 'bhakti': 'Bhakti Path', 'period': 'Period Tracker', 'bmi': 'BMI Calculator', 'yoga': 'Yoga & Exercise', 'diary': 'Secret Diary', 'grocery': 'Grocery List', 'video': 'AI Video Guide', 'budget': 'Smart Budget', 'rate': 'Rate & Review'},
    'HI': {'welcome': 'नमस्ते सखी! ✨', 'quoteTitle': 'आज का सुविचार', 'alarm': 'अलार्म व रिमाइंडर', 'water': 'वाटर ट्रैकर', 'tiffin': 'किड्स टिफिन', 'recipe': 'झटपट रेसिपी', 'kitchen': 'किचन और होम', 'beauty': 'हेल्थ और ब्यूटी', 'salon': 'होम सैलून', 'bhakti': 'भक्ति पथ', 'period': 'पीरियड ट्रैकर', 'bmi': 'BMI कैलकुलेटर', 'yoga': 'योगा व एक्सरसाइज', 'diary': 'सीक्रेट डायरी', 'grocery': 'राशन लिस्ट', 'video': 'AI वीडियो गाइड', 'budget': 'स्मार्ट बजट', 'rate': 'रेटिंग व सुझाव'},
    'MR': {'welcome': 'नमस्कार सखी! ✨', 'quoteTitle': 'आजचा सुविचार', 'alarm': 'अलार्म आणि रिमाइंडर', 'water': 'वॉटर ट्रॅकर', 'tiffin': 'किड्स टिफिन', 'recipe': 'झटपट रेसिपी', 'kitchen': 'किचन आणि होम', 'beauty': 'हेल्थ आणि ब्युटी', 'salon': 'होम सलून', 'bhakti': 'भक्ती पथ', 'period': 'मासिक पाळी ट्रॅकर', 'bmi': 'BMI कॅल्क्युलेटर', 'yoga': 'योगा आणि व्यायाम', 'diary': 'सीक्रेट डायरी', 'grocery': 'किराणा यादी', 'video': 'AI व्हिडिओ गाईड', 'budget': 'स्मार्ट बजेट', 'rate': 'रेटिंग आणि अभिप्राय'},
    'PA': {'welcome': 'ਸਤ ਸ੍ਰੀ ਅਕਾਲ ਸਖੀ! ✨', 'quoteTitle': 'ਅੱਜ ਦਾ ਵਿਚਾਰ', 'alarm': 'ਅਲਾਰਮ ਤੇ ਰਿਮਾਈਂਡਰ', 'water': 'ਪਾਣੀ ਟਰੈਕਰ', 'tiffin': 'ਕਿਡਜ਼ ਟਿਫਿਨ', 'recipe': 'ਝਟਪਟ ਰੈਸਿਪੀ', 'kitchen': 'ਰਸੋਈ ਤੇ ਘਰ', 'beauty': 'ਸਿਹਤ ਤੇ ਬਿਊਟੀ', 'salon': 'ਹੋਮ ਸੈਲੂਨ', 'bhakti': 'ਭਗਤੀ ਮਾਰਗ', 'period': 'ਪੀਰੀਅਡ ਟਰੈਕਰ', 'bmi': 'BMI ਕੈਲਕੁਲੇਟਰ', 'yoga': 'ਯੋਗਾ ਤੇ ਕਸਰਤ', 'diary': 'ਸੀਕ੍ਰੇਟ ਡਾਇਰੀ', 'grocery': 'ਰਾਸ਼ਨ ਲਿਸਟ', 'video': 'AI ਵੀਡੀਓ ਗਾਈਡ', 'budget': 'ਸਮਾਰਟ ਬਜਟ', 'rate': 'ਰੇਟਿੰਗ ਤੇ ਸੁਝਾਅ'},
    'TA': {'welcome': 'வணக்கம் தோழி! ✨', 'quoteTitle': 'இன்றைய சிந்தனை', 'alarm': 'அலாரம் & நினைவூட்டல்', 'water': 'தண்ணீர் அளவு', 'tiffin': 'குழந்தைகள் டிபன்', 'recipe': 'சமையல் குறிப்புகள்', 'kitchen': 'சமையலறை & வீடு', 'beauty': 'ஆரோக்கியம் & அழகு', 'salon': 'ஹோம் சலூன்', 'bhakti': 'பக்தி பாதை', 'period': 'மாதவிடாய் கண்காணிப்பு', 'bmi': 'BMI கணிப்பான்', 'yoga': 'யோகா & உடற்பயிற்சி', 'diary': 'ரகசிய நாட்குறிப்பு', 'grocery': 'மளிகை பட்டியல்', 'video': 'AI வீடியோ வழிகாட்டி', 'budget': 'ஸ்மார்ட் பட்ஜெட்', 'rate': 'மதிப்பீடு & கருத்து'},
    'KN': {'welcome': 'ನಮಸ್ಕಾರ ಗೆಳತಿ! ✨', 'quoteTitle': 'ಇಂದಿನ ಸುಭಾಷಿತ', 'alarm': 'ಅಲಾರಂ ಮತ್ತು ರಿಮೈಂಡರ್', 'water': 'ನೀರಿನ ಟ್ರ್ಯಾಕರ್', 'tiffin': 'ಕಿಡ್ಸ್ ಟಿಫಿನ್', 'recipe': 'ತ್ವರಿತ ಅಡುಗೆ', 'kitchen': 'ಕಿಚನ್ ಮತ್ತು ಹೋಮ್', 'beauty': 'ಹೆಲ್ತ್ ಮತ್ತು ಬ್ಯೂಟಿ', 'salon': 'ಹೋಮ್ ಸಲೂನ್', 'bhakti': 'ಭಕ್ತಿ ಪಥ', 'period': 'ಪಿರಿಯಡ್ ಟ್ರ್ಯಾಕರ್', 'bmi': 'BMI ಕ್ಯಾಲ್ಕುಲೇಟರ್', 'yoga': 'ಯೋಗ ಮತ್ತು ವ್ಯಾಯಾಮ', 'diary': 'ಸೀಕ್ರೆಟ್ ಡೈರಿ', 'grocery': 'ದಿನಸಿ ಪಟ್ಟಿ', 'video': 'AI ವಿಡಿಯೋ ಗೈಡ್', 'budget': 'ಸ್ಮಾರ್ಟ್ ಬಜೆಟ್', 'rate': 'ರೇಟಿಂಗ್ ಮತ್ತು ವಿಮರ್ಶೆ'},
    'UR': {'welcome': 'آداب سہیلی! ✨', 'quoteTitle': 'آج کی اچھی بات', 'alarm': 'الارم اور ریمائنڈر', 'water': 'واٹر ٹریکر', 'tiffin': 'کڈز ٹفن', 'recipe': 'فوری پکوان', 'kitchen': 'کچن اور ہوم', 'beauty': 'ہیلتھ اور بیوٹی', 'salon': 'ہوم سیلون', 'bhakti': 'بھکتی پاتھ', 'period': 'پیریڈ ٹریکر', 'bmi': 'BMI کیلکولیٹر', 'yoga': 'یوگا اور ورزش', 'diary': 'سیکریٹ ڈائری', 'grocery': 'راشن کی فہرست', 'video': 'AI ویڈیو گائیڈ', 'budget': 'اسمارٹ بجٹ', 'rate': 'ریٹنگ اور رائے'},
  };


  final List<String> quotes = [
    "खुद पर विश्वास रखें, आप हर मुश्किल को आसान बना सकती हैं। 💪💖",
    "मुस्कराहट आपका सबसे खूबसूरत गहना है, इसे हमेशा पहने रखें। 🌸✨",
    "हर नया दिन एक नया मौका है अपने सपनों को पूरा करने का। 🌟🦋",
  ];
  @override
  void initState() {
    super.initState();
    _updateClock();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) => _updateClock());
_loadLiveQuotes();
        checkAndNotifyNewDeals();
        SakhiAdManager.loadInterstitial();
    SakhiAdManager.loadRewarded();
    
  
  }
  Future<void> _loadLiveQuotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString('cached_quotes');
      if (cached != null) {
        final list = List<String>.from(jsonDecode(cached));
        if (list.isNotEmpty && mounted) setState(() { quotes.clear(); quotes.addAll(list); });
      }
      final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(utf8.decode(res.bodyBytes));
        final liveQ = list
            .where((e) => e is Map && (e['category'] ?? '').toString().trim().toLowerCase() == 'quote')
            .map((e) => (e['title'] ?? '').toString().trim())
            .where((t) => t.isNotEmpty)
            .toList();
        if (liveQ.isNotEmpty) {
          await prefs.setString('cached_quotes', jsonEncode(liveQ));
          if (mounted) {
            setState(() {
              quotes.clear();
              quotes.addAll(liveQ);
              quoteIndex = 0;
            });
          }
        }
      }
    } catch (_) {}
  }


  void _updateClock() {
    final now = DateTime.now();
    final h = now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final m = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    if (mounted) setState(() => timeStr = "$h:$m:$s $ampm");
  }


  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }


  Future<void> shareDirectWhatsApp(String text) async {
    final String encoded = Uri.encodeComponent(text);
    final Uri waUri = Uri.parse("whatsapp://send?text=$encoded");
    if (await canLaunchUrl(waUri)) {
      await launchUrl(waUri);
    } else {
      await launchUrl(Uri.https('://whatsapp.com', '/send', {'text': text}), mode: LaunchMode.externalApplication);
    }
  }


  void _openSettings() {
    showModalBottomSheet(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⚙️ Display Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFE91E63))),
              const SizedBox(height: 16),
              Text('Font Size: ${(fontScale * 100).toInt()}%'),
              Slider(value: fontScale, min: 0.85, max: 1.35, divisions: 5, activeColor: const Color(0xFFE91E63), onChanged: (v) { setModal(() => fontScale = v); setState(() => fontScale = v); }),
              Text('Heart & Icon Size: ${iconSize.toInt()} px'),
              Slider(value: iconSize, min: 24.0, max: 40.0, divisions: 4, activeColor: const Color(0xFFE91E63), onChanged: (v) { setModal(() => iconSize = v); setState(() => iconSize = v); }),
              ElevatedButton(onPressed: () => Navigator.pop(c), child: const Text('Save & Close ✅')),
            ],
          ),
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final t = tr[lang]!;
    final List<Map<String, dynamic>> menuItems = [
      {'title': '❄️ Merge & Rescue 3D', 'icon': '🏰', 'page': const SakhiStoryRescuePage()},
      {'title': '📖 Sakhi Kahaniya (Audio)', 'icon': '🎧', 'page': const SakhiKahaniyaPage()},
      {'title': '🤰 Pregnancy & Baby Care', 'icon': '👶', 'page': const SakhiCareGuidePage(isPregnancy: true)},
      {'title': '🛍️ Shopping Deals (Meesho, Flipkart, Amazon)', 'icon': '🏷️', 'page': const SakhiDealsPage()},
      {'title': '🤖 Sakhi AI Assistant', 'icon': '💬', 'page': const SakhiAIPage()},

    
     {'title': t['alarm']!, 'icon': '⏰', 'page': const AlarmPage()},
      {'title': t['water']!, 'icon': '🥤', 'page': const WaterPage()},
      {'title': t['tiffin']!, 'icon': '🍱', 'page': const KidsTiffinPage()},
      {'title': t['recipe']!, 'icon': '🍲', 'page': const RecipePage()},
      {'title': t['kitchen']!, 'icon': '🏡', 'page': const KitchenPage()},
      {'title': t['beauty']!, 'icon': '💄', 'page': const BeautyPage()},
      {'title': t['salon']!, 'icon': '💅', 'page': const HomeSalonPage()},
      {'title': t['bhakti']!, 'icon': '🛕', 'page': const BhaktiPathPage()},
      {'title': t['period']!, 'icon': '🌸', 'page': const PeriodPage()},
      {'title': t['bmi']!, 'icon': '⚖️', 'page': const BMIPage()},
      {'title': t['yoga']!, 'icon': '🧘‍♀️', 'page': const YogaPage()},
      {'title': t['diary']!, 'icon': '📔', 'page': const SecretDiaryPage()},
      {'title': t['grocery']!, 'icon': '🛒', 'page': const GroceryPage()},
      {'title': t['video']!, 'icon': '🎬', 'page': const VideoPage()},
      {'title': t['budget']!, 'icon': '💰', 'page': const BudgetPage()},
      {'title': t['rate']!, 'icon': '⭐', 'page': const RatePage()},
    ];


    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(fontScale)),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFFE91E63),
                  titleSpacing: 4,
        title: const FittedBox(fit: BoxFit.scaleDown, child: Text('🌸 SheCare Sakhi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))),
          actions: [
            DropdownButton<String>(
              value: lang,
              dropdownColor: const Color(0xFFE91E63),
              underline: const SizedBox(),
              icon: const Icon(Icons.language, color: Colors.white, size: 16),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
              items: const [
                DropdownMenuItem(value: 'EN', child: Text('EN')),
                DropdownMenuItem(value: 'HI', child: Text('हिंदी')),
                DropdownMenuItem(value: 'MR', child: Text('मराठी')),
                DropdownMenuItem(value: 'PA', child: Text('ਪੰਜਾਬੀ')),
                DropdownMenuItem(value: 'TA', child: Text('தமிழ்')),
                DropdownMenuItem(value: 'KN', child: Text('ಕನ್ನಡ')),
                DropdownMenuItem(value: 'UR', child: Text('اردو')),
              ],
              onChanged: (v) { if (v != null) setState(() => lang = v); },
            ),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: const Icon(Icons.refresh, color: Colors.white, size: 18),
              onPressed: () {
                setState(() => quoteIndex = (quoteIndex + 1) % quotes.length);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🔄 App Refreshed & Synced! ✅'), duration: Duration(seconds: 1)));
              },
            ),
            const SizedBox(width: 6),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: const Icon(Icons.share, color: Colors.white, size: 17),
              onPressed: () {
                Share.share('🌸 Download *SheCare Sakhi* App — हर नारी की सच्ची सहेली (सुरक्षा, स्वास्थ्य, AI व भक्ति):\n$kPlayStoreUrl');
              },
            ),
            const SizedBox(width: 6),
            IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(), icon: const Icon(Icons.settings, color: Colors.white, size: 17), onPressed: _openSettings),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.red.shade900, padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0), minimumSize: const Size(50, 28)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SOSPage())),
                child: const Text('🆘 सुरक्षा SOS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),

              ),
            )
          ],
        ),
        body: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFFFF5F7), Color(0xFFFCE4EC)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
          child: RefreshIndicator(
            color: const Color(0xFFE91E63),
            onRefresh: () async {
              setState(() => quoteIndex = (quoteIndex + 1) % quotes.length);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🔄 App Refreshed! ✅'), duration: Duration(seconds: 1)));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFF8A80), Color(0xFFF48FB1)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.pink.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))]),
                    child: Column(
                      children: [
                        Text(t['welcome']!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.white)),
                        const SizedBox(height: 6),
                        const Text('Aapka din shubh ho.', style: TextStyle(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(color: Colors.white.withOpacity(0.22), borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.access_time_filled, size: 20, color: Colors.white),
                              const SizedBox(width: 6),
                              Text(timeStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white, letterSpacing: 1.0)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: Colors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: Colors.purple.shade100, width: 1.5)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text('✨ ${t['quoteTitle']}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF8E24AA))),
                          const SizedBox(height: 10),
                          Text('"${quotes[quoteIndex]}"', textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic, color: Color(0xFF311B92), height: 1.4)),
                          const SizedBox(height: 14),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8E24AA), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)), onPressed: () => setState(() => quoteIndex = (quoteIndex + 1) % quotes.length), icon: const Text('🌸'), label: const Text('Next Thought', style: TextStyle(fontWeight: FontWeight.bold))), const SizedBox(width: 10), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF43A047), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)), onPressed: () => Share.share('"${quotes[quoteIndex]}"\n\n🌸 SheCare Sakhi ऐप डाउनलोड करें:\n$kPlayStoreUrl')
, icon: const Icon(Icons.share, size: 17), label: const Text('WhatsApp', style: TextStyle(fontWeight: FontWeight.bold))), const SizedBox(width: 6), IconButton(icon: Icon(isGridView ? Icons.view_list : Icons.grid_view, color: const Color(0xFFE91E63)), onPressed: () => setState(() => isGridView = !isGridView))])
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  isGridView
                      ? GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: menuItems.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.92),
                          itemBuilder: (context, index) {
                            final item = menuItems[index];
                            return InkWell(
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => item['page'])),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.pink.shade100), boxShadow: [BoxShadow(color: Colors.pink.withOpacity(0.08), blurRadius: 6)]),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Icon(Icons.favorite, color: const Color(0xFFF8BBD0), size: iconSize + 28),
                                        Text(item['icon'], style: TextStyle(fontSize: iconSize * 0.65)),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(item['title'], textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF4A0E2E))),
                                  ],
                                ),
                              ),
                            );
                          },
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: menuItems.length,
                          itemBuilder: (context, index) {
                            final item = menuItems[index];
                            return Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.pink.shade100)),
                              child: ListTile(
                                leading: Stack(alignment: Alignment.center, children: [Icon(Icons.favorite, color: const Color(0xFFF8BBD0), size: iconSize + 18), Text(item['icon'], style: TextStyle(fontSize: iconSize * 0.55))]),
                                title: Text(item['title'], style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4A0E2E))),
                                trailing: const Icon(Icons.arrow_forward_ios, size: 15, color: Color(0xFFE91E63)),
                                                    onTap: () {
                      SakhiAdManager.showInterstitialOccasionally();
                      Navigator.push(context, MaterialPageRoute(builder: (_) => item['page']));
                    },
                  ),
                );
              },
                ),        
                             const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('✨ सखी स्पेशल ज़ोन (टच करें और खोलें)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF880E4F))),
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.45,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  _homeZoneCard('🤖 सखी AI', 'बोलकर या लिखकर पूछें', const Color(0xFF6A1B9A), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SakhiAIPage()))),
                  _homeZoneCard('🪔 आरती थाली', 'घंटी, दीपक व फूल वर्षा', const Color(0xFFE65100), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ArtiThaliPage()))),
                  _homeZoneCard('📿 108 जप माला', 'चलते मनकों वाली माला', const Color(0xFFAD1457), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JapMalaPage()))),
                  _homeZoneCard('🌸 मेरा बगीचा', 'बीज से फल तक उगाएं', const Color(0xFF2E7D32), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VirtualGardenPage()))),
                  _homeZoneCard('🧘‍♀️ 21-दिन यात्रा', 'रोज़ नया निखार टास्क', const Color(0xFFC2185B), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GlowJourneyPage()))),
                  _homeZoneCard('💌 जादुई लिफ़ाफ़ा', 'आज का शुभ संदेश', const Color(0xFFD84315), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MagicEnvelopePage()))),
                  _homeZoneCard('🧠 हिंदी पहेली', 'बूझो तो जानें + इनाम', const Color(0xFF1565C0), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HindiPaheliPage()))),
                  _homeZoneCard('🍳 रेसिपी फाइंडर', 'सब्ज़ी से पूरी विधि देखें', const Color(0xFF00695C), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FridgeRecipePage()))),
                                    _homeZoneCard('🎨 मेहंदी व मांडला', 'हथेली मेहंदी व जादुई आर्ट', const Color(0xFF8E24AA), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MehndiMandalaPage()))),
                  
                ],
              ),
            ],
          ),
        ),
            ),
          ),
        ),
    );
  }

  Widget _homeZoneCard(String title, String sub, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [color, color.withOpacity(0.82)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: color.withOpacity(0.25), blurRadius: 5, offset: const Offset(0, 3))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 4),
            Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class SOSPage extends StatefulWidget {
  const SOSPage({super.key});
  @override
  State<SOSPage> createState() => _SOSPageState();
}


class _SOSPageState extends State<SOSPage> {
  final TextEditingController _num1Ctrl = TextEditingController();
  final TextEditingController _num2Ctrl = TextEditingController();
  String savedNum1 = '';
  String savedNum2 = '';
  int tapCount = 0;
  String statusMsg = "आपातकाल (Emergency) में नीचे लाल बटन को 3 बार तेज़ी से दबाएं 👇";


  @override
  void initState() {
    super.initState();
    _loadSavedNumbers();
  }


  Future<void> _loadSavedNumbers() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      savedNum1 = prefs.getString('sos_num1') ?? '';
      savedNum2 = prefs.getString('sos_num2') ?? '';
    });
  }


  Future<void> _saveNumbers() async {
    final n1 = _num1Ctrl.text.trim();
    final n2 = _num2Ctrl.text.trim();
    if (n1.length != 10 && n2.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया कम से कम एक 10-अंकों का मोबाइल नंबर डालें')));
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    if (n1.length == 10) { await prefs.setString('sos_num1', n1); savedNum1 = n1; _num1Ctrl.clear(); }
    if (n2.length == 10) { await prefs.setString('sos_num2', n2); savedNum2 = n2; _num2Ctrl.clear(); }
    setState(() {});
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ फैमिली नंबर स्थायी रूप से सेव हो गए!')));
  }


  Future<void> _pickContact(TextEditingController ctrl) async {
    if (await FlutterContacts.requestPermission(readonly: true)) {
      final contact = await FlutterContacts.openExternalPick();
      if (contact != null && contact.phones.isNotEmpty) {
        String raw = contact.phones.first.number.replaceAll(RegExp(r'\D'), '');
        if (raw.length > 10) raw = raw.substring(raw.length - 10);
        setState(() => ctrl.text = raw);
      }
    }
  }


  Future<void> _handleTripleTap() async {
    setState(() => tapCount++);
    if (tapCount < 3) {
      setState(() => statusMsg = "अलर्ट भेजने के लिए ${3 - tapCount} बार और टच करें...");
      return;
    }
    setState(() {
      tapCount = 0;
      statusMsg = "🚨 लोकेशन निकाली जा रही है, कृपया 2 सेकंड रुकें...";
    });


    String locLink = "Location Unavailable";
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
      }
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
        Position? pos = await Geolocator.getLastKnownPosition();
        try {
          pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.low, timeLimit: const Duration(seconds: 8));
        } catch (_) {}
        if (pos != null) {
          final String mapHost = 'maps.google' + '.com';
          locLink = Uri.https(mapHost, '/', {'q': '${pos.latitude},${pos.longitude}'}).toString();
        }
      }
    } catch (e) {
      locLink = "LocErr: $e";
    }


        final String target = savedNum1.length == 10 ? savedNum1 : savedNum2;
    final String plainMsg = '🚨 URGENT EMERGENCY! मुझे तुरंत मदद चाहिए! मेरी लाइव लोकेशन: $locLink';
    final String msg = Uri.encodeComponent(plainMsg);

    if (target.length == 10) {
      bool hasNet = false;
      try {
        final res = await InternetAddress.lookup('google.com').timeout(const Duration(seconds: 2));
        hasNet = res.isNotEmpty && res[0].rawAddress.isNotEmpty;
      } catch (_) {
        hasNet = false;
      }
      final Uri waDirect = Uri.parse("whatsapp://send?phone=91$target&text=$msg");
      if (hasNet && await canLaunchUrl(waDirect)) {
        await launchUrl(waDirect);
      } else {
        await launchUrl(Uri.parse("sms:$target?body=$msg"));
      }
    } else {
      await launchUrl(Uri(scheme: 'tel', path: '112'));
    }
  }



  @override
  Widget build(BuildContext context) {
    final String activeTarget = savedNum1.length == 10 ? savedNum1 : savedNum2;
    return Scaffold(
      appBar: AppBar(title: const Text('🚨 Emergency SOS Control'), backgroundColor: Colors.red.shade900, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (savedNum1.isNotEmpty || savedNum2.isNotEmpty)
              Card(
                color: Colors.green.shade50,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.green.shade300)),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                  const Text('✅ Saved Trusted Family Contacts:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  const SizedBox(height: 6),
                  if (savedNum1.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('📞 Primary: +91 $savedNum1', style: const TextStyle(fontWeight: FontWeight.w600)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.remove('sos_num1');
                            setState(() => savedNum1 = '');
                          },
                        ),
                      ],
                    ),
                  if (savedNum2.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('📞 Backup: +91 $savedNum2', style: const TextStyle(fontWeight: FontWeight.w600)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                          onPressed: () async {
                            final prefs = await SharedPreferences.getInstance();
                            await prefs.remove('sos_num2');
                            setState(() => savedNum2 = '');
                          },
                        ),
                      ],
                    ),
                  if (activeTarget.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade800, foregroundColor: Colors.white),
                        icon: const Icon(Icons.sms),
                        label: const Text('📩 बिना इंटरनेट SMS लोकेशन भेजें (Offline SMS)'),
                        onPressed: () async {
                          String quickLoc = 'GPS Location';
                          try {
                            Position? p = await Geolocator.getLastKnownPosition();
                            if (p != null) {
                              final h = 'maps.google' + '.com';
                              quickLoc = Uri.https(h, '/', {'q': '${p.latitude},${p.longitude}'}).toString();
                            }
                          } catch (_) {}
                          final smsText = Uri.encodeComponent('🚨 EMERGENCY! मुझे तुरंत मदद चाहिए! मेरी लोकेशन: $quickLoc');
                          await launchUrl(Uri.parse('sms:$activeTarget?body=$smsText'));
                        },
                      ),
                    ),
                  ],
                ],

                  ),
                ),
              ),
            const SizedBox(height: 10),
            Card(
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: Colors.red.shade200)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    const Text('Add / Update Family Numbers:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 15)),
                    const SizedBox(height: 10),
                    Row(children: [Expanded(child: TextField(controller: _num1Ctrl, keyboardType: TextInputType.phone, maxLength: 10, decoration: const InputDecoration(labelText: 'Family Number 1', border: OutlineInputBorder()))), IconButton(icon: const Icon(Icons.contacts, color: Colors.red, size: 30), onPressed: () => _pickContact(_num1Ctrl))]),
                    const SizedBox(height: 8),
                    Row(children: [Expanded(child: TextField(controller: _num2Ctrl, keyboardType: TextInputType.phone, maxLength: 10, decoration: const InputDecoration(labelText: 'Family Number 2', border: OutlineInputBorder()))), IconButton(icon: const Icon(Icons.contacts, color: Colors.red, size: 30), onPressed: () => _pickContact(_num2Ctrl))]),
                    const SizedBox(height: 8),
                    SizedBox(width: double.infinity, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700, foregroundColor: Colors.white), onPressed: _saveNumbers, icon: const Icon(Icons.save), label: const Text('Save Family Numbers ✅'))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(statusMsg, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.red)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _handleTripleTap,
              child: CircleAvatar(radius: 68, backgroundColor: Colors.red.shade800, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Text('🚨', style: TextStyle(fontSize: 38)), const Text('3-TAP SOS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)), Text('Taps: $tapCount / 3', style: const TextStyle(color: Colors.white70, fontSize: 12))])),
            ),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.black87, foregroundColor: Colors.white), onPressed: () => launchUrl(Uri(scheme: 'tel', path: '112')), icon: const Icon(Icons.local_police), label: const Text('Police (112)')), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white), onPressed: () => launchUrl(Uri(scheme: 'tel', path: '1091')), icon: const Icon(Icons.support_agent), label: const Text('Helpline (1091)'))])
          ],
        ),
      ),
    );
  }
}
class SmartContentPage extends StatefulWidget {
  final String storageKey;
  final String title;
  final Color color;
  final bool adminOnlyAdd;
  final List<Map<String, String>> initialItems;
  final bool showVideoBtn;
  
  const SmartContentPage({super.key, required this.storageKey, required this.title, required this.color, this.adminOnlyAdd = false, this.showVideoBtn = false, required this.initialItems});

  @override
  State<SmartContentPage> createState() => _SmartContentPageState();
}


class _SmartContentPageState extends State<SmartContentPage> {
  List<Map<String, String>> items = [];
  String query = '';
  String selectedSub = 'सभी';
  
  bool isSyncing = false;


  @override
  void initState() {
    super.initState();
    _loadAndSyncItems();
  }


  Future<void> _loadAndSyncItems({bool showToast = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final String? cachedSheet = prefs.getString('sheet_cache_${widget.storageKey}');
    final String? localRaw = prefs.getString('saved_${widget.storageKey}');


    List<Map<String, String>> baseList = localRaw != null
        ? (jsonDecode(localRaw) as List).map((e) => Map<String, String>.from(e)).toList()
        : List.from(widget.initialItems);


    if (cachedSheet != null) {
      final sheetList = (jsonDecode(cachedSheet) as List).map((e) => Map<String, String>.from(e)).toList();
      setState(() => items = [...sheetList, ...baseList]);
    } else {
      setState(() => items = baseList);
    }


    setState(() => isSyncing = true);
    try {
      final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 15));


      if (res.statusCode == 200) {
        final String body = utf8.decode(res.bodyBytes);
        final List<dynamic> jsonList = jsonDecode(body);
        List<Map<String, String>> liveItems = [];
        for (var item in jsonList) {
          if (item is Map && (item['category'] ?? '').toString().trim().toLowerCase() == widget.storageKey.toLowerCase()) {
            liveItems.add({
              'title': (item['title'] ?? '').toString().trim(),
              'tag': (item['tag'] ?? '').toString().trim().isNotEmpty ? (item['tag'] ?? '').toString().trim() : '✨ Live Update',
              'sub_category': (item['sub_category'] ?? '').toString().trim(),
              
              'ing': (item['ing'] ?? '').toString().trim(),
              'steps': (item['steps'] ?? '').toString().trim(),
              'yt': (item['yt'] ?? '').toString().trim(),
            });
          }
        }
        await prefs.setString('sheet_cache_${widget.storageKey}', jsonEncode(liveItems));
        if (mounted) {
          setState(() => items = [...liveItems.reversed, ...baseList]);
          if (showToast) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✨ नया कंटेंट अपडेट हो गया है!')));

        }
        }
      } else if (mounted && showToast) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('⚠️ Status: ${res.statusCode}')));
      }
    } catch (e) {
      if (mounted && showToast) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📶 कृपया इंटरनेट कनेक्शन चालू करें!')));

      }
    }
    if (mounted) setState(() => isSyncing = false);
  }


  Future<void> _saveLocalItems(List<Map<String, String>> updated) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_${widget.storageKey}', jsonEncode(updated));
  }


  String? _extractYoutubeId(String url) {
  final clean = url.trim();
  return YoutubePlayer.convertUrlToId(clean);
}



  void _playVideoInApp(String url) {
    final videoId = _extractYoutubeId(url);
    if (videoId == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ Invalid YouTube Video Link'))); return; }
    final ytController = YoutubePlayerController(initialVideoId: videoId, flags: const YoutubePlayerFlags(autoPlay: true));
    showDialog(context: context, builder: (c) => AlertDialog(contentPadding: const EdgeInsets.all(8), content: YoutubePlayer(controller: ytController, showVideoProgressIndicator: true), actions: [TextButton(onPressed: () { ytController.dispose(); Navigator.pop(c); }, child: const Text('Close Video ❌'))]));
  }
  void _openAddDialog() {
    final pinCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final tagCtrl = TextEditingController(text: '⏱️ 10 मिनट • 🌟 खास');
    final ingCtrl = TextEditingController();
    final stepCtrl = TextEditingController();
    final ytCtrl = TextEditingController();
    String img1 = '';
    String img2 = '';


    showDialog(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text(widget.adminOnlyAdd ? '🔒 Admin Verification Required' : '➕ नया कंटेंट जोड़ें'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.adminOnlyAdd) TextField(controller: pinCtrl, obscureText: true, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Enter Secret Admin PIN')),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'शीर्षक (Title with Emoji)*')),
                TextField(controller: tagCtrl, decoration: const InputDecoration(labelText: 'बैज (जैसे: 10 मिनट • हेल्दी)')),
                TextField(controller: ingCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'मुख्य सामग्री / हाइलाइट्स')),
                TextField(controller: stepCtrl, maxLines: 5, decoration: const InputDecoration(labelText: 'पूरा तरीका / विधि पेस्ट करें')),
                TextField(controller: ytCtrl, decoration: const InputDecoration(labelText: 'YouTube / Shorts Link (Optional)')),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  OutlinedButton.icon(onPressed: () async { final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70); if (f != null) setModal(() => img1 = f.path); }, icon: const Icon(Icons.photo, size: 16), label: Text(img1.isEmpty ? 'Photo 1' : 'Photo 1 ✅')),
                  OutlinedButton.icon(onPressed: () async { final f = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70); if (f != null) setModal(() => img2 = f.path); }, icon: const Icon(Icons.photo, size: 16), label: Text(img2.isEmpty ? 'Photo 2' : 'Photo 2 ✅')),
                ]),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: widget.color, foregroundColor: Colors.white),
              onPressed: () async {
                if (widget.adminOnlyAdd && pinCtrl.text.trim() != '2026') { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ गलत Admin PIN!'))); return; }
                if (titleCtrl.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ कृपया शीर्षक लिखें!'))); return; }
                final newItem = {'title': titleCtrl.text.trim(), 'tag': tagCtrl.text.trim(), 'ing': ingCtrl.text.trim(), 'steps': stepCtrl.text.trim(), 'yt': ytCtrl.text.trim(), 'img1': img1, 'img2': img2};
                setState(() => items.insert(0, newItem));
                await _saveLocalItems(items);
                if (mounted) Navigator.pop(c);
              },
              child: const Text('Publish ✅'),
            ),
          ],
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    final subSet = <String>{'सभी'};
    for (var e in items) {
      final s = (e['sub_category'] ?? '').trim();
      if (s.isNotEmpty) subSet.add(s);
    }
    final subList = subSet.toList();
    if (!subList.contains(selectedSub)) selectedSub = 'सभी';

    final filtered = items.where((e) {
      final q = query.toLowerCase();
      final matchQuery = (e['title'] ?? '').toLowerCase().contains(q) ||
          (e['tag'] ?? '').toLowerCase().contains(q) ||
          (e['sub_category'] ?? '').toLowerCase().contains(q) ||
          (e['steps'] ?? '').toLowerCase().contains(q);
      final matchSub = selectedSub == 'सभी' || (e['sub_category'] ?? '').trim() == selectedSub;
      return matchQuery && matchSub;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: Text(widget.title), backgroundColor: widget.color, foregroundColor: Colors.white, actions: [
        if (isSyncing) const Padding(padding: EdgeInsets.all(14), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))),
        IconButton(icon: const Icon(Icons.refresh), tooltip: 'Sync Live Content', onPressed: () => _loadAndSyncItems(showToast: true)),
        IconButton(icon: const Icon(Icons.add_circle, size: 28), onPressed: _openAddDialog),
      ]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
            child: TextField(
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'खोजें (Search)...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),
          if (subList.length > 1)
            SizedBox(
              height: 44,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                itemCount: subList.length,
                itemBuilder: (c, idx) {
                  final sub = subList[idx];
                  final isSel = selectedSub == sub;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(sub, style: TextStyle(color: isSel ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                      selected: isSel,
                      selectedColor: widget.color,
                      backgroundColor: Colors.grey.shade200,
                      onSelected: (_) => setState(() => selectedSub = sub),
                    ),
                  );
                },
              ),
            ),

          Expanded(
            child: RefreshIndicator(
              color: widget.color,
              onRefresh: () => _loadAndSyncItems(showToast: true),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: filtered.length,
                itemBuilder: (c, i) {
                  final item = filtered[i];
                  final img1 = item['img1'] ?? '';
                  final img2 = item['img2'] ?? '';
                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: widget.color.withOpacity(0.12), borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(item['title']!, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: widget.color)), const SizedBox(height: 4), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(10)), child: Text(item['tag'] ?? '✨ खास', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))]),
                        ),
                        if (img1.isNotEmpty || img2.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                            child: Row(children: [
                              if (img1.isNotEmpty && File(img1).existsSync()) Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(img1), height: 120, fit: BoxFit.cover))),
                              if (img1.isNotEmpty && img2.isNotEmpty) const SizedBox(width: 8),
                              if (img2.isNotEmpty && File(img2).existsSync()) Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.file(File(img2), height: 120, fit: BoxFit.cover))),
                            ]),
                          ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((item['ing'] ?? '').isNotEmpty) ...[Container(width: double.infinity, padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)), child: Text("📌 मुख्य सामग्री / हाइलाइट्स:\n${item['ing']!}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))), const SizedBox(height: 10)],
                              if ((item['steps'] ?? '').isNotEmpty) Text('${widget.storageKey == 'recipe' ? '📝 बनाने की विधि:' : '✨ संपूर्ण विवरण व जानकारी:'}\n${item['steps']}', style: const TextStyle(fontSize: 13.5, height: 1.5)),

                              if ((item['yt'] ?? '').isNotEmpty) ...[const SizedBox(height: 10), ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white), onPressed: () => _playVideoInApp(item['yt']!), icon: const Icon(Icons.play_circle_fill), label: const Text('ऐप में वीडियो देखें ▶️'))]
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          )
        ],
      ),
    );
  }
}
class AlarmPage extends StatefulWidget {
  const AlarmPage({super.key});
  @override
  State<AlarmPage> createState() => _AlarmPageState();
}

class _AlarmPageState extends State<AlarmPage> {
  final TextEditingController taskCtrl = TextEditingController();
  TimeOfDay selectedTime = TimeOfDay.now();
  List<Map<String, dynamic>> alarms = [];

  @override
  void initState() {
    super.initState();
    _loadAlarms();
  }

  Future<void> _loadAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('saved_permanent_alarms');
    if (raw != null) {
      final list = (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
      setState(() => alarms = list);
      for (final a in list) {
        await _scheduleDailyAlarm(a['id'] as int, a['task'] as String, a['hour'] as int, a['minute'] as int);
      }
    }
  }

  Future<void> _saveAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_permanent_alarms', jsonEncode(alarms));
  }

  Future<void> _scheduleDailyAlarm(int id, String task, int hour, int minute, {bool testNow = false}) async {
    try {
      final androidImpl = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();

      final now = tz.TZDateTime.now(tz.local);
      var scheduled = testNow
          ? now.add(const Duration(seconds: 5))
          : tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (!testNow && scheduled.isBefore(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }

      final androidDetails = AndroidNotificationDetails(
        'shecare_loud_alarm_v6',
        'SheCare Sakhi Loud Alarm',
        channelDescription: 'Loud ringing alarm for SheCare Sakhi',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        
        enableVibration: true,
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        additionalFlags: Int32List.fromList(<int>[4]),
      );

      await flutterLocalNotificationsPlugin.zonedSchedule(
        id,
        '⏰ SheCare Sakhi अलार्म!',
        task,
        scheduled,
        NotificationDetails(android: androidDetails),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: testNow ? null : DateTimeComponents.time,
        payload: 'alarm_page',
      );
    } catch (_) {}
  }

  Future<void> _deleteAlarm(int index) async {
    if (index < 0 || index >= alarms.length) return;
    final int id = (alarms[index]['id'] ?? 0) as int;
    setState(() => alarms.removeAt(index));
    await _saveAlarms();
    try {
      await flutterLocalNotificationsPlugin.cancel(id);
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🗑️ अलार्म हटा दिया गया!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('⏰ Daily Alarm & Reminder'),
        backgroundColor: Colors.amber.shade800,
        foregroundColor: Colors.white,
        
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    TextField(
                      controller: taskCtrl,
                      decoration: const InputDecoration(labelText: 'रिमाइंडर लिखें (दवाई, पूजा, योग...)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton.icon(
                          onPressed: () async {
                            final t = await showTimePicker(context: context, initialTime: selectedTime);
                            if (t != null) setState(() => selectedTime = t);
                          },
                          icon: const Icon(Icons.access_time),
                          label: Text('समय: ${selectedTime.format(context)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade800, foregroundColor: Colors.white),
                          onPressed: () async {
                            final task = taskCtrl.text.trim();
                            if (task.isEmpty) return;
                            final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);
                            final timeLabel = selectedTime.format(context);
                            setState(() {
                              alarms.insert(0, {
                                'id': id,
                                'task': task,
                                'time': timeLabel,
                                'hour': selectedTime.hour,
                                'minute': selectedTime.minute,
                              });
                              taskCtrl.clear();
                            });
                            await _saveAlarms();
                            await _scheduleDailyAlarm(id, task, selectedTime.hour, selectedTime.minute);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(backgroundColor: Colors.green, content: Text('🔔 रोज़ $timeLabel बजे के लिए तेज़ अलार्म सेव हो गया!')),
                              );
                            }
                          },
                          icon: const Icon(Icons.alarm_add),
                          label: const Text('सेव करें'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: alarms.isEmpty
                  ? const Center(child: Text('अभी कोई अलार्म सेट नहीं है। ऊपर से नया अलार्म जोड़ें! ⏰'))
                  : ListView.builder(
                      itemCount: alarms.length,
                      itemBuilder: (c, i) => Card(
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Colors.amber, child: Icon(Icons.alarm, color: Colors.white)),
                          title: Text(alarms[i]['task'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('रोज़ाना समय: ${alarms[i]['time']} (तेज़ रिंग सहित)'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteAlarm(i),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}



class BMIPage extends StatefulWidget {
  const BMIPage({super.key});
  @override
  State<BMIPage> createState() => _BMIPageState();
}


class _BMIPageState extends State<BMIPage> {
  final TextEditingController _feetCtrl = TextEditingController();
  final TextEditingController _inchCtrl = TextEditingController();
  final TextEditingController _weightCtrl = TextEditingController();
  String resultText = '';
  Color resultColor = Colors.pink;


  void _calculateBMI() {
    final feet = double.tryParse(_feetCtrl.text.trim()) ?? 0;
    final inch = double.tryParse(_inchCtrl.text.trim()) ?? 0;
    final wKg = double.tryParse(_weightCtrl.text.trim());
    if (feet <= 0 || wKg == null || wKg <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया सही Feet, Inches और Weight (kg) डालें')));
      return;
    }
    final totalInches = (feet * 12) + inch;
    final hCm = totalInches * 2.54;
    final hM = hCm / 100;
    final bmi = wKg / (hM * hM);


    setState(() {
      if (bmi < 18.5) {
        resultText = 'Height: ${hCm.toStringAsFixed(1)} cm\nBMI: ${bmi.toStringAsFixed(1)} (Underweight - पौष्टिक आहार लें 🥗)';
        resultColor = Colors.orange.shade800;
      } else if (bmi < 25) {
        resultText = 'Height: ${hCm.toStringAsFixed(1)} cm\nBMI: ${bmi.toStringAsFixed(1)} (Normal & Healthy - एकदम फिट! 💖)';
        resultColor = Colors.green.shade700;
      } else {
        resultText = 'Height: ${hCm.toStringAsFixed(1)} cm\nBMI: ${bmi.toStringAsFixed(1)} (Overweight - नियमित योग व वॉक करें 🧘‍♀️)';
        resultColor = Colors.red.shade700;
      }
    });
  }


  void _resetBMI() {
    setState(() {
      _feetCtrl.clear();
      _inchCtrl.clear();
      _weightCtrl.clear();
      resultText = '';
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('⚖️ BMI Health Calculator'), backgroundColor: Colors.pink, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('अपनी हाइट (Feet & Inches) और वज़न डालें:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _feetCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Feet (जैसे: 5)', border: OutlineInputBorder()))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _inchCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Inches (जैसे: 6)', border: OutlineInputBorder()))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(controller: _weightCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weight in kg (जैसे: 55)', border: OutlineInputBorder())),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white), onPressed: _calculateBMI, child: const Text('Calculate BMI ⚖️')),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(onPressed: _resetBMI, icon: const Icon(Icons.refresh), label: const Text('Reset 🔄')),
                  ],
                ),
                if (resultText.isNotEmpty) ...[const SizedBox(height: 16), Text(resultText, textAlign: TextAlign.center, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: resultColor))],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
class YogaPage extends StatelessWidget {
  const YogaPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'yoga', title: '🧘‍♀️ Yoga & Exercise', color: Colors.deepPurple.shade600, initialItems: const [
      {'title': '☀️ सूर्य नमस्कार (12 स्टेप्स और फायदे)', 'tag': '⏱️ 10 मिनट • 🌿 संपूर्ण स्वास्थ्य', 'ing': '• योगा मैट और खुली हवादार जगह\n• खाली पेट सुबह का समय सबसे उत्तम है', 'steps': '1. प्रणामासन से शुरू करके सभी 12 आसनों को गहरी सांस के साथ धीरे-धीरे करें।\n2. यह वजन घटाने, चेहरे पर चमक लाने और हार्मोन संतुलन के लिए सर्वश्रेष्ठ है।', 'yt': ''},
      {'title': '🦋 तितली आसन (Butterfly Pose - महिलाओं के लिए खास)', 'tag': '⏱️ 5 मिनट • 🌸 पीरियड व कमर दर्द में लाभकारी', 'ing': '• आरामदायक ढीले कपड़े और योगा मैट', 'steps': '1. दोनों पैरों के तलवों को आपस में मिलाकर सीधा बैठें।\n2. दोनों घुटनों को तितली के पंखों की तरह 2-3 मिनट धीरे-धीरे ऊपर-नीचे हिलाएं।', 'yt': ''},
    ]);
  }
}


class KidsTiffinPage extends StatelessWidget {
  const KidsTiffinPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'tiffin', title: '🍱 Kids Tiffin Special', color: Colors.green.shade700, initialItems: const [
      {'title': '🌮 मिनी आलू-पनीर परांठा रोल', 'tag': '⏱️ 15 मिनट • 🌟 बच्चों का पसंदीदा', 'ing': '• गेहूँ का आटा (गूँथा हुआ)\n• उबले हुए आलू और कद्दूकस किया पनीर\n• बारीक कटा हरा धनिया, जीरा पाउडर और हल्का नमक', 'steps': '1. आटे की पतली रोटी बेलकर तवे पर हल्का सेंक लें।\n2. आलू और पनीर का चटपटा मसाला रोटी पर फैलाएं।\n3. टाइट रोल बनाकर छोटे टुकड़ों में काटें और टिफिन में पैक करें।', 'yt': ''},
    ]);
  }
}


class RecipePage extends StatelessWidget {
  const RecipePage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'recipe', title: '🍲 Quick Recipes', color: Colors.orange.shade800, initialItems: const [
      {'title': '🍜 5-मिनट वेजी मसाला ओट्स', 'tag': '⏱️ 5 मिनट • 🔥 झटपट रेसिपी', 'ing': '• 1 कप मसाला ओट्स\n• बारीक कटा प्याज़, टमाटर और हरी मटर', 'steps': '1. कढ़ाई में थोड़ा तेल गर्म करके सब्ज़ियों को 1 मिनट भूनें।\n2. डेढ़ कप पानी और ओट्स डालकर 3 मिनट तक पकाएं, गरमागरम तैयार है!', 'yt': ''},
    ]);
  }
}


class KitchenPage extends StatelessWidget {
  const KitchenPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'kitchen', title: '🏡 Kitchen & Home Hacks', color: Colors.teal.shade700, initialItems: const [
      {'title': '🍋 फ्रिज की बदबू हटाने का आसान उपाय', 'tag': '✨ स्मार्ट किचन हैक', 'ing': '• 2 चम्मच बेकिंग सोडा या आधा कटा नींबू', 'steps': '1. एक छोटी कटोरी में बेकिंग सोडा रखकर फ्रिज के कोने में रख दें।\n2. यह कुछ ही घंटों में फ्रिज की सारी दुर्गंध सोख लेगा।', 'yt': ''},
    ]);
  }
}


class BeautyPage extends StatelessWidget {
  const BeautyPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'beauty', title: '💄 Health & Beauty Care', color: Colors.pink.shade600, initialItems: const [
      {'title': '✨ बेसन और हल्दी का नेचुरल ग्लो पैक', 'tag': '🌿 100% प्राकृतिक • 15 मिनट', 'ing': '• 2 चम्मच बेसन और चुटकी भर कस्तूरी हल्दी\n• 2 चम्मच गुलाब जल या कच्चा दूध', 'steps': '1. सभी चीज़ों को मिलाकर गाढ़ा पेस्ट बनाएं और चेहरे पर लगाएं।\n2. 15 मिनट बाद ठंडे पानी से धो लें, चेहरे पर तुरंत निखार आ जाएगा।', 'yt': ''},
    ]);
  }
}


class HomeSalonPage extends StatelessWidget {
  const HomeSalonPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'salon', title: '💅 Home Salon & Makeup', color: Colors.purple.shade700, adminOnlyAdd: true, initialItems: const [
      {'title': '💋 5-मिनट पार्टी ग्लो मेकअप गाइड', 'tag': '💄 पार्टी रेडी • 5 मिनट', 'ing': '• मॉइस्चराइज़र, प्राइमर और बीबी क्रीम\n• काजल, मस्कारा और न्यूड लिपस्टिक', 'steps': '1. चेहरे को साफ़ करके मॉइस्चराइज़र और प्राइमर लगाएं।\n2. हल्की बीबी क्रीम ब्लेंड करें और गालों पर हल्का गुलाबी ब्लश लगाएं।\n3. काजल, मस्कारा और लिपस्टिक से अपना पार्टी लुक पूरा करें।', 'yt': ''},
    ]);
  }
}


class BhaktiPathPage extends StatelessWidget {
  const BhaktiPathPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'bhakti', title: '🛕 Bhakti Path & Aarti', color: Colors.deepOrange.shade700, adminOnlyAdd: true, initialItems: const [
      {'title': '🪔 श्री गणेश जी की आरती (ऑफलाइन)', 'tag': '🕉️ संपूर्ण आरती व पूजा विधि', 'ing': '• घी का दीपक, कपूर, दूर्वा घास और मोदक', 'steps': 'जय गणेश जय गणेश जय गणेश देवा,\nमाता जाकी पार्वती पिता महादेवा।\nएकदंत दयावंत चार भुजा धारी,\nमाथे सिंदूर सोहे मूसे की सवारी॥\n\nपूजा विधि: सुबह स्नान के बाद स्वच्छ वस्त्र पहनकर गणपति जी को दूर्वा व मोदक अर्पित करें और आरती करें।', 'yt': ''},
    ]);
  }
}


class VideoPage extends StatelessWidget {
  const VideoPage({super.key});
  @override
  Widget build(BuildContext context) {
    return SmartContentPage(storageKey: 'aivideo', title: '🎬 AI Video Guide', color: Colors.deepPurple, adminOnlyAdd: true, initialItems: const [
      {'title': '🧘‍♀️ 5-मिनट मॉर्निंग फेस योगा व ग्लो टिप्स', 'tag': '🎬 AI हेल्थ व ब्यूटी गाइड', 'ing': '• साफ़ चेहरा और हल्का मॉइस्चराइज़र', 'steps': '1. गहरी सांस लें और गालों को फुलाकर 10 सेकंड रोकें।\n2. नीचे दिए गए प्ले बटन से ऐप के अंदर ही वीडियो देखें!', 'yt': 'https://youtube.com'},
    ]);
  }
}class SecretDiaryPage extends StatefulWidget {
  const SecretDiaryPage({super.key});
  @override
  State<SecretDiaryPage> createState() => _SecretDiaryPageState();
}

class _SecretDiaryPageState extends State<SecretDiaryPage> {
  bool unlocked = false;
  String? storedPin;
  String? savedQuestion;
  String? savedAnswer;
  double diaryFontSize = 15.0;
  final TextEditingController _pinCtrl = TextEditingController();
  final TextEditingController _questionCtrl = TextEditingController();
  final TextEditingController _answerCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  List<String> notes = [];
  List<String> photoPaths = [];

  @override
  void initState() {
    super.initState();
    _loadDiaryData();
  }

  Future<void> _loadDiaryData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      storedPin = prefs.getString('diary_pin');
      savedQuestion = prefs.getString('diary_sec_q');
      savedAnswer = prefs.getString('diary_sec_a');
      notes = prefs.getStringList('diary_notes') ?? [];
      photoPaths = prefs.getStringList('diary_photos') ?? [];
    });
  }

  Future<void> _saveNotes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('diary_notes', notes);
  }

  Future<void> _savePhotos() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('diary_photos', photoPaths);
  }

  Future<void> _pickPrivatePhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final fileName = 'sakhi_secret_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final savedFile = await File(picked.path).copy('${dir.path}/$fileName');
    setState(() {
      photoPaths.insert(0, savedFile.path);
    });
    await _savePhotos();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: Colors.purple, content: Text('📸 निजी फ़ोटो पिन-लॉक डायरी में सुरक्षित हो गई!')),
      );
    }
  }

  void _showForgotPinDialog() {
    final ansCtrl = TextEditingController();
    final newPinCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🔑 PIN रीसेट करें (Forgot PIN)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('सुरक्षा सवाल:\n${savedQuestion ?? "आपकी सबसे पसंदीदा चीज़ क्या है?"}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(controller: ansCtrl, decoration: const InputDecoration(labelText: 'अपना सुरक्षा जवाब लिखें', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(controller: newPinCtrl, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, decoration: const InputDecoration(labelText: 'नया 4-अंकों का PIN', border: OutlineInputBorder())),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('रद्द करें')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
            onPressed: () async {
              final enteredAns = ansCtrl.text.trim().toLowerCase();
              final rightAns = (savedAnswer ?? '').trim().toLowerCase();
              if (rightAns.isNotEmpty && enteredAns != rightAns) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ सुरक्षा जवाब गलत है!')));
                return;
              }
              if (newPinCtrl.text.trim().length != 4) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया 4 अंकों का नया PIN डालें!')));
                return;
              }
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('diary_pin', newPinCtrl.text.trim());
              setState(() {
                storedPin = newPinCtrl.text.trim();
                unlocked = true;
              });
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('✅ नया PIN सेट हो गया और डायरी खुल गई!')));
              }
            },
            child: const Text('PIN बदलें'),
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🔒 Personal Secret Diary'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: unlocked ? [IconButton(icon: const Icon(Icons.add_a_photo), onPressed: _pickPrivatePhoto)] : null,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: !unlocked
            ? SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    const Icon(Icons.lock_person, size: 60, color: Colors.purple),
                    const SizedBox(height: 10),
                    Text(storedPin == null ? 'नया 4-अंकों का Secret PIN बनाएं' : 'अपना Secret PIN डालें', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    TextField(controller: _pinCtrl, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(labelText: '4-Digit PIN', border: OutlineInputBorder())),
                    if (storedPin == null) ...[
                      TextField(controller: _questionCtrl, decoration: const InputDecoration(labelText: 'सुरक्षा सवाल (पसंदीदा फूल/शहर?)', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      TextField(controller: _answerCtrl, decoration: const InputDecoration(labelText: 'सुरक्षा जवाब (PIN भूलने पर)', border: OutlineInputBorder())),
                      const SizedBox(height: 10),
                    ],
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48)),
                      onPressed: () async {
                        final p = _pinCtrl.text.trim();
                        if (p.length != 4) return;
                        if (storedPin == null) {
                          if (_answerCtrl.text.trim().isEmpty) return;
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setString('diary_pin', p);
                          await prefs.setString('diary_sec_q', _questionCtrl.text.trim().isEmpty ? 'पसंदीदा फूल/शहर?' : _questionCtrl.text.trim());
                          await prefs.setString('diary_sec_a', _answerCtrl.text.trim());
                          setState(() { storedPin = p; savedQuestion = _questionCtrl.text.trim(); savedAnswer = _answerCtrl.text.trim(); unlocked = true; });
                        } else if (p == storedPin) {
                          setState(() => unlocked = true);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('❌ गलत PIN!')));
                        }
                      },
                      child: Text(storedPin == null ? 'PIN सेट करें और खोलें' : 'डायरी खोलें 🔓'),
                    ),
                    if (storedPin != null) TextButton(onPressed: _showForgotPinDialog, child: const Text('🔑 PIN भूल गए? (Forgot PIN)', style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold))),
                  ],
                ),
              )
            : Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: TextField(controller: _noteCtrl, decoration: const InputDecoration(labelText: 'निजी बात लिखें...', border: OutlineInputBorder()))),
                      const SizedBox(width: 6),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                        onPressed: () async {
                          if (_noteCtrl.text.trim().isEmpty) return;
                          setState(() { notes.insert(0, '${DateTime.now().toString().substring(0, 16)}\n${_noteCtrl.text.trim()}'); _noteCtrl.clear(); });
                          await _saveNotes();
                        },
                        child: const Text('सेव'),
                      ),
                      IconButton(icon: const Icon(Icons.photo_library, color: Colors.purple), onPressed: _pickPrivatePhoto),
                    ],
                  ),
                  if (photoPaths.isNotEmpty)
                    SizedBox(
                      height: 85,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: photoPaths.length,
                        itemBuilder: (c, idx) {
                          final f = File(photoPaths[idx]);
                          if (!f.existsSync()) return const SizedBox();
                          return Padding(
                            padding: const EdgeInsets.only(right: 6, top: 6),
                            child: GestureDetector(onTap: () => showDialog(
  context: context,
  builder: (ctx) => Dialog(
    insetPadding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Image.file(f, fit: BoxFit.contain)),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                icon: const Icon(Icons.download, size: 18),
                label: const Text('फ़ोन में सेव'),
                onPressed: () async {
                  try {
                    final dir = Directory('/storage/emulated/0/Download');
                    if (!await dir.exists()) await dir.create(recursive: true);
                    final dest = '${dir.path}/SheCare_${DateTime.now().millisecondsSinceEpoch}.jpg';
                    await f.copy(dest);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('✅ फ़ोटो फ़ोन के Download फ़ोल्डर में सेव हो गई!')));
                  } catch (e) {
                    await Share.shareXFiles([XFile(f.path)], text: 'SheCare Sakhi Photo');
                  }
                },
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                icon: const Icon(Icons.share, size: 18),
                label: const Text('शेयर करें'),
                onPressed: () async {
                  await Share.shareXFiles([XFile(f.path)], text: 'SheCare Sakhi Memory');
                },
              ),
              TextButton.icon(
                icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                label: const Text('हटाएं', style: TextStyle(color: Colors.red)),
                onPressed: () async {
                  setState(() => photoPaths.removeAt(idx));
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setStringList('diary_photos', photoPaths);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ],
    ),
  ),
),
child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(f, width: 75, height: 75, fit: BoxFit.cover)),

                            ),
                          );
                        },
                      ),
                    ),
                  const Divider(),
                  Expanded(
                    child: notes.isEmpty
                        ? const Center(child: Text('आपकी डायरी खाली और सुरक्षित है। 🌸'))
                        : ListView.builder(
                            itemCount: notes.length,
                            itemBuilder: (c, i) => Card(
                              child: ListTile(
                                title: Text(notes[i], style: TextStyle(fontSize: diaryFontSize)),
                                trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () async { setState(() => notes.removeAt(i)); await _saveNotes(); }),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

  

class WaterPage extends StatefulWidget {
  const WaterPage({super.key});
  @override
  State<WaterPage> createState() => _WaterPageState();
}

class _WaterPageState extends State<WaterPage> {
  int glasses = 0;
  bool reminderOn = false;

  @override
  void initState() {
    super.initState();
    _loadWaterData();
  }

  Future<void> _loadWaterData() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final savedDate = prefs.getString('water_date') ?? '';
    setState(() {
      glasses = (savedDate == today) ? (prefs.getInt('water_glasses') ?? 0) : 0;
      reminderOn = prefs.getBool('water_reminder_on') ?? false;
    });
    if (reminderOn) {
      await _scheduleHourlyWaterAlarms();
    }
  }

  Future<void> _saveWaterData() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await prefs.setString('water_date', today);
    await prefs.setInt('water_glasses', glasses);
    await prefs.setBool('water_reminder_on', reminderOn);
  }

  Future<void> _scheduleHourlyWaterAlarms() async {
    try {
      final androidImpl = flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();
      await androidImpl?.requestExactAlarmsPermission();

      final androidDetails = AndroidNotificationDetails(
        'water_hourly_ring_channel_v6',
        'Hourly Water Reminder Ring',
        channelDescription: 'Hourly water drinking reminder with ring sound',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        icon: '@mipmap/ic_launcher',
      );
      final details = NotificationDetails(android: androidDetails);

      final now = DateTime.now();
      for (int hour = 8; hour <= 21; hour += 2) {
        
        var target = DateTime(now.year, now.month, now.day, hour, 0);
        if (target.isBefore(now)) {
          target = target.add(const Duration(days: 1));
        }
        await flutterLocalNotificationsPlugin.zonedSchedule(
          200 + hour,
          '💧 पानी पीने का समय हो गया है!',
          'अपनी सेहत और ताज़गी के लिए 1 गिलास पानी पिएं - टच करके वाटर पेज खोलें ✅',
          tz.TZDateTime.from(target, tz.local),
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'water_tracker',
        );
      }
    } catch (_) {}
  }

  Future<void> _toggleReminder(bool val) async {
    setState(() => reminderOn = val);
    await _saveWaterData();
    if (val) {
      await _scheduleHourlyWaterAlarms();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(backgroundColor: Colors.green, content: Text('🔔 हर 2 घंटे पर तेज़ घंटी वाला वाटर रिमाइंडर चालू हो गया है!')),
        );
      }
    } else {
      for (int hour = 8; hour <= 21; hour++) {
        try {
          await flutterLocalNotificationsPlugin.cancel(200 + hour);
        } catch (_) {}
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🗑️ वाटर रिमाइंडर बंद और रद्द कर दिया गया!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💧 Water Tracker'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'रीसेट / हटाएं',
            onPressed: () async {
              setState(() => glasses = 0);
              await _saveWaterData();
              await _toggleReminder(false);
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('आज पिए गए गिलास: $glasses / 8', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue)),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: (glasses / 8).clamp(0.0, 1.0), minHeight: 14, color: Colors.blue, backgroundColor: Colors.blue.shade100),
                        if (glasses >= 8) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.green, width: 1.5),
                ),
                child: const Text(
                  '🎉 बधाई हो सखी! आज आपने 8 गिलास पानी पीने का लक्ष्य पूरा कर लिया है! 💧✨',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
              onPressed: () async {
                setState(() => glasses++);
                await _saveWaterData();
              },
              icon: const Icon(Icons.local_drink),
              label: const Text('+1 गिलास पानी पिया 💧', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 20),
            Card(
              child: SwitchListTile(
                title: const Text('🔔 हर 2 घंटे में पानी का रिमाइंडर', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('सुबह 8 बजे से रात 9 बजे तक तेज़ घंटी और नोटिफिकेशन'),
                value: reminderOn,
                onChanged: _toggleReminder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});
  @override
  State<BudgetPage> createState() => _BudgetPageState();
}


class _BudgetPageState extends State<BudgetPage> {
  final TextEditingController _itemCtrl = TextEditingController();
  final TextEditingController _amtCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  List<Map<String, dynamic>> _expenses = [];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('smart_budget_expenses');
    if (raw != null) {
      setState(() {
        _expenses = List<Map<String, dynamic>>.from(jsonDecode(raw));
      });
    }
  }

  Future<void> _saveExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('smart_budget_expenses', jsonEncode(_expenses));
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _addExpense() {
    final name = _itemCtrl.text.trim();
    final amt = double.tryParse(_amtCtrl.text.trim()) ?? 0;
    if (name.isEmpty || amt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('कृपया सामान का नाम और सही राशि (₹) दोनों लिखें')),
      );
      return;
    }
    final dateStr =
        '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}';
    setState(() {
      _expenses.insert(0, {'item': name, 'amount': amt, 'date': dateStr});
      _itemCtrl.clear();
      _amtCtrl.clear();
      _selectedDate = DateTime.now();
    });
    _saveExpenses();
  }

  void _deleteExpense(int index) {
    setState(() => _expenses.removeAt(index));
    _saveExpenses();
  }

  @override
  Widget build(BuildContext context) {
    final double total = _expenses.fold(0.0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0.0));
    final currentDateLabel =
        '${_selectedDate.day.toString().padLeft(2, '0')}/${_selectedDate.month.toString().padLeft(2, '0')}/${_selectedDate.year}';

    return Scaffold(
      appBar: AppBar(title: const Text('💰 Smart Budget'), backgroundColor: Colors.teal, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.teal.shade50,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.teal.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('कुल खर्च (Total):', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
                  Text('₹${total.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.teal)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _itemCtrl,
                      decoration: const InputDecoration(
                        labelText: 'क्या खरीदा (जैसे: सब्ज़ी, राशन, दवा)',
                        prefixIcon: Icon(Icons.shopping_bag_outlined),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _amtCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'कितने का (₹)',
                              prefixIcon: Icon(Icons.currency_rupee),
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_today, size: 16),
                          label: Text(currentDateLabel),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                        onPressed: _addExpense,
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('खर्च जोड़ें और सेव करें'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _expenses.isEmpty
                  ? const Center(child: Text('अभी कोई खर्च नहीं जोड़ा गया है। ऊपर से अपना हिसाब जोड़ें! 📝', style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      itemCount: _expenses.length,
                      itemBuilder: (c, i) {
                        final item = _expenses[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.teal.shade100,
                              child: const Icon(Icons.receipt_long, color: Colors.teal),
                            ),
                            title: Text(item['item'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('📅 तारीख: ${item['date'] ?? ''}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('₹${(item['amount'] as num).toStringAsFixed(0)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.teal)),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                  onPressed: () => _deleteExpense(i),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}



class PeriodPage extends StatefulWidget {
  const PeriodPage({super.key});
  @override
  State<PeriodPage> createState() => _PeriodPageState();
}


class _PeriodPageState extends State<PeriodPage> {
  DateTime? lastDate;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🌸 Period Tracker'), backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(children: [const Text('Select Last Period Start Date:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), const SizedBox(height: 12), ElevatedButton.icon(onPressed: () async { final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(2025), lastDate: DateTime(2028)); if (picked != null) setState(() => lastDate = picked); }, icon: const Icon(Icons.calendar_month), label: const Text('Choose Date')), if (lastDate != null) ...[const SizedBox(height: 16), Text('Next Expected Date: ${lastDate!.add(const Duration(days: 28)).toString().split(' ')}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFE91E63)))]]))),
            const SizedBox(height: 16),
            const Text('⚠️ Medical Disclaimer: For general tracking only. Consult a healthcare professional for medical advice.', style: TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}


class GroceryPage extends StatefulWidget {
  const GroceryPage({super.key});
  @override
  State<GroceryPage> createState() => _GroceryPageState();
}

class _GroceryPageState extends State<GroceryPage> {
  final TextEditingController _itemCtrl = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool isListening = false;
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    _loadGrocery();
  }

  Future<void> _loadGrocery() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('saved_grocery_list_v2');
    if (raw != null) {
      setState(() {
        items = (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e)).toList();
      });
    } else {
      setState(() {
        items = [
          {'name': '🥛 दूध और दही', 'done': false},
          {'name': '🥦 हरी सब्ज़ियां और फल', 'done': false},
        ];
      });
      await _saveGrocery();
    }
  }

  Future<void> _saveGrocery() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_grocery_list_v2', jsonEncode(items));
  }

  Future<void> _addSpokenItems(String spoken) async {
    final parts = spoken
        .replaceAll(' और ', ',')
        .replaceAll(' तथा ', ',')
        .replaceAll(' and ', ',')
        .split(RegExp(r'[,।\n]+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return;
    setState(() {
      for (final p in parts.reversed) {
        items.insert(0, {'name': '🛒 $p', 'done': false});
      }
      _itemCtrl.clear();
    });
    await _saveGrocery();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.green, content: Text('✅ ${parts.length} चीज़ें लिस्ट में जुड़ गईं!')));
    }
  }

  Future<void> _toggleMic() async {
    if (!isListening) {
            await Permission.microphone.request();
      
      final ok = await _speech.initialize(onError: (_) => setState(() => isListening = false));
      if (ok) {
        setState(() => isListening = true);
        _speech.listen(
          localeId: 'hi_IN',
          onResult: (r) {
            setState(() => _itemCtrl.text = r.recognizedWords);
            if (r.finalResult) {
              setState(() => isListening = false);
              _addSpokenItems(r.recognizedWords);
            }
          },
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया फ़ोन सेटिंग से Microphone अनुमति चालू करें।')));
      }
    } else {
      await _speech.stop();
      setState(() => isListening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🛒 Smart Grocery List'),
        backgroundColor: Colors.amber.shade900,
        foregroundColor: Colors.white,
        actions: [
          if (items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'पूरी लिस्ट साफ़ करें',
              onPressed: () async {
                setState(() => items.clear());
                await _saveGrocery();
              },
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  style: IconButton.styleFrom(backgroundColor: isListening ? Colors.red : Colors.amber.shade100),
                  icon: Icon(isListening ? Icons.mic : Icons.mic_none, color: isListening ? Colors.white : Colors.amber.shade900),
                  onPressed: _toggleMic,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: TextField(
                    controller: _itemCtrl,
                    decoration: InputDecoration(
                      labelText: isListening ? 'बोलें (जैसे: आलू, प्याज, दूध)...' : 'राशन लिखें या माइक से बोलें...',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade900, foregroundColor: Colors.white),
                  onPressed: () async {
                    final text = _itemCtrl.text.trim();
                    if (text.isEmpty) return;
                    await _addSpokenItems(text);
                  },
                  child: const Text('जोड़ें'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('आपकी राशन लिस्ट खाली है। बोलकर या लिखकर सामान जोड़ें! 🛒'))
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (c, i) => Card(
                        child: CheckboxListTile(
                          value: items[i]['done'] == true,
                          title: Text(
                            items[i]['name'],
                            style: TextStyle(
                              decoration: items[i]['done'] == true ? TextDecoration.lineThrough : null,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          secondary: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () async {
                              setState(() => items.removeAt(i));
                              await _saveGrocery();
                            },
                          ),
                          onChanged: (v) async {
                            setState(() => items[i]['done'] = v ?? false);
                            await _saveGrocery();
                          },
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}


class RatePage extends StatefulWidget {
  const RatePage({super.key});
  @override
  State<RatePage> createState() => _RatePageState();
}

class _RatePageState extends State<RatePage> {
  int stars = 5;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _revCtrl = TextEditingController();

  Future<void> _submitReview() async {
    final msg = _revCtrl.text.trim();
    if (msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया अपना सुझाव या अनुभव लिखें!')));
      return;
    }
    final userName = _nameCtrl.text.trim().isEmpty ? 'SheCare User' : _nameCtrl.text.trim();
    final subject = Uri.encodeComponent('⭐ SheCare Sakhi Review ($stars/5)');
    final body = Uri.encodeComponent('Rating: $stars/5\nName: $userName\n\nFeedback:\n$msg');
    final mailUri = Uri.parse('mailto:ps.baghel32@https://gmail.com');
    try {
      await launchUrl(mailUri, mode: LaunchMode.externalApplication);
      _revCtrl.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('✅ धन्यवाद! आपका रिव्यू ईमेल के लिए तैयार है।')));
    } catch (_) {
      await Share.share('⭐ SheCare Sakhi Review ($stars/5)\nName: $userName\n$msg');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('⭐ Rate & Review Us'), backgroundColor: Colors.pink, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text('आपको SheCare Sakhi ऐप कैसा लगा?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.pink)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) => IconButton(icon: Icon(i < stars ? Icons.star : Icons.star_border, color: Colors.amber, size: 38), onPressed: () => setState(() => stars = i + 1))),
            ),
            const SizedBox(height: 12),
            TextField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'आपका नाम (वैकल्पिक)', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _revCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'अपना सुझाव या रिव्यू लिखें...', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 48)),
              onPressed: _submitReview,
              icon: const Icon(Icons.send),
              label: const Text('रिव्यू भेजें (Send Review)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          ),
          ],
        ),
      ),
    );
  }
}
            

class SakhiAIPage extends StatefulWidget {
  const SakhiAIPage({super.key});
  @override
  State<SakhiAIPage> createState() => _SakhiAIPageState();
}

class _SakhiAIPageState extends State<SakhiAIPage> {
  final TextEditingController _qCtrl = TextEditingController();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool isListening = false;
  bool isLoading = false;
  bool voiceOn = true;
  final List<Map<String, String>> messages = [
    {'sender': 'ai', 'text': 'नमस्ते सखी! 🌸 मैं आपकी सखी AI हूँ। मुझसे घर की सफ़ाई, शीशा चमकाने, स्वादिष्ट रेसिपी, सेहत, वज़न, त्वचा निखार, पीरियड्स या बचत के बारे में कुछ भी पूछें!'}
  ];

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('hi-IN');
    _tts.setSpeechRate(0.46);
  }

  Future<void> _toggleMic() async {
    if (!isListening) {
            await Permission.microphone.request();
    
      bool ok = await _speech.initialize(onError: (_) => setState(() => isListening = false));
      if (ok) {
        setState(() => isListening = true);
        _speech.listen(
          localeId: 'hi_IN',
          onResult: (r) {
            setState(() => _qCtrl.text = r.recognizedWords);
            if (r.finalResult) {
              setState(() => isListening = false);
              _askSakhi();
            }
          },
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया फ़ोन सेटिंग से Microphone अनुमति चालू करें।')));
      }
    } else {
      await _speech.stop();
      setState(() => isListening = false);
    }
  }

  String _smartLocalAnswer(String q) {
    final s = q.toLowerCase();
    if (s.contains('shisha') || s.contains('sheesha') || s.contains('mirror') || s.contains('kaanch') || s.contains('शीशा') || s.contains('शीशे') || s.contains('कांच') || s.contains('safai') || s.contains('सफाई') || s.contains('साफ')) {
      return '✨ शीशा (Mirror) और कांच चमकाने के अचूक घरेलू तरीके:\n1. एक स्प्रे बोतल में बराबर मात्रा में सफेद सिरका (Vinegar) और पानी मिलाकर शीशे पर स्प्रे करें और पुराने अखबार (Newspaper) से पोंछ दें—शीशा बिल्कुल नया जैसा चमक उठेगा!\n2. पानी में थोड़ा नींबू का रस या बेकिंग सोडा मिलाकर मुलायम सूती कपड़े से साफ़ करें।\n3. जिद्दी दाग हटाने के लिए आलू के टुकड़े को शीशे पर रगड़ें और फिर सूखे कपड़े से पोंछ लें।';
    }
    if (s.contains('paneer') || s.contains('पनीर')) {
      return '🧀 झटपट पनीर की स्वादिष्ट रेसिपी (पनीर भुर्जी / मटर पनीर):\n• सामग्री: 200g पनीर, 2 बारीक कटे प्याज, 2 टमाटर, अदरक-लहसुन पेस्ट, 1/2 चम्मच हल्दी, 1 चम्मच धनिया पाउडर, गरम मसाला, जीरा, तेल व हरा धनिया।\n• विधि:\n1. कड़ाही में 2 चम्मच तेल गर्म करके जीरा और प्याज सुनहरा भूनें।\n2. अदरक-लहसुन, टमाटर और सारे मसाले डालकर तेल छोड़ने तक भूनें।\n3. अब पनीर (कद्दूकस या टुकड़े) और थोड़ा नमक डालकर 4-5 मिनट धीमी आंच पर पकाएं। ऊपर से हरा धनिया डालकर रोटी या पराठे के साथ परोसें!';
    }
    if (s.contains('khana') || s.contains('recipe') || s.contains('nashta') || s.contains('sabji') || s.contains('रेसिपी') || s.contains('नाश्ता') || s.contains('खाना') || s.contains('बनाने')) {
      return '🍲 स्वादिष्ट भोजन बनाने की टिप्स:\nआप हमारे होमपेज पर "🍳 रेसिपी फाइंडर" में अपने घर/फ्रिज में रखी किसी भी सब्ज़ी या सामग्री का नाम लिखकर सर्च करें—वहाँ आपको पूरी सामग्री और स्टेप-बाय-स्टेप विधि तुरंत मिल जाएगी!';
    }
    if (s.contains('bajan') || s.contains('wajan') || s.contains('vajan') || s.contains('weight') || s.contains('motapa') || s.contains('वजन') || s.contains('मोटापा')) {
      return '🏃‍♀️ वज़न कम करने के सटीक उपाय:\n1. सुबह खाली पेट गुनगुने पानी में आधा नींबू और 1 चम्मच शहद लें।\n2. मैदा, चीनी और तली हुई चीज़ें कम करें।\n3. रोज़ 30 मिनट तेज़ पैदल चलें या सूर्य नमस्कार करें।\n4. रात का खाना सोने से 2 घंटे पहले हल्का लें।';
    }
    if (s.contains('sir dard') || s.contains('dard') || s.contains('headache') || s.contains('सिर') || s.contains('दर्द')) {
      return '💆‍♀️ सिर दर्द से तुरंत राहत:\n1. एक गिलास पानी पीकर 15 मिनट शांत कमरे में आराम करें।\n2. अदरक या तुलसी की गर्म चाय पिएं।\n3. माथे और कनपटी पर हल्के हाथों से नारियल या पिपरमिंट तेल की मालिश करें।';
    }
    if (s.contains('period') || s.contains('mahavari') || s.contains('mc') || s.contains('पीरियड') || s.contains('माहवारी')) {
      return '🩸 पीरियड्स दर्द और स्वास्थ्य सलाह:\n1. पेट के निचले हिस्से पर गर्म पानी की थैली से सिकाई करें।\n2. अजवाइन और गुड़ का गुनगुना काढ़ा पिएं।\n3. हरी सब्ज़ियां, खजूर और अनार खाएं ताकि आयरन की कमी न हो।';
    }
    if (s.contains('nikhar') || s.contains('chehra') || s.contains('skin') || s.contains('glow') || s.contains('चेहरा') || s.contains('निखार') || s.contains('त्वचा')) {
      return '✨ प्राकृतिक निखार के घरेलू नुस्खे:\n1. 1 चम्मच बेसन, चुटकी भर हल्दी और कच्चा दूध मिलाकर 15 मिनट लगाएं।\n2. रात को सोने से पहले गुलाब जल से चेहरा साफ़ करें।\n3. दिन भर में कम से कम 8 गिलास पानी पिएं।';
    }
    if (s.contains('baal') || s.contains('hair') || s.contains('jhad') || s.contains('बाल')) {
      return '💇‍♀️ घने और मज़बूत बालों के लिए:\n1. सप्ताह में 2 बार गुनगुने नारियल या आंवला तेल से जड़ों की मालिश करें।\n2. दही और मेथी दाने का पेस्ट 30 मिनट लगाएं।\n3. प्रोटीन युक्त आहार जैसे दाल, अंकुरित अनाज और आंवला खाएं।';
    }
    if (s.contains('bachat') || s.contains('paisa') || s.contains('budget') || s.contains('kamai') || s.contains('बचत') || s.contains('पैसे')) {
      return '💰 स्मार्ट बचत और कमाई टिप्स:\n1. महीने की शुरुआत में ही 20% राशि अलग बचत खाते में रख दें।\n2. घर बैठे टिफिन, सिलाई, मेहंदी या YouTube/Instagram रील्स से अतिरिक्त आय शुरू करें।';
    }
    return '🌸 सखी सलाह ("$q" के लिए):\n1. इस कार्य को चरणबद्ध तरीके से करें और स्वच्छ व प्राकृतिक चीज़ों का उपयोग करें।\n2. यदि आप किसी विशेष रेसिपी, घर की सफ़ाई, या सेहत से जुड़ा प्रश्न पूछना चाहती हैं तो थोड़ा और स्पष्ट लिखें—मैं तुरंत पूरी विधि बताऊंगी!';
  }

  Future<void> _askSakhi() async {
    final text = _qCtrl.text.trim();
    if (text.isEmpty) return;
    setState(() {
      messages.add({'sender': 'user', 'text': text});
      _qCtrl.clear();
      isLoading = true;
    });
    String reply = _smartLocalAnswer(text);
    try {
      final res = await http
          .post(
            Uri.parse('https://pollinations.ai'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'messages': [
                {'role': 'system', 'content': 'You are Sakhi AI, a helpful Indian women assistant. Always answer the exact question asked in clear, practical Hindi with step-by-step points.'},
                {'role': 'user', 'content': text}
              ],
              'model': 'openai'
            }),
          )
          .timeout(const Duration(seconds: 12));
      final body = res.body.trim();
      if (res.statusCode == 200 && body.length > 15 && !body.toLowerCase().contains('<!doctype') && !body.toLowerCase().contains('<html') && !body.startsWith('{')) {
        reply = body;
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      messages.add({'sender': 'ai', 'text': reply});
      isLoading = false;
    });
    if (voiceOn) {
      await _tts.stop();
      await _tts.speak(reply.replaceAll(RegExp(r'[^\u0900-\u097Fa-zA-Z0-9\s.,!?]'), ''));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🤖 सखी AI असिस्टेंट'),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: Icon(voiceOn ? Icons.volume_up : Icons.volume_off), onPressed: () => setState(() => voiceOn = !voiceOn)),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (_, i) {
                final isUser = messages[i]['sender'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.purple : Colors.purple.shade50,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(messages[i]['text']!, style: TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 15, height: 1.4)),
                  ),
                );
              },
            ),
          ),
          if (isLoading) const Padding(padding: EdgeInsets.all(6), child: Text('सखी सटीक उत्तर तैयार कर रही है... ✨', style: TextStyle(color: Colors.purple))),
          Container(
            padding: const EdgeInsets.all(8),
            color: Colors.white,
            child: Row(
              children: [
                IconButton(
                                    icon: Icon(isListening ? Icons.mic : Icons.mic_none, color: isListening ? Colors.red : Colors.purple, size: 28),
                  onPressed: _toggleMic,
                ),
                Expanded(child: TextField(controller: _qCtrl, decoration: const InputDecoration(hintText: 'कुछ भी पूछें (जैसे: शीशा कैसे साफ करें)...', border: OutlineInputBorder()))),
                const SizedBox(width: 6),
                IconButton(icon: const Icon(Icons.send, color: Colors.purple, size: 28), onPressed: _askSakhi),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ArtiThaliPage extends StatefulWidget {
  const ArtiThaliPage({super.key});
  @override
  State<ArtiThaliPage> createState() => _ArtiThaliPageState();
}

class _ArtiThaliPageState extends State<ArtiThaliPage> with TickerProviderStateMixin {
  late AnimationController _rotCtrl;
  late AnimationController _flowerCtrl;
  late AnimationController _bellCtrl;
  late AnimationController _flameCtrl;
  final AudioPlayer _bellPlayer = AudioPlayer();
  bool diyaLit = true;
  bool showFlowers = false;

  @override
  void initState() {
    super.initState();
    _rotCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
    _flowerCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 4));
    _bellCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
    _flameCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 750))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _rotCtrl.dispose();
    _flowerCtrl.dispose();
    _bellCtrl.dispose();
    _flameCtrl.dispose();
    _bellPlayer.dispose();
    super.dispose();
  }

  Uint8List _buildTempleBellWav() {
    const sampleRate = 22050;
    const durationSec = 2.4;
    final numSamples = (sampleRate * durationSec).toInt();
    final dataSize = numSamples * 2;
    final bytes = ByteData(44 + dataSize);
    bytes.setUint32(0, 0x52494646, Endian.big);
    bytes.setUint32(4, 36 + dataSize, Endian.little);
    bytes.setUint32(8, 0x57415645, Endian.big);
    bytes.setUint32(12, 0x666d7420, Endian.big);
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    bytes.setUint32(36, 0x64617461, Endian.big);
    bytes.setUint32(40, dataSize, Endian.little);
    for (int i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final env = math.exp(-1.9 * t);
      final s = env *
          (0.55 * math.sin(2 * math.pi * 880 * t) +
              0.28 * math.sin(2 * math.pi * 1760 * t) +
              0.17 * math.sin(2 * math.pi * 2640 * t));
      bytes.setInt16(44 + i * 2, (s.clamp(-1.0, 1.0) * 32767).toInt(), Endian.little);
    }
    return bytes.buffer.asUint8List();
  }

  Future<void> _ringBell() async {
    HapticFeedback.heavyImpact();
    _bellCtrl.forward(from: 0);
    try {
      await _bellPlayer.stop();
      await _bellPlayer.play(BytesSource(_buildTempleBellWav()));
    } catch (_) {
      SystemSound.play(SystemSoundType.alert);
    }
  }

  void _showerFlowers() {
    HapticFeedback.lightImpact();
    setState(() => showFlowers = true);
    _flowerCtrl.forward(from: 0).whenComplete(() {
      if (mounted) setState(() => showFlowers = false);
    });
  }
   @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🪔 डिजिटल आरती थाली'), backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [diyaLit ? Colors.amber.shade200 : Colors.grey.shade300, Colors.orange.shade100, Colors.deepOrange.shade50],
                radius: 1.15,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: _ringBell,
                  child: AnimatedBuilder(
                    animation: _bellCtrl,
                    builder: (_, child) {
                      final swing = math.sin(_bellCtrl.value * math.pi * 6) * 0.35 * (1 - _bellCtrl.value);
                      return Transform.rotate(alignment: Alignment.topCenter, angle: swing, child: child);
                    },
                    child: const Text('🔔', style: TextStyle(fontSize: 54)),
                  ),
                ),
                const Text('॥ श्री गणेशाय नमः ॥', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                const SizedBox(height: 18),
                GestureDetector(
                  onTap: () => setState(() => diyaLit = !diyaLit),
                  child: RotationTransition(
                    turns: _rotCtrl,
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [diyaLit ? Colors.amber.shade300 : Colors.grey.shade400, Colors.deepOrange.shade800]),
                        boxShadow: [BoxShadow(color: diyaLit ? Colors.orange.withOpacity(0.75) : Colors.black26, blurRadius: 30, spreadRadius: 8)],
                        border: Border.all(color: Colors.amberAccent, width: 6),
                      ),
                      child: AnimatedBuilder(
                        animation: _flameCtrl,
                        builder: (_, __) => CustomPaint(
                          painter: _RealisticDiyaPainter(lit: diyaLit, flicker: _flameCtrl.value),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(diyaLit ? 'दीपक प्रज्वलित है ✨ (बुझाने के लिए टच करें)' : 'दीपक बुझा हुआ है (जलाने के लिए टच करें)', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.brown)),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade800, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
                      onPressed: _ringBell,
                      icon: const Icon(Icons.notifications_active),
                      label: const Text('🔔 घंटी बजाएं', style: TextStyle(fontSize: 16)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
                      onPressed: _showerFlowers,
                      icon: const Icon(Icons.local_florist),
                      label: const Text('🌸 फूल बरसाएं', style: TextStyle(fontSize: 16)),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: diyaLit ? Colors.grey.shade700 : Colors.deepOrange, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
                      onPressed: () => setState(() => diyaLit = !diyaLit),
                      icon: Icon(diyaLit ? Icons.flashlight_off : Icons.local_fire_department),
                      label: Text(diyaLit ? 'दीपक बुझाएं' : 'दीपक जलाएं', style: const TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (showFlowers)
            AnimatedBuilder(
              animation: _flowerCtrl,
              builder: (_, __) {
                final h = MediaQuery.of(context).size.height;
                final flowers = ['🌸', '🌺', '🌼', '🌹', '🌷', '🌸', '🌺', '🌼'];
                return Stack(
                  children: List.generate(flowers.length, (i) {
                    final progress = ((_flowerCtrl.value * 1.3) - (i * 0.06)).clamp(0.0, 1.0);
                    final y = progress * h * 0.85;
                    final x = (i * 42.0 + math.sin(progress * math.pi * 3 + i) * 18) % (MediaQuery.of(context).size.width - 40);
                    return Positioned(top: y, left: x + 10, child: Text(flowers[i], style: const TextStyle(fontSize: 34)));
                  }),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _RealisticDiyaPainter extends CustomPainter {
  final bool lit;
  final double flicker;
  _RealisticDiyaPainter({required this.lit, required this.flicker});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final bowlPaint = Paint()..color = const Color(0xFF8D3B14);
    final rimPaint = Paint()..color = const Color(0xFFD86C27);
    final bowl = Path()
      ..moveTo(c.dx - 46, c.dy + 14)
      ..quadraticBezierTo(c.dx, c.dy + 54, c.dx + 46, c.dy + 14)
      ..close();
    canvas.drawPath(bowl, bowlPaint);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + 14), width: 92, height: 22), rimPaint);

    if (lit) {
      final glowPaint = Paint()..color = Colors.amberAccent.withOpacity(0.35 + 0.15 * flicker);
      canvas.drawCircle(Offset(c.dx, c.dy - 22), 36 + 6 * flicker, glowPaint);

      final outerFlame = Path()
        ..moveTo(c.dx, c.dy + 8)
        ..quadraticBezierTo(c.dx - 20, c.dy - 14, c.dx + (flicker - 0.5) * 6, c.dy - 48 - 6 * flicker)
        ..quadraticBezierTo(c.dx + 20, c.dy - 14, c.dx, c.dy + 8);
      canvas.drawPath(outerFlame, Paint()..color = Colors.deepOrange);

      final innerFlame = Path()
        ..moveTo(c.dx, c.dy + 4)
        ..quadraticBezierTo(c.dx - 10, c.dy - 10, c.dx + (flicker - 0.5) * 3, c.dy - 32 - 4 * flicker)
        ..quadraticBezierTo(c.dx + 10, c.dy - 10, c.dx, c.dy + 4);
      canvas.drawPath(innerFlame, Paint()..color = Colors.yellowAccent);
    } else {
      final smokePaint = Paint()
        ..color = Colors.grey.shade600.withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      final smoke = Path()
        ..moveTo(c.dx, c.dy + 4)
        ..quadraticBezierTo(c.dx - 12, c.dy - 14, c.dx + 8, c.dy - 30)
        ..quadraticBezierTo(c.dx + 18, c.dy - 44, c.dx - 4, c.dy - 58);
      canvas.drawPath(smoke, smokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

      class JapMalaPage extends StatefulWidget {
  const JapMalaPage({super.key});
  @override
  State<JapMalaPage> createState() => _JapMalaPageState();
}

class _JapMalaPageState extends State<JapMalaPage> {
  int count = 0;
  int totalMalas = 0;
  String mantra = 'ॐ नमः शिवाय';
  final List<String> mantras = ['ॐ नमः शिवाय', 'श्री कृष्णाय नमः', 'ॐ गं गणपतये नमः', 'ॐ नमो भगवते वासुदेवाय', 'राधे राधे'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      count = p.getInt('jap_count') ?? 0;
      totalMalas = p.getInt('jap_malas') ?? 0;
    });
  }

  Future<void> _chant() async {
    HapticFeedback.mediumImpact();
    setState(() {
      count++;
      if (count >= 108) {
        count = 0;
        totalMalas++;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('🎉 बधाई हो! आपकी 108 मनकों की एक माला पूरी हुई!')));
      }
    });
    final p = await SharedPreferences.getInstance();
    await p.setInt('jap_count', count);
    await p.setInt('jap_malas', totalMalas);
  }

  @override
  Widget build(BuildContext context) {
    final activeBead = count % 18;
    return Scaffold(
      appBar: AppBar(title: const Text('📿 108 डिजिटल जप माला'), backgroundColor: Colors.pink.shade700, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: mantra,
              decoration: const InputDecoration(labelText: 'अपना मंत्र चुनें', border: OutlineInputBorder()),
              items: mantras.map((m) => DropdownMenuItem(value: m, child: Text(m, style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
              onChanged: (v) {
                if (v != null) setState(() => mantra = v);
              },
            ),
            const SizedBox(height: 14),
            Text('पूर्ण मालाएं: $totalMalas  |  वर्तमान जप: $count / 108', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.pink)),
            const SizedBox(height: 20),
            Expanded(
              child: GestureDetector(
                onTap: _chant,
                child: Center(
                  child: SizedBox(
                    width: 270,
                    height: 270,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ...List.generate(18, (i) {
                          final angle = (i * 20) * 3.14159 / 180;
                          final isCurrent = i == activeBead;
                          const radius = 105.0;
                          return Transform.translate(
                            offset: Offset(radius * math.cos(angle), radius * math.sin(angle)),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: isCurrent ? 34 : 20,
                              height: isCurrent ? 34 : 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isCurrent ? Colors.amber : Colors.brown.shade600,
                                border: Border.all(color: isCurrent ? Colors.deepOrange : Colors.amber.shade200, width: isCurrent ? 3 : 1.5),
                                boxShadow: isCurrent ? [const BoxShadow(color: Colors.amber, blurRadius: 12, spreadRadius: 2)] : [],
                              ),
                              child: isCurrent ? const Center(child: Text('ॐ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))) : null,
                            ),
                          );
                        }),
                        Container(
                          width: 125,
                          height: 125,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.pink.shade50, border: Border.all(color: Colors.pink, width: 2)),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('$count', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: Colors.pink)),
                              const Text('मनका आगे बढ़ाएं', style: TextStyle(fontSize: 12, color: Colors.black54)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink.shade700, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 52)),
              onPressed: _chant,
              icon: const Icon(Icons.touch_app),
              label: Text('📿 जप करें ($mantra)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
       
class VirtualGardenPage extends StatefulWidget {
  const VirtualGardenPage({super.key});
  @override
  State<VirtualGardenPage> createState() => _VirtualGardenPageState();
}

class _VirtualGardenPageState extends State<VirtualGardenPage> with TickerProviderStateMixin {
  int plantIndex = 0;
  int dayProgress = 0; // 0 से 10 दिन तक विकास
  int bonusDrops = 0;
  int lastWaterMs = 0;
  int basketCount = 0;
  bool isWatering = false;
  bool isHarvesting = false;
  late AnimationController _waterCtrl;
  late AnimationController _harvestCtrl;

  final List<Map<String, dynamic>> plants = [
    {
      'name': '🌹 शाही गुलाब का बाग',
      'prefix': 'garden',
      'itemEmoji': '🌹',
      'stages': [
        'दिन 1–2: मिट्टी के गमले में गुलाब का बीज बोया गया',
        'दिन 3–4: मिट्टी से नन्हा हरा अंकुर फूट पड़ा!',
        'दिन 5–6: घना हरा गुलाब का पौधा बढ़ रहा है',
        'दिन 7–8: पूरे पौधे पर ढेर सारी गुलाब की कलियाँ खिलीं!',
        'दिन 9–10: वाह! पूरा पौधा महकते लाल गुलाबों से भर गया!'
      ],
    },
    {
      'name': '🥭 मीठे आम का पेड़',
      'prefix': 'mango',
      'itemEmoji': '🥭',
      'stages': [
        'दिन 1–2: मिट्टी में आम की गुठली बोई गई',
        'दिन 3–4: नन्हा आम का अंकुर निकल आया!',
        'दिन 5–6: हरा-भरा आम का पेड़ लहलहा रहा है',
        'दिन 7–8: पूरे पेड़ की डालियों पर आम के बौर आ गए!',
        'दिन 9–10: वाह! पूरा पेड़ रसीले मीठे पके आमों से लद गया!'
      ],
    },
    {
      'name': '🍎 कश्मीरी सेब का पेड़',
      'prefix': 'apple',
      'itemEmoji': '🍎',
      'stages': [
        'दिन 1–2: मिट्टी में सेब का बीज लगाया गया',
        'दिन 3–4: नन्हा सेब का अंकुर उग आया!',
        'दिन 5–6: घना हरा सेब का पेड़ बढ़ रहा है',
        'दिन 7–8: पूरे पेड़ पर गुलाबी फूलों की बहार आ गई!',
        'दिन 9–10: वाह! पूरा पेड़ लाल मीठे सेबों से लद गया!'
      ],
    },
  ];

  String _photoUrl(String prefix, int stageIdx) {
    final num = (stageIdx + 1).clamp(1, 5);
    return Uri.https(
      ['raw', 'githubusercontent', 'com'].join('.'),
      '/poojasingh-dev-create/womencare_sakhi/main/${prefix}_$num.jpg',
    ).toString();
  }

  @override
  void initState() {
    super.initState();
    _waterCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _harvestCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _load();
    _loadExtraGardenPlants();
  
  }

  @override
  void dispose() {
    _waterCtrl.dispose();
    _harvestCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      plantIndex = p.getInt('vg_plant') ?? 0;
      dayProgress = p.getInt('vg_days') ?? 0;
      bonusDrops = p.getInt('vg_bonus') ?? 0;
      lastWaterMs = p.getInt('vg_last_water') ?? 0;
      basketCount = p.getInt('vg_basket') ?? 0;
    });
  }
Future<void> _loadExtraGardenPlants() async {
  try {
    final res = await http.get(kContentJsonUri);
    if (res.statusCode == 200) {
      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      final extra = list.where((e) => e['category'] == 'garden_plants').toList();
      if (extra.isNotEmpty && mounted) {
        setState(() {
          for (var p in extra) {
            final pName = '🌸 ${p['title']}';
            if (!plants.any((x) => x['name'] == pName)) {
              plants.add({
                'name': pName,
                'prefix': (p['prefix'] ?? 'garden').toString(),
                'itemEmoji': '🌸',
                'stages': [
                  'दिन 1-2: मिट्टी में ${p['title']} का बीज बोया गया!',
                  'दिन 3-4: मिट्टी से नन्हा हरा अंकुर फूट पड़ा!',
                  'दिन 5-6: अब यह शाही पौधा तेज़ी से बढ़ रहा है!',
                  'दिन 7-8: पूरे पौधे पर सुगंधित कलियाँ खिलीं!',
                  'दिन 9-10: वाह! पूरा बगीचा दिव्य फूलों की खुशबू से महक उठा!',
                ],
              });
            }
          }
        });
      }
    }
  } catch (_) {}
}

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('vg_plant', plantIndex);
    await p.setInt('vg_days', dayProgress);
    await p.setInt('vg_bonus', bonusDrops);
    await p.setInt('vg_last_water', lastWaterMs);
    await p.setInt('vg_basket', basketCount);
  }

  Duration _remainingTime() {
    final diff = DateTime.now().millisecondsSinceEpoch - lastWaterMs;
    const dayMs = 24 * 60 * 60 * 1000;
    if (diff >= dayMs) return Duration.zero;
    return Duration(milliseconds: dayMs - diff);
  }

  Future<void> _waterPlant({bool useBonus = false}) async {
    if (dayProgress >= 10 || isWatering) return;
    if (useBonus) {
      if (bonusDrops <= 0) return;
    } else {
      if (_remainingTime() > Duration.zero) return;
    }

    setState(() => isWatering = true);
    HapticFeedback.mediumImpact();
    await _waterCtrl.forward(from: 0);

    setState(() {
      isWatering = false;
      if (useBonus) {
        bonusDrops--;
      } else {
        lastWaterMs = DateTime.now().millisecondsSinceEpoch;
      }
      dayProgress = (dayProgress + 1).clamp(0, 10);
    });
    if (!useBonus) {
      await schedule24HourReminder(
        90101,
        '💧 बगीचे में पानी देने का समय!',
        'सखी, आपके प्यारे पौधे को आज का पानी देने का समय हो गया है 🌱',
      );
    }
    await _save();
  }

  Future<void> _harvestAndNext() async {
    if (isHarvesting) return;
    setState(() => isHarvesting = true);
    HapticFeedback.heavyImpact();
    await _harvestCtrl.forward(from: 0);

    setState(() {
      isHarvesting = false;
      basketCount += 5;
      dayProgress = 0;
      plantIndex = (plantIndex + 1) % plants.length;
    });
    await _save();
  }
    @override
  Widget build(BuildContext context) {
    final cur = plants[plantIndex];
    final stageIdx = (dayProgress ~/ 2).clamp(0, 4);
    final stageTexts = List<String>.from(cur['stages']);
    final prefix = cur['prefix'] as String;
    final rem = _remainingTime();
    final canDailyWater = rem == Duration.zero && dayProgress < 10;

    return Scaffold(
      appBar: AppBar(title: const Text('🌿 मेरा शाही बगीचा'), backgroundColor: Colors.green.shade800, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('पौधा ${plantIndex + 1}/3: ${cur['name']}', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green.shade900)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.amber.shade700),
                  ),
                  child: Text('🧺 कुल फसल: $basketCount', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.brown)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('बोनस पानी की बूंदें: $bonusDrops 💧', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.blue)),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.18), blurRadius: 14, spreadRadius: 2)],
                border: Border.all(color: Colors.green.shade300, width: 1.5),
              ),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      height: 290,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 700),
                            child: Image.network(
                              _photoUrl(prefix, stageIdx),
                              key: ValueKey('${prefix}_$stageIdx'),
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: 290,
                              loadingBuilder: (_, child, progress) => progress == null
                                  ? child
                                  : Container(
                                      color: Colors.green.shade50,
                                      alignment: Alignment.center,
                                      child: const CircularProgressIndicator(color: Colors.green),
                                    ),
                            ),
                          ),
                          if (isWatering)
                            AnimatedBuilder(
                              animation: _waterCtrl,
                              builder: (_, __) => CustomPaint(
                                painter: _RealisticWateringPainter(_waterCtrl.value),
                              ),
                            ),
                          if (isHarvesting)
                            AnimatedBuilder(
                              animation: _harvestCtrl,
                              builder: (_, __) => CustomPaint(
                                painter: _RealisticHarvestPainter(_harvestCtrl.value, plantIndex),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(stageTexts[stageIdx], textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: dayProgress / 10,
                      minHeight: 11,
                      color: Colors.green.shade700,
                      backgroundColor: Colors.green.shade100,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('विकास यात्रा: दिन $dayProgress / 10 (${dayProgress * 10}%)', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black54)),
                ],
              ),
            ),
                     const SizedBox(height: 16),
            if (dayProgress >= 10)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange.shade800,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: isHarvesting ? null : _harvestAndNext,
                icon: const Icon(Icons.spa),
                label: const Text('✨ पकी फसल डलिया में सहेजें और नया पौधा लगाएं 🌱', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              )
            else ...[
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: canDailyWater ? Colors.green.shade700 : Colors.grey,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: canDailyWater ? () => _waterPlant(useBonus: false) : null,
                icon: const Icon(Icons.water_drop),
                label: Text(canDailyWater ? '💧 आज का पानी दें (अगला दिन)' : '⏳ अगला पानी ${rem.inHours} घंटे ${rem.inMinutes % 60} मिनट बाद'),
              ),
              const SizedBox(height: 10),
              if (bonusDrops > 0)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _waterPlant(useBonus: true),
                  icon: const Icon(Icons.bolt),
                  label: Text('⚡ बोनस बूंद से अभी सींचें ($bonusDrops 💧 शेष)'),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 46),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  SakhiAdManager.showRewarded(() async {
                    setState(() => bonusDrops++);
                    await _save();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(backgroundColor: Colors.blue, content: Text('🎁 +1 बोनस पानी की बूंद मिली!')),
                      );
                    }
                  });
                },
                icon: const Icon(Icons.play_circle_fill, color: Colors.deepOrange),
                label: const Text('🎬 रिवॉर्ड बूंद पाएं (+1 बूंद 💧)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RealisticWateringPainter extends CustomPainter {
  final double t;
  _RealisticWateringPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final streamPaint = Paint()
      ..color = Colors.lightBlueAccent.withOpacity(0.85)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final dropPaint = Paint()..color = Colors.white.withOpacity(0.9);

    for (int i = 0; i < 18; i++) {
      final startX = size.width * 0.22 + (i % 6) * 28.0;
      final progress = ((t * 2.2) + (i * 0.13)) % 1.0;
      final y = 18 + progress * (size.height * 0.72);
      final x = startX + progress * 24;
      canvas.drawLine(Offset(x, y), Offset(x + 4, y + 14), streamPaint);
      canvas.drawCircle(Offset(x + 4, y + 15), 2.0, dropPaint);
    }

    final rippleY = size.height * 0.78;
    for (int r = 0; r < 3; r++) {
      final rp = ((t * 2.0) + r * 0.3) % 1.0;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(size.width * 0.5, rippleY), width: 30 + rp * 110, height: 8 + rp * 24),
        Paint()
          ..color = Colors.white.withOpacity((1.0 - rp) * 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _RealisticHarvestPainter extends CustomPainter {
  final double t;
  final int plantIndex;
  _RealisticHarvestPainter(this.t, this.plantIndex);

  @override
  void paint(Canvas canvas, Size size) {
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.amber.withOpacity((1 - t) * 0.55), Colors.transparent],
      ).createShader(Rect.fromCircle(center: Offset(size.width / 2, size.height / 2), radius: size.width * 0.6));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), glowPaint);

    final itemColor = plantIndex == 0
        ? const Color(0xFFE53935)
        : (plantIndex == 1 ? const Color(0xFFFFB300) : const Color(0xFFD32F2F));
    final basketCenter = Offset(size.width * 0.5, size.height * 0.86);

    for (int i = 0; i < 8; i++) {
      final startX = size.width * (0.2 + (i % 4) * 0.2);
      final startY = size.height * (0.25 + (i ~/ 4) * 0.18);
      final cx = startX + (basketCenter.dx - startX) * t;
      final cy = startY + (basketCenter.dy - startY) * (t * t);
      canvas.drawCircle(Offset(cx, cy), 9.5 * (1 - t * 0.3), Paint()..color = itemColor);
      canvas.drawCircle(Offset(cx - 2.5, cy - 2.5), 2.5, Paint()..color = Colors.white.withOpacity(0.6));
    }

    final basketRect = Rect.fromCenter(center: basketCenter, width: 96, height: 42);
    canvas.drawRRect(
      RRect.fromRectAndCorners(basketRect, bottomLeft: const Radius.circular(22), bottomRight: const Radius.circular(22)),
      Paint()..color = const Color(0xFF8D6E63),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(basketCenter.dx, basketCenter.dy - 18), width: 104, height: 10), const Radius.circular(5)),
      Paint()..color = const Color(0xFF5D4037),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}


         
class GlowJourneyPage extends StatefulWidget {
  const GlowJourneyPage({super.key});
  @override
  State<GlowJourneyPage> createState() => _GlowJourneyPageState();
}

class _GlowJourneyPageState extends State<GlowJourneyPage> {
  int day = 1;
  int lastDoneMs = 0;

  List<String> tasks = [
    'दिन 1: सुबह खाली पेट 1 गिलास गुनगुना नींबू पानी पिएं और 5 सूर्य नमस्कार करें।',
    'दिन 2: चेहरे पर कच्चे दूध और गुलाब जल से 5 मिनट हल्की मसाज करें।',
    'दिन 3: आज पूरे दिन चीनी और मैदा बिल्कुल न खाएं, ताज़े फल खाएं।',
    'दिन 4: 15 मिनट अनुलोम-विलोम और कपालभाति प्राणायाम करें।',
    'दिन 5: बेसन, हल्दी और दही का प्राकृतिक उबटन चेहरे पर लगाएं।',
    'दिन 6: रात को सोने से पहले नाभि और पैरों के तलवों में सरसों/नारियल तेल लगाएं।',
    'दिन 7: आज अपने लिए 30 मिनट निकालकर मनपसंद संगीत सुनें या टहलें।',
    'दिन 8: मुल्तानी मिट्टी और गुलाब जल का फेस पैक लगाएं।',
    'दिन 9: बालों में गुनगुने आंवला या नारियल तेल से चंपी करें।',
    'दिन 10: आज कम से कम 8–10 गिलास पानी ज़रूर पिएं।',
    'दिन 11: खीरे के रस से आंखों के नीचे काले घेरों पर ठंडक दें।',
    'दिन 12: 20 मिनट तेज़ वॉक या डांस वर्कआउट करें।',
    'दिन 13: रात के भोजन में केवल हल्का सूप या खिचड़ी लें।',
    'दिन 14: एलोवेरा जेल और विटामिन-E से चेहरे पर ग्लो मसाज करें।',
    'दिन 15: 10 मिनट ध्यान (Meditation) करें और सकारात्मक विचार लिखें।',
    'दिन 16: पपीते के गूदे से चेहरे की प्राकृतिक क्लींजिंग करें।',
    'दिन 17: सुबह अंकुरित मूंग और चना नाश्ते में खाएं।',
    'दिन 18: कॉफी और शहद मिलाकर हाथों-पैरों का स्क्रब करें।',
    'दिन 19: आज पूरे दिन बिना गुस्सा किए मुस्कुराते रहें।',
    'दिन 20: हल्दी वाला गुनगुना दूध पिएं और 8 घंटे की पूरी नींद लें।',
    'दिन 21: बधाई हो! आज अपना पसंदीदा परिधान पहनें और आईने में खुद की मुस्कान देखें ✨',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      day = p.getInt('gj_day') ?? 1;
      lastDoneMs = p.getInt('gj_last') ?? 0;
    });
    try {
      final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        final liveTasks = list
            .where((e) => (e['category'] ?? '').toString().toLowerCase() == 'glow_journey')
            .map((e) => (e['title'] ?? e['steps'] ?? '').toString())
            .where((s) => s.isNotEmpty)
            .toList();
        if (liveTasks.isNotEmpty && mounted) {
          setState(() => tasks = liveTasks);
        }
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('gj_day', day);
    await p.setInt('gj_last', lastDoneMs);
  }

  Duration _remaining() {
    final diff = DateTime.now().millisecondsSinceEpoch - lastDoneMs;
    const dayMs = 24 * 60 * 60 * 1000;
    if (diff >= dayMs) return Duration.zero;
    return Duration(milliseconds: dayMs - diff);
  }

  @override
  Widget build(BuildContext context) {
    final rem = _remaining();
    final total = tasks.length;
    final isCompletedAll = day > total;
    final canDoToday = !isCompletedAll && rem == Duration.zero;

    return Scaffold(
      appBar: AppBar(title: const Text('🧘‍♀️ 21-दिन निखार यात्रा'), backgroundColor: Colors.pink, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(isCompletedAll ? '🎉 सभी $total दिन पूर्ण हुए!' : 'दिन $day / $total', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.pink)),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: (isCompletedAll ? total : day) / total, minHeight: 10, color: Colors.pink, backgroundColor: Colors.pink.shade100),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: Colors.pink.shade50, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.pink)),
              child: Text(
                isCompletedAll ? 'शानदार सखी! आपने लगातार सभी $total दिनों तक खुद की देखभाल की है। अब आप नई यात्रा फिर से शुरू कर सकती हैं!' : tasks[day - 1],
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 24),
            if (isCompletedAll)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                onPressed: () async {
                  setState(() {
                    day = 1;
                    lastDoneMs = 0;
                  });
                  await _save();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('🔄 नई यात्रा शुरू करें (Reset)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              )
            else
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: canDoToday ? Colors.pink : Colors.grey, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                onPressed: canDoToday
                    ? () async {
                        setState(() {
                          day++;
                          lastDoneMs = DateTime.now().millisecondsSinceEpoch;
                        });
                        await _save();
                                              await schedule24HourReminder(90102, '🧘‍♀️ 21-दिन निखार यात्रा!', 'सखी, आपकी निखार यात्रा का अगला नया दिन खुल गया है ✨');
                      
                      }
                    : null,
                icon: const Icon(Icons.check_circle),
              
                label: Text(canDoToday ? '✅ आज का टास्क पूरा किया' : '⏳ अगला दिन ${rem.inHours} घंटे ${rem.inMinutes % 60} मिनट बाद खुलेगा'),
              ),
          ],
        ),
      ),
    );
  }
}


class MagicEnvelopePage extends StatefulWidget {
  const MagicEnvelopePage({super.key});
  @override
  State<MagicEnvelopePage> createState() => _MagicEnvelopePageState();
}

class _MagicEnvelopePageState extends State<MagicEnvelopePage> {
  int msgIndex = 0;
  int lastOpenMs = 0;

  List<String> blessings = [
    '✨ आज आपका आत्मविश्वास ही आपका सबसे बड़ा गहना है—आप जो भी ठान लेंगी, वह ज़रूर पूरा होगा!',
    '🌸 घर की उत्तर-पूर्व दिशा में एक छोटा पौधा या साफ़ जल रखें, मन में शांति और सकारात्मकता बनी रहेगी।',
    '💫 आपकी मुस्कान पूरे परिवार की ताकत है—आज खुद पर गर्व करें और 10 मिनट शांति से बैठें।',
    '🍀 आज किसी ज़रूरतमंद या पक्षियों को दाना-पानी दें, रुके हुए शुभ कार्य बनने लगेंगे।',
    '🌟 हर नया दिन एक नई शुरुआत लेकर आता है—बीती बातों को छोड़कर अपने सपनों की ओर कदम बढ़ाएं।',
    '💖 आप एक अद्भुत और सशक्त नारी हैं—आज अपने स्वास्थ्य को पहली प्राथमिकता दें।',
    '🪔 शाम को घर के मुख्य द्वार पर घी का दीपक जलाएं, सुख-समृद्धि का वास होगा।',
    '🌺 आपकी मेहनत और धैर्य जल्द ही मीठा फल देने वाला है—हिम्मत बनाए रखें!',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      msgIndex = p.getInt('me_idx') ?? 0;
      lastOpenMs = p.getInt('me_last') ?? 0;
    });
    try {
      final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        final liveMsgs = list
            .where((e) => (e['category'] ?? '').toString().toLowerCase() == 'magic_envelope')
            .map((e) => (e['title'] ?? e['steps'] ?? '').toString())
            .where((s) => s.isNotEmpty)
            .toList();
        if (liveMsgs.isNotEmpty && mounted) {
          setState(() => blessings = liveMsgs);
        }
      }
    } catch (_) {}
  }

  Duration _remaining() {
    final diff = DateTime.now().millisecondsSinceEpoch - lastOpenMs;
    const dayMs = 24 * 60 * 60 * 1000;
    if (diff >= dayMs) return Duration.zero;
    return Duration(milliseconds: dayMs - diff);
  }

  Future<void> _openEnvelope() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      msgIndex = (msgIndex + 1) % blessings.length;
      lastOpenMs = DateTime.now().millisecondsSinceEpoch;
    });
    await p.setInt('me_idx', msgIndex);
    await p.setInt('me_last', lastOpenMs);
        await schedule24HourReminder(90103, '💌 आज का जादुई लिफ़ाफ़ा खुल गया!', 'सखी, आपके लिए आज का नया शुभ संदेश तैयार है ✨');
    
  }

  @override
  Widget build(BuildContext context) {
    final rem = _remaining();
    final isLocked = rem > Duration.zero;

    return Scaffold(
      appBar: AppBar(title: const Text('💌 आज का जादुई लिफ़ाफ़ा'), backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(isLocked ? '📨' : '💌', style: const TextStyle(fontSize: 80)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.deepOrange, width: 2)),
              child: Text(
                isLocked ? blessings[msgIndex % blessings.length] : 'आपके लिए आज का विशेष शुभ संदेश तैयार है! नीचे बटन दबाकर लिफ़ाफ़ा खोलें ✨',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 24),
            if (!isLocked)
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                onPressed: _openEnvelope,
                icon: const Icon(Icons.mail_outline),
                label: const Text('✨ आज का जादुई लिफ़ाफ़ा खोलें', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              )
            else ...[
              Text('⏳ अगला मुफ़्त लिफ़ाफ़ा ${rem.inHours} घंटे ${rem.inMinutes % 60} मिनट बाद खुलेगा', style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                onPressed: () async {
                  await _openEnvelope();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('🎬 रिवॉर्ड अनलॉक! नया जादुई लिफ़ाफ़ा खुल गया ✨')));
                },
                icon: const Icon(Icons.play_circle_fill),
                label: const Text('🎬 वीडियो ऐड देखें और अगला लिफ़ाफ़ा अभी खोलें', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class HindiPaheliPage extends StatefulWidget {
  const HindiPaheliPage({super.key});
  @override
  State<HindiPaheliPage> createState() => _HindiPaheliPageState();
}

class _HindiPaheliPageState extends State<HindiPaheliPage> {
  int idx = 0;
  int unlockedLimit = 3;
  bool showAns = false;

  List<Map<String, String>> paheliyan = [
    {'q': 'ऐसी कौन-सी चीज़ है जो जितनी ज़्यादा बढ़ती है, उतनी ही कम होती जाती है?', 'a': 'उम्र (Age)! 🎂'},
    {'q': 'वह क्या है जो पूरे कमरे में भर जाता है पर जगह बिल्कुल नहीं घेरता?', 'a': 'रोशनी (प्रकाश)! 💡'},
    {'q': 'कटोरे पर कटोरा, बेटा बाप से भी गोरा—बताओ क्या?', 'a': 'नारियल! 🥥'},
    {'q': 'ऐसी कौन-सी चीज़ है जिसे हम खा भी सकते हैं और पी भी सकते हैं?', 'a': 'नारियल (पानी और गरी)! 🌴'},
    {'q': 'बिना पंख के उड़ती हूँ, बिना आंख के रोती हूँ—बताओ मैं कौन हूँ?', 'a': 'बादल! ☁️'},
    {'q': 'हरी थी मन भरी थी, लाख मोती जड़ी थी—बताओ क्या?', 'a': 'भुट्टा (मक्का)! 🌽'},
    {'q': 'वह क्या है जो आपके पास है, पर उसका इस्तेमाल आपसे ज़्यादा दूसरे करते हैं?', 'a': 'आपका नाम! 😊'},
    {'q': 'ऐसा कौन-सा फल है जिसके पेट में दांत होते हैं?', 'a': 'अनार! 🍎'},
    {'q': 'ऐसी कौन-सी चीज़ है जो पानी पीते ही मर जाती है?', 'a': 'प्यास! 💧'},
    {'q': 'चार ड्राइवर, एक सवारी—उसके पीछे दुनिया सारी, बताओ क्या?', 'a': 'डोली / पालकी! 🏮'},
  ];

  @override
  void initState() {
    super.initState();
    _loadLivePaheliyan();
  }

  Future<void> _loadLivePaheliyan() async {
    try {
      final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        final live = list
            .where((e) => (e['category'] ?? '').toString().toLowerCase() == 'paheli')
            .map((e) => {'q': (e['title'] ?? '').toString(), 'a': (e['steps'] ?? e['ans'] ?? '').toString()})
            .where((m) => m['q']!.isNotEmpty && m['a']!.isNotEmpty)
            .toList();
                if (live.isNotEmpty && mounted) {
          live.shuffle();
          setState(() { paheliyan = live; idx = 0; });
        }

      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cur = paheliyan[idx % paheliyan.length];
    final isLocked = idx >= unlockedLimit;

    return Scaffold(
      appBar: AppBar(title: const Text('🧠 मज़ेदार हिंदी पहेली'), backgroundColor: Colors.blue.shade700, foregroundColor: Colors.white),
            bottomNavigationBar: SakhiAdManager.bannerWidget(),
      
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('पहेली #${idx + 1} / ${paheliyan.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
            const SizedBox(height: 16),
            if (isLocked) ...[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.orange, width: 2)),
                child: const Column(
                  children: [
                    Text('🔒', style: TextStyle(fontSize: 50)),
                    SizedBox(height: 10),
                    Text('आपने 3 पहेलियां हल कर ली हैं! अगली 3 नई मज़ेदार पहेलियां खोलने के लिए नीचे रिवॉर्ड वीडियो देखें ✨', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 52)),
                onPressed: () {
                  setState(() => unlockedLimit += 3);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('🎉 बधाई हो! अगली 3 नई पहेलियां अनलॉक हो गईं!')));
                },
                icon: const Icon(Icons.play_circle_fill),
                label: const Text('🎬 वीडियो ऐड देखें और 3 नई पहेलियां खोलें', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.blue)),
                child: Text(cur['q']!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 20),
              if (showAns)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.green)),
                  child: Text('सही उत्तर: ${cur['a']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                ),
              const SizedBox(height: 24),
              if (!showAns)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                  onPressed: () async {
                    final p = await SharedPreferences.getInstance();
                    final b = (p.getInt('vg_bonus') ?? 0) + 1;
                    await p.setInt('vg_bonus', b);
                    setState(() => showAns = true);
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('🎁 इनाम: आपके बगीचे के लिए +1 बोनस बूंद मिली!')));
                  },
                  icon: const Icon(Icons.visibility),
                  label: const Text('👀 उत्तर देखें (+1 बोनस बूंद 💧)', style: TextStyle(fontSize: 16)),
                )
              else
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                  onPressed: () => setState(() {
                    idx++;
                    showAns = false;
                  }),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('➡️ अगली पहेली', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class FridgeRecipePage extends StatefulWidget {
  const FridgeRecipePage({super.key});
  @override
  State<FridgeRecipePage> createState() => _FridgeRecipePageState();
}

class _FridgeRecipePageState extends State<FridgeRecipePage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final List<String> quickItems = ['आलू', 'पनीर', 'टमाटर', 'गोभी', 'मटर', 'भिंडी', 'बेसन', 'सूजी', 'दाल', 'चावल', 'प्याज', 'पालक'];
  String query = '';

  List<Map<String, String>> allRecipes = [
    {
      'title': '🥔 चटपटे जीरा आलू (पूरी विधि)',
      'ing': 'उबले आलू 4 मध्यम, जीरा 1 छोटा चम्मच, हल्दी 1/2 चम्मच, धनिया पाउडर 1 चम्मच, लाल मिर्च 1/2 चम्मच, अमचूर 1/2 चम्मच, हरी मिर्च 2, अदरक 1 इंच, हरा धनिया, घी/तेल 2 बड़े चम्मच, नमक स्वादानुसार।',
      'method': '1. सबसे पहले उबले हुए आलुओं को छीलकर मध्यम आकार के चौकोर टुकड़ों में काट लें।\n2. कड़ाही में 2 बड़े चम्मच घी या तेल गर्म करें और उसमें 1 चम्मच जीरा डालकर सुनहरा चटकने दें।\n3. बारीक कटी हरी मिर्च और कद्दूकस अदरक डालकर 30 सेकंड भूनें।\n4. आंच धीमी करके हल्दी, धनिया पाउडर और लाल मिर्च डालें, फिर तुरंत कटे हुए आलू और नमक डालकर अच्छे से मिलाएं।\n5. धीमी आंच पर 5-6 मिनट तक सुनहरा और हल्का कुरकुरा होने तक भूनें।\n6. अंत में अमचूर पाउडर और हरा धनिया डालकर गरमागरम पराठे या दाल-चावल के साथ परोसें!'
    },
    {
      'title': '🧀 ढाबा स्टाइल पनीर भुर्जी (पूरी विधि)',
      'ing': 'ताज़ा पनीर 250 ग्राम (कद्दूकस किया हुआ), बारीक कटे प्याज 2, बारीक कटे टमाटर 2, अदरक-लहसुन पेस्ट 1 चम्मच, हरी मिर्च 2, जीरा 1 चम्मच, हल्दी 1/2 चम्मच, धनिया पाउडर 1 चम्मच, गरम मसाला 1/2 चम्मच, कसूरी मेथी 1 चम्मच, तेल/मक्खन 2 बड़े चम्मच, हरा धनिया।',
      'method': '1. कड़ाही में 2 बड़े चम्मच तेल और मक्खन गर्म करें, फिर जीरा डालकर तड़काएं।\n2. बारीक कटे प्याज और हरी मिर्च डालकर सुनहरा भूरा होने तक भूनें।\n3. अदरक-लहसुन का पेस्ट डालकर 1 मिनट भूनें ताकि कच्ची महक निकल जाए।\n4. बारीक कटे टमाटर, नमक, हल्दी और धनिया पाउडर डालकर ढक दें और 4-5 मिनट तक टमाटर गलने व तेल छोड़ने तक पकाएं।\n5. अब कद्दूकस किया हुआ पनीर डालकर हल्के हाथों से मिलाएं और 3-4 मिनट धीमी आंच पर पकाएं।\n6. अंत में गरम मसाला, भुनी कसूरी मेथी और हरा धनिया डालकर गरमागरम रोटी या ब्रेड के साथ परोसें!'
    },
    {
      'title': '🥞 हेल्दी वेजिटेबल बेसन चीला (पूरी विधि)',
      'ing': 'बेसन 1 कप, बारीक कटा प्याज 1, बारीक कटा टमाटर 1, कद्दूकस गाजर/शिमला मिर्च 1/2 कप, हरी मिर्च 1, अजवाइन 1/2 चम्मच, हल्दी 1/4 चम्मच, लाल मिर्च 1/4 चम्मच, हरा धनिया, नमक स्वादानुसार, तेल सेकने के लिए।',
      'method': '1. एक बड़े बर्तन में 1 कप बेसन लें और थोड़ा-थोड़ा पानी डालते हुए बिना गुठलियों वाला मध्यम गाढ़ा घोल तैयार करें।\n2. इस घोल में प्याज, टमाटर, गाजर, शिमला मिर्च, हरी मिर्च, हरा धनिया, अजवाइन, हल्दी, लाल मिर्च और नमक डालकर अच्छे से फेंट लें।\n3. नॉन-स्टिक तवा गर्म करें और हल्का तेल लगाकर चिकना करें।\n4. एक कड़छी घोल तवे पर डालकर गोल आकार में फैलाएं और चारों तरफ़ थोड़ा तेल डालें।\n5. मध्यम आंच पर 2-3 मिनट नीचे से सुनहरा होने तक सेकें, फिर पलटकर दूसरी तरफ़ से भी कुरकुरा होने तक सेकें।\n6. हरी चटनी या दही के साथ गरमागरम नाश्ते में परोसें!'
    },
    {
      'title': '🍲 खिली-खिली वेजिटेबल सूजी उपमा (पूरी विधि)',
      'ing': 'सूजी (रवा) 1 कप, राई 1 चम्मच, उड़द दाल 1 चम्मच, करी पत्ता 8-10, बारीक कटा प्याज 1, हरी मटर 1/4 कप, बारीक कटी गाजर 1/4 कप, हरी मिर्च 2, अदरक 1 चम्मच, पानी 2.5 कप, नींबू का रस 1 चम्मच, घी/तेल 2 बड़े चम्मच, नमक स्वादानुसार।',
      'method': '1. सूखी कड़ाही में सूजी को धीमी आंच पर 3-4 मिनट हल्का खुशबू आने तक भूनकर एक प्लेट में निकाल लें।\n2. उसी कड़ाही में 2 चम्मच घी गर्म करें, राई, उड़द दाल और करी पत्ता डालकर चटकने दें।\n3. प्याज, अदरक और हरी मिर्च डालकर 1 मिनट भूनें, फिर मटर और गाजर डालकर 2 मिनट पकाएं।\n4. अब 2.5 कप पानी और नमक डालकर पानी में उबाल आने दें।\n5. उबलते पानी में एक हाथ से भुनी सूजी डालते हुए दूसरे हाथ से लगातार चलाएं ताकि गुठलियां न बनें।\n6. ढक्कन लगाकर धीमी आंच पर 3-4 मिनट भाप में पकने दें। अंत में नींबू का रस और हरा धनिया मिलाकर परोसें!'
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadContentRecipes();
  }

  Future<void> _loadContentRecipes() async {
    try {
      final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        final live = list
            .where((e) {
              final cat = (e['category'] ?? '').toString().toLowerCase();
              return cat.contains('recipe') || cat.contains('रसोई') || cat.contains('खाना');
            })
            .map((e) => {
                  'title': (e['title'] ?? '').toString(),
                  'ing': (e['ing'] ?? e['tag'] ?? '').toString(),
                  'method': (e['steps'] ?? e['method'] ?? '').toString(),
                })
            .where((m) => m['title']!.isNotEmpty && m['method']!.isNotEmpty)
            .toList();
        if (live.isNotEmpty && mounted) {
          setState(() => allRecipes = [...live, ...allRecipes]);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final words = query.toLowerCase().replaceAll(' और ', ',').split(RegExp(r'[,।\s]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    final matched = words.isEmpty
        ? allRecipes
        : allRecipes.where((r) {
            final full = '${r['title']} ${r['ing']} ${r['method']}'.toLowerCase();
            return words.any((w) => full.contains(w));
          }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('🍳 स्मार्ट रेसिपी फाइंडर'), backgroundColor: Colors.teal, foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => query = v),
              decoration: InputDecoration(
                hintText: 'घर/फ्रिज में क्या रखा है? लिखें (जैसे: आलू, पनीर, बेसन)...',
                prefixIcon: const Icon(Icons.search, color: Colors.teal),
                suffixIcon: query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => query = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: quickItems.map((it) {
                  final active = query.contains(it);
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ActionChip(
                      backgroundColor: active ? Colors.teal : Colors.teal.shade50,
                      label: Text(it, style: TextStyle(color: active ? Colors.white : Colors.teal.shade900, fontWeight: FontWeight.bold)),
                      onPressed: () {
                        _searchCtrl.text = it;
                        setState(() => query = it);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 18),
            Text('📋 मिली हुई रेसिपी (${matched.length}) — पूरी स्टेप-बाय-स्टेप विधि सहित:', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Expanded(
              child: matched.isEmpty
                  ? Center(child: Text('"$query" से जुड़ी रेसिपी अभी नहीं मिली। कोई दूसरी सब्ज़ी लिखकर देखें या ऊपर दिए बटन चुनें 🥗', textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: Colors.black54)))
                  : ListView.builder(
                      itemCount: matched.length,
                      itemBuilder: (_, i) {
                        final r = matched[i];
                        return Card(
                          elevation: 3,
                          margin: const EdgeInsets.only(bottom: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r['title']!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.teal)),
                                const SizedBox(height: 8),
                                Text('🛒 संपूर्ण सामग्री:\n${r['ing']}', style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.black87, height: 1.4)),
                                const SizedBox(height: 10),
                                Text('👩‍🍳 बनाने की पूरी स्टेप-बाय-स्टेप विधि:\n${r['method']}', style: const TextStyle(color: Colors.black87, height: 1.45)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
class MehndiMandalaPage extends StatefulWidget {
  const MehndiMandalaPage({super.key});
  @override
  State<MehndiMandalaPage> createState() => _MehndiMandalaPageState();
}

class _MehndiMandalaPageState extends State<MehndiMandalaPage> {
  final GlobalKey _canvasKey = GlobalKey();
  final List<List<Offset>> strokes = [];
  final List<Color> strokeColors = [];
  final List<double> strokeWidths = [];
  final List<Map<String, dynamic>> stamps = [];
  int designIndex = 0; // 0: अरेबिक मेहंदी, 1: दुल्हन चक्र मेहंदी, 2: कमल मांडला, 3: स्टार रंगोली मांडला, 4: खाली कैनवास
  Color currentColor = const Color(0xFF4E260E);
  double brushSize = 4.0;
  String selectedStamp = '🌸';

  final List<String> designNames = [
    '🌿 अरेबिक मेहंदी',
    '👰 दुल्हन चक्र मेहंदी',
    '🪷 कमल मांडला',
    '✨ स्टार रंगोली',
    '🎨 खाली कैनवास',
  ];

  final List<Color> palette = [
    const Color(0xFF4E260E),
    const Color(0xFF1B5E20),
    const Color(0xFF880E4F),
    const Color(0xFFE65100),
    const Color(0xFF1565C0),
    const Color(0xFF6A1B9A),
  ];

  bool get isMandalaMode => designIndex == 2 || designIndex == 3 || designIndex == 4;

  Future<void> _saveOrShareArt({bool shareNow = false}) async {
    try {
      final boundary = _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/Sakhi_Art_${DateTime.now().millisecondsSinceEpoch}.png');
      await tempFile.writeAsBytes(bytes);

      if (!shareNow) {
        try {
          final picDir = Directory('/storage/emulated/0/Pictures/SheCareSakhi');
          if (!await picDir.exists()) await picDir.create(recursive: true);
          await tempFile.copy('${picDir.path}/Art_${DateTime.now().millisecondsSinceEpoch}.png');
        } catch (_) {}
      }
      await Share.shareXFiles(
        [XFile(tempFile.path)],
        text: shareNow ? '🎨 मेरी बनाई हुई मेहंदी / मांडला आर्ट (SheCare Sakhi)' : '📥 गैलरी में सेव करने के लिए Save to Photos / Gallery चुनें',
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎨 मेहंदी व मांडला आर्ट'),
        backgroundColor: Colors.purple.shade800,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            onPressed: () {
              setState(() {
                if (strokes.isNotEmpty) {
                  strokes.removeLast();
                  strokeColors.removeLast();
                  strokeWidths.removeLast();
                } else if (stamps.isNotEmpty) {
                  stamps.removeLast();
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(() {
              strokes.clear();
              strokeColors.clear();
              strokeWidths.clear();
              stamps.clear();
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: List.generate(designNames.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(designNames[i], style: const TextStyle(fontWeight: FontWeight.bold)),
                    selected: designIndex == i,
                    selectedColor: Colors.purple.shade200,
                    onSelected: (_) => setState(() {
                      designIndex = i;
                      strokes.clear();
                      strokeColors.clear();
                      strokeWidths.clear();
                      stamps.clear();
                    }),
                  ),
                );
              }),
            ),
          ),
                    Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isMandalaMode ? const Color(0xFFFFF8E1) : const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.purple.shade300, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: RepaintBoundary(
                  key: _canvasKey,
                  child: GestureDetector(
                    onTapUp: (d) => setState(() => stamps.add({'pos': d.localPosition, 'emoji': selectedStamp})),
                    onPanStart: (d) {
                      setState(() {
                        strokes.add([d.localPosition]);
                        strokeColors.add(currentColor);
                        strokeWidths.add(brushSize);
                      });
                    },
                    onPanUpdate: (d) => setState(() => strokes.last.add(d.localPosition)),
                    child: CustomPaint(
                      painter: _ArtCanvasPainter(
                        strokes: strokes,
                        colors: strokeColors,
                        widths: strokeWidths,
                        stamps: stamps,
                        designIndex: designIndex,
                      ),
                      child: Container(),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: palette.map((c) {
                        final sel = c == currentColor;
                        return GestureDetector(
                          onTap: () => setState(() => currentColor = c),
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            width: sel ? 30 : 24,
                            height: sel ? 30 : 24,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(color: sel ? Colors.amber : Colors.white, width: 2.5),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    Row(
                      children: ['🌸', '🍃', '🦚', '✨'].map((em) {
                        final sel = em == selectedStamp;
                        return GestureDetector(
                          onTap: () => setState(() => selectedStamp = em),
                          child: Container(
                            margin: const EdgeInsets.only(left: 4),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(color: sel ? Colors.purple.shade100 : Colors.transparent, borderRadius: BorderRadius.circular(8)),
                            child: Text(em, style: const TextStyle(fontSize: 20)),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        onPressed: () => _saveOrShareArt(shareNow: false),
                        icon: const Icon(Icons.download),
                        label: const Text('📥 गैलरी में सेव'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                        onPressed: () => _saveOrShareArt(shareNow: true),
                        icon: const Icon(Icons.share),
                        label: const Text('📤 शेयर करें'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class _ArtCanvasPainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final List<Color> colors;
  final List<double> widths;
  final List<Map<String, dynamic>> stamps;
  final int designIndex;

  _ArtCanvasPainter({required this.strokes, required this.colors, required this.widths, required this.stamps, required this.designIndex});

  void _drawHandOutline(Canvas canvas, Size size, Offset center) {
    final handPaint = Paint()
      ..color = Colors.brown.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final palm = Path()
      ..moveTo(center.dx - 55, size.height - 20)
      ..lineTo(center.dx - 65, center.dy + 20)
      ..quadraticBezierTo(center.dx - 115, center.dy - 10, center.dx - 95, center.dy - 30)
      ..quadraticBezierTo(center.dx - 75, center.dy - 15, center.dx - 58, center.dy - 15)
      ..lineTo(center.dx - 62, center.dy - 115)
      ..quadraticBezierTo(center.dx - 48, center.dy - 130, center.dx - 38, center.dy - 115)
      ..lineTo(center.dx - 32, center.dy - 35)
      ..lineTo(center.dx - 24, center.dy - 135)
      ..quadraticBezierTo(center.dx - 10, center.dy - 150, center.dx, center.dy - 135)
      ..lineTo(center.dx + 4, center.dy - 35)
      ..lineTo(center.dx + 14, center.dy - 125)
      ..quadraticBezierTo(center.dx + 28, center.dy - 140, center.dx + 38, center.dy - 125)
      ..lineTo(center.dx + 36, center.dy - 30)
      ..lineTo(center.dx + 50, center.dy - 100)
      ..quadraticBezierTo(center.dx + 64, center.dy - 112, center.dx + 72, center.dy - 96)
      ..lineTo(center.dx + 62, center.dy + 20)
      ..lineTo(center.dx + 52, size.height - 20);
    canvas.drawPath(palm, handPaint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final tplPaint = Paint()
      ..color = (designIndex <= 1 ? Colors.brown : Colors.purple).withOpacity(0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    if (designIndex == 0 || designIndex == 1) {
      _drawHandOutline(canvas, size, center);
      if (designIndex == 0) {
        // अरेबिक मेहंदी बेल टेम्पलेट
        final vine = Path()
          ..moveTo(center.dx - 35, size.height - 30)
          ..quadraticBezierTo(center.dx + 25, center.dy + 30, center.dx - 15, center.dy - 15)
          ..quadraticBezierTo(center.dx - 40, center.dy - 50, center.dx - 12, center.dy - 120);
        canvas.drawPath(vine, tplPaint);
        canvas.drawCircle(Offset(center.dx + 5, center.dy + 20), 18, tplPaint);
      } else {
        // दुल्हन चक्र मेहंदी टेम्पलेट
        for (final r in [16.0, 32.0, 48.0]) {
          canvas.drawCircle(Offset(center.dx, center.dy + 15), r, tplPaint);
        }
      }
    } else if (designIndex == 2) {
      // कमल मांडला टेम्पलेट
      for (final r in [35.0, 75.0, 115.0, 150.0]) {
        canvas.drawCircle(center, r, tplPaint);
      }
      for (int i = 0; i < 12; i++) {
        final a = (2 * math.pi / 12) * i;
        final p1 = Offset(center.dx + 35 * math.cos(a), center.dy + 35 * math.sin(a));
        final p2 = Offset(center.dx + 115 * math.cos(a + 0.26), center.dy + 115 * math.sin(a + 0.26));
        final p3 = Offset(center.dx + 35 * math.cos(a + 0.52), center.dy + 35 * math.sin(a + 0.52));
        final petal = Path()..moveTo(p1.dx, p1.dy)..quadraticBezierTo(p2.dx, p2.dy, p3.dx, p3.dy);
        canvas.drawPath(petal, tplPaint);
      }
    } else if (designIndex == 3) {
      // स्टार रंगोली मांडला टेम्पलेट
      for (final r in [45.0, 95.0, 145.0]) {
        canvas.drawCircle(center, r, tplPaint);
      }
      for (int i = 0; i < 8; i++) {
        final a = (2 * math.pi / 8) * i;
        final tip = Offset(center.dx + 145 * math.cos(a), center.dy + 145 * math.sin(a));
        canvas.drawLine(center, tip, tplPaint);
        final nextA = a + math.pi / 4;
        final nextTip = Offset(center.dx + 95 * math.cos(nextA), center.dy + 95 * math.sin(nextA));
        canvas.drawLine(tip, nextTip, tplPaint);
      }
    } else {
      for (final r in [45.0, 95.0, 145.0]) {
        canvas.drawCircle(center, r, tplPaint);
      }
    }

    final isMandala = designIndex >= 2;
    for (int s = 0; s < strokes.length; s++) {
      final pts = strokes[s];
      final p = Paint()
        ..color = colors[s]
        ..strokeCap = StrokeCap.round
        ..strokeWidth = widths[s];
      final symCount = isMandala ? 8 : 1;
      for (int k = 0; k < symCount; k++) {
        final angle = (2 * math.pi / symCount) * k;
        for (int i = 0; i < pts.length - 1; i++) {
          canvas.drawLine(_rotate(pts[i], center, angle), _rotate(pts[i + 1], center, angle), p);
        }
      }
    }

    for (final st in stamps) {
      final pos = st['pos'] as Offset;
      final em = st['emoji'] as String;
      final symCount = isMandala ? 8 : 1;
      for (int k = 0; k < symCount; k++) {
        final angle = (2 * math.pi / symCount) * k;
        final rp = _rotate(pos, center, angle);
        final tp = TextPainter(text: TextSpan(text: em, style: const TextStyle(fontSize: 24)), textDirection: TextDirection.ltr)..layout();
        tp.paint(canvas, Offset(rp.dx - tp.width / 2, rp.dy - tp.height / 2));
      }
    }
  }

  Offset _rotate(Offset pt, Offset c, double a) {
    if (a == 0) return pt;
    final dx = pt.dx - c.dx;
    final dy = pt.dy - c.dy;
    return Offset(c.dx + dx * math.cos(a) - dy * math.sin(a), c.dy + dx * math.sin(a) + dy * math.cos(a));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class SakhiDealsPage extends StatefulWidget {
  const SakhiDealsPage({super.key});
  @override
  State<SakhiDealsPage> createState() => _SakhiDealsPageState();
}

class _SakhiDealsPageState extends State<SakhiDealsPage> {
  String selectedCat = 'सभी';
  final List<String> categories = ['सभी', 'साड़ी व कुर्ती', 'ब्यूटी व मेकअप', 'किचन व होम', 'बैग व ज्वेलरी'];

  List<Map<String, String>> deals = [
    {
      'cat': 'साड़ी व कुर्ती',
      'store': 'Meesho',
      'title': '👗 ट्रेंडी कॉटन प्रिंटेड अनारकली कुर्ती सेट',
      'price': '₹299 (70% छूट)',
      'img': 'https://unsplash.com',
      'url': 'https://meesho.com',
    },
    {
      'cat': 'ब्यूटी व मेकअप',
      'store': 'Nykaa',
      'title': '💄 लॉन्ग-लास्टिंग मैट लिपस्टिक व काजल कॉम्बो',
      'price': '₹199 (बचत डील)',
      'img': 'https://unsplash.com',
      'url': 'https://nykaa.com',
    },
    {
      'cat': 'किचन व होम',
      'store': 'Flipkart',
      'title': '🏠 नॉन-स्टिक तवा व किचन स्टोरेज कंटेनर सेट',
      'price': '₹249 (सुपर सेवर)',
      'img': 'https://unsplash.com',
      'url': 'https://flipkart.com',
    },
    {
      'cat': 'बैग व ज्वेलरी',
      'store': 'Shopsy',
      'title': '👜 स्टाइलिश लेडीज स्लिंग बैग व झुमका कॉम्बो',
      'price': '₹149 (धमाका ऑफ़र)',
      'img': 'https://unsplash.com',
      'url': 'https://shopsy.in',
    },
    {
      'cat': 'साड़ी व कुर्ती',
      'store': 'Myntra',
      'title': '✨ फेस्टिव सिल्क ब्लेंड साड़ी ब्लाउज पीस सहित',
      'price': '₹499 (बेस्ट सेलर)',
      'img': 'https://unsplash.com',
      'url': 'https://myntra.com',
    },
    {
      'cat': 'किचन व होम',
      'store': 'Amazon',
      'title': '🍳 मल्टीपर्पस वेजिटेबल चॉपर और कटर',
      'price': '₹179 (टॉप डील)',
      'img': 'https://unsplash.com',
      'url': 'https://amazon.in',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadLiveDeals();
  }

  Future<void> _loadLiveDeals() async {
    try {
      final res = await http.get(kContentJsonUri).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        final live = list
            .where((e) => (e['category'] ?? '').toString().toLowerCase() == 'deals')
            .map((e) => {
                  'cat': (e['sub_category'] ?? 'साड़ी व कुर्ती').toString(),
                  'store': (e['store'] ?? 'Meesho').toString(),
                  'title': (e['title'] ?? '').toString(),
                  'price': (e['tag'] ?? 'स्पेशल ऑफ़र').toString(),
                  'img': (e['img1'] ?? '').toString(),
                  'url': (e['link'] ?? e['steps'] ?? '').toString(),
                })
            .where((m) => m['title']!.isNotEmpty && m['url']!.startsWith('http'))
            .toList();
        if (live.isNotEmpty && mounted) {
          setState(() => deals = [...live, ...deals]);
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final filtered = selectedCat == 'सभी' ? deals : deals.where((d) => d['cat'] == selectedCat).toList();
    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () {
            final pinCtrl = TextEditingController();
            showDialog(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('🔒 Admin PIN'),
                content: TextField(controller: pinCtrl, keyboardType: TextInputType.number, obscureText: true, decoration: const InputDecoration(hintText: 'Enter 4-digit PIN')),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      if (pinCtrl.text.trim() == '1992') {
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const SecretAdminDealAdderPage()));
                      }
                    },
                    child: const Text('Unlock'),
                  ),
                ],
              ),
            );
          },
          child: const Text('🛍️ Shopping Deals'),
        ),
        backgroundColor: Colors.pink.shade700,
        foregroundColor: Colors.white,
      ),
      bottomNavigationBar: SakhiAdManager.bannerWidget(),

      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            color: Colors.amber.shade50,
            child: const Text('✨ Meesho, Flipkart, Firstcry, Amazon, Shopsy, Nykaa व Myntra की चुनिंदा सस्ती डील्स', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.brown)),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: categories.map((c) {
                final sel = c == selectedCat;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(c, style: const TextStyle(fontWeight: FontWeight.bold)),
                    selected: sel,
                    selectedColor: Colors.pink.shade200,
                    onSelected: (_) => setState(() => selectedCat = c),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final d = filtered[i];
                return Card(
                  elevation: 3,
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(10),
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(d['img']!, width: 68, height: 68, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 68, height: 68, color: Colors.pink.shade50, child: const Icon(Icons.shopping_bag, color: Colors.pink, size: 34))),
                    ),
                    title: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.pink.shade50, borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.pink)),
                          child: Text(d['store']!, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.pink)),
                        ),
                        const SizedBox(width: 6),
                        Text(d['price']!, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.green)),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(d['title']!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87)),
                    ),
                                      trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.pink.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => launchUrl(Uri.parse(d['url']!), mode: LaunchMode.externalApplication),
                          child: const Text('खरीदें'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.share, color: Colors.green),
                          tooltip: 'WhatsApp पर शेयर करें',
                          onPressed: () {
                            final appLink = Uri.https(
                              ['play', 'google', 'com'].join('.'),
                              '/store/apps/details',
                              {'id': 'com.shecare.sakhi.womencare_sakhi'},
                            ).toString();
                            Share.share(
                              '🛍️ सखी स्पेशल महा-डील!\n\n'
                              '${d['title']} (${d['store']})\n'
                              '💥 स्पेशल ऑफ़र कीमत: ${d['price']}\n\n'
                              '👇 यह सस्ती डील देखने और खरीदने के लिए अभी *SheCare Sakhi* ऐप खोलें/डाउनलोड करें:\n'
                              '$appLink',
                            );
                          },
                        ),
                      ],
                    ),
                                      ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
  // ==================== PART 1A: PREGNANCY & BABY CARE ====================
class SakhiCareGuidePage extends StatefulWidget {
  final bool isPregnancy;
  const SakhiCareGuidePage({super.key, this.isPregnancy = true});
  @override
  State<SakhiCareGuidePage> createState() => _SakhiCareGuidePageState();
}

class _SakhiCareGuidePageState extends State<SakhiCareGuidePage> {
  late bool _isPregnancy;
  List<dynamic> _allItems = [];
  String _selectedSub = 'All';
  bool _loading = true;
  final FlutterTts _tts = FlutterTts();
  int _speakingIdx = -1;

  @override
  void initState() {
    super.initState();
    _isPregnancy = widget.isPregnancy;
    _tts.setLanguage('hi-IN');
    _tts.setSpeechRate(0.42);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speakingIdx = -1);
    });
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await http.get(kContentJsonUri);
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        if (mounted) setState(() { _allItems = list; _loading = false; });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _speakClean(String title, String rawDesc, int idx) async {
    await _tts.stop();
    if (_speakingIdx == idx) { setState(() => _speakingIdx = -1); return; }
    setState(() => _speakingIdx = idx);
    final clean = rawDesc.split('\n').where((l) => !l.contains('अस्वीकरण')).join('. ').replaceAll('•', '');
    await _tts.speak('$title. $clean');
  }

  @override
  void dispose() { _tts.stop(); super.dispose(); }
   @override
  Widget build(BuildContext context) {
    final cat = _isPregnancy ? 'pregnancy' : 'baby_care';
    final catItems = _allItems.where((e) => e['category'] == cat).toList();
    final subs = <String>{'All', ...catItems.map((e) => (e['sub_category'] ?? '').toString().trim()).where((s) => s.isNotEmpty)};
    final filtered = _selectedSub == 'All' ? catItems : catItems.where((e) => (e['sub_category'] ?? '').toString() == _selectedSub).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FA),
      appBar: AppBar(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white, title: const Text('🤰 Pregnancy & Baby Care')),
      bottomNavigationBar: SakhiAdManager.bannerWidget(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: _isPregnancy ? const Color(0xFFE91E63) : Colors.pink.shade50, foregroundColor: _isPregnancy ? Colors.white : Colors.pink.shade900),
                    onPressed: () { _tts.stop(); setState(() { _isPregnancy = true; _selectedSub = 'All'; _speakingIdx = -1; }); },
                    child: const Text('🤰 Pregnancy Care', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: !_isPregnancy ? const Color(0xFF8E24AA) : Colors.purple.shade50, foregroundColor: !_isPregnancy ? Colors.white : Colors.purple.shade900),
                    onPressed: () { _tts.stop(); setState(() { _isPregnancy = false; _selectedSub = 'All'; _speakingIdx = -1; }); },
                    child: const Text('👶 Baby Care', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.amber.shade300)),
            child: const Text('ℹ️ Note: Ye tips general awareness ke liye hain. Kisi bhi diet ya medicine se pehle apne doctor se zaroor consult karein.', style: TextStyle(fontSize: 11.5)),
          ),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: subs.map((s) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(s), selected: s == _selectedSub, onSelected: (_) => setState(() => _selectedSub = s)),
              )).toList(),
            ),
          ),
          Expanded(
            child: _loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final it = filtered[i];
                final title = (it['title'] ?? '').toString();
                final rawDesc = (it['desc'] ?? '').toString();
                final lines = rawDesc.split('\n').map((l) => l.replaceAll('•', '').trim()).where((l) => l.isNotEmpty && !l.contains('अस्वीकरण')).toList();
                final isPlaying = _speakingIdx == i;
                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: Color(0xFFC2185B))),
                        const SizedBox(height: 10),
                        ...lines.map((pt) => Padding(padding: const EdgeInsets.only(bottom: 9), child: Text('✅ $pt', style: const TextStyle(fontSize: 14.5, height: 1.5)))),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(backgroundColor: isPlaying ? Colors.red : const Color(0xFFE91E63), foregroundColor: Colors.white),
                            icon: Icon(isPlaying ? Icons.stop : Icons.volume_up, size: 18),
                            label: Text(isPlaying ? 'Stop Audio' : 'Listen Guide'),
                            onPressed: () => _speakClean(title, rawDesc, i),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
// ==================== SAKHI KAHANIYA (GROUPED BY STORY TITLE + EXPRESSIVE AUDIO) ====================
class SakhiKahaniyaPage extends StatefulWidget {
  const SakhiKahaniyaPage({super.key});
  @override
  State<SakhiKahaniyaPage> createState() => _SakhiKahaniyaPageState();
}

class _SakhiKahaniyaPageState extends State<SakhiKahaniyaPage> {
  Map<String, List<Map<String, dynamic>>> _groupedStories = {};
  final Set<String> _writers = {'All'};
  String _selectedWriter = 'All';
  bool _loading = true;
  final Set<String> _unlockedParts = {};
  final FlutterTts _tts = FlutterTts();
  String _activeAudioId = '';
  bool _stopRequested = false;

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('hi-IN');
    _tts.setSpeechRate(0.41);
    _load();
  }

  Future<void> _stopAudio() async {
    _stopRequested = true;
    await _tts.stop();
    if (mounted) setState(() => _activeAudioId = '');
  }

  Future<void> _playExpressiveStory(String audioId, String title, String bodyText) async {
    if (_activeAudioId == audioId) { await _stopAudio(); return; }
    await _stopAudio();
    _stopRequested = false;
    setState(() => _activeAudioId = audioId);

    final sentences = '$title। $bodyText'.replaceAll('\n', ' । ').split(RegExp(r'(?<=[।?!.])\s+')).where((s) => s.trim().isNotEmpty).toList();
    for (final s in sentences) {
      if (_stopRequested || !mounted) break;
      double rate = 0.41, pitch = 1.03;
      if (s.contains('!') || s.contains('खुश') || s.contains('मुस्करा') || s.contains('जीत')) { rate = 0.44; pitch = 1.15; }
      else if (s.contains('?') || s.contains('क्या') || s.contains('क्यों')) { rate = 0.42; pitch = 1.12; }
      else if (s.contains('रो ') || s.contains('आँसू') || s.contains('दुःख') || s.contains('उदास') || s.contains('दर्द')) { rate = 0.37; pitch = 0.90; }
      await _tts.setSpeechRate(rate);
      await _tts.setPitch(pitch);
      await _tts.awaitSpeakCompletion(true);
      if (_stopRequested || !mounted) break;
      await _tts.speak(s.trim());
      await Future.delayed(const Duration(milliseconds: 220));
    }
    if (mounted && !_stopRequested) setState(() => _activeAudioId = '');
  }

  Future<void> _load() async {
    try {
      final res = await http.get(kContentJsonUri);
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        final map = <String, List<Map<String, dynamic>>>{};
        final wSet = <String>{'All'};
        for (final raw in list) {
          if (raw['category'] == 'kahaniya') {
            final item = Map<String, dynamic>.from(raw);
            final writer = (item['sub_category'] ?? 'सखी विशेष').toString().trim();
            final sTitle = (item['story_title'] ?? item['title'] ?? 'रोचक कहानी').toString().trim();
            if (writer.isNotEmpty) wSet.add(writer);
            map.putIfAbsent(sTitle, () => []).add(item);
          }
        }
        map.forEach((_, parts) => parts.sort((a, b) => ((a['part_num'] ?? 1) as int).compareTo((b['part_num'] ?? 1) as int)));
        if (mounted) setState(() { _groupedStories = map; _writers..clear()..addAll(wSet); _loading = false; });
        return;
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() { _stopRequested = true; _tts.stop(); super.dispose(); }
   @override
  Widget build(BuildContext context) {
    final entries = _groupedStories.entries.where((e) {
      if (_selectedWriter == 'All') return true;
      return (e.value.first['sub_category'] ?? '').toString().trim() == _selectedWriter;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFFAF5FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFF7B1FA2),
        foregroundColor: Colors.white,
        title: const Text('📖 Sakhi Kahaniya (Audio)'),
        actions: [
          if (_activeAudioId.isNotEmpty)
            IconButton(icon: const Icon(Icons.volume_off_rounded, color: Colors.amberAccent), onPressed: _stopAudio),
        ],
      ),
      bottomNavigationBar: SakhiAdManager.bannerWidget(),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              children: _writers.map((w) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(label: Text(w), selected: w == _selectedWriter, onSelected: (_) => setState(() => _selectedWriter = w)),
              )).toList(),
            ),
          ),
          Expanded(
            child: _loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: entries.length,
              itemBuilder: (_, idx) {
                final storyTitle = entries[idx].key;
                final parts = entries[idx].value;
                final writer = (parts.first['sub_category'] ?? '').toString();
                final cleanStoryName = storyTitle.replaceAll('($writer)', '').trim();

                return Card(
                  margin: const EdgeInsets.only(bottom: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ExpansionTile(
                    initiallyExpanded: idx == 0,
                    title: Text(cleanStoryName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5, color: Color(0xFF4A148C))),
                    subtitle: Text('✍️ $writer • ${parts.length} Parts', style: TextStyle(fontSize: 12, color: Colors.purple.shade600)),
                    children: List.generate(parts.length, (pIdx) {
                      final p = parts[pIdx];
                      final key = '${idx}_$pIdx';
                      final isFree = p['is_locked'] != true || pIdx == 0 || _unlockedParts.contains(key);
                      final pTitle = (p['part_title'] ?? 'Part ${pIdx + 1}').toString();
                      final pText = (p['desc'] ?? '').toString();
                      final isPlaying = _activeAudioId == key;
                      final paragraphs = pText.split('\n').where((x) => x.trim().isNotEmpty).toList();

                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.purple.shade50))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(pTitle, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF7B1FA2), fontSize: 15)),
                            const SizedBox(height: 10),
                            if (isFree) ...[
                              ...paragraphs.map((para) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(para.trim(), style: const TextStyle(height: 1.7, fontSize: 15)),
                              )),
                              Row(
                                children: [
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(backgroundColor: isPlaying ? Colors.orange.shade800 : const Color(0xFF7B1FA2), foregroundColor: Colors.white),
                                    icon: Icon(isPlaying ? Icons.graphic_eq : Icons.volume_up, size: 18),
                                    label: Text(isPlaying ? 'Playing...' : 'Listen Story'),
                                    onPressed: () => _playExpressiveStory(key, pTitle, pText),
                                  ),
                                  const SizedBox(width: 8),
                                  if (isPlaying)
                                    OutlinedButton.icon(
                                      icon: const Icon(Icons.volume_off, size: 18, color: Colors.red),
                                      label: const Text('Stop / Mute', style: TextStyle(color: Colors.red)),
                                      onPressed: _stopAudio,
                                    ),
                                ],
                              ),
                            ] else
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade700, foregroundColor: Colors.white),
                                icon: const Icon(Icons.play_circle_fill),
                                label: const Text('Watch Short Ad to Unlock Part'),
                                onPressed: () => SakhiAdManager.showRewarded(() { if (mounted) setState(() => _unlockedParts.add(key)); }),
                              ),
                          ],
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== FULL-SCREEN VIDEO-MOTION MERGE & RESCUE 3D (NO EMOJI TILES) ====================
class SakhiStoryRescuePage extends StatefulWidget {
  const SakhiStoryRescuePage({super.key});
  @override
  State<SakhiStoryRescuePage> createState() => _SakhiStoryRescuePageState();
}

class _SakhiStoryRescuePageState extends State<SakhiStoryRescuePage> with SingleTickerProviderStateMixin {
  int _coins = 200;
  int _diamonds = 15;
  int _level = 1;
  int _taskStep = 0;
  int? _selectedIdx;
  bool _soundOn = true;
  late AnimationController _anim;
  final FlutterTts _tts = FlutterTts();

  static final String _imgBase = 'https://raw.githubusercontent' '.com/poojasingh-dev-create/womencare_sakhi/main/';
  List<int?> _grid = List<int?>.filled(16, null);
  final List<Map<String, dynamic>> _bubbles = [
    {'label': '+30 Coins', 'type': 'coin', 'val': 30},
    {'label': '+3 Gems', 'type': 'gem', 'val': 3},
  ];

  List<Map<String, dynamic>> _chapters = [
    {
      'title': 'Snowy Cabin Rescue',
      'sub': 'Family Rescue',
      'desc': 'बर्फीली पहाड़ियों में बैठी माँ और बच्चों की टूटी झोपड़ी ठीक करें और अँगीठी में आग जलाएं!',
      'img1': 'story1_cold.jpg',
      'img2': 'story1_warm.jpg',
      'stages': ['टूटी बर्फ़ साफ़ करें', 'सूखी लकड़ियाँ लाएं', 'अँगीठी में आग जलाएं और गर्म सूप पिलाएं'],
    },
  ];

  final List<Map<String, dynamic>> _gemTiers = [
    {'name': 'Star', 'icon': Icons.auto_awesome, 'c1': const Color(0xFFFFB74D), 'c2': const Color(0xFFE65100)},
    {'name': 'Emerald', 'icon': Icons.diamond_rounded, 'c1': const Color(0xFF4DD0E1), 'c2': const Color(0xFF006064)},
    {'name': 'Crown', 'icon': Icons.workspace_premium_rounded, 'c1': const Color(0xFFBA68C8), 'c2': const Color(0xFF4A148C)},
    {'name': 'Royal', 'icon': Icons.flare_rounded, 'c1': const Color(0xFFFFD54F), 'c2': const Color(0xFFC2185B)},
  ];
    @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat(reverse: true);
    _tts.setLanguage('hi-IN');
    _tts.setSpeechRate(0.44);
    _initGame();
  }

  Future<void> _initGame() async {
    final prefs = await SharedPreferences.getInstance();
    _coins = prefs.getInt('sakhi_coins') ?? 200;
    _diamonds = prefs.getInt('sakhi_diamonds') ?? 15;
    _level = prefs.getInt('sakhi_story_lvl') ?? 1;
    try {
      final res = await http.get(kContentJsonUri);
      if (res.statusCode == 200) {
        final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
        final loaded = <Map<String, dynamic>>[];
        for (final raw in list) {
          if (raw['category'] == 'story_game') {
            final stList = (raw['stages'] ?? '').toString().split('|').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
            loaded.add({
              'title': (raw['title'] ?? 'Story Rescue').toString(),
              'sub': (raw['sub_category'] ?? '').toString(),
              'desc': (raw['desc'] ?? '').toString(),
              'img1': (raw['img1'] ?? 'story1_cold.jpg').toString(),
              'img2': (raw['img2'] ?? 'story1_warm.jpg').toString(),
              'stages': stList.isEmpty ? ['Task 1', 'Task 2', 'Task 3'] : stList,
            });
          }
        }
        if (loaded.isNotEmpty) _chapters = loaded;
      }
    } catch (_) {}
    if (mounted) { setState(() {}); _setupBoard(); }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sakhi_coins', _coins);
    await prefs.setInt('sakhi_diamonds', _diamonds);
    await prefs.setInt('sakhi_story_lvl', _level);
  }

  void _setupBoard() {
    final fresh = List<int?>.filled(16, null);
    final spots = List<int>.generate(16, (i) => i)..shuffle(Random());
    for (int i = 0; i < 10; i++) { fresh[spots[i]] = i < 7 ? 0 : 1; }
    setState(() { _grid = fresh; _taskStep = 0; _selectedIdx = null; });
    final chap = _chapters[(_level - 1) % _chapters.length];
    final stages = chap['stages'] as List<String>;
    if (_soundOn) _tts.speak('${chap['title']}। ${stages[0]}');
  }

  void _spawnItems() {
    if (_coins < 15) {
      SakhiAdManager.showRewarded(() { setState(() => _coins += 60); _saveData(); });
      return;
    }
    final empty = <int>[];
    for (int i = 0; i < 16; i++) { if (_grid[i] == null) empty.add(i); }
    if (empty.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Board full! Merge matching gems first.')));
      return;
    }
    empty.shuffle();
    setState(() { _coins -= 15; for (int k = 0; k < min(3, empty.length); k++) { _grid[empty[k]] = 0; } });
    _saveData();
  }
    void _handleMerge(int from, int to) {
    if (from == to) return;
    final a = _grid[from], b = _grid[to];
    if (a == null) return;
    if (b == null) { setState(() { _grid[to] = a; _grid[from] = null; _selectedIdx = null; }); return; }
    if (a == b && a < 3) {
      if (_soundOn) SystemSound.play(SystemSoundType.click);
      final newTier = a + 1;
      setState(() { _grid[to] = newTier; _grid[from] = null; _selectedIdx = null; _coins += 10 * newTier; });
      _checkStageComplete(newTier);
      _saveData();
    } else {
      setState(() => _selectedIdx = to);
    }
  }

  void _checkStageComplete(int createdTier) {
    final chap = _chapters[(_level - 1) % _chapters.length];
    final stages = chap['stages'] as List<String>;
    if (_taskStep >= stages.length) return;
    final needTier = min(_taskStep + 1, 3);

    if (createdTier >= needTier) {
      setState(() {
        _taskStep++;
        _coins += 35;
        _bubbles.add({
          'label': _taskStep % 2 == 0 ? '+4 Gems' : '+40 Coins',
          'type': _taskStep % 2 == 0 ? 'gem' : 'coin',
          'val': _taskStep % 2 == 0 ? 4 : 40,
        });
      });
      if (_taskStep >= stages.length) {
        if (_soundOn) _tts.speak('Shabaash! ${chap['title']} complete!');
        _showLevelWin();
      } else {
        if (_soundOn) _tts.speak(stages[_taskStep]);
      }
    }
  }

  void _popBubble(int idx) {
    final b = _bubbles[idx];
    setState(() {
      if (b['type'] == 'coin') { _coins += b['val'] as int; }
      else { _diamonds += b['val'] as int; }
      _bubbles.removeAt(idx);
    });
    _saveData();
  }

  void _showLevelWin() {
    final chap = _chapters[(_level - 1) % _chapters.length];
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF311B92), Color(0xFFE91E63)]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network('$_imgBase${chap['img2']}', height: 150, width: double.infinity, fit: BoxFit.cover),
            ),
            const SizedBox(height: 10),
            Text('Level $_level Complete!', style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('Bonus Reward: +60 Coins & +5 Gems', style: TextStyle(color: Colors.amberAccent, fontSize: 14.5)),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: Text('Play Level ${_level + 1} Now', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                onPressed: () {
                  Navigator.pop(context);
                  setState(() { _coins += 60; _diamonds += 5; _level++; });
                  _saveData();
                  _setupBoard();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() { _anim.dispose(); _tts.stop(); super.dispose(); }
    @override
  Widget build(BuildContext context) {
    final chap = _chapters[(_level - 1) % _chapters.length];
    final stages = chap['stages'] as List<String>;
    final curStageText = stages[min(_taskStep, stages.length - 1)];
    final progress = stages.isEmpty ? 0.0 : _taskStep / stages.length;
    final activeImg = '$_imgBase${progress >= 0.65 ? chap['img2'] : chap['img1']}';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _anim,
            builder: (_, __) => Transform.scale(
              scale: 1.04 + (_anim.value * 0.08),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 900),
                child: Image.network(
                  activeImg,
                  key: ValueKey(activeImg),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (_, __, ___) => Container(color: const Color(0xFF1A237E)),
                ),
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black.withOpacity(0.55), Colors.transparent, Colors.black.withOpacity(0.75)],
                stops: const [0.0, 0.42, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20), onPressed: () => Navigator.pop(context)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(20)),
                        child: Text('LVL $_level', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.amber)),
                        child: Text('Coins: $_coins  |  Gems: $_diamonds', style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12.5)),
                      ),
                      IconButton(
                        icon: Icon(_soundOn ? Icons.volume_up : Icons.volume_off, color: Colors.white),
                        onPressed: () { setState(() => _soundOn = !_soundOn); if (!_soundOn) _tts.stop(); },
                      ),
                    ],
                  ),
                ),
                                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.58),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.amberAccent.withOpacity(0.6)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(chap['title'], style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 15))),
                          Text('Step ${min(_taskStep + 1, stages.length)}/${stages.length}', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(curStageText, style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3)),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation<Color>(Colors.amberAccent)),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (_bubbles.isNotEmpty)
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: _bubbles.length,
                      itemBuilder: (_, bIdx) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          backgroundColor: Colors.cyan.shade50,
                          side: const BorderSide(color: Colors.cyanAccent, width: 1.5),
                          avatar: const Icon(Icons.bubble_chart, color: Colors.teal, size: 18),
                          label: Text(_bubbles[bIdx]['label'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
                          onPressed: () => _popBubble(bIdx),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                                Container(
                  width: 304,
                  height: 304,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3E2723).withOpacity(0.88),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.amber, width: 2.2),
                    boxShadow: const [BoxShadow(color: Colors.black87, blurRadius: 14, offset: Offset(0, 6))],
                  ),
                  child: GridView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 7, mainAxisSpacing: 7),
                    itemCount: 16,
                    itemBuilder: (_, idx) {
                      final tier = _grid[idx];
                      final isSel = _selectedIdx == idx;
                      final gem = tier == null ? null : _gemTiers[tier];
                      return DragTarget<int>(
                        onAcceptWithDetails: (details) => _handleMerge(details.data, idx),
                        builder: (ctx, cand, rej) {
                          final tileBox = GestureDetector(
                            onTap: () {
                              if (_selectedIdx == null) { if (tier != null) setState(() => _selectedIdx = idx); }
                              else if (_selectedIdx == idx) { setState(() => _selectedIdx = null); }
                              else { _handleMerge(_selectedIdx!, idx); }
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              decoration: BoxDecoration(
                                gradient: gem == null ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [gem['c1'] as Color, gem['c2'] as Color]),
                                color: gem == null ? Colors.white.withOpacity(0.12) : null,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: cand.isNotEmpty || isSel ? Colors.white : Colors.amber.withOpacity(0.6), width: isSel ? 2.5 : 1.2),
                              ),
                              child: gem == null ? const SizedBox.shrink() : Stack(
                                children: [
                                  Center(child: Icon(gem['icon'] as IconData, color: Colors.white, size: 32)),
                                  Positioned(
                                    right: 4, bottom: 2,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                                      child: Text('L${tier! + 1}', style: const TextStyle(color: Colors.amberAccent, fontSize: 9, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                          if (gem == null) return tileBox;
                          return Draggable<int>(
                            data: idx,
                            feedback: Material(color: Colors.transparent, child: Icon(gem['icon'] as IconData, color: Colors.amberAccent, size: 46)),
                            childWhenDragging: Container(decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(14))),
                            child: tileBox,
                          );
                        },
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                          icon: const Icon(Icons.auto_awesome),
                          label: const Text('Spawn Gems (15 Coins)', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: _spawnItems,
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade600, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                        icon: const Icon(Icons.play_circle_fill),
                        label: const Text('+60 Coins', style: TextStyle(fontWeight: FontWeight.bold)),
                        onPressed: () => SakhiAdManager.showRewarded(() { setState(() => _coins += 60); _saveData(); }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SakhiAdManager.bannerWidget(),
    );
  }
}

class SecretAdminDealAdderPage extends StatefulWidget {
  const SecretAdminDealAdderPage({super.key});
  @override
  State<SecretAdminDealAdderPage> createState() => _SecretAdminDealAdderPageState();
}

class _SecretAdminDealAdderPageState extends State<SecretAdminDealAdderPage> {
  final _titleCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _imgCtrl = TextEditingController();
  final _linkCtrl = TextEditingController();
  String _store = 'Meesho';
  String _subCat = 'पर्स व पोटली';

  String get _generatedJson =>
      ',{\n  "category": "deals",\n  "sub_category": "$_subCat",\n  "store": "$_store",\n  "title": "${_titleCtrl.text.trim()}",\n  "tag": "${_tagCtrl.text.trim()}",\n  "img1": "${_imgCtrl.text.trim()}",\n  "link": "${_linkCtrl.text.trim()}"\n}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: const Color(0xFFE91E63), foregroundColor: Colors.white, title: const Text('⚡ Secret Admin Deal Adder')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          DropdownButtonFormField<String>(
            value: _store,
            items: ['Meesho', 'Flipkart', 'Amazon', 'Myntra'].map((e) => DropdownMenuItem<String>(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _store = v ?? 'Meesho'),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: _subCat,
            items: ['पर्स व पोटली', 'ज्वेलरी व कंगन', 'साड़ी व सूट', 'ब्यूटी व स्किनकेयर', 'किचन व होम', 'किड्स व बेबी'].map((e) => DropdownMenuItem<String>(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _subCat = v ?? 'पर्स व पोटली'),
          ),
          TextField(controller: _titleCtrl, decoration: const InputDecoration(labelText: 'Product Name'), onChanged: (_) => setState(() {})),
          TextField(controller: _tagCtrl, decoration: const InputDecoration(labelText: 'Price / Tag (e.g. ₹299 • 60% OFF)'), onChanged: (_) => setState(() {})),
          TextField(controller: _imgCtrl, decoration: const InputDecoration(labelText: 'Image URL'), onChanged: (_) => setState(() {})),
          TextField(controller: _linkCtrl, decoration: const InputDecoration(labelText: 'Affiliate Commission Link'), onChanged: (_) => setState(() {})),
          const SizedBox(height: 14),
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10)), child: SelectableText(_generatedJson, style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy JSON & Open GitHub content.json'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: _generatedJson));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ JSON Copied!')));
              launchUrl(Uri.parse('https://github.com'), mode: LaunchMode.externalApplication);
            },
          ),
        ],
      ),
    );
  }
}

