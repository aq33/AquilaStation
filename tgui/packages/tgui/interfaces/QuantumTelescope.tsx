// AQUILA - teleskop kwantowy (aquila/code/modules/research/telescience/telescope.dm).
// Pomysł i zasada namiarów z Goonstation (CC-BY-NC-SA 3.0 US), okno napisane od nowa.
import { Box, Button, NoticeBox, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Signal = {
  id: string;
  name: string;
  tracking?: boolean;
  can_print?: boolean;
};

type Data = {
  unknown: Signal[];
  found: Signal[];
  tracking: string | null;
  pings: [number, number, number][];
  sky_size: number;
};

const MAP_PX = 300;

export function QuantumTelescope(props) {
  const { act, data } = useBackend<Data>();
  const { unknown = [], found = [], tracking, pings = [], sky_size } = data;
  const scale = MAP_PX / (sky_size || 100);

  return (
    <Window title="Teleskop kwantowy" width={640} height={460}>
      <Window.Content>
        <Stack fill>
          <Stack.Item>
            <Section title="Niebo">
              {!tracking && (
                <NoticeBox>Wybierz sygnał, żeby go namierzać.</NoticeBox>
              )}
              <svg
                width={MAP_PX}
                height={MAP_PX}
                style={{
                  background: '#05070f',
                  cursor: tracking ? 'crosshair' : 'default',
                }}
                onClick={(event) => {
                  if (!tracking) {
                    return;
                  }
                  const rect = (
                    event.currentTarget as SVGSVGElement
                  ).getBoundingClientRect();
                  act('ping', {
                    x: (event.clientX - rect.left) / scale,
                    y: (event.clientY - rect.top) / scale,
                  });
                }}
              >
                {pings.map((ping, i) => (
                  <g key={i}>
                    <circle
                      cx={ping[0] * scale}
                      cy={ping[1] * scale}
                      r={ping[2] * scale}
                      fill="none"
                      stroke="#4fc3f7"
                      strokeOpacity={0.6}
                    />
                    <circle
                      cx={ping[0] * scale}
                      cy={ping[1] * scale}
                      r={2}
                      fill="#4fc3f7"
                    />
                  </g>
                ))}
              </svg>
              <Box mt={1}>
                <Button icon="eraser" onClick={() => act('clear')}>
                  Wyczyść namiary
                </Button>
              </Box>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Stack fill vertical>
              <Stack.Item grow>
                <Section fill scrollable title="Nieznane sygnały">
                  {unknown.length === 0 ? (
                    <Box color="label">Teleskop nie widzi nowych sygnałów.</Box>
                  ) : (
                    unknown.map((signal) => (
                      <Button
                        key={signal.id}
                        fluid
                        selected={signal.tracking}
                        onClick={() => act('track', { id: signal.id })}
                      >
                        {signal.name}
                      </Button>
                    ))
                  )}
                </Section>
              </Stack.Item>
              <Stack.Item grow>
                <Section fill scrollable title="Odkrycia">
                  {found.length === 0 ? (
                    <Box color="label">Brak odkryć.</Box>
                  ) : (
                    found.map((signal) => (
                      <Stack key={signal.id} mb={0.5}>
                        <Stack.Item grow>{signal.name}</Stack.Item>
                        <Stack.Item>
                          {signal.can_print && (
                            <Button
                              icon="save"
                              onClick={() => act('print', { id: signal.id })}
                            >
                              Dysk
                            </Button>
                          )}
                        </Stack.Item>
                      </Stack>
                    ))
                  )}
                </Section>
              </Stack.Item>
            </Stack>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
}
