// AQUILA - wyprawa: terminal instrukcji (aquila/code/modules/overmap/expedition/expedition_puzzles.dm)
import { Box, NoticeBox, Section, Stack } from 'tgui-core/components';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Entry = {
  title: string;
  solved: boolean;
  lines: string[];
};

type Data = {
  sections: Entry[];
};

export const ExpeditionManual = (props) => {
  const { data } = useBackend<Data>();
  const sections = data.sections || [];
  return (
    <Window width={440} height={420}>
      <Window.Content scrollable>
        {!sections.length && (
          <NoticeBox>W pobliżu nie ma żadnych zabezpieczeń.</NoticeBox>
        )}
        {sections.map((entry, i) => (
          <Section
            key={i}
            title={entry.title}
            buttons={!!entry.solved && <Box color="good">Zwolnione</Box>}
          >
            <Stack vertical>
              {entry.lines.map((line, j) => (
                <Stack.Item key={j}>{line}</Stack.Item>
              ))}
            </Stack>
          </Section>
        ))}
      </Window.Content>
    </Window>
  );
};
