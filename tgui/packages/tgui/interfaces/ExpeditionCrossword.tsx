// AQUILA - wyprawa: terminal z hasłami (aquila/code/modules/overmap/expedition/expedition_puzzle_types.dm)
import { Box, Input, NoticeBox, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Row = {
  number: number;
  answer: string | null;
};

type Data = {
  solved: boolean;
  rows: Row[];
  locked: number;
};

export const ExpeditionCrossword = (props) => {
  const { act, data } = useBackend<Data>();
  const rows = data.rows || [];
  return (
    <Window width={360} height={290}>
      <Window.Content>
        {!!data.solved && (
          <NoticeBox success>Zabezpieczenie zwolnione.</NoticeBox>
        )}
        {data.locked > 0 && (
          <NoticeBox danger>Terminal zablokowany: {data.locked} s</NoticeBox>
        )}
        <Section title="Hasła (pytania są w terminalu instrukcji)">
          <Stack vertical>
            {rows.map((row) => (
              <Stack.Item key={row.number}>
                <Stack align="center">
                  <Stack.Item width="24px" bold>
                    {row.number}.
                  </Stack.Item>
                  <Stack.Item grow>
                    {row.answer ? (
                      <Box color="good" bold>
                        {row.answer}
                      </Box>
                    ) : (
                      <Input
                        fluid
                        placeholder="Wpisz hasło i Enter"
                        disabled={data.locked > 0 || !!data.solved}
                        onEnter={(value) =>
                          act('answer', { number: row.number, text: value })
                        }
                      />
                    )}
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
