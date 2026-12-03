// Shared action dialogs: point the dialog's form at the order whose button opened it.
document.addEventListener('show.bs.modal', (event) => {
  const button = event.relatedTarget;
  if (!button || !button.dataset.url) return;
  event.target.querySelector('form').action = button.dataset.url;
  event.target.querySelectorAll('.js-order-id').forEach((el) => { el.textContent = button.dataset.order; });
});

// Bootstrap-style client validation for forms marked .needs-validation.
document.querySelectorAll('form.needs-validation').forEach((form) => {
  form.addEventListener('submit', (event) => {
    if (!form.checkValidity()) {
      event.preventDefault();
      event.stopPropagation();
    }
    form.classList.add('was-validated');
  });
});
