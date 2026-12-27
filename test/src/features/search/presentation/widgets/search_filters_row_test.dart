import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:thunder/src/core/domain/domain.dart';
import 'package:thunder/src/features/comment/comment.dart';
import 'package:thunder/src/features/community/community.dart';
import 'package:thunder/src/features/instance/instance.dart';
import 'package:thunder/src/features/search/search.dart';
import 'package:thunder/src/features/search/presentation/widgets/search_filters_row.dart';
import 'package:thunder/src/features/user/user.dart';

import '../../../../../helpers/repository_test_fixtures.dart';
import '../../../../../helpers/test_setup.dart';
import '../../../../../helpers/widget_test_harness.dart';

class _MockCommentRepository extends Mock implements CommentRepository {}

class _MockSearchService extends Mock implements SearchService {}

class _MockCommunityRepository extends Mock implements CommunityRepository {}

class _MockUserRepository extends Mock implements UserRepository {}

class _MockInstanceRepository extends Mock implements InstanceRepository {}

void main() {
  late SearchBloc bloc;

  setUpAll(setUpRepositoryTests);

  setUp(() {
    bloc = SearchBloc(
      account: loggedInAccount(),
      commentRepository: _MockCommentRepository(),
      searchService: _MockSearchService(),
      communityRepository: _MockCommunityRepository(),
      userRepository: _MockUserRepository(),
      instanceRepository: _MockInstanceRepository(),
    );
  });

  tearDown(() => bloc.close());

  Future<void> pumpFilters(WidgetTester tester, MetaSearchType searchType) async {
    bloc.add(SearchFiltersUpdated(searchType: searchType));
    await pumpLocalizedWidget(
      tester,
      BlocProvider.value(
        value: bloc,
        child: SearchFiltersRow(searchOptions: const [], community: null, account: loggedInAccount(), onSearch: () {}, onShowSortPicker: () {}),
      ),
    );
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
  }

  testWidgets('offers the subscribed filter when searching communities', (tester) async {
    await pumpFilters(tester, MetaSearchType.communities);

    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Subscribed'), findsOneWidget);
  });

  testWidgets('hides the subscribed filter when searching users', (tester) async {
    await pumpFilters(tester, MetaSearchType.users);

    expect(find.text('Local'), findsOneWidget);
    expect(find.text('Subscribed'), findsNothing);
  });
}
