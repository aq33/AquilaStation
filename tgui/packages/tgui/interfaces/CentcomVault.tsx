import { useState } from 'react';
import {
  Box,
  Button,
  Divider,
  LabeledList,
  NoticeBox,
  NumberInput,
  ProgressBar,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type VaultItem = {
  slot_id: number;
  item_type: string;
  name: string;
  desc?: string;
};

type VaultData = {
  ckey?: string;
  has_account: boolean;
  account_holder?: string;
  bank_balance: number;
  vault_credits: number;
  max_credits: number;
  round_withdraw_limit: number;
  round_withdraw_remaining: number;
  max_slots: number;
  items: VaultItem[];
  storage_mode: string;
};

export const CentcomVault = () => {
  const { act, data } = useBackend<VaultData>();
  const [creditAmount, setCreditAmount] = useState(500);

  const maxCredits = data.max_credits || 50000;
  const vaultCredits = data.vault_credits || 0;
  const roundLimit = data.round_withdraw_limit || 3000;
  const roundRem = data.round_withdraw_remaining || 0;
  const items = data.items || [];

  return (
    <Window width={620} height={580} title="Sejf Osobisty CentCom">
      <Window.Content scrollable>
        <Section
          title={`Skrytka międzyrundowa (${data.ckey || 'brak ckey'})`}
          buttons={
            <Box fontSize="11px" color="label">
              Zapis: {data.storage_mode || 'JSON'}
            </Box>
          }
        >
          <LabeledList>
            <LabeledList.Item label="Konto powiązane">
              {data.has_account
                ? `${data.account_holder} (saldo bieżące: ${data.bank_balance} kr.)`
                : 'Brak wykrytego konta bankowego w tej rundzie'}
            </LabeledList.Item>
            <LabeledList.Item label="Zgromadzone w Sejfie">
              <ProgressBar
                value={vaultCredits}
                minValue={0}
                maxValue={maxCredits}
                color="good"
              >
                {vaultCredits} / {maxCredits} kr.
              </ProgressBar>
            </LabeledList.Item>
            <LabeledList.Item label="Limit wypłat w rundzie">
              <ProgressBar
                value={roundRem}
                minValue={0}
                maxValue={roundLimit}
                color={roundRem > 0 ? 'teal' : 'bad'}
              >
                Pozostało: {roundRem} / {roundLimit} kr.
              </ProgressBar>
            </LabeledList.Item>
          </LabeledList>

          <Divider />

          <Stack align="center">
            <Stack.Item>
              <NumberInput
                value={creditAmount}
                minValue={1}
                maxValue={maxCredits}
                step={50}
                unit="kr."
                width="120px"
                onChange={(val) => setCreditAmount(val)}
              />
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="piggy-bank"
                disabled={!data.has_account || creditAmount <= 0}
                onClick={() => act('deposit_credits', { amount: creditAmount })}
              >
                Wpłać do Sejfu
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button
                icon="money-bill-wave"
                disabled={
                  !data.has_account || creditAmount <= 0 || roundRem <= 0
                }
                onClick={() =>
                  act('withdraw_credits', { amount: creditAmount })
                }
              >
                Wypłać na konto
              </Button>
            </Stack.Item>
          </Stack>
        </Section>

        <Section
          title={`Przechowywane pamiątki (${items.length} / ${data.max_slots || 10})`}
        >
          <NoticeBox info>
            Aby zdeponować przedmiot, kliknij nim bezpośrednio na terminal Sejfu.
            Akceptowane są wyłącznie pamiątki, nakrycia głowy, pluszaki,
            instrumenty i puste akcesoria z białej listy CentCom (zapis
            natychmiastowy po każdej operacji).
          </NoticeBox>
          {items.length === 0 ? (
            <Box color="label">Twoja skrytka przedmiotów jest pusta.</Box>
          ) : (
            items.map((item) => (
              <Section
                key={item.slot_id}
                title={item.name}
                buttons={
                  <Button
                    icon="box-open"
                    onClick={() =>
                      act('withdraw_item', { slot_id: item.slot_id })
                    }
                  >
                    Odbierz
                  </Button>
                }
              >
                <Box color="label" fontSize="11px">
                  {item.desc || item.item_type}
                </Box>
              </Section>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
};
