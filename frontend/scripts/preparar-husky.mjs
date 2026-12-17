import { existsSync } from 'node:fs';
import { chdir } from 'node:process';

if (process.env.HUSKY !== '0' && existsSync('../.git') && existsSync('node_modules/husky')) {
  chdir('..');
  const { default: instalarHusky } = await import('husky');
  console.log(instalarHusky('frontend/.husky'));
}
