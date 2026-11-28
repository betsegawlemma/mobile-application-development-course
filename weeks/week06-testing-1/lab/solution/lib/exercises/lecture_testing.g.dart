// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lecture_testing.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(quoteRepository)
final quoteRepositoryProvider = QuoteRepositoryProvider._();

final class QuoteRepositoryProvider
    extends
        $FunctionalProvider<QuoteRepository, QuoteRepository, QuoteRepository>
    with $Provider<QuoteRepository> {
  QuoteRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quoteRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quoteRepositoryHash();

  @$internal
  @override
  $ProviderElement<QuoteRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  QuoteRepository create(Ref ref) {
    return quoteRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QuoteRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QuoteRepository>(value),
    );
  }
}

String _$quoteRepositoryHash() => r'e21e3e44bffe67fe7913080be7173de66cfe6cc3';

/// The quote of the day. Cached until it is invalidated.

@ProviderFor(quote)
final quoteProvider = QuoteProvider._();

/// The quote of the day. Cached until it is invalidated.

final class QuoteProvider
    extends $FunctionalProvider<AsyncValue<String>, String, FutureOr<String>>
    with $FutureModifier<String>, $FutureProvider<String> {
  /// The quote of the day. Cached until it is invalidated.
  QuoteProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quoteProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quoteHash();

  @$internal
  @override
  $FutureProviderElement<String> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String> create(Ref ref) {
    return quote(ref);
  }
}

String _$quoteHash() => r'980a9cbd55bdb294ae48f7f28f9db02375160a8a';
