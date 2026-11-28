import { NtosWindow } from '../layouts';
import { BankContent } from './PersonalAtm';

export const NtosBank = () => {
  return (
    <NtosWindow width={760} height={600} title="Bankowość osobista i Holopay">
      <NtosWindow.Content scrollable>
        <BankContent />
      </NtosWindow.Content>
    </NtosWindow>
  );
};
