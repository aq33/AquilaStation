// AQUILA - wyprawa: panel przewodów (aquila/code/modules/overmap/expedition/expedition_puzzle_types.dm)
import { Box, Button, NoticeBox, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Wire = {
  index: number;
  color: string;
  name: string;
  done: 'cut' | 'pulse' | null;
};

type Data = {
  solved: boolean;
  wires: Wire[];
};

export const ExpeditionWires = (props) => {
  const { act, data } = useBackend<Data>();
  const wires = data.wires || [];
  return (
    <Window width={380} height={330}>
      <Window.Content>
        {!!data.solved && (
          <NoticeBox success>Zabezpieczenie zwolnione.</NoticeBox>
        )}
        <Section title="Przewody (od lewej)">
          <Stack vertical>
            {wires.map((wire) => (
              <Stack.Item key={wire.index}>
                <Stack align="center">
                  <Stack.Item width="24px" bold>
                    {wire.index}.
                  </Stack.Item>
                  <Stack.Item grow>
                    <Box
                      height="10px"
                      backgroundColor={wire.color}
                      style={{
                        opacity: wire.done === 'cut' ? 0.3 : 1,
                        borderRadius: '3px',
                      }}
                    />
                  </Stack.Item>
                  <Stack.Item width="110px">{wire.name}</Stack.Item>
                  <Stack.Item>
                    <Button
                      icon="cut"
                      disabled={!!wire.done || !!data.solved}
                      onClick={() => act('cut', { index: wire.index })}
                    >
                      Przetnij
                    </Button>
                  </Stack.Item>
                  <Stack.Item>
                    <Button
                      icon="bolt"
                      disabled={!!wire.done || !!data.solved}
                      onClick={() => act('pulse', { index: wire.index })}
                    >
                      Pulsuj
                    </Button>
                  </Stack.Item>
                </Stack>
              </Stack.Item>
            ))}
          </Stack>
        </Section>
      </Window.Content>
    </Window>
  );
};
