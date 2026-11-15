// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lecture_archive.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(Memos)
final memosProvider = MemosProvider._();

final class MemosProvider extends $NotifierProvider<Memos, List<Memo>> {
  MemosProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'memosProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$memosHash();

  @$internal
  @override
  Memos create() => Memos();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<Memo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<Memo>>(value),
    );
  }
}

String _$memosHash() => r'6574c999ba4d615624f9626ce81767064ba42ac6';

abstract class _$Memos extends $Notifier<List<Memo>> {
  List<Memo> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<List<Memo>, List<Memo>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<List<Memo>, List<Memo>>,
              List<Memo>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}
