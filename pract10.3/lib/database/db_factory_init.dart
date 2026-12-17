import 'db_factory_init_io.dart'
    if (dart.library.js_interop) 'db_factory_init_web.dart' as platform_init;

void initializePlatformDatabaseFactory() {
  platform_init.initializePlatformDatabaseFactoryImpl();
}
