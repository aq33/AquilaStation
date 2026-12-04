import { useEffect, useState } from 'react';
import {
  Box,
  Button,
  Divider,
  Icon,
  Image,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  Tabs,
  TextArea,
} from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { NtosWindow } from '../layouts';

type SyndimaticComment = {
  comment_id: number;
  post_id: string;
  profile_id: string;
  author_handle: string;
  author_display_name: string;
  author_avatar_base64: string | null;
  body: string;
  score: number;
  my_vote: number;
  can_delete: BooleanLike;
  created_at: string;
};

type SyndimaticPost = {
  post_id: string;
  profile_id: string;
  author_ckey: string | null;
  author_handle: string | null;
  author_display_name: string;
  author_avatar_base64: string | null;
  campaign_tag: string;
  media_id: string;
  image_base64: string | null;
  caption: string;
  round_id: number;
  likes_count: number;
  liked_by_me: BooleanLike;
  is_following_author: BooleanLike;
  is_own_post: BooleanLike;
  is_legacy: BooleanLike;
  is_deleted: BooleanLike;
  expires_round: number | null;
  created_at: string;
  comments: SyndimaticComment[];
};

type SyndimaticProfile = {
  profile_id: string;
  handle: string;
  display_name: string;
  bio: string;
  avatar_base64: string | null;
  posts_count: number;
  followers_count: number;
  following_count: number;
  is_own: BooleanLike;
  is_following: BooleanLike;
  created_at: string;
};

type BlockedProfile = {
  profile_id: string;
  handle: string;
  display_name: string;
  reason: string;
};

type DirectoryProfile = {
  profile_id: string;
  handle: string;
  display_name: string;
  is_following: BooleanLike;
  is_own: BooleanLike;
};

type Data = {
  tab: string;
  page: number;
  pages: number;
  total_posts: number;
  posts: SyndimaticPost[];
  campaign_filter: string;
  current_campaign: string;
  status_message: string | null;
  status_is_error: BooleanLike;
  sent_serial: number;
  is_admin: BooleanLike;
  non_canon: BooleanLike;
  my_profile: SyndimaticProfile | null;
  viewing_profile: SyndimaticProfile | null;
  default_display_name: string;
  default_handle: string;
  has_staged_photo: BooleanLike;
  staged_photo_base64: string | null;
  posts_left_this_round: number;
  max_posts_per_round: number;
  legacy_lifetime: number;
  blocked_profiles: BlockedProfile[];
  directory_profiles: DirectoryProfile[];
};

const renderPagination = (page: number, pages: number, act) => {
  if (pages <= 1) {
    return null;
  }
  return (
    <Section>
      <Stack justify="space-between" align="center">
        <Stack.Item>
          <Button
            icon="chevron-left"
            disabled={page <= 1}
            onClick={() => act('set_page', { page: page - 1 })}
          >
            Poprzednia
          </Button>
        </Stack.Item>
        <Stack.Item color="label">
          Strona {page} z {pages}
        </Stack.Item>
        <Stack.Item>
          <Button
            icon="chevron-right"
            disabled={page >= pages}
            onClick={() => act('set_page', { page: page + 1 })}
          >
            Następna
          </Button>
        </Stack.Item>
      </Stack>
    </Section>
  );
};

export const NtosSyndimatic = () => {
  const { act, data } = useBackend<Data>();
  const {
    tab,
    page,
    pages,
    total_posts,
    posts = [],
    campaign_filter,
    current_campaign,
    status_message,
    status_is_error,
    sent_serial,
    is_admin,
    non_canon,
    my_profile,
    viewing_profile,
    default_display_name,
    default_handle,
    has_staged_photo,
    staged_photo_base64,
    posts_left_this_round,
    max_posts_per_round,
    legacy_lifetime,
    blocked_profiles = [],
    directory_profiles = [],
  } = data;

  const [campaignDraft, setCampaignDraft] = useState(campaign_filter || '');
  const [captionDraft, setCaptionDraft] = useState('');
  const [legacyPostMode, setLegacyPostMode] = useState(false);
  const [commentDrafts, setCommentDrafts] = useState<Record<string, string>>(
    {},
  );
  const [handleDraft, setHandleDraft] = useState(
    my_profile?.handle || default_handle || '',
  );
  const [displayNameDraft, setDisplayNameDraft] = useState(
    my_profile?.display_name || default_display_name || '',
  );
  const [bioDraft, setBioDraft] = useState(my_profile?.bio || '');
  // Szkic znika dopiero, gdy serwer potwierdzi wysłanie (wzrost sent_serial).
  // Po błędzie zostaje, a tekst dopisany w trakcie oczekiwania też nie ginie.
  const [pendingSend, setPendingSend] = useState<{
    postId: string | null;
    text: string;
  } | null>(null);
  useEffect(() => {
    if (!pendingSend) {
      return;
    }
    if (pendingSend.postId === null) {
      setCaptionDraft((draft) => (draft === pendingSend.text ? '' : draft));
    } else {
      const postId = pendingSend.postId;
      setCommentDrafts((drafts) =>
        drafts[postId] === pendingSend.text
          ? { ...drafts, [postId]: '' }
          : drafts,
      );
    }
    setPendingSend(null);
  }, [sent_serial]);

  const showFeed =
    tab === 'all' ||
    tab === 'following' ||
    tab === 'profile' ||
    tab === 'moderation';

  const statusBanner = status_message ? (
    <Stack justify="space-between" align="center">
      <Stack.Item>{status_message}</Stack.Item>
      <Stack.Item>
        <Button compact icon="times" onClick={() => act('clear_status')} />
      </Stack.Item>
    </Stack>
  ) : null;

  return (
    <NtosWindow title="Syndimatic" width={620} height={740}>
      <NtosWindow.Content scrollable>
        <Stack vertical fill>
          {!!non_canon && (
            <Stack.Item>
              <NoticeBox danger>
                Tryb non-canon aktywny: publikacje i zmiany profili są wyłączone
                na tej zmianie.
              </NoticeBox>
            </Stack.Item>
          )}

          {!!statusBanner && (
            <Stack.Item>
              {status_is_error ? (
                <NoticeBox danger>{statusBanner}</NoticeBox>
              ) : (
                <NoticeBox success>{statusBanner}</NoticeBox>
              )}
            </Stack.Item>
          )}

          <Stack.Item>
            <Section fitted>
              <Tabs fluid textAlign="center">
                <Tabs.Tab
                  selected={tab === 'all'}
                  onClick={() => act('set_tab', { tab: 'all' })}
                >
                  <Icon name="stream" mr={1} />
                  Aktualności
                </Tabs.Tab>
                <Tabs.Tab
                  selected={tab === 'following'}
                  onClick={() => act('set_tab', { tab: 'following' })}
                >
                  <Icon name="user-friends" mr={1} />
                  Obserwowane
                </Tabs.Tab>
                <Tabs.Tab
                  selected={tab === 'publish'}
                  onClick={() => act('set_tab', { tab: 'publish' })}
                >
                  <Icon name="camera" mr={1} />
                  Publikuj
                </Tabs.Tab>
                <Tabs.Tab
                  selected={tab === 'profile'}
                  onClick={() => act('set_tab', { tab: 'profile' })}
                >
                  <Icon name="id-badge" mr={1} />
                  Profil
                </Tabs.Tab>
                <Tabs.Tab
                  selected={tab === 'blocks'}
                  onClick={() => act('set_tab', { tab: 'blocks' })}
                >
                  <Icon name="ban" mr={1} />
                  Blokady
                </Tabs.Tab>
                {!!is_admin && (
                  <Tabs.Tab
                    selected={tab === 'moderation'}
                    onClick={() => act('set_tab', { tab: 'moderation' })}
                  >
                    <Icon name="shield-alt" mr={1} />
                    Moderacja
                  </Tabs.Tab>
                )}
              </Tabs>
            </Section>
          </Stack.Item>

          {tab === 'publish' && (
            <Stack.Item>
              <Section
                title="Nowa publikacja"
                buttons={
                  <Box color="label">
                    Pozostało w zmianie: {posts_left_this_round}/
                    {max_posts_per_round}
                  </Box>
                }
              >
                <Stack vertical>
                  <Stack.Item>
                    <Stack align="center" justify="space-between">
                      <Stack.Item>
                        <Button
                          icon="photo-video"
                          onClick={() => act('load_hand_photo')}
                        >
                          Wczytaj zdjęcie z dłoni / PDA
                        </Button>
                        {!!has_staged_photo && (
                          <Button
                            ml={1}
                            icon="times"
                            color="bad"
                            onClick={() => act('clear_staged_photo')}
                          >
                            Wyczyść zdjęcie
                          </Button>
                        )}
                      </Stack.Item>
                      <Stack.Item color="label">
                        Kampania: {current_campaign}
                      </Stack.Item>
                    </Stack>
                  </Stack.Item>

                  <Stack.Item align="center">
                    {staged_photo_base64 ? (
                      <Image
                        src={`data:image/png;base64,${staged_photo_base64}`}
                        width="192px"
                        height="192px"
                        style={{
                          imageRendering: 'pixelated',
                          border: '1px solid #444',
                        }}
                      />
                    ) : (
                      <NoticeBox info>
                        Weź fotografię do dłoni (lub zeskanuj na PDA), a
                        następnie kliknij Wczytaj zdjęcie z dłoni / PDA.
                      </NoticeBox>
                    )}
                  </Stack.Item>

                  <Stack.Item>
                    <TextArea
                      fluid
                      height="80px"
                      value={captionDraft}
                      placeholder="Dodaj podpis pod zdjęciem (maks. 512 znaków)..."
                      onChange={(value) => setCaptionDraft(value)}
                    />
                  </Stack.Item>

                  <Stack.Item>
                    <Stack align="center" justify="space-between">
                      <Stack.Item>
                        {my_profile ? (
                          <Button.Checkbox
                            checked={legacyPostMode}
                            onClick={() => setLegacyPostMode(!legacyPostMode)}
                          >
                            Publikuj bez konta (wygasa po {legacy_lifetime}{' '}
                            rundach)
                          </Button.Checkbox>
                        ) : (
                          <Box color="average">
                            Brak konta — wpis opublikuje się jako Gość (wygasa
                            po {legacy_lifetime} rundach).
                          </Box>
                        )}
                      </Stack.Item>
                      <Stack.Item>
                        <Button
                          icon="paper-plane"
                          color="good"
                          disabled={
                            !has_staged_photo ||
                            posts_left_this_round <= 0 ||
                            !!non_canon
                          }
                          onClick={() => {
                            act('publish_post', {
                              caption: captionDraft,
                              legacy_anonymous:
                                !my_profile || legacyPostMode ? 1 : 0,
                            });
                            setPendingSend({
                              postId: null,
                              text: captionDraft,
                            });
                          }}
                        >
                          Opublikuj zdjęcie
                        </Button>
                      </Stack.Item>
                    </Stack>
                  </Stack.Item>
                </Stack>
              </Section>
            </Stack.Item>
          )}

          {tab === 'profile' && (
            <>
              {viewing_profile && (
                <Stack.Item>
                  <Section
                    title={`${viewing_profile.display_name} (@${viewing_profile.handle})`}
                    buttons={
                      !viewing_profile.is_own &&
                      !!my_profile && (
                        <>
                          <Button
                            icon={
                              viewing_profile.is_following
                                ? 'user-minus'
                                : 'user-plus'
                            }
                            selected={!!viewing_profile.is_following}
                            onClick={() =>
                              act('toggle_follow', {
                                target_profile_id: viewing_profile.profile_id,
                              })
                            }
                          >
                            {viewing_profile.is_following
                              ? 'Przestań obserwować'
                              : 'Obserwuj'}
                          </Button>
                          <Button
                            ml={1}
                            icon="ban"
                            color="bad"
                            onClick={() =>
                              act('toggle_block', {
                                target_profile_id: viewing_profile.profile_id,
                              })
                            }
                          >
                            Zablokuj
                          </Button>
                        </>
                      )
                    }
                  >
                    <Stack align="center">
                      {viewing_profile.avatar_base64 && (
                        <Stack.Item mr={2}>
                          <Image
                            src={`data:image/png;base64,${viewing_profile.avatar_base64}`}
                            width="64px"
                            height="64px"
                            style={{ imageRendering: 'pixelated' }}
                          />
                        </Stack.Item>
                      )}
                      <Stack.Item grow>
                        <LabeledList>
                          <LabeledList.Item label="Opis">
                            {viewing_profile.bio || 'Brak opisu profilu.'}
                          </LabeledList.Item>
                          <LabeledList.Item label="Statystyki">
                            Posty: {viewing_profile.posts_count} | Obserwujący:{' '}
                            {viewing_profile.followers_count} | Obserwuje:{' '}
                            {viewing_profile.following_count}
                          </LabeledList.Item>
                        </LabeledList>
                      </Stack.Item>
                    </Stack>
                  </Section>
                </Stack.Item>
              )}

              <Stack.Item>
                <Section
                  title={
                    my_profile ? 'Edytuj swój profil' : 'Utwórz profil konta'
                  }
                >
                  <Stack vertical>
                    <Stack.Item>
                      <LabeledList>
                        <LabeledList.Item label="Uchwyt (@handle)">
                          <Input
                            fluid
                            value={handleDraft}
                            placeholder="np. jan_kowalski"
                            onChange={(value) => setHandleDraft(value)}
                          />
                        </LabeledList.Item>
                        <LabeledList.Item label="Nazwa wyświetlana">
                          <Input
                            fluid
                            value={displayNameDraft}
                            placeholder="Twoja nazwa..."
                            onChange={(value) => setDisplayNameDraft(value)}
                          />
                        </LabeledList.Item>
                        <LabeledList.Item label="Bio">
                          <Input
                            fluid
                            value={bioDraft}
                            placeholder="Krótki opis postaci..."
                            onChange={(value) => setBioDraft(value)}
                          />
                        </LabeledList.Item>
                      </LabeledList>
                    </Stack.Item>
                    <Stack.Item>
                      <Stack justify="space-between">
                        <Stack.Item>
                          <Button
                            icon="photo-video"
                            onClick={() => act('load_hand_photo')}
                          >
                            Wczytaj zdjęcie na awatar
                          </Button>
                          {!!has_staged_photo && (
                            <Button
                              ml={1}
                              icon="user-circle"
                              disabled={!!non_canon}
                              onClick={() =>
                                act('save_profile', {
                                  handle: handleDraft,
                                  display_name: displayNameDraft,
                                  bio: bioDraft,
                                  use_staged_avatar: 1,
                                })
                              }
                            >
                              Zapisz z nowym awatarem
                            </Button>
                          )}
                        </Stack.Item>
                        <Stack.Item>
                          <Button
                            icon="save"
                            color="good"
                            disabled={!!non_canon}
                            onClick={() =>
                              act('save_profile', {
                                handle: handleDraft,
                                display_name: displayNameDraft,
                                bio: bioDraft,
                                use_staged_avatar: 0,
                              })
                            }
                          >
                            Zapisz profil
                          </Button>
                        </Stack.Item>
                      </Stack>
                    </Stack.Item>
                  </Stack>
                </Section>
              </Stack.Item>

              {directory_profiles.length > 0 && (
                <Stack.Item>
                  <Section title="Ostatnio aktywne konta">
                    <Stack wrap>
                      {directory_profiles.map((dp) => (
                        <Stack.Item key={dp.profile_id} mr={1} mb={1}>
                          <Button
                            icon={dp.is_following ? 'check' : 'user'}
                            selected={
                              dp.profile_id === viewing_profile?.profile_id
                            }
                            onClick={() =>
                              act('view_profile', {
                                profile_id: dp.profile_id,
                              })
                            }
                          >
                            @{dp.handle}
                          </Button>
                        </Stack.Item>
                      ))}
                    </Stack>
                  </Section>
                </Stack.Item>
              )}
            </>
          )}

          {tab === 'blocks' && (
            <Stack.Item>
              <Section title="Zablokowane profile">
                {blocked_profiles.length === 0 ? (
                  <NoticeBox info>
                    Nie blokujesz obecnie żadnych profili.
                  </NoticeBox>
                ) : (
                  blocked_profiles.map((bp) => (
                    <Stack
                      key={bp.profile_id}
                      justify="space-between"
                      align="center"
                      mb={1}
                    >
                      <Stack.Item>
                        <b>{bp.display_name}</b> (@{bp.handle})
                        {!!bp.reason && ` — ${bp.reason}`}
                      </Stack.Item>
                      <Stack.Item>
                        <Button
                          icon="unlock"
                          onClick={() =>
                            act('toggle_block', {
                              target_profile_id: bp.profile_id,
                            })
                          }
                        >
                          Odblokuj
                        </Button>
                      </Stack.Item>
                    </Stack>
                  ))
                )}
              </Section>
            </Stack.Item>
          )}

          {showFeed && (
            <>
              <Stack.Item>
                <Section>
                  <Stack align="center">
                    <Stack.Item color="label">Kampania:</Stack.Item>
                    <Stack.Item grow>
                      <Input
                        fluid
                        value={campaignDraft}
                        placeholder="Filtruj po nazwie kampanii/mapy..."
                        onChange={(value) => setCampaignDraft(value)}
                      />
                    </Stack.Item>
                    <Stack.Item>
                      <Button
                        icon="search"
                        onClick={() =>
                          act('set_campaign_filter', { filter: campaignDraft })
                        }
                      >
                        Filtruj
                      </Button>
                    </Stack.Item>
                    {!!campaign_filter && (
                      <Stack.Item>
                        <Button
                          icon="times"
                          onClick={() => {
                            setCampaignDraft('');
                            act('set_campaign_filter', { filter: '' });
                          }}
                        >
                          Wyczyść
                        </Button>
                      </Stack.Item>
                    )}
                    <Stack.Item color="label">Wpisów: {total_posts}</Stack.Item>
                  </Stack>
                </Section>
              </Stack.Item>

              {renderPagination(page, pages, act)}

              {posts.length === 0 ? (
                <Stack.Item>
                  <Section>
                    <NoticeBox info>
                      Brak wpisów spełniających wybrane kryteria.
                    </NoticeBox>
                  </Section>
                </Stack.Item>
              ) : (
                posts.map((post) => (
                  <Stack.Item key={post.post_id}>
                    <Section
                      title={
                        <Stack align="center">
                          {post.author_avatar_base64 && (
                            <Stack.Item mr={1}>
                              <Image
                                src={`data:image/png;base64,${post.author_avatar_base64}`}
                                width="24px"
                                height="24px"
                                style={{ imageRendering: 'pixelated' }}
                              />
                            </Stack.Item>
                          )}
                          <Stack.Item>
                            {post.profile_id ? (
                              <Button
                                compact
                                color="transparent"
                                onClick={() =>
                                  act('view_profile', {
                                    profile_id: post.profile_id,
                                  })
                                }
                              >
                                <b>{post.author_display_name}</b> (@
                                {post.author_handle})
                              </Button>
                            ) : (
                              <span>
                                <b>{post.author_display_name}</b>
                              </span>
                            )}
                          </Stack.Item>
                          {!!post.campaign_tag && (
                            <Stack.Item color="label" fontSize={0.85}>
                              [{post.campaign_tag} #{post.round_id}]
                            </Stack.Item>
                          )}
                          {!!post.is_legacy && post.expires_round && (
                            <Stack.Item color="average" fontSize={0.85}>
                              (wygasa po rundzie #{post.expires_round})
                            </Stack.Item>
                          )}
                          {!!post.is_deleted && (
                            <Stack.Item color="bad" fontSize={0.85}>
                              [UKRYTY]
                            </Stack.Item>
                          )}
                          {!!post.author_ckey && (
                            <Stack.Item color="label" fontSize={0.85}>
                              [{post.author_ckey}]
                            </Stack.Item>
                          )}
                        </Stack>
                      }
                      buttons={
                        <>
                          {!!post.profile_id &&
                            !post.is_own_post &&
                            !!my_profile && (
                              <Button
                                compact
                                icon={
                                  post.is_following_author
                                    ? 'user-check'
                                    : 'user-plus'
                                }
                                selected={!!post.is_following_author}
                                onClick={() =>
                                  act('toggle_follow', {
                                    target_profile_id: post.profile_id,
                                  })
                                }
                              >
                                {post.is_following_author
                                  ? 'Obserwujesz'
                                  : 'Obserwuj'}
                              </Button>
                            )}
                          {!!post.profile_id && !post.is_own_post && (
                            <Button
                              compact
                              ml={1}
                              icon="ban"
                              color="bad"
                              tooltip="Zablokuj profil"
                              onClick={() =>
                                act('toggle_block', {
                                  target_profile_id: post.profile_id,
                                })
                              }
                            />
                          )}
                          {(!!post.is_own_post || !!is_admin) &&
                            !post.is_deleted && (
                              <Button
                                compact
                                ml={1}
                                icon="trash"
                                color="bad"
                                tooltip="Ukryj wpis"
                                onClick={() =>
                                  act('delete_post', { post_id: post.post_id })
                                }
                              />
                            )}
                          {!!is_admin && !!post.is_deleted && (
                            <Button
                              compact
                              ml={1}
                              icon="undo"
                              color="good"
                              onClick={() =>
                                act('restore_post', { post_id: post.post_id })
                              }
                            >
                              Przywróć
                            </Button>
                          )}
                        </>
                      }
                    >
                      <Stack vertical>
                        {post.image_base64 && (
                          <Stack.Item align="center">
                            <Image
                              src={`data:image/png;base64,${post.image_base64}`}
                              width="192px"
                              height="192px"
                              style={{
                                imageRendering: 'pixelated',
                                border: '1px solid #444',
                              }}
                            />
                          </Stack.Item>
                        )}
                        <Stack.Item>{post.caption}</Stack.Item>
                        <Stack.Item>
                          <Stack justify="space-between" align="center">
                            <Stack.Item>
                              <Button
                                icon="heart"
                                selected={!!post.liked_by_me}
                                onClick={() =>
                                  act('toggle_like', { post_id: post.post_id })
                                }
                              >
                                {post.likes_count}
                              </Button>
                            </Stack.Item>
                            <Stack.Item color="label" fontSize={0.85}>
                              {post.created_at}
                            </Stack.Item>
                          </Stack>
                        </Stack.Item>

                        <Divider />

                        {post.comments.length > 0 && (
                          <Stack.Item>
                            <Stack vertical>
                              {post.comments.map((comment) => (
                                <Stack.Item key={comment.comment_id}>
                                  <Stack justify="space-between" align="center">
                                    <Stack.Item grow>
                                      <b>@{comment.author_handle}</b>:{' '}
                                      {comment.body}
                                    </Stack.Item>
                                    <Stack.Item>
                                      <Button
                                        compact
                                        icon="arrow-up"
                                        selected={comment.my_vote === 1}
                                        onClick={() =>
                                          act('vote_comment', {
                                            comment_id: comment.comment_id,
                                            delta: 1,
                                          })
                                        }
                                      />
                                      <Box inline mx={1}>
                                        {comment.score}
                                      </Box>
                                      <Button
                                        compact
                                        icon="arrow-down"
                                        selected={comment.my_vote === -1}
                                        onClick={() =>
                                          act('vote_comment', {
                                            comment_id: comment.comment_id,
                                            delta: -1,
                                          })
                                        }
                                      />
                                      {(!!comment.can_delete || !!is_admin) && (
                                        <Button
                                          compact
                                          ml={1}
                                          icon="trash"
                                          color="bad"
                                          onClick={() =>
                                            act('delete_comment', {
                                              comment_id: comment.comment_id,
                                            })
                                          }
                                        />
                                      )}
                                    </Stack.Item>
                                  </Stack>
                                </Stack.Item>
                              ))}
                            </Stack>
                          </Stack.Item>
                        )}

                        {!post.is_deleted && (
                          <Stack.Item>
                            <Stack>
                              <Stack.Item grow>
                                <Input
                                  fluid
                                  value={commentDrafts[post.post_id] || ''}
                                  placeholder={
                                    my_profile
                                      ? 'Dodaj komentarz...'
                                      : 'Utwórz profil, aby komentować...'
                                  }
                                  disabled={!my_profile || !!non_canon}
                                  onChange={(value) =>
                                    setCommentDrafts({
                                      ...commentDrafts,
                                      [post.post_id]: value,
                                    })
                                  }
                                />
                              </Stack.Item>
                              <Stack.Item>
                                <Button
                                  icon="comment"
                                  disabled={
                                    !my_profile ||
                                    !!non_canon ||
                                    !(commentDrafts[post.post_id] || '').trim()
                                  }
                                  onClick={() => {
                                    act('add_comment', {
                                      post_id: post.post_id,
                                      body: commentDrafts[post.post_id] || '',
                                    });
                                    setPendingSend({
                                      postId: post.post_id,
                                      text: commentDrafts[post.post_id] || '',
                                    });
                                  }}
                                >
                                  Wyślij
                                </Button>
                              </Stack.Item>
                            </Stack>
                          </Stack.Item>
                        )}
                      </Stack>
                    </Section>
                  </Stack.Item>
                ))
              )}

              {renderPagination(page, pages, act)}
            </>
          )}
        </Stack>
      </NtosWindow.Content>
    </NtosWindow>
  );
};
