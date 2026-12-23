import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/context_l10n_extension.dart';
import '../../../../core/localization/error_localizer.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/app_background.dart';
import '../../../../shared/widgets/list_error_view.dart';
import '../controllers/ayah_search_providers.dart';
import '../widgets/ayah_result_tile.dart';

/// Searches the words of the whole Quran.
class AyahSearchPage extends ConsumerStatefulWidget {
  const AyahSearchPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  ConsumerState<AyahSearchPage> createState() => _AyahSearchPageState();
}

class _AyahSearchPageState extends ConsumerState<AyahSearchPage> {
  late final _controller = TextEditingController(text: widget.initialQuery);
  late String _query = widget.initialQuery.trim();
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text(l10n.ayahSearchTitle)),
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _controller,
                  autofocus: widget.initialQuery.isEmpty,
                  textInputAction: TextInputAction.search,
                  onChanged: _onChanged,
                  decoration: InputDecoration(
                    hintText: l10n.ayahSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              Expanded(
                child:
                    _query.isEmpty
                        ? _message(l10n.ayahSearchIntro)
                        : _results(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.mutedText(context)),
      ),
    ),
  );

  Widget _results() {
    final l10n = context.l10n;
    return ref
        .watch(ayahSearchProvider(_query))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (e, _) => ListErrorView(
                message: localizedError(l10n, e),
                onRetry: () => ref.invalidate(ayahSearchProvider(_query)),
              ),
          data: (ayahs) {
            if (ayahs.isEmpty) {
              return _message(l10n.ayahSearchNoResults(_query));
            }
            return ListView.separated(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: ayahs.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder:
                  (_, i) =>
                      i == 0
                          ? Text(
                            l10n.ayahSearchResults(ayahs.length),
                            style: TextStyle(
                              color: AppColors.mutedText(context),
                            ),
                          )
                          : AyahResultTile(ayah: ayahs[i - 1]),
            );
          },
        );
  }
}
