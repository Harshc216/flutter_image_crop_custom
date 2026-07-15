import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_image_crop_custom/flutter_image_crop_custom.dart';

void main() {
  testWidgets('Image crop demo app runs', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ImageCropDemoApp());

    // Verify that the title is displayed.
    expect(find.text('Custom Image Cropper'), findsOneWidget);
  });
}
