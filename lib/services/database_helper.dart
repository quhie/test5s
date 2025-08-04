import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/product.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;
  // In-memory storage for web platform
  static List<Map<String, dynamic>> _webProducts = [];

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database?> get database async {
    if (kIsWeb) {
      // Web platform doesn't support SQLite directly
      return null;
    }
    
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (!kIsWeb) {
      Directory documentsDirectory = await getApplicationDocumentsDirectory();
      String path = join(documentsDirectory.path, 'products.db');
      return await openDatabase(
        path,
        version: 1,
        onCreate: _onCreate,
      );
    }
    throw UnsupportedError('SQLite database is not supported on web platform');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(
      'CREATE TABLE products('
      'id INTEGER PRIMARY KEY, '
      'title TEXT, '
      'price REAL, '
      'description TEXT, '
      'category TEXT, '
      'image TEXT, '
      'rate REAL, '
      'count INTEGER'
      ')',
    );
  }

  Future<int> insertProduct(Product product) async {
    if (kIsWeb) {
      // For web, store in memory
      final productMap = {
        'id': product.id,
        'title': product.title,
        'price': product.price,
        'description': product.description,
        'category': product.category,
        'image': product.image,
        'rate': product.rating?.rate ?? 0.0,
        'count': product.rating?.count ?? 0,
      };
      
      // Check if product already exists and replace it
      final index = _webProducts.indexWhere((p) => p['id'] == product.id);
      if (index >= 0) {
        _webProducts[index] = productMap;
      } else {
        _webProducts.add(productMap);
      }
      return product.id;
    } else {
      final db = await database;
      if (db == null) return -1; // Handle null database case
      
      return await db.insert(
        'products',
        {
          'id': product.id,
          'title': product.title,
          'price': product.price,
          'description': product.description,
          'category': product.category,
          'image': product.image,
          'rate': product.rating?.rate ?? 0.0,
          'count': product.rating?.count ?? 0,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<bool> saveAllProducts(List<Product> products) async {
    try {
      if (kIsWeb) {
        // For web, store in memory
        _webProducts = [];
        for (var product in products) {
          _webProducts.add({
            'id': product.id,
            'title': product.title,
            'price': product.price,
            'description': product.description,
            'category': product.category,
            'image': product.image,
            'rate': product.rating?.rate ?? 0.0,
            'count': product.rating?.count ?? 0,
          });
        }
        return true;
      } else {
        final db = await database;
        if (db == null) return false; // Handle null database case
        
        Batch batch = db.batch();
        
        for (var product in products) {
          batch.insert(
            'products',
            {
              'id': product.id,
              'title': product.title,
              'price': product.price,
              'description': product.description,
              'category': product.category,
              'image': product.image,
              'rate': product.rating?.rate ?? 0.0,
              'count': product.rating?.count ?? 0,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        
        await batch.commit(noResult: true);
        return true;
      }
    } catch (e) {
      print('Error saving products: $e');
      return false;
    }
  }

  Future<List<Product>> getProducts() async {
    List<Map<String, dynamic>> maps = [];
    
    if (kIsWeb) {
      // For web, retrieve from memory
      maps = _webProducts;
    } else {
      final db = await database;
      if (db != null) {
        maps = await db.query('products');
      }
    }

    return List.generate(maps.length, (i) {
      return Product(
        id: maps[i]['id'],
        title: maps[i]['title'],
        price: maps[i]['price'],
        description: maps[i]['description'],
        category: maps[i]['category'],
        image: maps[i]['image'],
        rating: Rating(
          rate: maps[i]['rate'],
          count: maps[i]['count'],
        ),
      );
    });
  }

  Future<int> deleteAllProducts() async {
    if (kIsWeb) {
      // For web, clear memory storage
      int count = _webProducts.length;
      _webProducts = [];
      return count;
    } else {
      final db = await database;
      if (db == null) return 0; // Handle null database case
      
      return await db.delete('products');
    }
  }
}