// AQUILA - konsola telenauki (aquila/code/modules/research/telescience/telesci_console.dm).
// Telenauka na podstawie Goonstation (CC-BY-NC-SA 3.0 US), okno napisane od nowa.
import {
  Box,
  Button,
  Dropdown,
  Input,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
  Tabs,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Sector = {
  key: string;
  name: string;
};

type Beacon = {
  ref: string;
  name: string;
  sector: string;
};

type Data = {
  connected: boolean;
  pad_ready: boolean;
  portal_open: boolean;
  tab: string;
  x: number;
  y: number;
  sector: string | null;
  sectors: Sector[];
  beacon: string | null;
  beacons: Beacon[];
  log: string[];
};

export function TelescienceConsole(props) {
  const { act, data } = useBackend<Data>();
  const { connected, pad_ready, portal_open, tab, log = [] } = data;

  return (
    <Window title="Konsola telenauki" width={520} height={600}>
      <Window.Content>
        <Stack fill vertical>
          {!connected && (
            <Stack.Item>
              <NoticeBox>
                Brak połączonego telepadu. Zapisz pad w multitoolu i użyj
                multitoola na konsoli.
              </NoticeBox>
            </Stack.Item>
          )}
          <Stack.Item>
            <Tabs>
              <Tabs.Tab
                selected={tab !== 'beacon'}
                onClick={() => act('set_tab', { tab: 'coords' })}
              >
                Współrzędne
              </Tabs.Tab>
              <Tabs.Tab
                selected={tab === 'beacon'}
                onClick={() => act('set_tab', { tab: 'beacon' })}
              >
                Nadajniki
              </Tabs.Tab>
            </Tabs>
          </Stack.Item>
          <Stack.Item>
            {tab === 'beacon' ? <BeaconTab /> : <CoordsTab />}
          </Stack.Item>
          <Stack.Item>
            <Section title="Telepad">
              <Box mb={1} color={pad_ready ? 'good' : 'average'}>
                {pad_ready ? 'Gotowy' : 'Niegotowy'}
              </Box>
              <Button
                icon="search"
                disabled={!connected}
                onClick={() => act('scan')}
              >
                Skanuj
              </Button>
              <Button
                icon="arrow-up"
                disabled={!pad_ready}
                onClick={() => act('send')}
              >
                Wyślij
              </Button>
              <Button
                icon="arrow-down"
                disabled={!pad_ready}
                onClick={() => act('receive')}
              >
                Ściągnij
              </Button>
              <Button
                icon="circle-notch"
                color={portal_open ? 'bad' : undefined}
                disabled={!connected || (!pad_ready && !portal_open)}
                onClick={() => act('portal')}
              >
                {portal_open ? 'Zamknij portal' : 'Portal'}
              </Button>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Section fill scrollable title="Dziennik">
              {log.length === 0 ? (
                <Box color="label">Brak wpisów.</Box>
              ) : (
                log.map((line, i) => (
                  <Box key={i} mb={0.5}>
                    {line}
                  </Box>
                ))
              )}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}

function CoordsTab(props) {
  const { act, data } = useBackend<Data>();
  const { sectors = [], sector, x, y } = data;
  const selected = sectors.find((entry) => entry.key === sector);

  return (
    <Section title="Cel">
      <LabeledList>
        <LabeledList.Item label="Sektor">
          <Dropdown
            width="100%"
            options={sectors.map((entry) => entry.name)}
            selected={selected?.name}
            onSelected={(value) => {
              const found = sectors.find((entry) => entry.name === value);
              if (found) {
                act('set_sector', { key: found.key });
              }
            }}
          />
        </LabeledList.Item>
        <LabeledList.Item label="X">
          <Input
            value={String(x)}
            width="120px"
            onBlur={(value) => act('set_x', { value })}
          />
        </LabeledList.Item>
        <LabeledList.Item label="Y">
          <Input
            value={String(y)}
            width="120px"
            onBlur={(value) => act('set_y', { value })}
          />
        </LabeledList.Item>
      </LabeledList>
    </Section>
  );
}

function BeaconTab(props) {
  const { act, data } = useBackend<Data>();
  const { beacons = [], beacon } = data;

  return (
    <Section title="Włączone nadajniki">
      {beacons.length === 0 ? (
        <Box color="label">Żaden nadajnik nie nadaje.</Box>
      ) : (
        beacons.map((entry) => (
          <Button
            key={entry.ref}
            fluid
            selected={entry.ref === beacon}
            onClick={() => act('select_beacon', { ref: entry.ref })}
          >
            {entry.name} ({entry.sector})
          </Button>
        ))
      )}
    </Section>
  );
}
