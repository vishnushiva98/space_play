/// Generic object pool for reusing game objects
/// Reduces garbage collection by recycling bullets and enemies

library;

/// Generic object pool for any poolable type
class ObjectPool<T> {
  final T Function() _create;
  final void Function(T) _reset;
  final List<T> _available = [];
  final List<T> _inUse = [];

  ObjectPool({
    required T Function() create,
    required void Function(T) reset,
    int initialSize = 20,
  }) : _create = create,
       _reset = reset {
    // Pre-populate pool
    for (int i = 0; i < initialSize; i++) {
      _available.add(_create());
    }
  }

  /// Get an object from the pool, creating one if necessary
  T obtain() {
    final T obj;
    if (_available.isNotEmpty) {
      obj = _available.removeLast();
    } else {
      obj = _create();
    }
    _inUse.add(obj);
    return obj;
  }

  /// Return an object to the pool
  void release(T obj) {
    if (_inUse.remove(obj)) {
      _reset(obj);
      _available.add(obj);
    }
  }

  /// Release all in-use objects back to pool
  void releaseAll() {
    for (final obj in _inUse) {
      _reset(obj);
      _available.add(obj);
    }
    _inUse.clear();
  }

  /// Current stats
  int get availableCount => _available.length;
  int get inUseCount => _inUse.length;
  int get totalCount => _available.length + _inUse.length;
}
