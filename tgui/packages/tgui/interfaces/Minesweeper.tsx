// AQUILA - saper w celi (aquila/code/game/machinery/computer/minesweeper.dm, logika z Tau Ceti Classic).
// Okno własne: klik odkrywa pole, przełącznik „Flaga” zmienia klik w stawianie flagi
// (prawy przycisk w oknie TGUI nie zależy od trybu sterowania, więc flaga ma osobny przełącznik).
import { useState } from 'react';
import { Box, Button, Section, Stack } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';

import { useBackend } from '../backend';
import { Window } from '../layouts';

type Data = {
  // "" zakryte, "F" flaga, "0".."8" odkryte (liczba min wokół)
  grid: string[][];
  mines: number;
  flags: number;
  started: BooleanLike;
  last_result: string | null;
};

const CELL = 24;

const NUMBER_COLORS = [
  '',
  '#4f8fff',
  '#3fbf3f',
  '#ff5050',
  '#b070ff',
  '#ff9f30',
  '#30d0d0',
  '#e0e0e0',
  '#a0a0a0',
];

export const Minesweeper = (props) => {
  const { act, data } = useBackend<Data>();
  const { grid = [], mines, flags, started, last_result } = data;
  const [flagMode, setFlagMode] = useState(false);
  const width = grid.length ? grid[0].length : 10;
  return (
    <Window
      width={Math.max(width * (CELL + 2) + 30, 320)}
      height={grid.length * (CELL + 2) + 140}
      title="Saper"
    >
      <Window.Content>
        <Stack fill vertical>
          <Stack.Item>
            <Section>
              <Stack align="center">
                <Stack.Item grow>
                  <Box>
                    Miny: {mines}, flagi: {flags}
                  </Box>
                  {!!last_result && (
                    <Box bold color="average">
                      {last_result}
                    </Box>
                  )}
                  {!started && (
                    <Box color="label">Pierwsze pole jest zawsze bezpieczne.</Box>
                  )}
                </Stack.Item>
                <Stack.Item>
                  <Button.Checkbox
                    checked={flagMode}
                    icon="flag"
                    disabled={!started}
                    onClick={() => setFlagMode(!flagMode)}
                  >
                    Flaga
                  </Button.Checkbox>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
          <Stack.Item grow>
            <Section fill>
              {grid.map((row, y) => (
                <Box key={y} style={{ display: 'flex' }}>
                  {row.map((cell, x) => (
                    <MinesweeperCell
                      key={x}
                      cell={cell}
                      onClick={() =>
                        act(flagMode && started ? 'flag' : 'press', {
                          x: x + 1,
                          y: y + 1,
                        })
                      }
                    />
                  ))}
                </Box>
              ))}
            </Section>
          </Stack.Item>
        </Stack>
      </Window.Content>
    </Window>
  );
};

const MinesweeperCell = (props: { cell: string; onClick: () => void }) => {
  const { cell, onClick } = props;
  if (cell === '' || cell === 'F') {
    return (
      <Button
        width={`${CELL}px`}
        height={`${CELL}px`}
        m="1px"
        p={0}
        textAlign="center"
        icon={cell === 'F' ? 'flag' : undefined}
        iconColor="bad"
        onClick={onClick}
      />
    );
  }
  const count = Number(cell);
  return (
    <Box
      width={`${CELL}px`}
      height={`${CELL}px`}
      m="1px"
      textAlign="center"
      lineHeight={`${CELL}px`}
      bold
      backgroundColor="rgba(255, 255, 255, 0.08)"
      color={NUMBER_COLORS[count]}
    >
      {count > 0 ? count : ''}
    </Box>
  );
};
