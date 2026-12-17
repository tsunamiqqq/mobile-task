abstract final class DbConstants {
  static const String databaseName = 'catalog.db';

  static const int databaseVersion = 1;

  static const String pragmaForeignKeysOn = 'PRAGMA foreign_keys = ON';

  static const String tableCategories = 'categories';
  static const String tableProducts = 'products';

  static const String colCategoryId = 'id';
  static const String colCategoryName = 'name';
  static const String colCategoryDescription = 'description';

  static const String colProductId = 'id';
  static const String colProductName = 'name';
  static const String colProductPrice = 'price';
  static const String colProductCategoryId = 'categoryId';
  static const String colProductStock = 'stock';
  static const String colProductCreatedAt = 'createdAt';

  static const String idxProductCategoryId = 'idx_categoryId';

  static const String aliasCategoryName = 'categoryName';
  static const String aliasProductCount = 'productCount';
  static const String aliasMaxPrice = 'maxPrice';
  static const String aliasTotalValue = 'totalValue';
}
