/// A class that contains all the text labels used in the image cropper.
/// This allows for easy internationalization and customization of text.
class CropperLabels {
  /// The title of the cropper screen
  final String cropImageTitle;

  /// The text for the crop button
  final String cropButtonText;

  /// The label for aspect ratio selection
  final String ratioText;

  /// The label for shape selection
  final String shapeText;

  /// The text for grid toggle button
  final String gridButtonText;

  /// The text for rotate button
  final String rotateButtonText;

  /// The text for reset button
  final String resetButtonText;

  /// Aspect ratio options
  final String freeRatioText;
  final String squareRatioText;
  final String standardRatioText;
  final String widescreenRatioText;
  final String portraitRatioText;

  /// Shape options
  final String rectangleShapeText;
  final String circleShapeText;

  /// Error messages
  final String errorLoadingImageText;
  final String failedToLoadImageText;
  final String loadingImageText;

  const CropperLabels({
    this.cropImageTitle = 'Crop Image',
    this.cropButtonText = 'Crop',
    this.ratioText = 'Ratio:',
    this.shapeText = 'Shape:',
    this.gridButtonText = 'Grid',
    this.rotateButtonText = 'Rotate',
    this.resetButtonText = 'Reset',
    this.freeRatioText = 'Free',
    this.squareRatioText = '1:1',
    this.standardRatioText = '4:3',
    this.widescreenRatioText = '16:9',
    this.portraitRatioText = '3:4',
    this.rectangleShapeText = 'Rectangle',
    this.circleShapeText = 'Circle',
    this.errorLoadingImageText = 'Error loading image',
    this.failedToLoadImageText = 'Failed to load image',
    this.loadingImageText = 'Loading image...',
  });

  /// Persian/Farsi labels
  static const CropperLabels persian = CropperLabels(
    cropImageTitle: 'برش تصویر',
    cropButtonText: 'برش',
    ratioText: 'نسبت:',
    shapeText: 'شکل:',
    gridButtonText: 'شبکه',
    rotateButtonText: 'چرخش',
    resetButtonText: 'بازنشانی',
    freeRatioText: 'آزاد',
    squareRatioText: '۱:۱',
    standardRatioText: '۴:۳',
    widescreenRatioText: '۱۶:۹',
    portraitRatioText: '۳:۴',
    rectangleShapeText: 'مستطیل',
    circleShapeText: 'دایره',
    errorLoadingImageText: 'خطا در بارگذاری تصویر',
    failedToLoadImageText: 'بارگذاری تصویر ناموفق',
    loadingImageText: 'در حال بارگذاری تصویر...',
  );

  /// Arabic labels
  static const CropperLabels arabic = CropperLabels(
    cropImageTitle: 'قص الصورة',
    cropButtonText: 'قص',
    ratioText: 'النسبة:',
    shapeText: 'الشكل:',
    gridButtonText: 'الشبكة',
    rotateButtonText: 'تدوير',
    resetButtonText: 'إعادة تعيين',
    freeRatioText: 'حر',
    squareRatioText: '١:١',
    standardRatioText: '٤:٣',
    widescreenRatioText: '١٦:٩',
    portraitRatioText: '٣:٤',
    rectangleShapeText: 'مستطيل',
    circleShapeText: 'دائرة',
    errorLoadingImageText: 'خطأ في تحميل الصورة',
    failedToLoadImageText: 'فشل في تحميل الصورة',
    loadingImageText: 'جاري تحميل الصورة...',
  );

  /// Spanish labels
  static const CropperLabels spanish = CropperLabels(
    cropImageTitle: 'Recortar Imagen',
    cropButtonText: 'Recortar',
    ratioText: 'Proporción:',
    shapeText: 'Forma:',
    gridButtonText: 'Cuadrícula',
    rotateButtonText: 'Rotar',
    resetButtonText: 'Restablecer',
    freeRatioText: 'Libre',
    squareRatioText: '1:1',
    standardRatioText: '4:3',
    widescreenRatioText: '16:9',
    portraitRatioText: '3:4',
    rectangleShapeText: 'Rectángulo',
    circleShapeText: 'Círculo',
    errorLoadingImageText: 'Error al cargar imagen',
    failedToLoadImageText: 'Error al cargar imagen',
    loadingImageText: 'Cargando imagen...',
  );

  /// French labels
  static const CropperLabels french = CropperLabels(
    cropImageTitle: 'Recadrer l\'image',
    cropButtonText: 'Recadrer',
    ratioText: 'Ratio:',
    shapeText: 'Forme:',
    gridButtonText: 'Grille',
    rotateButtonText: 'Rotation',
    resetButtonText: 'Réinitialiser',
    freeRatioText: 'Libre',
    squareRatioText: '1:1',
    standardRatioText: '4:3',
    widescreenRatioText: '16:9',
    portraitRatioText: '3:4',
    rectangleShapeText: 'Rectangle',
    circleShapeText: 'Cercle',
    errorLoadingImageText: 'Erreur de chargement',
    failedToLoadImageText: 'Échec du chargement',
    loadingImageText: 'Chargement de l\'image...',
  );

  /// German labels
  static const CropperLabels german = CropperLabels(
    cropImageTitle: 'Bild zuschneiden',
    cropButtonText: 'Zuschneiden',
    ratioText: 'Verhältnis:',
    shapeText: 'Form:',
    gridButtonText: 'Raster',
    rotateButtonText: 'Drehen',
    resetButtonText: 'Zurücksetzen',
    freeRatioText: 'Frei',
    squareRatioText: '1:1',
    standardRatioText: '4:3',
    widescreenRatioText: '16:9',
    portraitRatioText: '3:4',
    rectangleShapeText: 'Rechteck',
    circleShapeText: 'Kreis',
    errorLoadingImageText: 'Fehler beim Laden',
    failedToLoadImageText: 'Laden fehlgeschlagen',
    loadingImageText: 'Bild wird geladen...',
  );
}
