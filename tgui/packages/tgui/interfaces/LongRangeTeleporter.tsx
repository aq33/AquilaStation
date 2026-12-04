// AQUILA - teleporter dalekiego zasięgu (aquila/code/modules/research/telescience/telescope.dm).
// Maszyna z Goonstation (CC-BY-NC-SA 3.0 US), okno napisane od nowa.
import { Box, Button, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  destinations: { name: string }[];
  busy: boolean;
};

export function LongRangeTeleporter(props) {
  const { act, data } = useBackend<Data>();
  const { destinations = [], busy } = data;

  return (
    <Window title="Teleporter dalekiego zasięgu" width={420} height={320}>
      <Window.Content scrollable>
        <Section title="Wczytane miejsca">
          {destinations.length === 0 ? (
            <Box color="label">
              Brak celów. Włóż dysk ze współrzędnymi z teleskopu kwantowego.
            </Box>
          ) : (
            destinations.map((place) => (
              <Stack key={place.name} mb={0.5} align="center">
                <Stack.Item grow>{place.name}</Stack.Item>
                <Stack.Item>
                  <Button
                    icon="arrow-up"
                    disabled={busy}
                    onClick={() => act('send', { name: place.name })}
                  >
                    Wyślij
                  </Button>
                  <Button
                    icon="arrow-down"
                    disabled={busy}
                    onClick={() => act('receive', { name: place.name })}
                  >
                    Ściągnij
                  </Button>
                  <Button
                    icon="trash"
                    color="bad"
                    onClick={() => act('forget', { name: place.name })}
                  />
                </Stack.Item>
              </Stack>
            ))
          )}
        </Section>
      </Window.Content>
    </Window>
  );
}
