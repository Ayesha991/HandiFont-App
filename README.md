# Handwriting Font Creator 🖋️✨

Transform your handwriting into digital fonts using AI-powered font generation!

## 📱 Features

### ✍️ Handwriting Collection
- **Drawing Canvas**: Draw characters directly in the app with adjustable pen settings
- **Camera Capture**: Take photos of handwritten characters using device camera
- **Gallery Import**: Upload existing handwriting samples from device gallery
- **Real-time Processing**: Automatic image preprocessing (grayscale, resize, normalize)

### 🤖 AI Font Generation
- **Few-Shot Learning**: Generate complete fonts from minimal character samples
- **Multiple Models**: Support for different AI models (Few-Shot Font Generation, DeepFont, SketchRNN)
- **Quality Enhancement**: Optional quality improvement and style transfer
- **Progress Tracking**: Real-time generation progress monitoring

### 🎨 Font Preview & Export
- **Live Preview**: See your text rendered with the generated font
- **Customizable Display**: Adjust font size, color, and preview text
- **Multiple Export Formats**: Generate TTF/OTF font files
- **Sharing**: Share generated fonts with others

### 📚 Font Library
- **Font Management**: Organize and browse all generated fonts
- **Search & Filter**: Find fonts by name with sorting options
- **Font Details**: View comprehensive font information
- **Batch Operations**: Delete, share, or export multiple fonts

## 🏗️ Architecture

### Project Structure
```
lib/
├── constants/
│   └── app_constants.dart          # App-wide constants and themes
├── models/
│   ├── handwriting_sample.dart     # Data models for samples
│   └── font_generation.dart        # Font generation models
├── providers/
│   └── handwriting_provider.dart   # State management
├── screens/
│   ├── home_screen.dart            # Main dashboard
│   ├── handwriting_collection_screen.dart  # Sample collection
│   ├── font_generation_screen.dart  # Font creation
│   ├── font_preview_screen.dart    # Preview & export
│   └── font_library_screen.dart    # Font management
├── services/
│   ├── image_processing_service.dart  # Image preprocessing
│   └── font_generation_api_service.dart  # API communication
├── utils/
│   ├── permission_helper.dart      # Permission management
│   └── validation_helper.dart      # Input validation
└── main.dart                       # App entry point
```

### State Management
- **Provider Pattern**: Centralized state management using Flutter Provider
- **Persistent Storage**: SharedPreferences for local data persistence
- **Error Handling**: Comprehensive error handling with user feedback

### Image Processing Pipeline
1. **Input**: Raw handwriting sample (drawing/photo/upload)
2. **Grayscale Conversion**: Convert to single-channel image
3. **Content Cropping**: Remove excess whitespace
4. **Padding**: Add uniform padding around character
5. **Resize**: Standardize to 128×128 pixels
6. **Normalization**: Scale pixel values to 0-1 range
7. **Output**: Processed sample ready for AI model

## 🚀 Getting Started

### Prerequisites
- Flutter SDK (≥3.9.2)
- Dart SDK
- Android Studio / VS Code
- Device or emulator for testing

### Installation
1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd handwriting-font-creator
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Set up permissions** (Android)
   Add to `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <uses-permission android:name="android.permission.CAMERA" />
   <uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
   <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
   ```

4. **Run the app**
   ```bash
   flutter run
   ```

### Backend Setup
The app requires a backend API for font generation. Set up the API server:

1. **Install Python dependencies**
   ```bash
   pip install fastapi uvicorn torch torchvision fontforge-python pillow
   ```

2. **Start the API server**
   ```bash
   uvicorn main:app --host 0.0.0.0 --port 8000
   ```

3. **Update API URL** in the app settings or `AppConstants.defaultApiUrl`

## 🔧 Configuration

### API Endpoints
- `GET /health` - Health check
- `POST /upload-dataset` - Upload handwriting samples
- `POST /generate-font` - Request font generation
- `GET /generation-status/{id}` - Check generation progress
- `GET /download-font/{id}` - Download generated font
- `GET /models` - List available AI models

### Model Configuration
```dart
final parameters = {
  'model_type': 'few_shot_font_generation',  // AI model to use
  'enhance_quality': true,                   // Apply quality enhancement
  'style_transfer': true,                    // Enable style transfer
  'output_format': 'ttf',                   // Output font format
};
```

## 📋 Usage Guide

### Step 1: Collect Handwriting Samples
1. Navigate to "Collect Samples" screen
2. Choose input method (Draw/Camera/Gallery)
3. For each character A-Z, a-z, 0-9:
   - Draw the character or capture/upload image
   - App automatically processes and saves sample
4. Progress bar shows completion percentage

### Step 2: Generate Font
1. Go to "Generate Font" screen when dataset is ≥80% complete
2. Enter font name and configure settings
3. Select AI model and enhancement options
4. Click "Generate Font" to start process
5. Monitor progress in generation history

### Step 3: Preview & Export
1. Open completed font in preview screen
2. Type custom text to see font rendering
3. Adjust font size and color as needed
4. Export as TTF file or share with others

### Step 4: Manage Fonts
1. Browse all fonts in Font Library
2. Search and sort by name, date, or size
3. Preview, share, or delete fonts as needed

## 🎯 AI Models Supported

### 1. Few-Shot Font Generation (Default)
- **Best for**: Quick generation from minimal samples
- **Samples needed**: 5-10 characters
- **Speed**: Fast (2-5 minutes)
- **Quality**: Good for basic fonts

### 2. DeepFont Style Transfer
- **Best for**: High-quality professional fonts
- **Samples needed**: 20+ characters
- **Speed**: Medium (5-15 minutes)
- **Quality**: Excellent style consistency

### 3. SketchRNN
- **Best for**: Vector-based handwriting synthesis
- **Samples needed**: 10-15 characters
- **Speed**: Medium (3-10 minutes)
- **Quality**: Good for cursive/connected writing

## 🛠️ Technical Details

### Dependencies
```yaml
dependencies:
  flutter: ^3.9.2
  provider: ^6.1.2              # State management
  http: ^1.2.2                  # API requests
  dio: ^5.5.0+1                 # Advanced HTTP client
  image: ^4.2.0                 # Image processing
  image_picker: ^1.1.2          # Gallery/Camera access
  camera: ^0.11.0+2             # Camera functionality
  signature: ^5.5.0             # Drawing canvas
  path_provider: ^2.1.4         # File system access
  permission_handler: ^11.3.1   # Permission management
  shared_preferences: ^2.3.2    # Local storage
  share_plus: ^10.0.2           # Sharing functionality
```

### Performance Considerations
- **Image Processing**: Optimized for mobile devices
- **Memory Management**: Efficient handling of large font files
- **Background Processing**: Non-blocking UI during generation
- **Error Recovery**: Robust error handling and retry mechanisms

## 🎨 Customization

### Themes
The app supports both light and dark themes with customizable colors:
```dart
// Modify in constants/app_constants.dart
static const Color primaryColor = Colors.indigo;
static const Color secondaryColor = Colors.purple;
static const Color accentColor = Colors.teal;
```

### Font Generation Parameters
Adjust generation parameters in the configuration screen:
- **Quality Enhancement**: Improve output quality (slower)
- **Style Transfer**: Apply advanced style transfer
- **Model Selection**: Choose between different AI models

## 🔒 Privacy & Security

- **Local Processing**: Image preprocessing happens locally
- **Secure Upload**: HTTPS encryption for API communication
- **No Data Retention**: Samples deleted after font generation
- **Permission Management**: Minimal required permissions

## 🐛 Troubleshooting

### Common Issues

**1. Camera not working**
- Check camera permissions in device settings
- Restart the app after granting permissions

**2. Font generation fails**
- Ensure backend API is running and accessible
- Check network connection
- Verify dataset has sufficient samples

**3. Generated font looks incorrect**
- Collect more high-quality samples
- Enable quality enhancement in settings
- Try a different AI model

**4. App crashes during upload**
- Check available storage space
- Reduce image file sizes
- Clear app cache and restart

### Error Codes
- `NETWORK_ERROR`: Check internet connection
- `PERMISSION_DENIED`: Grant required permissions
- `INSUFFICIENT_DATA`: Collect more character samples
- `SERVER_ERROR`: Backend API issues

## 🚀 Future Enhancements

### Planned Features
- [ ] Cloud font storage and sync
- [ ] Font style templates
- [ ] Batch font generation
- [ ] Advanced editing tools
- [ ] Font metrics adjustment
- [ ] Multi-language support
- [ ] Font preview in different applications

### Contributing
1. Fork the repository
2. Create feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit changes (`git commit -m 'Add AmazingFeature'`)
4. Push to branch (`git push origin feature/AmazingFeature`)
5. Open Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Flutter team for the amazing framework
- AI research community for font generation models
- Open source contributors and libraries used in this project

## 📞 Support

For support, questions, or feature requests:
- Open an issue on GitHub
- Contact: [your-email@example.com]
- Documentation: [project-docs-url]

---

**Made with ❤️ using Flutter**

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
