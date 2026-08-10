import '../core/errors/app_exceptions.dart';

/// Failure modes the mock server can be switched into from the in-app
/// dev tools sheet. Each one deterministically mutates the server-side
/// catalog so the *next* validation exposes a specific conflict.
enum ServerScenario {
  /// Catalog in its initial state — validation succeeds for a fresh cart.
  normal,

  /// Stock of "Wireless Headphones" drops to 1 on the server.
  stockConflict,

  /// Price of "Mechanical Keyboard" rises ~20% on the server.
  priceChange,

  /// "USB-C Hub" is discontinued on the server.
  productUnavailable,

  /// Transport fails: every call throws [NetworkException].
  networkError,
}

/// An in-process stand-in for a remote backend.
///
/// This project is intentionally runnable without any external service, so
/// the "server" lives inside the app process. To keep the boundary honest:
///
/// * App code never touches this class directly — only remote data sources
///   call it, exactly as they would call an HTTP client.
/// * Requests and responses are plain JSON maps (the simulated wire format),
///   which the data layer parses into DTOs like any real API payload.
/// * It owns the *authoritative* catalog state (stock, prices, availability),
///   which is deliberately separate from whatever the local cart believes.
/// * Every call goes through a simulated latency + failure gate.
class MockServer {
  MockServer({this.latency = const Duration(milliseconds: 400)})
    : _catalog = _initialCatalog();

  final Duration latency;

  final List<_CatalogProduct> _catalog;

  ServerScenario _scenario = ServerScenario.normal;
  ServerScenario get scenario => _scenario;

  int _nextOrderNumber = 1001;

  /// Switches the server into [scenario]. Mutations are applied on top of the
  /// current catalog; [ServerScenario.normal] resets it to the initial state.
  void applyScenario(ServerScenario scenario) {
    _scenario = scenario;
    switch (scenario) {
      case ServerScenario.normal:
        _catalog
          ..clear()
          ..addAll(_initialCatalog());
      case ServerScenario.stockConflict:
        _find('wireless-headphones')?.stock = 1;
      case ServerScenario.priceChange:
        _find('mechanical-keyboard')?.unitPriceCents = 10700;
      case ServerScenario.productUnavailable:
        _find('usb-c-hub')?.available = false;
      case ServerScenario.networkError:
        break; // Transport-level: handled in [_transport].
    }
  }

  /// GET /products
  Future<List<Map<String, dynamic>>> fetchProducts() async {
    await _transport();
    return _catalog.map((p) => p.toJson()).toList();
  }

  /// POST /cart/validate
  ///
  /// Request: `{"items": [{"productId", "quantity", "unitPriceCents"}]}`
  /// Response: `{"valid": bool, "items": [<per-line verdict>]}`
  ///
  /// The server never mutates anything here — validation is a read.
  Future<Map<String, dynamic>> validateCart(
    Map<String, dynamic> request,
  ) async {
    await _transport();
    final lines = _linesOf(request);
    if (lines.isEmpty) {
      throw const BadRequestException('Cannot validate an empty cart.');
    }
    final verdicts = lines.map(_validateLine).toList();
    return {
      'valid': verdicts.every((v) => v['approved'] == true),
      'items': verdicts,
    };
  }

  /// POST /orders
  ///
  /// Re-validates the cart against current server truth. If every line is
  /// approved, stock is decremented and an order id is issued. Otherwise the
  /// order is rejected and the fresh validation verdicts are returned, so the
  /// client can reconcile — stock may have changed since the last validation.
  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> request) async {
    await _transport();
    final lines = _linesOf(request);
    if (lines.isEmpty) {
      throw const BadRequestException('Cannot place an empty order.');
    }
    final verdicts = lines.map(_validateLine).toList();
    final accepted = verdicts.every((v) => v['approved'] == true);
    if (!accepted) {
      return {
        'accepted': false,
        'validation': {'valid': false, 'items': verdicts},
      };
    }
    for (final line in lines) {
      _find(line.productId)!.stock -= line.quantity;
    }
    return {'accepted': true, 'orderId': 'ORD-${_nextOrderNumber++}'};
  }

  Map<String, dynamic> _validateLine(_RequestLine line) {
    final product = _find(line.productId);
    final exists = product != null;
    final available = exists && product.available && product.stock > 0;
    return {
      'productId': line.productId,
      'exists': exists,
      'available': available,
      'requestedQuantity': line.quantity,
      'approvedQuantity': available
          ? (line.quantity <= product.stock ? line.quantity : product.stock)
          : 0,
      'currentUnitPriceCents': exists ? product.unitPriceCents : null,
      'approved':
          available &&
          line.quantity <= product.stock &&
          line.unitPriceCents == product.unitPriceCents,
    };
  }

  Future<void> _transport() async {
    await Future<void>.delayed(latency);
    if (_scenario == ServerScenario.networkError) {
      throw const NetworkException();
    }
  }

  List<_RequestLine> _linesOf(Map<String, dynamic> request) {
    final items = (request['items'] as List<dynamic>? ?? const []);
    return items
        .cast<Map<String, dynamic>>()
        .map(
          (m) => _RequestLine(
            productId: m['productId'] as String,
            quantity: m['quantity'] as int,
            unitPriceCents: m['unitPriceCents'] as int,
          ),
        )
        .toList();
  }

  _CatalogProduct? _find(String id) {
    for (final product in _catalog) {
      if (product.id == id) return product;
    }
    return null;
  }
}

class _RequestLine {
  const _RequestLine({
    required this.productId,
    required this.quantity,
    required this.unitPriceCents,
  });

  final String productId;
  final int quantity;
  final int unitPriceCents;
}

class _CatalogProduct {
  _CatalogProduct({
    required this.id,
    required this.name,
    required this.description,
    required this.unitPriceCents,
    required this.stock,
    required this.icon,
  });

  final String id;
  final String name;
  final String description;
  final String icon;
  int unitPriceCents;
  int stock;

  /// Catalog products start sellable; scenarios flip this to simulate a
  /// discontinued product.
  bool available = true;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'unitPriceCents': unitPriceCents,
    'stock': stock,
    'available': available,
    'icon': icon,
  };
}

List<_CatalogProduct> _initialCatalog() => [
  _CatalogProduct(
    id: 'wireless-headphones',
    name: 'Wireless Headphones',
    description:
        'Over-ear Bluetooth headphones with active noise cancellation '
        'and 30-hour battery life.',
    unitPriceCents: 12900,
    stock: 8,
    icon: 'headphones',
  ),
  _CatalogProduct(
    id: 'mechanical-keyboard',
    name: 'Mechanical Keyboard',
    description:
        'Tenkeyless mechanical keyboard with hot-swappable switches '
        'and PBT keycaps.',
    unitPriceCents: 8900,
    stock: 5,
    icon: 'keyboard',
  ),
  _CatalogProduct(
    id: 'usb-c-hub',
    name: 'USB-C Hub',
    description:
        '7-in-1 USB-C hub with HDMI, SD card reader and 100W '
        'pass-through charging.',
    unitPriceCents: 4550,
    stock: 12,
    icon: 'hub',
  ),
  _CatalogProduct(
    id: 'laptop-stand',
    name: 'Laptop Stand',
    description:
        'Adjustable aluminium laptop stand with cable routing channel.',
    unitPriceCents: 3400,
    stock: 10,
    icon: 'laptop',
  ),
  _CatalogProduct(
    id: 'ergonomic-mouse',
    name: 'Ergonomic Mouse',
    description:
        'Vertical wireless mouse with adjustable DPI and silent clicks.',
    unitPriceCents: 5990,
    stock: 15,
    icon: 'mouse',
  ),
  _CatalogProduct(
    id: 'desk-mat',
    name: 'Desk Mat',
    description: 'Extended felt desk mat, 90×40 cm, non-slip base.',
    unitPriceCents: 1990,
    stock: 30,
    icon: 'mat',
  ),
  _CatalogProduct(
    id: 'monitor-27',
    name: '27" 4K Monitor',
    description:
        '27-inch 4K IPS display with USB-C input and factory calibration.',
    unitPriceCents: 37900,
    stock: 3,
    icon: 'monitor',
  ),
  _CatalogProduct(
    id: 'hd-webcam',
    name: '1080p Webcam',
    description:
        'Full-HD webcam with autofocus and a physical privacy '
        'shutter. Currently out of stock.',
    unitPriceCents: 6900,
    stock: 0,
    icon: 'camera',
  ),
];
