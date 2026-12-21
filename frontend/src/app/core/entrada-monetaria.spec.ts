import { describe, expect, it } from 'vitest';
import { converterParaCentavos, formatarCentavos } from './entrada-monetaria';

describe('entrada monetária', () => {
  it.each([
    ['1', 1, '0,01'],
    ['12', 12, '0,12'],
    ['123', 123, '1,23'],
    ['123456', 123456, '1.234,56'],
    ['R$ 1.234,56', 123456, '1.234,56'],
    ['999.999.999,99', 99999999999, '999.999.999,99'],
  ])('interpreta %s como %i centavos', (texto, centavos, formatado) => {
    expect(converterParaCentavos(texto)).toBe(centavos);
    expect(formatarCentavos(centavos)).toBe(formatado);
  });

  it('distingue vazio de zero e rejeita valores acima do limite', () => {
    expect(converterParaCentavos('')).toBeNull();
    expect(converterParaCentavos('0')).toBe(0);
    expect(converterParaCentavos('1.000.000.000,00')).toBeNull();
  });
});
