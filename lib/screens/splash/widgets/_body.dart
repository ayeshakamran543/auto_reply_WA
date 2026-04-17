part of '../splash.dart';

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  void _navigateToOnBoarding() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => HomeScreen()),
    );
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 5000), _navigateToOnBoarding);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: false,

      body: Container(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top,
          // bottom: MediaQuery.of(context).padding.bottom + 23.h,
        ),
        decoration: BoxDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Space.ym!,
            // Column(
            //   mainAxisAlignment: MainAxisAlignment.center,
            //   children: [
            //     Image.asset(AppStaticData.splashLogo, height: 35.12.h),
            //   ],
            // ),
            // Space.ym!,
            // SizedBox(width: double.infinity),
          ],
        ),
      ),
    );
  }
}
