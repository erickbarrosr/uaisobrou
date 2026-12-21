export const LIMITE_CENTAVOS = 99999999999;

export function converterParaCentavos(texto: string): number | null {
  const digitos = texto.replace(/\D/g, '');
  if (!digitos) return null;
  const centavos = Number(digitos);
  return Number.isSafeInteger(centavos) && centavos <= LIMITE_CENTAVOS ? centavos : null;
}

export function formatarCentavos(centavos: number): string {
  return (centavos / 100).toLocaleString('pt-BR', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  });
}
