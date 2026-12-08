let cartCount = 0;
const cartDrawer = document.getElementById('cartDrawer');
const cartCountElement = document.getElementById('cartCount');
const cartText = document.getElementById('cartText');

document.querySelectorAll('.add-btn').forEach(button => {
  button.addEventListener('click', () => {
    cartCount += 1;
    cartCountElement.textContent = cartCount;
    const arabic = document.documentElement.lang === 'ar';
    cartText.textContent = arabic ? `يوجد ${cartCount} منتج في السلة` : `${cartCount} item(s) in cart`;
  });
});

document.getElementById('cartBtn').addEventListener('click', () => cartDrawer.classList.add('open'));
document.getElementById('closeCart').addEventListener('click', () => cartDrawer.classList.remove('open'));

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
