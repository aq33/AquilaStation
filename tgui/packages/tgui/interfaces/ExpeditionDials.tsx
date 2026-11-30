// AQUILA - wyprawa: tablica pokręteł (aquila/code/modules/overmap/expedition/expedition_puzzle_types.dm)
import {
  Box,
  Knob,
  NoticeBox,
  NumberInput,
  Section,
  Stack,
} from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  solved: boolean;
  phrase: string;
  dials: number[];
};

export const ExpeditionDials = (props) => {
  const { act, data } = useBackend<Data>();
  const dials = data.dials || [];
  return (
    <Window width={360} height={250}>
      <Window.Content>
        {!!data.solved && (
          <NoticeBox success>Zabezpieczenie zwolnione.</NoticeBox>
        )}
        <Section title="Hasło na panelu">
          <Box fontSize="20px" bold textAlign="center">
            {data.phrase}
          </Box>
        </Section>
        <Section title="Pokrętła (od lewej)">
          <Stack justify="space-around">
            {dials.map((value, i) => (
              <Stack.Item key={i} textAlign="center">
                <Knob
                  size={1.5}
                  value={value}
                  minValue={1}
                  maxValue={100}
                  step={1}
                  stepPixelSize={2}
                  disabled={!!data.solved}
                  onChange={(e, next) =>
                    act('set', { index: i + 1, value: next })
                  }
                />
                <NumberInput
                  width="42px"
                  value={value}
                  minValue={1}
                  maxValue={100}
                  step={1}
                  disabled={!!data.solved}
                  onChange={(next) =>
                    act('set', { index: i + 1, value: next })
                  }
                />
              </Stack.Item>
            ))}
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};
