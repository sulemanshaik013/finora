import '../../domain/repositories/category_repository.dart';
import '../../domain/services/categorisation_service.dart';

class KeywordCategorisationService implements CategorisationService {
  final CategoryRepository _categoryRepository;
  Map<String, int> _overrideMap = {};

  KeywordCategorisationService(this._categoryRepository);

  static final Map<String, int> _keywordMap = {
    // Food & Dining (cat 1)
    'swiggy': 1, 'zomato': 1, 'dominos': 1, 'domino': 1, 'mcdonald': 1,
    'kfc': 1, 'subway': 1, 'pizza': 1, 'biryani': 1, 'restaurant': 1,
    'cafe': 1, 'coffee': 1, 'chaayos': 1, 'chai point': 1, 'barista': 1,
    'starbucks': 1, 'ccd': 1, 'blinkit': 1, 'zepto': 1, 'dunzo': 1,
    'instamart': 1, 'bigbasket': 1, 'grofers': 1, 'milkbasket': 1,
    'eatfit': 1, 'eat.fit': 1, 'suprdaily': 1, 'licious': 1, 'meatigo': 1,
    'freshmenu': 1, 'box8': 1, 'faasos': 1, 'behrouz': 1, 'haldirams': 1,
    'burger king': 1, 'punjab grills': 1, 'barbeque': 1, 'bbq': 1,
    'canteen': 1, 'mess': 1, 'tiffin': 1, 'dhaba': 1, 'dabba': 1,
    'dailydel': 1, 'daily del': 1, 'kubo': 1, 'plan b': 1,
    // Transport & Travel (cat 2)
    'ola': 2, 'uber': 2, 'rapido': 2, 'metro': 2, 'irctc': 2, 'railway': 2,
    'makemytrip': 2, 'goibibo': 2, 'petrol': 2, 'fuel': 2, 'fastag': 2,
    'yulu': 2, 'bounce': 2, 'redbus': 2, 'vrl': 2, 'pmpml': 2,
    'bmtc': 2, 'best bus': 2, 'namma metro': 2, 'toll': 2, 'toll plaza': 2,
    'atm': 2, 'withdrawn at': 2, 'airbnb': 2, 'oyo': 2, 'treebo': 2,
    'indigo': 2, 'spicejet': 2, 'vistara': 2, 'air india': 2,
    // Rent & Housing (cat 3)
    'rent': 3, 'landlord': 3, 'housing': 3, 'pg': 3, 'accommodation': 3,
    'lease': 3, 'society': 3, 'maintenance': 3, 'nobroker': 3, 'nestaway': 3,
    // Entertainment (cat 4)
    'bookmyshow': 4, 'pvr': 4, 'inox': 4, 'netflix': 4, 'hotstar': 4,
    'disney': 4, 'prime video': 4, 'spotify': 4, 'apple music': 4,
    'youtube': 4, 'gaming': 4, 'steam': 4, 'epic games': 4, 'zee5': 4,
    'sonyliv': 4, 'mxplayer': 4, 'lionsgate': 4, 'discovery+': 4,
    // Subscriptions & Utilities (cat 5)
    'subscription': 5, 'recharge': 5, 'broadband': 5, 'jio': 5, 'airtel': 5,
    'vodafone': 5, 'vi ': 5, 'bsnl': 5, 'act fibernet': 5, 'hathway': 5,
    'tataplay': 5, 'dishtv': 5, 'electricity': 5, 'bescom': 5, 'tata power': 5,
    'water bill': 5, 'gas bill': 5, 'mahanagar gas': 5, 'indane': 5, 'hp gas': 5,
    // Shopping (cat 6)
    'amazon': 6, 'flipkart': 6, 'myntra': 6, 'ajio': 6, 'nykaa': 6,
    'meesho': 6, 'snapdeal': 6, 'decathlon': 6, 'ikea': 6, 'croma': 6,
    'reliance digital': 6, 'vijay sales': 6, 'lifestyle': 6, 'shoppers stop': 6,
    'mall': 6, 'lenskart': 6, 'firstcry': 6, 'babyoye': 6,
    // Health & Wellness (cat 7)
    'pharmacy': 7, 'medplus': 7, 'apollo': 7, 'netmeds': 7, '1mg': 7,
    'hospital': 7, 'clinic': 7, 'gym': 7, 'cult.fit': 7, 'cultfit': 7,
    'healthians': 7, 'lal path': 7, 'thyrocare': 7, 'dr lal': 7,
    'dentist': 7, 'doctor': 7, 'pharmeasy': 7, 'tata health': 7,
  };

  @override
  int categorise(String merchantName) {
    final lowerMerchant = merchantName.toLowerCase();
    
    if (_overrideMap.containsKey(lowerMerchant)) {
      return _overrideMap[lowerMerchant]!;
    }
    
    for (final entry in _keywordMap.entries) {
      if (lowerMerchant.contains(entry.key)) {
        return entry.value;
      }
    }
    
    return 8; // Other
  }

  Future<void> reloadOverrides(CategoryRepository repo) async {
    _overrideMap = await repo.getAllOverrides();
  }
}
