import { useState } from 'react';
import {
  Box,
  Button,
  Divider,
  Input,
  LabeledList,
  NoticeBox,
  NumberInput,
  Section,
  Stack,
  Table,
  Tabs,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type StockInfo = {
  dep_id: string;
  name: string;
  price: number;
  delta: number;
  available: number;
  total_shares: number;
  owned: number;
  dep_balance: number;
  last_dividend: number;
};

export type BankData = {
  is_atm: boolean;
  has_account: boolean;
  ntnet_online: boolean;
  has_inserted_card?: boolean;
  inserted_card_name?: string;
  account_id?: number;
  account_holder?: string;
  account_department?: string;
  balance?: number;
  syndicate_tokens?: number;
  bitrunning_points?: number;
  insurance_tier?: string;
  insurance_cost?: number;
  union_member?: boolean;
  union_bonus_pct?: number;
  job_task_bonus?: number;
  job_task_cap?: number;
  exchange_rate: number;
  exchange_buy_rate: number;
  exchange_fee_pct: number;
  lottery_pool: number;
  lottery_ticket_cost: number;
  lottery_tickets_total: number;
  lottery_my_tickets: number;
  lottery_my_numbers?: number[];
  lottery_numbers: number;
  scratchcard_jackpot: number;
  lottery_next_draw_min: number;
  scratchcard_cost: number;
  stocks: StockInfo[];
  stocks_next_dividend_min: number;
  bitrunning_rate: number;
  union_join_cost: number;
};

export const BankContent = () => {
  const { act, data } = useBackend<BankData>();
  const [tab, setTab] = useState('overview');
  const [cashAmount, setCashAmount] = useState(100);
  const [transferTarget, setTransferTarget] = useState('');
  const [transferAmount, setTransferAmount] = useState(50);
  const [ntExchangeAmt, setNtExchangeAmt] = useState(100);
  const [synExchangeAmt, setSynExchangeAmt] = useState(5);
  const [bitPtsAmt, setBitPtsAmt] = useState(10);
  const [lotteryCount, setLotteryCount] = useState(1);

  if (!data.has_account) {
    return (
      <>
        <NoticeBox danger>
          Nie wykryto karty ID z kontem osobistym. Wsuń kartę do czytnika.
        </NoticeBox>
        {!!data.is_atm && !!data.has_inserted_card && (
          <Button icon="eject" onClick={() => act('eject_card')}>
            Wysuń kartę ({data.inserted_card_name})
          </Button>
        )}
      </>
    );
  }

  return (
    <Stack vertical>
      {!data.ntnet_online && (
        <Stack.Item>
          <NoticeBox>
            Brak połączenia NTNet: operacje bankowe są niedostępne.
          </NoticeBox>
        </Stack.Item>
      )}

      <Stack.Item>
        <Tabs>
          <Tabs.Tab
            selected={tab === 'overview'}
            onClick={() => setTab('overview')}
          >
            Konto
          </Tabs.Tab>
          <Tabs.Tab
            selected={tab === 'transfers'}
            onClick={() => setTab('transfers')}
          >
            Przelewy
          </Tabs.Tab>
          <Tabs.Tab
            selected={tab === 'currency'}
            onClick={() => setTab('currency')}
          >
            Waluty i Bitrunning
          </Tabs.Tab>
          <Tabs.Tab
            selected={tab === 'stocks'}
            onClick={() => setTab('stocks')}
          >
            Giełda Działów
          </Tabs.Tab>
          <Tabs.Tab
            selected={tab === 'lottery'}
            onClick={() => setTab('lottery')}
          >
            Loteria i Zdrapki
          </Tabs.Tab>
          <Tabs.Tab selected={tab === 'nfz'} onClick={() => setTab('nfz')}>
            NFZ i Związek
          </Tabs.Tab>
        </Tabs>
      </Stack.Item>

      {tab === 'overview' && (
        <Stack.Item>
          <Section
            title={`${data.account_holder} (#${data.account_id})`}
            buttons={
              data.is_atm &&
              data.has_inserted_card && (
                <Button icon="eject" onClick={() => act('eject_card')}>
                  Wysuń kartę ({data.inserted_card_name})
                </Button>
              )
            }
          >
            <LabeledList>
              <LabeledList.Item label="Konto główne">
                <b>{data.balance} kr.</b>
              </LabeledList.Item>
              <LabeledList.Item label="Żetony Syndykatu">
                {data.syndicate_tokens || 0} żet. (kurs: 1 żet. ={' '}
                {data.exchange_rate} kr.)
              </LabeledList.Item>
              <LabeledList.Item label="Premia zadaniowa (cykl)">
                {data.job_task_bonus || 0} / {data.job_task_cap || 300} kr.
              </LabeledList.Item>
              <LabeledList.Item label="Dział wypłat">
                {data.account_department || 'Brak'}
              </LabeledList.Item>
            </LabeledList>
          </Section>

          {data.is_atm && (
            <Section title="Wypłata gotówki i żetonów z bankomatu">
              <Stack align="center">
                <Stack.Item>
                  <NumberInput
                    value={cashAmount}
                    minValue={1}
                    maxValue={50000}
                    step={20}
                    width="110px"
                    onChange={(val) => setCashAmount(val)}
                  />
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="money-bill"
                    onClick={() => act('withdraw_cash', { amount: cashAmount })}
                  >
                    Wypłać banknoty (kr.)
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="microchip"
                    onClick={() =>
                      act('withdraw_holochip', { amount: cashAmount })
                    }
                  >
                    Wypłać holożeton
                  </Button>
                </Stack.Item>
                <Stack.Item>
                  <Button
                    icon="coins"
                    onClick={() =>
                      act('withdraw_syndicate', { amount: cashAmount })
                    }
                  >
                    Wypłać Żetony Syndykatu
                  </Button>
                </Stack.Item>
              </Stack>
              <Box color="label" fontSize="11px" mt={1}>
                Aby wpłacić gotówkę, holożetony lub Żetony Syndykatu, kliknij
                nimi bezpośrednio na obudowę bankomatu.
              </Box>
            </Section>
          )}
        </Stack.Item>
      )}

      {tab === 'transfers' && (
        <Stack.Item>
          <Section title="Nowy przelew P2P">
            <Stack align="center" wrap>
              <Stack.Item>
                <Input
                  value={transferTarget}
                  placeholder="Nr konta (6 cyfr)"
                  width="130px"
                  onChange={(v) => setTransferTarget(v)}
                />
              </Stack.Item>
              <Stack.Item>
                <NumberInput
                  value={transferAmount}
                  minValue={1}
                  maxValue={100000}
                  step={10}
                  unit="kr."
                  width="105px"
                  onChange={(v) => setTransferAmount(v)}
                />
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="paper-plane"
                  onClick={() =>
                    act('transfer', {
                      target_id: transferTarget,
                      amount: transferAmount,
                    })
                  }
                >
                  Wyślij
                </Button>
              </Stack.Item>
            </Stack>
          </Section>
        </Stack.Item>
      )}

      {tab === 'currency' && (
        <Stack.Item>
          <Section title="Kantor Walutowy CentCom">
            <NoticeBox info>
              Skup Żetonu Syndykatu: <b>1 żet. = {data.exchange_rate} kr.</b> |
              Sprzedaż żetonów: <b>1 żet. = {data.exchange_buy_rate} kr.</b> |
              Prowizja CentCom: <b>{data.exchange_fee_pct}%</b>. Kantor sprzedaje
              żetony po najwyższym kursie, więc wymiana w obie strony zawsze
              traci.
            </NoticeBox>
            <Stack align="center" mb={1}>
              <Stack.Item>Kredyty NT → Żetony:</Stack.Item>
              <Stack.Item>
                <NumberInput
                  value={ntExchangeAmt}
                  minValue={10}
                  maxValue={50000}
                  step={10}
                  unit="kr."
                  width="110px"
                  onChange={(v) => setNtExchangeAmt(v)}
                />
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="exchange-alt"
                  onClick={() =>
                    act('exchange_nt_to_syn', { amount: ntExchangeAmt })
                  }
                >
                  Wymień na Żetony
                </Button>
              </Stack.Item>
            </Stack>
            <Stack align="center">
              <Stack.Item>Żetony → Kredyty NT:</Stack.Item>
              <Stack.Item>
                <NumberInput
                  value={synExchangeAmt}
                  minValue={1}
                  maxValue={500}
                  step={1}
                  unit="żet."
                  width="110px"
                  onChange={(v) => setSynExchangeAmt(v)}
                />
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="coins"
                  onClick={() =>
                    act('exchange_syn_to_nt', { amount: synExchangeAmt })
                  }
                >
                  Wymień na Kredyty ({data.syndicate_tokens || 0} żet.)
                </Button>
              </Stack.Item>
            </Stack>
          </Section>

          <Section title="Wymiana punktów Bitrunningu">
            <LabeledList>
              <LabeledList.Item label="Dostępne punkty">
                <b>{data.bitrunning_points || 0} pkt</b> (kurs: 1 pkt ={' '}
                {data.bitrunning_rate} kr.)
              </LabeledList.Item>
            </LabeledList>
            <Divider />
            <Stack align="center">
              <Stack.Item>
                <NumberInput
                  value={bitPtsAmt}
                  minValue={1}
                  maxValue={Math.max(1, data.bitrunning_points || 1)}
                  step={10}
                  unit="pkt"
                  width="110px"
                  onChange={(v) => setBitPtsAmt(v)}
                />
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="bolt"
                  disabled={(data.bitrunning_points || 0) <= 0}
                  onClick={() =>
                    act('exchange_bitrunning', { points: bitPtsAmt })
                  }
                >
                  Wypłać kredyty NT ({bitPtsAmt * data.bitrunning_rate} kr.)
                </Button>
              </Stack.Item>
            </Stack>
          </Section>
        </Stack.Item>
      )}

      {tab === 'stocks' && (
        <Stack.Item>
          <Section
            title="Akcje Działów Okrętowych"
            buttons={
              <Box color="label" fontSize="11px">
                Następna dywidenda za ok. {data.stocks_next_dividend_min} min
                (z nadwyżki ponad 3 000 kr.)
              </Box>
            }
          >
            <Table>
              <Table.Row header>
                <Table.Cell>Dział</Table.Cell>
                <Table.Cell>Kapitał</Table.Cell>
                <Table.Cell>Kurs</Table.Cell>
                <Table.Cell>Wolne</Table.Cell>
                <Table.Cell>Twoje</Table.Cell>
                <Table.Cell textAlign="right">Akcje</Table.Cell>
              </Table.Row>
              {(data.stocks || []).map((st) => (
                <Table.Row key={st.dep_id}>
                  <Table.Cell>
                    <b>{st.dep_id}</b> — {st.name}
                  </Table.Cell>
                  <Table.Cell>{st.dep_balance} kr.</Table.Cell>
                  <Table.Cell>
                    {st.price} kr.{' '}
                    {st.delta !== 0 && (
                      <Box
                        as="span"
                        color={st.delta > 0 ? 'good' : 'bad'}
                        fontSize="11px"
                      >
                        ({st.delta > 0 ? '+' : ''}
                        {st.delta})
                      </Box>
                    )}
                  </Table.Cell>
                  <Table.Cell>
                    {st.available}/{st.total_shares}
                  </Table.Cell>
                  <Table.Cell>
                    <b>{st.owned}</b>
                    {st.last_dividend > 0 && (
                      <Box color="good" fontSize="10px">
                        dyw: {st.last_dividend} kr./szt.
                      </Box>
                    )}
                  </Table.Cell>
                  <Table.Cell textAlign="right">
                    <Button
                      disabled={st.available < 1}
                      onClick={() =>
                        act('buy_stock', { dep_id: st.dep_id, shares: 1 })
                      }
                    >
                      +1
                    </Button>
                    <Button
                      disabled={st.available < 5}
                      onClick={() =>
                        act('buy_stock', { dep_id: st.dep_id, shares: 5 })
                      }
                    >
                      +5
                    </Button>
                    <Button
                      disabled={st.owned < 1}
                      color="average"
                      onClick={() =>
                        act('sell_stock', { dep_id: st.dep_id, shares: 1 })
                      }
                    >
                      -1
                    </Button>
                  </Table.Cell>
                </Table.Row>
              ))}
            </Table>
          </Section>
        </Stack.Item>
      )}

      {tab === 'lottery' && (
        <Stack.Item>
          <Section title="Loteria Stacyjna Nanotrasen">
            <LabeledList>
              <LabeledList.Item label="Kumulacja">
                <b>{data.lottery_pool} kr.</b>
              </LabeledList.Item>
              <LabeledList.Item label="Następne losowanie">
                za ok. {data.lottery_next_draw_min} min (co 20 min)
              </LabeledList.Item>
              <LabeledList.Item label="Twoje losy w bieżącej turze">
                {data.lottery_my_tickets} z {data.lottery_tickets_total}{' '}
                wszystkich
              </LabeledList.Item>
              <LabeledList.Item label="Twoje numery">
                {data.lottery_my_numbers?.length
                  ? data.lottery_my_numbers.join(', ')
                  : 'brak'}
              </LabeledList.Item>
            </LabeledList>
            <Box color="label" mt={1}>
              Każdy los dostaje losowy numer od 1 do {data.lottery_numbers}.
              Losowanie wybiera jeden numer: trafione losy dzielą pulę po
              równo. Gdy nikt nie trafi, pula przechodzi na następne losowanie,
              także w kolejnej rundzie.
            </Box>
            <Divider />
            <Stack align="center">
              <Stack.Item>
                <NumberInput
                  value={lotteryCount}
                  minValue={1}
                  maxValue={10}
                  step={1}
                  unit="szt."
                  width="90px"
                  onChange={(v) => setLotteryCount(v)}
                />
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="ticket-alt"
                  onClick={() => act('buy_lottery', { count: lotteryCount })}
                >
                  Kup losy ({lotteryCount * data.lottery_ticket_cost} kr.)
                </Button>
              </Stack.Item>
            </Stack>
          </Section>

          <Section title="Zdrapki „Szczęśliwa Siódemka”">
            <Box mb={1}>
              Kumulacja zdrapek: <b>{data.scratchcard_jackpot} kr.</b> (pole
              kumulacji trafia się na 1 zdrapce na 100, a każda zdrapana
              zdrapka dokłada do niej 5 kr.)
            </Box>
            {data.is_atm ? (
              <Button
                icon="gift"
                onClick={() => act('buy_scratchcard')}
              >
                Kup zdrapkę w bankomacie ({data.scratchcard_cost} kr.)
              </Button>
            ) : (
              <Box color="label">
                Fizyczne zdrapki możesz kupić przy dowolnym bankomacie osobistym
                lub w automacie ShadyCigs ({data.scratchcard_cost} kr.).
              </Box>
            )}
          </Section>
        </Stack.Item>
      )}

      {tab === 'nfz' && (
        <Stack.Item>
          <Section title="Ubezpieczenie Medyczne NFZ (zasilające budżet Medbay)">
            <NoticeBox info>
              Składki NFZ zasilają bezpośrednio budżet Medbay. Aktywny pakiet
              Standard lub Premium zwalnia z opłaty za klonowanie i podnosi
              priorytet w konsoli klonującej; pakiet Premium wysyła ponadto
              alarm na kanał medyczny w stanie krytycznym.
            </NoticeBox>
            <Stack wrap>
              <Stack.Item>
                <Button
                  selected={data.insurance_tier === 'brak'}
                  onClick={() => act('set_insurance', { tier: 'brak' })}
                >
                  Brak pakietu (0 kr.)
                </Button>
              </Stack.Item>
              <Stack.Item>
                <Button
                  selected={data.insurance_tier === 'standard'}
                  color="blue"
                  onClick={() => act('set_insurance', { tier: 'standard' })}
                >
                  NFZ Standard (15 kr./wypłatę)
                </Button>
              </Stack.Item>
              <Stack.Item>
                <Button
                  selected={data.insurance_tier === 'premium'}
                  color="teal"
                  onClick={() => act('set_insurance', { tier: 'premium' })}
                >
                  NFZ Premium (45 kr./wypłatę)
                </Button>
              </Stack.Item>
            </Stack>
          </Section>

          <Section title="Związek Zawodowy Nanotrasen">
            <LabeledList>
              <LabeledList.Item label="Status członkostwa">
                {data.union_member
                  ? `Członek aktywny (+${data.union_bonus_pct}% premii do wypłaty)`
                  : 'Niezrzeszony'}
              </LabeledList.Item>
            </LabeledList>
            <Divider />
            {data.union_member ? (
              <Button color="average" onClick={() => act('leave_union')}>
                Wystąp ze Związku
              </Button>
            ) : (
              <Button icon="handshake" onClick={() => act('join_union')}>
                Dołącz do Związku ({data.union_join_cost} kr. wpisowego → +
                {data.union_bonus_pct}% do pensji)
              </Button>
            )}
          </Section>
        </Stack.Item>
      )}
    </Stack>
  );
};

export const PersonalAtm = () => {
  return (
    <Window width={720} height={600} title="Bankomat osobisty NT">
      <Window.Content scrollable>
        <BankContent />
      </Window.Content>
    </Window>
  );
};
