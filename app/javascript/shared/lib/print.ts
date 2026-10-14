// "Распечатать" on the patient's photo consent form. Shown by script because
// without script it could do nothing (the browser's own print still works).
export function enablePrintButtons() {
  document.querySelectorAll<HTMLButtonElement>('[data-print]').forEach((button) => {
    button.hidden = false
    button.addEventListener('click', () => window.print())
  })
}
