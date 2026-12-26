import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:thunder/src/core/domain/domain.dart';
import 'package:thunder/src/features/community/community.dart';
import 'package:thunder/src/features/feed/feed.dart';
import 'package:thunder/src/features/post/post.dart';
import 'package:thunder/src/features/user/user.dart';

import '../../../../../helpers/repository_test_fixtures.dart';
import '../../../../../helpers/test_setup.dart';

class _MockPostRepository extends Mock implements PostRepository {}

class _MockCommunityRepository extends Mock implements CommunityRepository {}

class _MockUserRepository extends Mock implements UserRepository {}

void main() {
  setUpAll(setUpRepositoryTests);

  test('loads every page of a community opened by name using its ID', () async {
    const typedName = 'Test@example.com';
    final postRepository = _MockPostRepository();
    final communityRepository = _MockCommunityRepository();
    final requests = <({int? id, String? name, String? cursor})>[];

    when(() => communityRepository.getCommunity(id: any(named: 'id'), name: any(named: 'name')))
        .thenAnswer((_) async => CommunityDetail(community: testCommunity(id: 74), site: null, moderators: const [], discussionLanguages: const []));
    when(
      () => postRepository.getPosts(
        cursor: any(named: 'cursor'),
        postSortType: any(named: 'postSortType'),
        feedListType: any(named: 'feedListType'),
        communityId: any(named: 'communityId'),
        communityName: any(named: 'communityName'),
        showHidden: any(named: 'showHidden'),
        showSaved: any(named: 'showSaved'),
      ),
    ).thenAnswer((invocation) async {
      final arguments = invocation.namedArguments;
      final cursor = arguments[#cursor] as String?;
      requests.add((id: arguments[#communityId] as int?, name: arguments[#communityName] as String?, cursor: cursor));

      final offset = cursor == null ? 0 : 100;
      return PostList(posts: List.generate(20, (index) => testPost(id: offset + index + 1)), nextPage: cursor == null ? '2' : null);
    });

    final bloc = FeedBloc(account: loggedInAccount(), postRepository: postRepository, communityRepository: communityRepository, userRepository: _MockUserRepository());
    addTearDown(bloc.close);

    bloc.add(const FeedFetchedEvent(feedType: FeedType.community, communityName: typedName, postSortType: PostSortType.active, reset: true));
    await bloc.stream.firstWhere((state) => state.status == FeedStatus.success);

    verify(() => communityRepository.getCommunity(id: null, name: typedName)).called(1);
    expect(bloc.state.communityId, 74);

    bloc.add(const FeedPaginatedEvent());
    await bloc.stream.firstWhere((state) => state.status == FeedStatus.success && state.posts.length > 20);

    expect(requests, [(id: 74, name: null, cursor: null), (id: 74, name: null, cursor: '2')]);
  });
}
