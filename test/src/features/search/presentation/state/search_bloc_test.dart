import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:thunder/src/core/domain/domain.dart';
import 'package:thunder/src/features/comment/comment.dart';
import 'package:thunder/src/features/community/community.dart';
import 'package:thunder/src/features/instance/instance.dart';
import 'package:thunder/src/features/search/search.dart';
import 'package:thunder/src/features/user/user.dart';

import '../../../../../helpers/repository_test_fixtures.dart';
import '../../../../../helpers/test_setup.dart';

class _MockCommentRepository extends Mock implements CommentRepository {}

class _MockSearchService extends Mock implements SearchService {}

class _MockCommunityRepository extends Mock implements CommunityRepository {}

class _MockUserRepository extends Mock implements UserRepository {}

class _MockInstanceRepository extends Mock implements InstanceRepository {}

void main() {
  setUpAll(setUpRepositoryTests);

  SearchBloc buildBloc() => SearchBloc(
    account: loggedInAccount(),
    commentRepository: _MockCommentRepository(),
    searchService: _MockSearchService(),
    communityRepository: _MockCommunityRepository(),
    userRepository: _MockUserRepository(),
    instanceRepository: _MockInstanceRepository(),
  );

  blocTest<SearchBloc, SearchState>(
    'resets a subscribed filter when switching to users',
    build: buildBloc,
    seed: () => const SearchState(searchType: MetaSearchType.communities, feedListType: FeedListType.subscribed),
    act: (bloc) => bloc.add(const SearchFiltersUpdated(searchType: MetaSearchType.users)),
    expect: () => [isA<SearchState>().having((state) => state.searchType, 'searchType', MetaSearchType.users).having((state) => state.feedListType, 'feedListType', FeedListType.all)],
  );

  blocTest<SearchBloc, SearchState>(
    'keeps a subscribed filter when switching to posts',
    build: buildBloc,
    seed: () => const SearchState(searchType: MetaSearchType.communities, feedListType: FeedListType.subscribed),
    act: (bloc) => bloc.add(const SearchFiltersUpdated(searchType: MetaSearchType.posts)),
    expect: () => [isA<SearchState>().having((state) => state.searchType, 'searchType', MetaSearchType.posts).having((state) => state.feedListType, 'feedListType', FeedListType.subscribed)],
  );
}
