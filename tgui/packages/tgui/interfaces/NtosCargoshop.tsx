import { useState } from 'react';
import {
  Box,
  Button,
  Divider,
  Dropdown,
  Input,
  NoticeBox,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { NtosWindow, Window } from '../layouts';

type CargoshopListing = {
  id: number;
  name: string;
  desc?: string;
  price: number;
  seller_name: string;
  seller_account_id: number;
  listed_at: string;
};

type DestOption = {
  tag: number;
  name: string;
};

type PickupParcel = {
  ref: string;
  name: string;
};

type CargoshopData = {
  is_terminal: boolean;
  has_account: boolean;
  has_inserted_card?: boolean;
  account_id?: number;
  account_holder?: string;
  balance: number;
  ad_cost: number;
  listings: CargoshopListing[];
  destinations: DestOption[];
  pending_pickups: PickupParcel[];
  has_staged_item?: boolean;
  staged_item_name?: string;
};

const CargoshopInner = () => {
  const { act, data } = useBackend<CargoshopData>();
  const [listPrice, setListPrice] = useState(50);
  const [referral, setReferral] = useState('');
  const [destName, setDestName] = useState(
    data.destinations?.[0]?.name || 'Magazyn Cargoshop InPost',
  );

  const destinations = data.destinations || [];
  const selectedDest = destinations.find((d) => d.name === destName);
  const destTag = selectedDest ? selectedDest.tag : 0;

  return (
    <Stack vertical>
      <Stack.Item>
        <Section
          title="Konto i Prowizje Cargoshop InPost"
          buttons={
            data.is_terminal &&
            data.has_inserted_card && (
              <Button icon="eject" onClick={() => act('eject_card')}>
                Wysuń kartę
              </Button>
            )
          }
        >
          <Box>
            {data.has_account ? (
              <>
                Zalogowano: <b>{data.account_holder}</b> (kod polecający:{' '}
                <b>{data.account_id}</b>) | Dostępne środki:{' '}
                <b>{data.balance} kr.</b>
              </>
            ) : (
              'Brak powiązanego konta — wsuń kartę ID lub aktywuj Holopay.'
            )}
          </Box>
          <Box color="label" fontSize="11px" mt={0.5}>
            Podział przy sprzedaży: 85% sprzedawca, 15% InPost (lub 10% InPost +
            5% prowizji dla kodu polecającego innego pracownika).
          </Box>
        </Section>
      </Stack.Item>

      {data.is_terminal && (
        <Stack.Item>
          <Section title="Wystaw własny przedmiot">
            {data.has_staged_item ? (
              <Stack align="center">
                <Stack.Item>
                  W podajniku: <b>{data.staged_item_name}</b>
                </Stack.Item>
                <Stack.Item>
                  <NumberInput
                    value={listPrice}
                    minValue={1}
                    maxValue={100000}
                    step={10}
                    unit="kr."
                    width="110px"
                    onChange={(v) => setListPrice(v)}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="tag"
                    disabled={!data.has_account}
                    onClick={() => act('list_staged', { price: listPrice })}
                  >
                    Wystaw na Cargoshop
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    color="average"
                    icon="eject"
                    onClick={() => act('eject_staged')}
                  >
                    Wyjmij przedmiot
                  </Button>
                </Stack.Item>
              </Stack>
            ) : (
              <Box color="label">
                Kliknij wybranym przedmiotem na terminal Cargoshop, aby włożyć
                go do podajnika i ustalić cenę.
              </Box>
            )}
          </Section>
        </Stack.Item>
      )}

      {(data.pending_pickups || []).length > 0 && (
        <Stack.Item>
          <Section title="Paczki czekające do odbioru w terminalu">
            {data.pending_pickups.map((p) => (
              <Stack key={p.ref} align="center" justify="space-between" mb={0.5}>
                <Stack.Item>{p.name}</Stack.Item>
                <Stack.Item>
                  <Button
                    icon="box-open"
                    disabled={!data.is_terminal}
                    onClick={() => act('claim_pickup', { ref: p.ref })}
                  >
                    {data.is_terminal
                      ? 'Odbierz z terminala'
                      : 'Podejdź do terminala w Cargo'}
                  </Button>
                </Stack.Item>
              </Stack>
            ))}
          </Section>
        </Stack.Item>
      )}

      <Stack.Item>
        <Section title="Ustawienia dostawy i kod polecający">
          <Stack align="center" wrap>
            <Stack.Item>Paczkomat docelowy:</Stack.Item>
            <Stack.Item width="220px">
              <Dropdown
                width="100%"
                options={[
                  'Magazyn Cargoshop InPost',
                  ...destinations.map((d) => d.name),
                ]}
                selected={destName}
                onSelected={(val) => setDestName(val)}
              />
            </Stack.Item>
            <Stack.Item>Kod polecający (opcjonalny):</Stack.Item>
            <Stack.Item>
              <Input
                value={referral}
                placeholder="ID konta (6 cyfr)"
                width="130px"
                onChange={(v) => setReferral(v)}
              />
            </Stack.Item>
          </Stack>
        </Section>
      </Stack.Item>

      <Stack.Item>
        <Section title={`Aktywne oferty załogi (${data.listings.length})`}>
          {data.listings.length === 0 ? (
            <NoticeBox info>
              Brak aktywnych ofert na rynku P2P. Odwiedź terminal Cargoshop w
              Cargo, aby wystawić pierwszy przedmiot!
            </NoticeBox>
          ) : (
            data.listings.map((item) => {
              const isMine =
                data.has_account && item.seller_account_id === data.account_id;
              return (
                <Section
                  key={item.id}
                  title={`#${item.id} ${item.name} — ${item.price} kr.`}
                  buttons={
                    isMine ? (
                      <>
                        <Button
                          icon="bullhorn"
                          onClick={() => act('advertise', { id: item.id })}
                        >
                          Reklama w PDA ({data.ad_cost} kr.)
                        </Button>
                        <Button
                          color="bad"
                          icon="times"
                          onClick={() => act('cancel', { id: item.id })}
                        >
                          Wycofaj
                        </Button>
                      </>
                    ) : (
                      <Button
                        icon="shopping-cart"
                        disabled={!data.has_account}
                        onClick={() =>
                          act('buy', {
                            id: item.id,
                            dest_tag: destTag,
                            referral: referral,
                          })
                        }
                      >
                        Kup ({item.price} kr.)
                      </Button>
                    )
                  }
                >
                  <Box fontSize="11px" color="label">
                    Sprzedawca: {item.seller_name} | Wystawiono: {item.listed_at}
                  </Box>
                  {item.desc && (
                    <>
                      <Divider />
                      <Box>{item.desc}</Box>
                    </>
                  )}
                </Section>
              );
            })
          )}
        </Section>
      </Stack.Item>
    </Stack>
  );
};

export const NtosCargoshop = () => {
  const { data } = useBackend<CargoshopData>();
  if (data.is_terminal) {
    return (
      <Window width={760} height={600} title="Terminal Cargoshop InPost P2P">
        <Window.Content scrollable>
          <CargoshopInner />
        </Window.Content>
      </Window>
    );
  }
  return (
    <NtosWindow width={760} height={600} title="Cargoshop InPost P2P">
      <NtosWindow.Content scrollable>
        <CargoshopInner />
      </NtosWindow.Content>
    </NtosWindow>
  );
};
