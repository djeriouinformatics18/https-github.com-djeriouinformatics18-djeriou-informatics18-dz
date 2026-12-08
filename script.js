let cartCount = 0;
const cartDrawer = document.getElementById('cartDrawer');
const overlay = document.getElementById('overlay');
const cartCountElement = document.getElementById('cartCount');
const cartText = document.getElementById('cartText');

function openCart() {
  cartDrawer.classList.add('open');
  cartDrawer.setAttribute('aria-hidden', 'false');
  overlay.classList.add('show');
}

function closeCart() {
  cartDrawer.classList.remove('open');
  cartDrawer.setAttribute('aria-hidden', 'true');
  overlay.classList.remove('show');
}

document.querySelectorAll('.add-btn').forEach(button => {
  button.addEventListener('click', () => {
    cartCount += 1;
    cartCountElement.textContent = cartCount;
    const arabic = document.documentElement.lang === 'ar';
    cartText.textContent = arabic ? `يوجد ${cartCount} منتج في السلة` : `${cartCount} item(s) in cart`;
  });
});

document.getElementById('cartBtn').addEventListener('click', openCart);
document.getElementById('closeCart').addEventListener('click', closeCart);
overlay.addEventListener('click', closeCart);

document.getElementById('checkoutBtn').addEventListener('click', () => {
  const arabic = document.documentElement.lang === 'ar';
  const message = arabic
    ? `السلام عليكم، أريد تأكيد طلب يحتوي على ${cartCount} منتج من متجر Djeriou Informatics 18 DZ.`
    : `Hello, I would like to confirm an order containing ${cartCount} item(s) from Djeriou Informatics 18 DZ.`;
  window.open(`https://wa.me/213778484866?text=${encodeURIComponent(message)}`, '_blank', 'noopener');
});

document.getElementById('langBtn').addEventListener('click', event => {
  const isArabic = document.documentElement.lang === 'ar';
  const lang = isArabic ? 'en' : 'ar';
  document.documentElement.lang = lang;
  document.documentElement.dir = isArabic ? 'ltr' : 'rtl';
  event.target.textContent = isArabic ? 'AR' : 'EN';
  document.querySelectorAll('[data-ar][data-en]').forEach(element => {
    element.textContent = element.dataset[lang];
  });
});
