enum BuildFlavor { dev, prod }

class Env {
  static const BuildFlavor flavor = BuildFlavor.dev;
  static const String appName = 'RepairApp';
  static const int maxPhotosPerPost = 5;
  static const int maxPhotoBytes = 2 * 1024 * 1024;
}
