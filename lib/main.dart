import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:io';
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
  const AndroidInitializationSettings initAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  await flutterLocalNotificationsPlugin.initialize(
    const InitializationSettings(android: initAndroid),
    onDidReceiveNotificationResponse: (NotificationResponse details) {
      if (details.payload == 'water_tracker') {
        navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const WaterPage()));
      } else if (details.payload == 'alarm_page') {
        navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const AlarmPage()));
      }
    },
  );
  runApp(const SheCareApp());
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
    Timer(const Duration(milliseconds: 2500), () {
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
    Timer(const Duration(milliseconds: 2000), () {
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
        {'title': '🤖 सखी AI', 'icon': '🤖', 'page': const SakhiAIPage()},
    {'title': '🎮 सखी ज़ोन', 'icon': '🎮', 'page': const SakhiActivityZonePage()},
      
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
                                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => item['page'])),
                              ),
                            );
                          },
                        ),
                ],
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
                ],
              ),
            ],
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
  const SmartContentPage({super.key, required this.storageKey, required this.title, required this.color, required this.initialItems, this.adminOnlyAdd = false});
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
                              if ((item['steps'] ?? '').isNotEmpty) Text("📝 बनाने की विधि / विवरण:\n${item['steps']!}", style: const TextStyle(fontSize: 14, height: 1.45)),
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
  final TextEditingController _taskCtrl = TextEditingController();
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

  Future<void> _scheduleDailyAlarm(int id, String task, int hour, int minute) async {
    final androidImpl = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();

    final now = DateTime.now();
    var scheduled = DateTime(now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    final tzDate = tz.TZDateTime.from(scheduled, tz.local);

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'shecare_daily_alarm_ring_v2',
      'SheCare Sakhi Daily Alarm',
      channelDescription: 'Daily persistent alarm with ring sound',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      category: AndroidNotificationCategory.alarm,
    );

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      '⏰ SheCare Sakhi अलार्म!',
      task,
      tzDate,
      const NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: 'alarm_page',
    );
  }

  Future<void> _deleteAlarm(int index) async {
    final id = alarms[index]['id'] as int;
    await flutterLocalNotificationsPlugin.cancel(id);
    setState(() => alarms.removeAt(index));
    await _saveAlarms();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('⏰ Daily Alarm & Reminder'), backgroundColor: Colors.amber.shade800, foregroundColor: Colors.white),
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
                      controller: _taskCtrl,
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
                            final task = _taskCtrl.text.trim();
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
                              _taskCtrl.clear();
                            });
                            await _saveAlarms();
                            await _scheduleDailyAlarm(id, task, selectedTime.hour, selectedTime.minute);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('🔔 रोज़ $timeLabel बजे के लिए अलार्म परमानेंट सेव हो गया!')),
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
                  ? const Center(child: Text('अभी कोई अलार्म सेव नहीं है। ऊपर से नया अलार्म जोड़ें! ⏰'))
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
                            child: GestureDetector(
                              onTap: () => showDialog(context: context, builder: (_) => Dialog(child: Image.file(f))),
                              child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(f, width: 80, height: 80, fit: BoxFit.cover)),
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
    final androidImpl = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'water_hourly_ring_channel_v2',
      'Hourly Water Reminder Ring',
      channelDescription: 'Hourly water drinking reminder with ring sound',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      icon: '@mipmap/ic_launcher',
    );
    const details = NotificationDetails(android: androidDetails);

    final now = DateTime.now();
    for (int hour = 8; hour <= 21; hour++) {
      var target = DateTime(now.year, now.month, now.day, hour, 0);
      if (target.isBefore(now)) {
        target = target.add(const Duration(days: 1));
      }
      await flutterLocalNotificationsPlugin.zonedSchedule(
        200 + hour,
        '💧 पानी पीने का समय हो गया है!',
        'अपनी सेहत और ताज़गी के लिए 1 गिलास पानी पिएं — टच करके वाटर पेज खोलें ✅',
        tz.TZDateTime.from(target, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'water_tracker',
      );
    }
  }

  Future<void> _toggleReminder(bool val) async {
    setState(() => reminderOn = val);
    await _saveWaterData();
    if (val) {
      await _scheduleHourlyWaterAlarms();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🔔 हर 1 घंटे पर तेज़ घंटी वाला वाटर रिमाइंडर चालू हो गया है!')),
        );
      }
    } else {
      for (int hour = 8; hour <= 21; hour++) {
        await flutterLocalNotificationsPlugin.cancel(200 + hour);
      }
    }
  }

  void _drinkWater() {
    setState(() => glasses++);
    _saveWaterData();
    if (glasses == 8) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: Colors.green, content: Text('🎉 बधाई हो! आज का 8 गिलास पानी पीने का लक्ष्य पूरा हो गया!')),
      );
    }
  }

  void _resetWater() {
    setState(() => glasses = 0);
    _saveWaterData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💧 Water Tracker'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [IconButton(icon: const Icon(Icons.refresh), tooltip: 'Reset Today', onPressed: _resetWater)],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active, color: Colors.blue),
                title: const Text('हर घंटे पानी रिमाइंडर (तेज़ रिंग सहित)', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('नोटिफिकेशन पर टच करते ही सीधे यही वाटर पेज खुलेगा'),
                value: reminderOn,
                activeColor: Colors.blue,
                onChanged: _toggleReminder,
              ),
            ),
            const Spacer(),
            const Text('💧', style: TextStyle(fontSize: 75)),
            const SizedBox(height: 10),
            Text('$glasses / 8 Glasses', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blue)),
            const SizedBox(height: 10),
            if (glasses >= 8)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                child: const Text('🎉 शानदार! आपने आज का लक्ष्य पूरा कर लिया है!', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: _drinkWater,
                icon: const Icon(Icons.check_circle, size: 28),
                label: const Text('हाँ पी लिया (+1 गिलास) ✅', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const Spacer(),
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
          {'name': '🥬 हरी सब्ज़ियां और फल', 'done': false},
        ];
      });
      await _saveGrocery();
    }
  }

  Future<void> _saveGrocery() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_grocery_list_v2', jsonEncode(items));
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
                Expanded(
                  child: TextField(
                    controller: _itemCtrl,
                    decoration: const InputDecoration(labelText: 'राशन / सामान का नाम लिखें...', border: OutlineInputBorder()),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.amber.shade900, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16)),
                  onPressed: () async {
                    final text = _itemCtrl.text.trim();
                    if (text.isEmpty) return;
                    setState(() {
                      items.insert(0, {'name': text, 'done': false});
                      _itemCtrl.clear();
                    });
                    await _saveGrocery();
                  },
                  child: const Text('जोड़ें'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('आपकी राशन लिस्ट खाली है। ऊपर से सामान जोड़ें! 🛒'))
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
  bool sending = false;
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _revCtrl = TextEditingController();

  Future<void> _submitReview() async {
    final msg = _revCtrl.text.trim();
    if (msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया अपना सुझाव या अनुभव ज़रूर लिखें ✍️')));
      return;
    }
    setState(() => sending = true);
    try {
      final res = await http.post(
        Uri.parse('https://web3forms.com'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'access_key': 'YOUR_WEB3FORMS_ACCESS_KEY',
          'subject': '⭐ SheCare Sakhi App Review ($stars Stars)',
          'name': _nameCtrl.text.trim().isEmpty ? 'SheCare User' : _nameCtrl.text.trim(),
          'message': 'Rating: $stars / 5 Stars\n\nFeedback:\n$msg',
        }),
      );
      if (mounted) {
        setState(() => sending = false);
        if (res.statusCode == 200) {
          _revCtrl.clear();
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.green, content: Text('💖 धन्यवाद! आपका रिव्यू सीधे डेवलपर तक पहुँच गया है!')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया इंटरनेट चालू करके पुनः प्रयास करें!')));
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() => sending = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया इंटरनेट चालू करके पुनः प्रयास करें!')));
      }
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
            const Text('आपको SheCare Sakhi ऐप कैसा लगा?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
              style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
              onPressed: sending ? null : _submitReview,
              icon: const Icon(Icons.send),
              label: Text(sending ? 'भेजा जा रहा है...' : 'रिव्यू भेजें (Submit Review)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
  bool isThinking = false;
  bool voiceEnabled = true;
  final List<Map<String, String>> messages = [
    {'sender': 'ai', 'text': 'नमस्ते सखी! 🌸 मैं आपकी वॉयस-सक्षम सखी AI हूँ। आप नीचे माइक (🎙️) दबाकर बोल सकती हैं या स्वास्थ्य, रेसिपी, ब्यूटी व जीवन से जुड़ा कोई भी सवाल पूछ सकती हैं!'}
  ];

  final Map<String, String> offlineBrain = {
    'पीरियड': '🩸 पीरियड्स दर्द में आराम के लिए: गर्म पानी की थैली से पेट की सिकाई करें, अदरक या अजवाइन की गर्म चाय पिएं, और तितली आसन करें।',
    'सिर दर्द': '💆‍♀️ सिर दर्द व तनाव में: 1 गिलास गुनगुना पानी पिएं, माथे पर नारियल या पुदीने के तेल की हल्की मालिश करें और 5 मिनट गहरी सांसें लें।',
    'निखार': '✨ प्राकृतिक निखार के लिए: 1 चम्मच बेसन, चुटकी भर हल्दी और कच्चा दूध मिलाकर 15 मिनट चेहरे पर लगाएं, और रोज़ 8 गिलास पानी पिएं।',
    'मोटापा': '🧘‍♀️ वजन नियंत्रण के लिए: सुबह खाली पेट गुनगुने पानी में नींबू व शहद लें, रोज़ 12 बार सूर्य नमस्कार करें और रात का भोजन हल्का रखें।',
    'तनाव': '🌸 मन को शांत रखने के लिए: आंखें बंद करके 5 बार गहरी सांस लें और डिजिटल आरती या जप माला करें।',
    'बचत': '💰 स्मार्ट बचत सुझाव: रोज़ के छोटे खर्च भी Smart Budget में लिखें और महीने की शुरुआत में ही 10% राशि अलग गुल्लक में रखें।',
  };

  @override
  void initState() {
    super.initState();
    _tts.setLanguage('hi-IN');
    _tts.setSpeechRate(0.48);
  }

  Future<void> _speak(String text) async {
    if (!voiceEnabled) return;
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> _toggleMic() async {
    if (isListening) {
      await _speech.stop();
      setState(() => isListening = false);
      return;
    }
    final available = await _speech.initialize();
    if (available) {
      setState(() => isListening = true);
      _speech.listen(
        localeId: 'hi_IN',
        onResult: (res) {
          setState(() => _qCtrl.text = res.recognizedWords);
          if (res.finalResult) {
            setState(() => isListening = false);
            _askSakhi(_qCtrl.text);
          }
        },
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('कृपया माइक्रोफ़ोन की अनुमति दें! 🎙️')));
    }
  }

  Future<void> _askSakhi(String rawQuery) async {
    final q = rawQuery.trim();
    if (q.isEmpty) return;
    setState(() {
      messages.add({'sender': 'user', 'text': q});
      _qCtrl.clear();
      isThinking = true;
    });

    for (final entry in offlineBrain.entries) {
      if (q.toLowerCase().contains(entry.key)) {
        await Future.delayed(const Duration(milliseconds: 350));
        _finishReply(entry.value);
        return;
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      for (final k in ['recipe', 'kitchen', 'beauty', 'salon', 'bhakti', 'yoga', 'tiffin', 'tips']) {
        final raw = prefs.getString('smart_content_$k');
        if (raw != null) {
          final list = jsonDecode(raw) as List;
          for (final item in list) {
            final title = (item['title'] ?? '').toString();
            if (q.split(' ').any((w) => w.length > 2 && title.toLowerCase().contains(w.toLowerCase()))) {
              _finishReply('✨ ${item['title']}\n\n${item['ing'] ?? ''}\n\n${item['steps'] ?? ''}');
              return;
            }
          }
        }
      }
    } catch (_) {}

    try {
      final prompt = Uri.encodeComponent('तुम SheCare Sakhi हो, भारतीय महिलाओं की प्यारी सहेली। इस सवाल का संक्षिप्त और सरल जवाब हिंदी में दो: $q');
      final res = await http.get(Uri.parse('https://pollinations.ai')).timeout(const Duration(seconds: 12));
      if (res.statusCode == 200 && res.body.trim().isNotEmpty) {
        _finishReply('🤖 ${res.body.trim()}');
        return;
      }
    } catch (_) {}

    _finishReply('🌸 सखी, मैं आपकी मदद के लिए हमेशा तैयार हूँ! कृपया अपना सवाल स्पष्ट लिखें या नए विषयों के लिए इंटरनेट चालू रखें।');
  }

  void _finishReply(String reply) {
    if (!mounted) return;
    setState(() {
      isThinking = false;
      messages.add({'sender': 'ai', 'text': reply});
    });
    _speak(reply);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quickPrompts = ['पीरियड्स दर्द उपाय', 'चेहरे पर निखार', 'सिर दर्द और तनाव', 'वजन कम कैसे करें', 'स्मार्ट बचत टिप्स'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('🤖 सखी AI (Voice Assistant)'),
        backgroundColor: Colors.pink,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(voiceEnabled ? Icons.volume_up : Icons.volume_off),
            onPressed: () {
              setState(() => voiceEnabled = !voiceEnabled);
              if (!voiceEnabled) _tts.stop();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              itemCount: quickPrompts.length,
              itemBuilder: (c, i) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ActionChip(label: Text(quickPrompts[i], style: const TextStyle(fontSize: 12)), onPressed: () => _askSakhi(quickPrompts[i])),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: messages.length,
              itemBuilder: (c, i) {
                final isUser = messages[i]['sender'] == 'user';
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                    decoration: BoxDecoration(color: isUser ? Colors.pink.shade100 : Colors.white, borderRadius: BorderRadius.circular(14), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 3)]),
                    child: Text(messages[i]['text'] ?? '', style: const TextStyle(fontSize: 14.5)),
                  ),
                );
              },
            ),
          ),
          if (isThinking) const Padding(padding: EdgeInsets.all(8), child: Text('🤖 सखी सोच रही है...', style: TextStyle(color: Colors.pink, fontWeight: FontWeight.bold))),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                FloatingActionButton.small(backgroundColor: isListening ? Colors.red : Colors.pink, foregroundColor: Colors.white, onPressed: _toggleMic, child: Icon(isListening ? Icons.mic : Icons.mic_none)),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _qCtrl, decoration: const InputDecoration(hintText: 'बोलें या अपना सवाल लिखें...', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                IconButton(icon: const Icon(Icons.send, color: Colors.pink, size: 28), onPressed: () => _askSakhi(_qCtrl.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
      
        
class SakhiActivityZonePage extends StatefulWidget {
  const SakhiActivityZonePage({super.key});
  @override
  State<SakhiActivityZonePage> createState() => _SakhiActivityZonePageState();
}

class _SakhiActivityZonePageState extends State<SakhiActivityZonePage> with SingleTickerProviderStateMixin {
  int malaCount = 0;
  int plantWaterDrops = 1;
  int glowDay = 1;
  bool diyaLit = true;
  bool flowerShower = false;
  late AnimationController _thaliCtrl;

  @override
  void initState() {
    super.initState();
    _thaliCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      malaCount = prefs.getInt('sakhi_mala') ?? 0;
      plantWaterDrops = prefs.getInt('sakhi_plant_drops') ?? 1;
      glowDay = prefs.getInt('sakhi_glow_day') ?? 1;
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sakhi_mala', malaCount);
    await prefs.setInt('sakhi_plant_drops', plantWaterDrops);
    await prefs.setInt('sakhi_glow_day', glowDay);
  }

  void _openMagicEnvelope() {
    final blessings = [
      '💌 आज का शुभ संदेश: आप जितनी कोमल हैं, उतनी ही शक्तिशाली भी हैं—आज अपने लिए 15 मिनट ज़रूर निकालें! 🌸',
      '💌 आज का लकी उपाय: सुबह घर के मुख्य द्वार पर हल्का जल छिड़कें और मुस्कुराकर दिन की शुरुआत करें—सारे काम बनेंगे! ✨',
      '💌 सखी आशीर्वाद: ईश्वर आपके घर-परिवार में सुख, समृद्धि और उत्तम स्वास्थ्य की वर्षा करें! 🙏💖',
    ];
    showDialog(context: context, builder: (_) => AlertDialog(title: const Text('💌 आज का जादुई लिफ़ाफ़ा'), content: Text(blessings[DateTime.now().day % blessings.length], style: const TextStyle(fontSize: 16)), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('धन्यवाद सखी 💖'))]));
  }

  void _openPaheliDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('🧠 आज की मज़ेदार पहेली'),
        content: const Text('पहेली: ऐसी कौन-सी चीज़ है जो जितना ज़्यादा सूखती है, उतनी ही गीली होती जाती है?\n\nसही उत्तर: तौलिया (Towel) 🧺✨'),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white),
            onPressed: () { setState(() => plantWaterDrops++); _saveProgress(); Navigator.pop(context); },
            child: const Text('इनाम पाएं (+1 बूंद 💧)'),
          ),
        ],
      ),
    );
  }
void _openFridgeRecipeFinder() {
  final selected = <String>{};
  final items = ['आलू', 'पनीर', 'टमाटर', 'गोभी', 'सूजी', 'दही', 'बेसन', 'चावल'];
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) => AlertDialog(
        title: const Text('🍳 फ्रिज में क्या रखा है?'),
        content: Wrap(
          spacing: 6,
          children: items.map((it) => FilterChip(
            label: Text(it),
            selected: selected.contains(it),
            onSelected: (v) => setModal(() => v ? selected.add(it) : selected.remove(it)),
          )).toList(),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              final dish = selected.contains('पनीर')
                  ? 'शाही पनीर या पनीर भुर्जी पराठा 🧀'
                  : selected.contains('गोभी')
                      ? 'चटपटी आलू-गोभी सब्ज़ी या गोभी पराठा 🥦'
                      : selected.contains('सूजी')
                          ? 'इंस्टेंट रवा इडली या वेज उपमा 🥣'
                          : 'आलू-टमाटर की रसेदार सब्ज़ी या बेसन चीला 🍛';
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('👩‍🍳 सुझाव: आज आप "$dish" बना सकती हैं!')));
            },
            child: const Text('रेसिपी बताएं ✨'),
          ),
        ],
      ),
    ),
  );
}
  
  @override
  void dispose() {
    _thaliCtrl.dispose();
    super.dispose();
  }
    @override
  Widget build(BuildContext context) {
    final plantStage = plantWaterDrops >= 10
        ? '🌺 खिला हुआ सुंदर कमल का फूल (पूर्ण विकसित!)'
        : plantWaterDrops >= 5
            ? '🌿 हरी पत्तियों और कलियों वाला पौधा'
            : '🌱 नन्हा अंकुरित तुलसी का पौधा';

    return Scaffold(
      appBar: AppBar(title: const Text('🎮 सखी एक्टिविटी व रिवॉर्ड ज़ोन'), backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.orange.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  const Text('🪔 डिजिटल आरती थाली', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                  const SizedBox(height: 10),
                  RotationTransition(
                    turns: _thaliCtrl,
                    child: Container(
                      width: 105,
                      height: 105,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.amber.shade200, border: Border.all(color: Colors.deepOrange, width: 3)),
                      child: Center(child: Text(diyaLit ? (flowerShower ? '🌸🪔🌸' : '🪔✨') : '🪔', style: const TextStyle(fontSize: 40))),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ElevatedButton(onPressed: () => setState(() => diyaLit = !diyaLit), child: Text(diyaLit ? '🔥 दीपक जल रहा' : '🔥 दीपक जलाएं')),
                      ElevatedButton(onPressed: () { HapticFeedback.heavyImpact(); SystemSound.play(SystemSoundType.click); }, child: const Text('🔔 घंटी')),
                      ElevatedButton(onPressed: () => setState(() => flowerShower = !flowerShower), child: const Text('🌸 फूल')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Text('📿', style: TextStyle(fontSize: 34)),
              title: Text('108 जप माला: $malaCount / 108', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('हर टच पर माला का मनका बढ़ेगा'),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange, foregroundColor: Colors.white),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  setState(() {
                    malaCount++;
                    if (malaCount >= 108) { malaCount = 0; plantWaterDrops += 2; }
                  });
                  _saveProgress();
                },
                child: const Text('+1 जप'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: Colors.green.shade50,
            child: ListTile(
              leading: const Text('🌸', style: TextStyle(fontSize: 34)),
              title: Text('मेरा वर्चुअल बगीचा ($plantWaterDrops बूंदें 💧)', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(plantStage),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                onPressed: () { setState(() => plantWaterDrops++); _saveProgress(); },
                child: const Text('💧 सींचें'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: Colors.pink.shade50,
            child: ListTile(
              leading: const Text('🧘‍♀️', style: TextStyle(fontSize: 34)),
              title: Text('21-दिन निखार यात्रा (दिन $glowDay / 21)', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('सूर्य नमस्कार + गुलाब जल लगाएं ✨'),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.pink, foregroundColor: Colors.white),
                onPressed: () { setState(() { if (glowDay < 21) glowDay++; plantWaterDrops++; }); _saveProgress(); },
                child: const Text('पूरा ✅'),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: ElevatedButton.icon(onPressed: _openMagicEnvelope, icon: const Text('💌'), label: const Text('जादुई लिफ़ाफ़ा'))),
              const SizedBox(width: 8),
              Expanded(child: ElevatedButton.icon(onPressed: _openPaheliDialog, icon: const Text('🧠'), label: const Text('हिंदी पहेली'))),
            ],
          ),
                    const SizedBox(height: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
            onPressed: _openFridgeRecipeFinder,
            icon: const Text('🍳'),
            label: const Text('"फ्रिज में क्या रखा है?" — स्मार्ट रेसिपी फाइंडर'),
          ),
          
        ],
      ),
    );
  }
}
        
